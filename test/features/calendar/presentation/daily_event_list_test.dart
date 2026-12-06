import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/app/theme/app_colors.dart';

import 'package:taival/features/calendar/presentation/widgets/daily_event_list.dart';
import 'package:taival/features/calendar/presentation/widgets/event_list_item.dart';
import 'package:taival/features/events/data/sample_event_repository.dart';
import 'calendar_test_helper.dart';

void main() {
  final repository = SampleEventRepository();

  Widget createTestApp(Widget child) {
    return MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
  }

  group('DailyEventList', () {
    testWidgets('Displays event title, time and description', (tester) async {
      final date = DateTime(2026, 11, 30);

      await tester.pumpWidget(
        createTestApp(
          DailyEventList(
            selectedDate: date,
            events: repository.getEventsForDay(date),
          ),
        ),
      );

      expect(find.text('Työvuoro'), findsOneWidget);
      expect(find.text('Työvuorot'), findsOneWidget);
      expect(find.text('09.00–17.00'), findsOneWidget);
      expect(find.text('Aamuvuoro'), findsOneWidget);
      expect(find.text('Tapahtumia: 1'), findsOneWidget);
    });

    testWidgets('Displays multi-day and overnight events', (tester) async {
      final date = DateTime(2026, 12, 11);

      await tester.pumpWidget(
        createTestApp(
          DailyEventList(
            selectedDate: date,
            events: repository.getEventsForDay(date),
          ),
        ),
      );

      expect(find.text('Yhteinen matka'), findsOneWidget);
      expect(find.text('Yövuoro'), findsOneWidget);

      expect(
        find.text(
          'Koko päivän tapahtuma · '
          '10.12.2026–12.12.2026',
        ),
        findsOneWidget,
      );

      expect(find.text('11.12.2026 22.00 – 12.12.2026 02.00'), findsOneWidget);

      expect(find.text('Tapahtumia: 2'), findsOneWidget);
    });

    testWidgets('Displays empty state for a day without events', (
      tester,
    ) async {
      final date = DateTime(2026, 12, 20);

      await tester.pumpWidget(
        createTestApp(
          DailyEventList(
            selectedDate: date,
            events: repository.getEventsForDay(date),
          ),
        ),
      );

      expect(find.text('Tapahtumia: 0'), findsOneWidget);

      expect(find.text('Ei tapahtumia tälle päivälle.'), findsOneWidget);
    });

    testWidgets('Uses the correct event category color', (tester) async {
      final event = repository.getAllEvents().firstWhere(
        (event) => event.id == 'personal-b-001',
      );

      await tester.pumpWidget(createTestApp(EventListItem(event: event)));

      final indicator = tester.widget<Container>(
        find.byKey(const Key('event-category-personal-b-001')),
      );

      final decoration = indicator.decoration as BoxDecoration;

      expect(decoration.color, AppColors.personalB);
      expect(find.text('Kumppanin menot'), findsOneWidget);
    });
  });

  testWidgets('CalendarScreen updates events when selecting a day', (
    tester,
  ) async {
    // Käytetään asynkronista testitietovarastoa.
    await pumpSampleCalendar(tester, DateTime(2026, 12, 1));

    // Ensimmäisen päivän tapahtuma näkyy.
    expect(find.text('Harrastus'), findsOneWidget);

    // Valitaan joulukuun viides päivä.
    await tester.tap(find.byKey(const Key('calendar-day-2026-12-05')));

    await tester.pumpAndSettle();

    // Päivän tapahtumaluettelo päivittyi.
    expect(find.text('Yhteinen illallinen'), findsOneWidget);
    expect(find.text('Harrastus'), findsNothing);
    expect(find.text('Tapahtumia: 1'), findsOneWidget);
  });
}
