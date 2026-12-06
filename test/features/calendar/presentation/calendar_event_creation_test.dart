import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/presentation/calendar_screen.dart';
import 'package:taival/features/events/data/event_storage.dart';
import 'package:taival/features/events/data/local_event_repository.dart';

/// Muistipohjainen testitallennus.
class _MemoryEventStorage implements EventStorage {
  String? _value;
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

/// Rakentaa kalenterin tyhjällä testitietovarastolla.
Future<LocalEventRepository> _pumpCalendar(
  WidgetTester tester,
  _MemoryEventStorage storage,
) async {
  // Käytetään riittävän suurta testi-ikkunaa.
  // Näin koko EventForm näkyy ilman vierittämistä.
  await tester.binding.setSurfaceSize(const Size(1100, 1000));

  // Palautetaan oletuskoko testin päätyttyä.
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });

  final repository = LocalEventRepository(storage: storage);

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

/// Painaa tapahtumalomakkeen toimintopainiketta.
Future<void> _tapFormButton(WidgetTester tester, String buttonKey) async {
  final button = find.byKey(Key(buttonKey));

  expect(button, findsOneWidget);

  // Painikkeen tulee olla näkyvissä testi-ikkunassa.
  await tester.tap(button);

  // Odotetaan käyttöliittymän päivittymistä.
  await tester.pumpAndSettle();
}

/// Tallentaa tapahtumalomakkeen tiedot.
Future<void> _tapSave(WidgetTester tester) async {
  await _tapFormButton(tester, 'event-save');
}

void main() {
  testWidgets('Creates an event and refreshes the calendar', (tester) async {
    final storage = _MemoryEventStorage();

    final repository = await _pumpCalendar(tester, storage);

    expect(find.text('Tapahtumia: 0'), findsOneWidget);

    await tester.tap(find.byKey(const Key('calendar-add-event')));

    await tester.pumpAndSettle();

    // Lomake avautuu valitulle päivälle.
    expect(find.text('Uusi tapahtuma'), findsOneWidget);

    expect(
      find.descendant(
        of: find.byKey(const Key('event-start-date')),
        matching: find.text('10.12.2026'),
      ),
      findsOneWidget,
    );

    // Annetaan uudelle tapahtumalle otsikko.
    await tester.enterText(
      find.byKey(const Key('event-title')),
      'Uusi kalenterimeno',
    );

    await _tapSave(tester);

    // Palattiin kalenteriin ja tapahtuma on näkyvissä.
    expect(find.text('Uusi kalenterimeno'), findsOneWidget);
    expect(find.text('Tapahtumia: 1'), findsOneWidget);

    // Tarkistetaan, että tapahtuma todella tallentui.
    final events = await repository.getEventsForDay(DateTime(2026, 12, 10));

    expect(events, hasLength(1));
    expect(events.single.title, 'Uusi kalenterimeno');
  });

  testWidgets('Cancel does not create an event', (tester) async {
    final storage = _MemoryEventStorage();

    final repository = await _pumpCalendar(tester, storage);

    await tester.tap(find.byKey(const Key('calendar-add-event')));

    await tester.pumpAndSettle();

    await _tapFormButton(tester, 'event-cancel');

    expect(find.text('Tapahtumia: 0'), findsOneWidget);

    final events = await repository.getEventsForDay(DateTime(2026, 12, 10));

    expect(events, isEmpty);
  });

  testWidgets('Storage error keeps the form open for retry', (tester) async {
    final storage = _MemoryEventStorage();

    final repository = await _pumpCalendar(tester, storage);

    await tester.tap(find.byKey(const Key('calendar-add-event')));

    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('event-title')),
      'Tallennettava meno',
    );

    // Simuloidaan seuraavan kirjoitusoperaation virhe.
    storage.failNextWrite = true;

    await _tapSave(tester);

    expect(find.byKey(const Key('event-create-error')), findsOneWidget);

    // Lomakkeen syötettyjä tietoja ei kadoteta.
    final titleField = tester.widget<TextFormField>(
      find.byKey(const Key('event-title')),
    );

    expect(titleField.controller?.text, 'Tallennettava meno');

    // Yritetään uudelleen. Toinen tallennus onnistuu.
    await _tapSave(tester);

    expect(find.text('Tallennettava meno'), findsOneWidget);
    expect(find.text('Tapahtumia: 1'), findsOneWidget);

    final events = await repository.getEventsForDay(DateTime(2026, 12, 10));

    expect(events, hasLength(1));
  });
}
