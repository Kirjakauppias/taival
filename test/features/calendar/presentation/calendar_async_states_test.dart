import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/presentation/calendar_screen.dart';
import 'package:taival/features/events/data/event_storage.dart';
import 'package:taival/features/events/data/local_event_repository.dart';

/// Testitallennus, jonka lukutoimintoja voidaan
/// hallita Completer-olioilla.
class _ControlledEventStorage implements EventStorage {
  _ControlledEventStorage(this.responses);

  final List<Future<String?>> responses;

  int readCount = 0;

  @override
  Future<String?> read() {
    readCount++;
    return responses.removeAt(0);
  }

  @override
  Future<void> write(String value) async {}
}

/// Rakentaa kalenterin hallitulla testitallennuksella.
Future<void> _pumpCalendar(
  WidgetTester tester,
  _ControlledEventStorage storage,
) async {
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
}

void main() {
  testWidgets('Displays loading state and then empty calendar', (tester) async {
    final loading = Completer<String?>();

    final storage = _ControlledEventStorage([loading.future]);

    await _pumpCalendar(tester, storage);

    // Lataus on vielä kesken.
    expect(find.byKey(const Key('calendar-events-loading')), findsOneWidget);

    // Tallennuksessa ei ole tapahtumia.
    loading.complete(null);

    await tester.pumpAndSettle();

    // Lataus päättyi.
    expect(find.byKey(const Key('calendar-events-loading')), findsNothing);

    expect(find.text('Ei tapahtumia tälle päivälle.'), findsOneWidget);
  });

  testWidgets('Displays error and allows retry', (tester) async {
    final firstLoad = Completer<String?>();

    final storage = _ControlledEventStorage([
      firstLoad.future,
      Future<String?>.value(null),
    ]);

    await _pumpCalendar(tester, storage);

    // Ensimmäinen lataus epäonnistuu.
    firstLoad.completeError(StateError('Simulated storage error'));

    await tester.pumpAndSettle();

    // Käyttöliittymä näyttää virhetilanteen.
    expect(find.byKey(const Key('calendar-events-error')), findsOneWidget);

    // Käyttäjä yrittää uudelleen.
    await tester.tap(find.byKey(const Key('calendar-events-retry')));

    await tester.pumpAndSettle();

    // Uusi lataus onnistui.
    expect(storage.readCount, 2);

    expect(find.byKey(const Key('calendar-events-error')), findsNothing);

    expect(find.text('Ei tapahtumia tälle päivälle.'), findsOneWidget);
  });

  testWidgets('Selecting a day does not reload the same range', (tester) async {
    final storage = _ControlledEventStorage([Future<String?>.value(null)]);

    await _pumpCalendar(tester, storage);
    await tester.pumpAndSettle();

    expect(storage.readCount, 1);

    // Valitaan toinen päivä samasta kuukaudesta.
    await tester.tap(find.byKey(const Key('calendar-day-2026-12-11')));

    await tester.pumpAndSettle();

    // Valitun päivän sisältö muuttui.
    expect(find.text('Valittu päivä: 11.12.2026'), findsOneWidget);

    // Uutta tietovarastohakua ei tarvittu.
    expect(storage.readCount, 1);
  });
}
