import '../models/calendar_event.dart';
import 'event_repository.dart';

/// Immutable snapshot of the data and revision observed when an editor opens.
/// The revision must not be refreshed at save time.
class VersionedCalendarEvent {
  const VersionedCalendarEvent({
    required this.event,
    required this.revision,
  });

  final CalendarEvent event;
  final int revision;
}

/// Optional capability for optimistic concurrency. Legacy local storage keeps
/// using EventRepository; cloud writes must use this contract instead.
abstract interface class VersionedEventRepository implements EventRepository {
  Future<VersionedCalendarEvent?> getVersionedCalendarEventById(String id);

  Future<void> updateEventIfRevision(
    CalendarEvent event, {
    required int expectedRevision,
  });

  Future<void> deleteEventIfRevision(
    String id, {
    required int expectedRevision,
  });
}
