import 'dart:convert';

import '../models/calendar_event.dart';
import 'calendar_event_codec.dart';
import 'event_repository.dart';
import 'event_storage.dart';

/// Paikallinen, tallennusadapteriin perustuva tapahtumatietovarasto.
///
/// Toteuttaa EventRepository-rajapinnan.
/// Ei käsittele käyttöliittymää eikä tunne tallennusalustaa.
class LocalEventRepository implements EventRepository {
  LocalEventRepository({required EventStorage storage}) : _storage = storage;

  final EventStorage _storage;

  /// Lukee ja muuntaa tallennetut tapahtumat olioiksi.
  Future<List<CalendarEvent>> _readEvents() async {
    final raw = await _storage.read();

    // Uudessa tallennustilassa ei ole vielä tapahtumia.
    if (raw == null) {
      return <CalendarEvent>[];
    }

    final decoded = jsonDecode(raw);

    if (decoded is! List) {
      throw const FormatException('Stored events must be a JSON array.');
    }

    final events = <CalendarEvent>[];
    final seenIds = <String>{};

    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Stored event must be a JSON object.');
      }

      final event = CalendarEventCodec.fromJson(item);

      // Tallennettu data ei saa sisältää samoja tunnisteita.
      if (!seenIds.add(event.id)) {
        throw FormatException('Duplicate stored event ID: ${event.id}');
      }

      events.add(event);
    }

    events.sort(_compareEvents);
    return events;
  }

  /// Tallentaa koko tapahtumalistan JSON-muodossa.
  Future<void> _writeEvents(List<CalendarEvent> events) async {
    events.sort(_compareEvents);

    final data = events.map(CalendarEventCodec.toJson).toList();

    await _storage.write(jsonEncode(data));
  }

  /// Järjestää tapahtumat alkamisajan ja tunnisteen mukaan.
  static int _compareEvents(CalendarEvent a, CalendarEvent b) {
    final comparison = a.start.compareTo(b.start);

    if (comparison != 0) {
      return comparison;
    }

    return a.id.compareTo(b.id);
  }

  /// Palauttaa aikavälin kanssa päällekkäiset tapahtumat.
  ///
  /// Aikavälin loppuraja ei sisälly tuloksiin.
  @override
  Future<List<CalendarEvent>> getEventsInRange(
    DateTime start,
    DateTime end,
  ) async {
    if (!start.isBefore(end)) {
      throw ArgumentError('Range end must be after range start.');
    }

    final events = await _readEvents();

    return List<CalendarEvent>.unmodifiable(
      events.where(
        (event) => event.start.isBefore(end) && event.end.isAfter(start),
      ),
    );
  }

  /// Palauttaa yhden kalenteripäivän tapahtumat.
  @override
  Future<List<CalendarEvent>> getEventsForDay(DateTime date) {
    final dayStart = DateTime(date.year, date.month, date.day);

    final dayEnd = DateTime(date.year, date.month, date.day + 1);

    return getEventsInRange(dayStart, dayEnd);
  }

  /// Hakee tapahtuman tunnisteella.
  @override
  Future<CalendarEvent?> getEventById(String id) async {
    final events = await _readEvents();

    for (final event in events) {
      if (event.id == id) {
        return event;
      }
    }

    return null;
  }

  /// Lisää tapahtuman ja estää päällekkäiset tunnisteet.
  @override
  Future<void> addEvent(CalendarEvent event) async {
    final events = await _readEvents();

    if (events.any((existing) => existing.id == event.id)) {
      throw StateError('Event already exists: ${event.id}');
    }

    events.add(event);
    await _writeEvents(events);
  }

  /// Päivittää olemassa olevan tapahtuman.
  @override
  Future<void> updateEvent(CalendarEvent event) async {
    final events = await _readEvents();

    final index = events.indexWhere((existing) => existing.id == event.id);

    if (index == -1) {
      throw StateError('Event not found: ${event.id}');
    }

    events[index] = event;
    await _writeEvents(events);
  }

  /// Poistaa tapahtuman tunnisteen perusteella.
  @override
  Future<void> deleteEvent(String id) async {
    final events = await _readEvents();

    final originalLength = events.length;

    events.removeWhere((event) => event.id == id);

    if (events.length == originalLength) {
      throw StateError('Event not found: $id');
    }

    await _writeEvents(events);
  }
}
