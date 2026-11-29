import 'package:flutter/material.dart';

import 'package:taival/app/theme/app_colors.dart';
import 'package:taival/features/calendar/utils/calendar_date_utils.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Näyttää yhden kuukauden kalenteriruudukon.
class MonthView extends StatelessWidget {
  const MonthView({
    super.key,
    required this.visibleMonth,
    required this.selectedDate,
    required this.events,
    required this.onDateSelected,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final List<CalendarEvent> events;
  final ValueChanged<DateTime> onDateSelected;

  static const weekdays = ['Ma', 'Ti', 'Ke', 'To', 'Pe', 'La', 'Su'];

  /// Palauttaa tapahtumakategorian tunnusvärin.
  static Color _categoryColor(EventCategory category) {
    return switch (category) {
      EventCategory.workShift => AppColors.workShift,
      EventCategory.personalA => AppColors.personalA,
      EventCategory.personalB => AppColors.personalB,
      EventCategory.shared => AppColors.sharedEvent,
    };
  }

  @override
  Widget build(BuildContext context) {
    final dates = CalendarDateUtils.monthGrid(visibleMonth);
    final today = DateTime.now();
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        // Viikonpäivien otsikot.
        Row(
          children: [
            for (final weekday in weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    weekday,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 8),

        // Varsinainen kuukausiruudukko.
        GridView.builder(
          key: const Key('month-grid'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: dates.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: 64,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemBuilder: (context, index) {
            final date = dates[index];

            final isSelected = CalendarDateUtils.isSameDay(date, selectedDate);

            final isToday = CalendarDateUtils.isSameDay(date, today);

            final isCurrentMonth =
                date.year == visibleMonth.year &&
                date.month == visibleMonth.month;

            // Haetaan päivän tapahtumien kategoriat.
            // Set poistaa saman kategorian duplikaatit.
            final categories = <EventCategory>{
              for (final event in events)
                if (CalendarDateUtils.eventOccursOnDay(event, date))
                  event.category,
            };

            return Material(
              color: isSelected
                  ? colorScheme.primaryContainer
                  : colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: isToday
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                  width: isToday ? 2 : 1,
                ),
              ),
              child: InkWell(
                key: Key('calendar-day-${CalendarDateUtils.dateKey(date)}'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => onDateSelected(date),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isCurrentMonth
                            ? colorScheme.onSurface
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Tapahtumien värilliset pisteet.
                    SizedBox(
                      height: 7,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final category in categories)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 1,
                              ),
                              child: Container(
                                key: Key(
                                  'event-dot-'
                                  '${CalendarDateUtils.dateKey(date)}'
                                  '-${category.name}',
                                ),
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: _categoryColor(category),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
