import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/utils/calendar_date_utils.dart';
import 'package:taival/features/events/data/sample_event_repository.dart';

void main() {
  group('CalendarDateUtils', () {
    test('November 2026 has six calendar rows', () {
      final dates = CalendarDateUtils.monthGrid(DateTime(2026, 11));

      expect(dates.length, 42);
      expect(dates.first, DateTime(2026, 10, 26));
      expect(dates.last, DateTime(2026, 12, 6));
    });

    test('February 2027 has four calendar rows', () {
      final dates = CalendarDateUtils.monthGrid(DateTime(2027, 2));

      expect(dates.length, 28);
      expect(dates.first.weekday, DateTime.monday);
      expect(dates.last, DateTime(2027, 2, 28));
    });

    test('Month navigation handles shorter months', () {
      final result = CalendarDateUtils.moveByMonths(DateTime(2027, 1, 31), 1);

      expect(result, DateTime(2027, 2, 28));

      final leapYear = CalendarDateUtils.moveByMonths(DateTime(2028, 1, 31), 1);

      expect(leapYear, DateTime(2028, 2, 29));
    });

    test('Multi-day events use exclusive end dates', () {
      final event = SampleEventRepository().getAllEvents().firstWhere(
        (event) => event.id == 'shared-002',
      );

      expect(
        CalendarDateUtils.eventOccursOnDay(event, DateTime(2026, 12, 12)),
        isTrue,
      );

      expect(
        CalendarDateUtils.eventOccursOnDay(event, DateTime(2026, 12, 13)),
        isFalse,
      );
    });
  });

  test('Week starts on Monday and ends on Sunday', () {
    final dates = CalendarDateUtils.weekDates(DateTime(2026, 12, 11));

    expect(dates.length, 7);
    expect(dates.first, DateTime(2026, 12, 7));
    expect(dates.last, DateTime(2026, 12, 13));

    expect(dates.first.weekday, DateTime.monday);
    expect(dates.last.weekday, DateTime.sunday);
  });

  test('Week calculation handles year boundaries', () {
    final dates = CalendarDateUtils.weekDates(DateTime(2026, 12, 31));

    expect(dates.length, 7);
    expect(dates.first, DateTime(2026, 12, 28));
    expect(dates.last, DateTime(2027, 1, 3));
  });
}
