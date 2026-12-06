import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/presentation/calendar_screen.dart';
import 'package:taival/features/events/data/event_storage.dart';
import 'package:taival/features/events/data/local_event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Testissä käytettävä muistipohjainen tallennus.
class _MemoryEventStorage implements EventStorage {
  String? _value;

  /// Mahdollistaa seuraavan kirjoituksen epäonnistumisen.
  bool failNextWrite = false;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String value) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('Simulated storage error');
    }

    _value = value;
  }
}

/// Testissä käytettävä poistettava tapahtuma.
CalendarEvent _sampleEvent() {
  return CalendarEvent(
    id: 'delete-001',
    title: 'Poistettava meno',
    description: 'Testitapahtuma',
    start: DateTime(2026, 12, 10, 9),
    end: DateTime(2026, 12, 10, 10),
    category: EventCategory.personalA,
  );
}

/// Rakentaa kalenterin ja lisää testitapahtuman.
Future<LocalEventRepository> _pumpCalendar(
  WidgetTester tester,
  _MemoryEventStorage storage,
) async {
  // Riittävän suuri testinäyttö toimintopainikkeille.
  await tester.binding.setSurfaceSize(const Size(1100, 1000));

  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });

  final repository = LocalEventRepository(storage: storage);

  // Tallennetaan lähtötilanteen tapahtuma.
  await repository.addEvent(_sampleEvent());

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: CalendarScreen(
          initialDate: DateTime(2026, 12, 10),
          repository: repository,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repository;
}

/// Avaa testitapahtuman poistodialogin.
Future<void> _openDeletionDialog(WidgetTester tester) async {
  final deleteButton = find.byKey(const Key('event-delete-delete-001'));

  expect(deleteButton, findsOneWidget);

  await tester.ensureVisible(deleteButton);
  await tester.pumpAndSettle();

  // Varmistetaan, että painike vastaanottaa painalluksen.
  expect(deleteButton.hitTestable(), findsOneWidget);

  await tester.tap(deleteButton);
  await tester.pumpAndSettle();

  expect(find.byKey(const Key('event-deletion-title')), findsOneWidget);
}

void main() {
  testWidgets('Deletes an event and refreshes the calendar', (tester) async {
    final storage = _MemoryEventStorage();

    final repository = await _pumpCalendar(tester, storage);

    // Aluksi kalenterissa on yksi tapahtuma.
    expect(find.text('Tapahtumia: 1'), findsOneWidget);
    expect(find.text('Poistettava meno'), findsOneWidget);

    await _openDeletionDialog(tester);

    // Vahvistusikkunassa näkyy oikean tapahtuman nimi.
    expect(find.byKey(const Key('event-deletion-event-name')), findsOneWidget);

    // Käyttäjä vahvistaa poistamisen.
    await tester.tap(find.byKey(const Key('event-deletion-confirm')));

    await tester.pumpAndSettle();

    // Dialogi suljettiin.
    expect(find.byKey(const Key('event-deletion-title')), findsNothing);

    // Tapahtuma poistui kalenterin käyttöliittymästä.
    expect(find.byKey(const Key('event-item-delete-001')), findsNothing);

    expect(find.text('Tapahtumia: 0'), findsOneWidget);

    // Tapahtuma poistui myös varsinaisesta tietovarastosta.
    final deleted = await repository.getEventById('delete-001');

    expect(deleted, isNull);
  });

  testWidgets('Cancelling deletion preserves the event', (tester) async {
    final storage = _MemoryEventStorage();

    final repository = await _pumpCalendar(tester, storage);

    await _openDeletionDialog(tester);

    // Käyttäjä peruuttaa poistamisen.
    await tester.tap(find.byKey(const Key('event-deletion-cancel')));

    await tester.pumpAndSettle();

    // Vahvistusikkuna on suljettu.
    expect(find.byKey(const Key('event-deletion-title')), findsNothing);

    // Tapahtuma näkyy edelleen kalenterissa.
    expect(find.text('Poistettava meno'), findsOneWidget);
    expect(find.text('Tapahtumia: 1'), findsOneWidget);

    // Tallennettu tapahtuma säilyy muuttumattomana.
    final stored = await repository.getEventById('delete-001');

    expect(stored, isNotNull);
    expect(stored!.title, 'Poistettava meno');
  });

  testWidgets('Failed deletion can be retried', (tester) async {
    final storage = _MemoryEventStorage();

    final repository = await _pumpCalendar(tester, storage);

    await _openDeletionDialog(tester);

    // Simuloidaan seuraavan kirjoituksen epäonnistuminen.
    storage.failNextWrite = true;

    await tester.tap(find.byKey(const Key('event-deletion-confirm')));

    await tester.pumpAndSettle();

    // Dialogi näyttää virheen, mutta pysyy avoinna.
    expect(find.byKey(const Key('event-deletion-error')), findsOneWidget);

    expect(find.byKey(const Key('event-deletion-title')), findsOneWidget);

    // Tapahtumaa ei poistettu virhetilanteessa.
    final beforeRetry = await repository.getEventById('delete-001');

    expect(beforeRetry, isNotNull);

    // Yritetään poistamista uudelleen.
    // Muistivaraston seuraava kirjoitus onnistuu.
    await tester.tap(find.byKey(const Key('event-deletion-confirm')));

    await tester.pumpAndSettle();

    // Vahvistusikkuna sulkeutuu onnistumisen jälkeen.
    expect(find.byKey(const Key('event-deletion-title')), findsNothing);

    // Tapahtuma on poistettu tietovarastosta.
    final afterRetry = await repository.getEventById('delete-001');

    expect(afterRetry, isNull);

    // Kalenteri näyttää päivitetyn tapahtumamäärän.
    expect(find.text('Tapahtumia: 0'), findsOneWidget);
  });
}
