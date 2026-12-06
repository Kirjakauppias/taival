import 'package:flutter/material.dart';

import 'package:taival/app/theme/app_colors.dart';
import 'package:taival/features/calendar/utils/calendar_date_utils.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Näyttää yhden kalenteritapahtuman tiedot.
class EventListItem extends StatelessWidget {
  const EventListItem({
    super.key,
    required this.event,
    this.onEdit,
    this.onDelete,
  });

  /// Näytettävä kalenteritapahtuma.
  final CalendarEvent event;

  /// Kutsutaan, kun tapahtumaa halutaan muokata.
  ///
  /// Null tarkoittaa, ettei muokkauspainiketta näytetä.
  final ValueChanged<CalendarEvent>? onEdit;

  /// Poistaa tapahtuman, jos callback on annettu.
  final ValueChanged<CalendarEvent>? onDelete;

  /// Palauttaa tapahtumakategorian tunnusvärin.
  Color _categoryColor(EventCategory category) {
    return switch (category) {
      EventCategory.workShift => AppColors.workShift,
      EventCategory.personalA => AppColors.personalA,
      EventCategory.personalB => AppColors.personalB,
      EventCategory.shared => AppColors.sharedEvent,
    };
  }

  /// Palauttaa tapahtumakategorian suomenkielisen nimen.
  String _categoryLabel(EventCategory category) {
    return switch (category) {
      EventCategory.workShift => 'Työvuorot',
      EventCategory.personalA => 'Omat menot',
      EventCategory.personalB => 'Kumppanin menot',
      EventCategory.shared => 'Yhteiset menot',
    };
  }

  /// Muotoilee päivämäärän muotoon pp.kk.vvvv.
  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }

  /// Muotoilee kellonajan muotoon hh.mm.
  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour.$minute';
  }

  /// Muodostaa tapahtuman aikavälin näytettäväksi.
  String _formatEventTime() {
    // Koko päivän tapahtumat.
    if (event.isAllDay) {
      // CalendarEvent käyttää poissulkevaa loppuaikaa.
      // Siksi viimeinen tapahtumapäivä on loppupäivää
      // edeltävä kalenteripäivä.
      final lastDay = DateTime(
        event.end.year,
        event.end.month,
        event.end.day - 1,
      );

      if (CalendarDateUtils.isSameDay(event.start, lastDay)) {
        return 'Koko päivän tapahtuma';
      }

      return 'Koko päivän tapahtuma · '
          '${_formatDate(event.start)}–${_formatDate(lastDay)}';
    }

    // Tavallinen saman päivän tapahtuma.
    if (CalendarDateUtils.isSameDay(event.start, event.end)) {
      return '${_formatTime(event.start)}–'
          '${_formatTime(event.end)}';
    }

    // Yön yli tai usealle päivälle jatkuva tapahtuma.
    return '${_formatDate(event.start)} '
        '${_formatTime(event.start)} – '
        '${_formatDate(event.end)} '
        '${_formatTime(event.end)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _categoryColor(event.category);

    return Container(
      key: Key('event-item-${event.id}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kategorian värillinen reunapalkki.
          Container(
            key: Key('event-category-${event.id}'),
            width: 5,
            height: 64,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),

          const SizedBox(width: 12),

          // Varsinaiset tapahtumatiedot.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, style: theme.textTheme.titleMedium),

                const SizedBox(height: 4),

                Text(
                  _categoryLabel(event.category),
                  style: theme.textTheme.labelMedium,
                ),

                const SizedBox(height: 4),

                Text(_formatEventTime(), style: theme.textTheme.bodyMedium),

                // Kuvaus näytetään vain, jos se on annettu.
                if (event.description != null &&
                    event.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),

                  Text(
                    event.description!.trim(),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),

          if (onEdit != null) ...[
            const SizedBox(width: 8),

            IconButton(
              key: Key('event-edit-${event.id}'),
              tooltip: 'Muokkaa tapahtumaa',
              onPressed: () => onEdit?.call(event),
              icon: const Icon(Icons.edit_outlined),
            ),

            // Poistopainike näytetään vain, jos onDelete on annettu.
            if (onDelete != null) ...[
              const SizedBox(width: 8),

              IconButton(
                key: Key('event-delete-${event.id}'),

                tooltip: 'Poista tapahtuma',

                // Poistamista ei suoriteta tässä.
                // Välitetään valittu tapahtuma ylemmälle komponentille.
                onPressed: () => onDelete?.call(event),

                icon: const Icon(Icons.delete_outline),

                color: theme.colorScheme.error,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
