import 'event_repository.dart';
import '../models/calendar_event.dart';

/// Explicit storage selection. Cloud mode is ONLY supported against isolated
/// local Firebase emulators; no production Firestore mode exists here.
enum EventBackendMode { local, firestoreEmulatorReadOnly }

class EventBackendSelection {
  const EventBackendSelection({
    required this.mode,
    required this.projectId,
    required this.emulatorsEnabled,
  });

  static const demoProjectId = 'demo-taival-integration';

  final EventBackendMode mode;
  final String projectId;
  final bool emulatorsEnabled;

  static EventBackendMode parse(String raw) {
    switch (raw) {
      case 'local':
        return EventBackendMode.local;
      case 'firestore-emulator-readonly':
        return EventBackendMode.firestoreEmulatorReadOnly;
      default:
        throw ArgumentError.value(
          raw,
          'TAIVAL_EVENT_BACKEND',
          'Unknown backend; refusing to run.',
        );
    }
  }

  /// Refuse cloud access unless both services are local and the project is
  /// a synthetic demo project. Do not silently fall back to local storage.
  void validate() {
    if (mode == EventBackendMode.firestoreEmulatorReadOnly &&
        (!emulatorsEnabled || projectId != demoProjectId)) {
      throw StateError(
        'Firestore preview requires both local emulators and '
        'the isolated demo-taival-integration project.',
      );
    }
  }

  EventRepository select({
    required EventRepository local,
    EventRepository? firestore,
  }) {
    validate();
    if (mode == EventBackendMode.local) return local;
    if (firestore == null) {
      throw StateError('Firestore preview repository is unavailable.');
    }
    return ReadOnlyEventRepository(firestore);
  }
}

/// Explicitly fail closed on every write: legacy editor/delete actions have
/// no observed revision. This wrapper is NOT a sync or migration adapter.
class ReadOnlyEventRepository implements EventRepository {
  const ReadOnlyEventRepository(this.source);

  final EventRepository source;

  @override
  Future<List<CalendarEvent>> getEventsInRange(
    DateTime start,
    DateTime end,
  ) async => source.getEventsInRange(start, end);

  @override
  Future<List<CalendarEvent>> getEventsForDay(DateTime date) async =>
      source.getEventsForDay(date);

  @override
  Future<CalendarEvent?> getEventById(String id) async =>
      source.getEventById(id);

  @override
  Future<void> addEvent(CalendarEvent event) async =>
      throw UnsupportedError('Firestore preview is read-only.');

  @override
  Future<void> updateEvent(CalendarEvent event) async =>
      throw UnsupportedError('Firestore preview is read-only.');

  @override
  Future<void> deleteEvent(String id) async =>
      throw UnsupportedError('Firestore preview is read-only.');
}
