import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/events/data/event_repository.dart';
import 'package:taival/features/events/data/event_storage.dart';
import 'package:taival/features/events/data/local_event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';
import 'package:taival/features/events/presentation/widgets/event_deletion_dialog.dart';

/// Testikäyttöön tarkoitettu tallennusadapteri.
class _MemoryEventStorage implements EventStorage {
  String? value;

  bool failWrite = false;
  Completer<void>? writeGate;

  int writeCount = 0;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String newValue) async {
    writeCount++;

    if (failWrite) {
      throw StateError('Simulated storage error');
    }

    // Testi voi tarvittaessa pysäyttää kirjoituksen.
    final gate = writeGate;
    if (gate != null) {
      await gate.future;
    }

    value = newValue;
  }
}

/// Luo testitapahtuman.
CalendarEvent _event(String id) {
  return CalendarEvent(
    id: id,
    title: 'Tapahtuma $id',
    start: DateTime(2026, 12, 10, 9),
    end: DateTime(2026, 12, 10, 10),
    category: EventCategory.shared,
  );
}

/// Rakentaa testisovelluksen, josta poistodialogi avataan.
Future<void> _pumpHarness(
  WidgetTester tester, {
  required CalendarEvent event,
  required EventRepository repository,
  required ValueChanged<bool> onResult,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) {
              return FilledButton(
                key: const Key('open-deletion-dialog'),
                onPressed: () async {
                  final deleted = await showEventDeletionDialog(
                    context: context,
                    event: event,
                    repository: repository,
                  );

                  onResult(deleted);
                },
                child: const Text('Avaa poistodialogi'),
              );
            },
          ),
        ),
      ),
    ),
  );
}

/// Avaa dialogin testissä.
Future<void> _openDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('open-deletion-dialog')));

  await tester.pumpAndSettle();
}

/// Vahvistaa poistamisen.
Future<void> _confirmDelete(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('event-deletion-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  late _MemoryEventStorage storage;
  late LocalEventRepository repository;

  setUp(() {
    storage = _MemoryEventStorage();
    repository = LocalEventRepository(storage: storage);
  });

  group('EventDeletionDialog', () {
    testWidgets('shows the event title and warning', (tester) async {
      final event = _event('001');
      await repository.addEvent(event);

      await _pumpHarness(
        tester,
        event: event,
        repository: repository,
        onResult: (_) {},
      );

      await _openDialog(tester);

      expect(find.text('Poistetaanko tapahtuma?'), findsOneWidget);

      expect(find.text('Tapahtuma 001'), findsOneWidget);

      expect(
        find.text('Poistettua tapahtumaa ei voi palauttaa.'),
        findsOneWidget,
      );

      // Dialogin ulkopuolelle painaminen ei sulje sitä.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('event-deletion-confirm')), findsOneWidget);
    });

    testWidgets('cancel keeps the event unchanged', (tester) async {
      final event = _event('cancel-001');
      await repository.addEvent(event);

      bool? result;

      await _pumpHarness(
        tester,
        event: event,
        repository: repository,
        onResult: (value) => result = value,
      );

      await _openDialog(tester);

      await tester.tap(find.byKey(const Key('event-deletion-cancel')));

      await tester.pumpAndSettle();

      expect(result, isFalse);

      final stored = await repository.getEventById(event.id);

      expect(stored, isNotNull);
      expect(stored!.title, event.title);
    });

    testWidgets('deletes only the selected event', (tester) async {
      final first = _event('first');
      final second = _event('second');

      await repository.addEvent(first);
      await repository.addEvent(second);

      bool? result;

      await _pumpHarness(
        tester,
        event: first,
        repository: repository,
        onResult: (value) => result = value,
      );

      await _openDialog(tester);
      await _confirmDelete(tester);

      // Onnistunut poisto palauttaa true.
      expect(result, isTrue);

      // Uusi repository todentaa tallennetun tilan.
      final restoredRepository = LocalEventRepository(storage: storage);

      expect(await restoredRepository.getEventById(first.id), isNull);

      expect(await restoredRepository.getEventById(second.id), isNotNull);
    });

    testWidgets('shows an error for a missing event', (tester) async {
      // Luodaan tapahtumaolio, mutta sitä ei tallenneta.
      final event = _event('missing');

      bool? result;

      await _pumpHarness(
        tester,
        event: event,
        repository: repository,
        onResult: (value) => result = value,
      );

      await _openDialog(tester);
      await _confirmDelete(tester);

      // Dialogi pysyy auki ja näyttää virheen.
      expect(find.byKey(const Key('event-deletion-error')), findsOneWidget);

      expect(find.textContaining('Tapahtumaa ei löytynyt'), findsOneWidget);

      // Onnistumista ei ilmoitettu.
      expect(result, isNull);
    });

    testWidgets('allows retry after a storage failure', (tester) async {
      final event = _event('retry-001');
      await repository.addEvent(event);

      bool? result;

      await _pumpHarness(
        tester,
        event: event,
        repository: repository,
        onResult: (value) => result = value,
      );

      await _openDialog(tester);

      // Simuloidaan tallennuksen epäonnistuminen.
      storage.failWrite = true;

      await _confirmDelete(tester);

      expect(find.byKey(const Key('event-deletion-error')), findsOneWidget);

      expect(result, isNull);

      // Tallennus ei muuttunut.
      expect(await repository.getEventById(event.id), isNotNull);

      // Korjataan tallennus ja yritetään uudelleen.
      storage.failWrite = false;

      await _confirmDelete(tester);

      expect(result, isTrue);

      expect(await repository.getEventById(event.id), isNull);
    });

    testWidgets('prevents duplicate deletion while saving', (tester) async {
      final event = _event('pending-001');
      await repository.addEvent(event);

      bool? result;

      await _pumpHarness(
        tester,
        event: event,
        repository: repository,
        onResult: (value) => result = value,
      );

      await _openDialog(tester);

      final gate = Completer<void>();

      // Pysäytetään kirjoitus tarkoituksella.
      storage.writeGate = gate;

      final deleteButton = find.byKey(const Key('event-deletion-confirm'));

      // Tallennetaan alkuperäinen callback, jotta
      // voidaan simuloida nopeaa toista painallusta.
      final originalCallback = tester
          .widget<FilledButton>(deleteButton)
          .onPressed!;

      await tester.tap(deleteButton);
      await tester.pump();

      expect(find.byKey(const Key('event-deletion-loading')), findsOneWidget);

      // Painike on poistamisen aikana pois käytöstä.
      final button = tester.widget<FilledButton>(deleteButton);
      expect(button.onPressed, isNull);

      // Simuloidaan toinen kutsu ennen ensimmäisen valmistumista.
      originalCallback();
      await tester.pump();

      // Yksi kirjoitus tapahtuman lisäykseen,
      // toinen sen poistamiseen. Ei kolmatta kirjoitusta.
      expect(storage.writeCount, 2);

      // Päästetään poistaminen valmistumaan.
      gate.complete();

      await tester.pumpAndSettle();

      expect(storage.writeCount, 2);
      expect(result, isTrue);

      expect(await repository.getEventById(event.id), isNull);
    });
  });
}
