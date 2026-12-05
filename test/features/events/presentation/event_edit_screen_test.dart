import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/events/data/event_repository.dart';
import 'package:taival/features/events/data/event_storage.dart';
import 'package:taival/features/events/data/local_event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';
import 'package:taival/features/events/presentation/event_edit_screen.dart';

/// Testikäyttöön tarkoitettu tapahtumatallennus.
class _MemoryEventStorage implements EventStorage {
  String? value;
  bool failRead = false;
  bool failWrite = false;

  /// Mahdollistaa kesken olevan tallennuksen testaamisen.
  Completer<void>? writeGate;

  int writeCount = 0;

  @override
  Future<String?> read() async {
    if (failRead) {
      throw StateError('Simulated read failure');
    }

    return value;
  }

  @override
  Future<void> write(String newValue) async {
    writeCount++;

    if (failWrite) {
      throw StateError('Simulated write failure');
    }

    if (writeGate != null) {
      await writeGate!.future;
    }

    value = newValue;
  }
}

/// Testeissä käytettävä alkuperäinen tapahtuma.
CalendarEvent _sampleEvent() {
  return CalendarEvent(
    id: 'event-001',
    title: 'Alkuperäinen kokous',
    description: 'Suunnittelupalaveri',
    start: DateTime(2026, 12, 10, 9),
    end: DateTime(2026, 12, 10, 10),
    category: EventCategory.shared,
  );
}

/// Käynnistää muokkausnäkymän testisovelluksessa.
Future<void> _pumpEditor(
  WidgetTester tester, {
  required EventRepository repository,
  String eventId = 'event-001',
  VoidCallback? onCancel,
  ValueChanged<CalendarEvent>? onSaved,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: EventEditScreen(
        eventId: eventId,
        repository: repository,
        onCancel: onCancel ?? () {},
        onSaved: onSaved,
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// Vierittää tallennuspainikkeen näkyviin ja painaa sitä.
Future<void> _tapSave(WidgetTester tester) async {
  // Poistetaan fokus esimerkiksi otsikon tekstikentästä.
  // Näin kentän automaattinen vieritys ei häiritse testiä.
  FocusManager.instance.primaryFocus?.unfocus();

  await tester.pumpAndSettle();

  // Etsitään tallennuspainike.
  final button = find.byKey(const Key('event-save'));

  // Etsitään juuri tämän painikkeen sisältävä
  // vieritettävä alue.
  final scrollable = find
      .ancestor(of: button, matching: find.byType(Scrollable))
      .first;

  // Vieritetään, kunnes painike on oikeasti
  // painettavissa testin näkyvällä alueella.
  await tester.scrollUntilVisible(
    button.hitTestable(),
    120.0,
    scrollable: scrollable,
  );

  await tester.pumpAndSettle();

  // Varmistetaan, että painike vastaanottaa kosketuksen.
  expect(button.hitTestable(), findsOneWidget);

  // Painetaan painiketta normaalisti.
  await tester.tap(button);

  // Yksi ruudun päivitys käynnistää tallennuksen.
  // Emme käytä tässä pumpAndSettle()-metodia,
  // koska tallennus voi olla tarkoituksella kesken.
  await tester.pump();
}

void main() {
  late _MemoryEventStorage storage;
  late LocalEventRepository repository;

  setUp(() {
    storage = _MemoryEventStorage();
    repository = LocalEventRepository(storage: storage);
  });

  group('EventEditScreen', () {
    testWidgets('loads and prepopulates the event form', (tester) async {
      await repository.addEvent(_sampleEvent());

      await _pumpEditor(tester, repository: repository);

      expect(find.text('Alkuperäinen kokous'), findsOneWidget);
      expect(find.text('Suunnittelupalaveri'), findsOneWidget);
      expect(find.text('Yhteiset menot'), findsOneWidget);
      expect(find.text('09.00'), findsOneWidget);
      expect(find.text('10.00'), findsOneWidget);
    });

    testWidgets('saves edits and preserves the event ID', (tester) async {
      await repository.addEvent(_sampleEvent());

      CalendarEvent? callbackEvent;

      await _pumpEditor(
        tester,
        repository: repository,
        onSaved: (event) => callbackEvent = event,
      );

      await tester.enterText(
        find.byKey(const Key('event-title')),
        '  Päivitetty kokous  ',
      );

      await tester.enterText(
        find.byKey(const Key('event-description')),
        '  Uusi kuvaus  ',
      );

      await _tapSave(tester);
      await tester.pumpAndSettle();

      // Luodaan uusi repository käyttämään samaa tallennusta.
      final restoredRepository = LocalEventRepository(storage: storage);

      final restored = await restoredRepository.getEventById('event-001');

      expect(restored, isNotNull);
      expect(restored!.id, 'event-001');
      expect(restored.title, 'Päivitetty kokous');
      expect(restored.description, 'Uusi kuvaus');
      expect(restored.category, EventCategory.shared);

      expect(callbackEvent, isNotNull);
      expect(callbackEvent!.id, 'event-001');

      expect(find.byKey(const Key('event-edit-success')), findsOneWidget);
    });

    testWidgets('cancelling does not modify stored data', (tester) async {
      await repository.addEvent(_sampleEvent());

      var cancelled = false;

      await _pumpEditor(
        tester,
        repository: repository,
        onCancel: () => cancelled = true,
      );

      await tester.enterText(
        find.byKey(const Key('event-title')),
        'Tallentamaton muutos',
      );

      final cancelButton = find.byKey(const Key('event-cancel'));

      await tester.ensureVisible(cancelButton);
      await tester.tap(cancelButton);

      expect(cancelled, isTrue);

      final stored = await repository.getEventById('event-001');

      expect(stored!.title, 'Alkuperäinen kokous');
    });

    testWidgets('rejects invalid form data', (tester) async {
      await repository.addEvent(_sampleEvent());

      await _pumpEditor(tester, repository: repository);

      await tester.enterText(find.byKey(const Key('event-title')), '   ');

      await _tapSave(tester);

      expect(find.text('Anna tapahtumalle otsikko.'), findsOneWidget);

      final stored = await repository.getEventById('event-001');

      expect(stored!.title, 'Alkuperäinen kokous');
    });

    testWidgets('shows an error when the event is missing', (tester) async {
      await _pumpEditor(tester, repository: repository);

      expect(find.byKey(const Key('event-edit-not-found')), findsOneWidget);

      expect(find.byKey(const Key('event-title')), findsNothing);
    });

    testWidgets('can retry after a loading failure', (tester) async {
      await repository.addEvent(_sampleEvent());

      storage.failRead = true;

      await _pumpEditor(tester, repository: repository);

      expect(find.byKey(const Key('event-edit-load-error')), findsOneWidget);

      // Tallennuksen lukeminen alkaa jälleen toimia.
      storage.failRead = false;

      await tester.tap(find.byKey(const Key('event-edit-retry')));

      await tester.pumpAndSettle();

      expect(find.text('Alkuperäinen kokous'), findsOneWidget);
    });

    testWidgets('retains user edits after a failed save', (tester) async {
      await repository.addEvent(_sampleEvent());

      await _pumpEditor(tester, repository: repository);

      await tester.enterText(
        find.byKey(const Key('event-title')),
        'Korjattu kokous',
      );

      // Simuloidaan tallennusvirhe.
      storage.failWrite = true;

      await _tapSave(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('event-edit-save-error')), findsOneWidget);

      // Käyttäjän syöttämä tieto on edelleen lomakkeessa.
      expect(find.text('Korjattu kokous'), findsOneWidget);

      final beforeRetry = await repository.getEventById('event-001');

      expect(beforeRetry!.title, 'Alkuperäinen kokous');

      // Korjataan tallennus ja yritetään uudelleen.
      storage.failWrite = false;

      await _tapSave(tester);
      await tester.pumpAndSettle();

      final afterRetry = await repository.getEventById('event-001');

      expect(afterRetry!.title, 'Korjattu kokous');

      expect(find.byKey(const Key('event-edit-success')), findsOneWidget);
    });

    testWidgets('blocks form interaction while saving', (tester) async {
      await repository.addEvent(_sampleEvent());

      await _pumpEditor(tester, repository: repository);

      // Tallennus pysäytetään hallitusti kesken.
      final gate = Completer<void>();
      storage.writeGate = gate;

      await tester.enterText(
        find.byKey(const Key('event-title')),
        'Päivitetty kokous',
      );

      await _tapSave(tester);
      await tester.pump();

      expect(find.byKey(const Key('event-edit-saving')), findsOneWidget);

      final absorber = tester.widget<AbsorbPointer>(
        find.byKey(const Key('event-edit-absorber')),
      );

      expect(absorber.absorbing, isTrue);

      // Yksi kirjoitus alkuperäisen tapahtuman lisäykseen
      // ja yksi sen päivittämiseen.
      expect(storage.writeCount, 2);

      // Päästetään tallennus valmistumaan.
      gate.complete();

      await tester.pumpAndSettle();

      expect(storage.writeCount, 2);

      final stored = await repository.getEventById('event-001');

      expect(stored!.title, 'Päivitetty kokous');

      expect(find.byKey(const Key('event-edit-success')), findsOneWidget);
    });
  });
}
