import 'package:flutter/material.dart';

import 'package:taival/features/calendar/presentation/widgets/event_list_item.dart';
import 'package:taival/features/events/models/calendar_event.dart';

/// Näyttää valitun päivän tapahtumat luettelona.
class DailyEventList extends StatelessWidget {
  const DailyEventList({
    super.key,
    required this.selectedDate,
    required this.events,
    this.onEdit,
    this.onDelete,
  });

  /// Tapahtuman muokkaamista varten annettu callback.
  final ValueChanged<CalendarEvent>? onEdit;

  /// Tapahtuman poistamista varten annettu callback.
  final ValueChanged<CalendarEvent>? onDelete;

  /// Kalenterista valittu päivä.
  final DateTime selectedDate;

  /// Valitulle päivälle haetut tapahtumat.
  final List<CalendarEvent> events;

  /// Muotoilee valitun päivän päivämäärän.
  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Kopioidaan lista, jotta alkuperäistä ei muuteta.
    final sortedEvents = [...events];

    // Järjestetään tapahtumat alkamisajan mukaan.
    sortedEvents.sort((a, b) {
      final result = a.start.compareTo(b.start);

      if (result != 0) {
        return result;
      }

      return a.id.compareTo(b.id);
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Valittu päivä: ${_formatDate(selectedDate)}',
          style: theme.textTheme.titleMedium,
        ),

        const SizedBox(height: 8),

        Text('Tapahtumia: ${events.length}'),

        const SizedBox(height: 16),

        // Päivällä ei ole tapahtumia.
        if (sortedEvents.isEmpty) const Text('Ei tapahtumia tälle päivälle.'),

        // Muuten piirretään jokainen tapahtuma.
        for (final event in sortedEvents)
          Padding(
            key: ValueKey('event-padding-${event.id}'),
            padding: const EdgeInsets.only(bottom: 10),
            child: EventListItem(
              event: event,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
          ),
      ],
    );
  }
}
