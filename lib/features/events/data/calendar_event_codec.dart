import '../models/calendar_event.dart';
import '../models/event_category.dart';

/// Muuntaa CalendarEvent-oliot JSON-tallennukseen
/// sopivaan muotoon ja takaisin.
///
/// Tämä luokka ei itse tallenna tietoja mihinkään.
abstract final class CalendarEventCodec {
  /// Muuntaa tapahtuman JSON-yhteensopivaksi Map-olioksi.
  static Map<String, dynamic> toJson(CalendarEvent event) {
    return {
      'id': event.id,
      'title': event.title,
      'description': event.description,
      'start': event.start.toIso8601String(),
      'end': event.end.toIso8601String(),
      'category': event.category.name,
      'isAllDay': event.isAllDay,
    };
  }

  /// Muodostaa CalendarEvent-olion JSON-datasta.
  ///
  /// Virheellinen data aiheuttaa poikkeuksen.
  /// Myös CalendarEvent-mallin validointi suoritetaan.
  static CalendarEvent fromJson(Map<String, dynamic> json) {
    return CalendarEvent(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      start: DateTime.parse(json['start'] as String),
      end: DateTime.parse(json['end'] as String),
      category: EventCategory.values.byName(json['category'] as String),
      isAllDay: json['isAllDay'] as bool,
    );
  }
}
