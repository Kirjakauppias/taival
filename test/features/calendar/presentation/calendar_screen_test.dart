import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/presentation/calendar_screen.dart';

void main() {
  testWidgets('Displays selected month correctly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalendarScreen(initialDate: DateTime(2026, 12, 1)),
        ),
      ),
    );

    expect(find.text('Joulukuu 2026'), findsOneWidget);

    expect(find.text('Valittu päivä: 1.12.2026'), findsOneWidget);

    expect(find.text('Tapahtumia: 1'), findsOneWidget);
  });

  testWidgets('Navigates between months', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalendarScreen(initialDate: DateTime(2026, 11, 30)),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('next-month')));
    await tester.pumpAndSettle();

    expect(find.text('Joulukuu 2026'), findsOneWidget);

    await tester.tap(find.byKey(const Key('previous-month')));
    await tester.pumpAndSettle();

    expect(find.text('Marraskuu 2026'), findsOneWidget);
  });

  testWidgets('Selecting a day updates the summary', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalendarScreen(initialDate: DateTime(2026, 12, 1)),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('calendar-day-2026-12-05')));

    await tester.pumpAndSettle();

    expect(find.text('Valittu päivä: 5.12.2026'), findsOneWidget);

    expect(find.text('Tapahtumia: 1'), findsOneWidget);
  });

  testWidgets('Displays different event category indicators', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalendarScreen(initialDate: DateTime(2026, 12, 11)),
        ),
      ),
    );

    // Yhteinen matka ja yövuoro ovat samana päivänä.
    expect(
      find.byKey(const Key('event-dot-2026-12-11-shared')),
      findsOneWidget,
    );

    expect(
      find.byKey(const Key('event-dot-2026-12-11-workShift')),
      findsOneWidget,
    );

    expect(find.text('Tapahtumia: 2'), findsOneWidget);
  });
}
