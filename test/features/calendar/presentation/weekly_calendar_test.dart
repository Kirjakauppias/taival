import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/presentation/calendar_screen.dart';

void main() {
  /// Rakentaa testattavan kalenterin.
  Widget createTestApp(DateTime initialDate) {
    return MaterialApp(
      home: Scaffold(body: CalendarScreen(initialDate: initialDate)),
    );
  }

  group('Weekly Calendar', () {
    testWidgets('Switches from month to week view', (tester) async {
      await tester.pumpWidget(createTestApp(DateTime(2026, 12, 11)));

      // Oletuksena näytetään kuukausi.
      expect(find.text('Joulukuu 2026'), findsOneWidget);

      // Vaihdetaan viikkonäkymään.
      await tester.tap(find.text('Viikko'));
      await tester.pumpAndSettle();

      expect(find.text('7.12.–13.12.2026'), findsOneWidget);

      // Viikon ensimmäinen ja viimeinen päivä.
      expect(find.byKey(const Key('calendar-day-2026-12-07')), findsOneWidget);

      expect(find.byKey(const Key('calendar-day-2026-12-13')), findsOneWidget);
    });

    testWidgets('Selecting a day updates event list', (tester) async {
      await tester.pumpWidget(createTestApp(DateTime(2026, 12, 8)));

      await tester.tap(find.text('Viikko'));
      await tester.pumpAndSettle();

      // Valitaan perjantai 11.12.
      await tester.tap(find.byKey(const Key('calendar-day-2026-12-11')));
      await tester.pumpAndSettle();

      expect(find.text('Valittu päivä: 11.12.2026'), findsOneWidget);

      expect(find.text('Yhteinen matka'), findsOneWidget);
      expect(find.text('Yövuoro'), findsOneWidget);
      expect(find.text('Tapahtumia: 2'), findsOneWidget);
    });

    testWidgets('Navigates between weeks', (tester) async {
      await tester.pumpWidget(createTestApp(DateTime(2026, 12, 11)));

      await tester.tap(find.text('Viikko'));
      await tester.pumpAndSettle();

      // Seuraava viikko.
      await tester.tap(find.byKey(const Key('next-week')));
      await tester.pumpAndSettle();

      expect(find.text('14.12.–20.12.2026'), findsOneWidget);

      expect(find.text('Valittu päivä: 18.12.2026'), findsOneWidget);

      // Palataan edelliseen viikkoon.
      await tester.tap(find.byKey(const Key('previous-week')));
      await tester.pumpAndSettle();

      expect(find.text('7.12.–13.12.2026'), findsOneWidget);

      expect(find.text('Valittu päivä: 11.12.2026'), findsOneWidget);
    });

    testWidgets('Preserves date when switching views', (tester) async {
      await tester.pumpWidget(createTestApp(DateTime(2026, 12, 11)));

      // Kuukaudesta viikkoon.
      await tester.tap(find.text('Viikko'));
      await tester.pumpAndSettle();

      // Viikosta takaisin kuukauteen.
      await tester.tap(find.text('Kuukausi'));
      await tester.pumpAndSettle();

      expect(find.text('Joulukuu 2026'), findsOneWidget);

      expect(find.text('Valittu päivä: 11.12.2026'), findsOneWidget);

      // Vaihdetaan vielä takaisin viikkoon.
      await tester.tap(find.text('Viikko'));
      await tester.pumpAndSettle();

      expect(find.text('Valittu päivä: 11.12.2026'), findsOneWidget);
    });

    testWidgets('Displays event category dots', (tester) async {
      await tester.pumpWidget(createTestApp(DateTime(2026, 12, 11)));

      await tester.tap(find.text('Viikko'));
      await tester.pumpAndSettle();

      // Yhteinen matka.
      expect(
        find.byKey(const Key('week-event-dot-2026-12-11-shared')),
        findsOneWidget,
      );

      // Yövuoro.
      expect(
        find.byKey(const Key('week-event-dot-2026-12-11-workShift')),
        findsOneWidget,
      );
    });
  });
}
