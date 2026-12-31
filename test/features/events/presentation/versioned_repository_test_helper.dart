import 'package:taival/features/events/data/firestore_event_write_errors.dart';
import 'package:taival/features/events/data/versioned_event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Test double: every mutation compares the originally seen revision.
class FakeVersionedEventRepository implements VersionedEventRepository {
  FakeVersionedEventRepository()
      : event = CalendarEvent(
          id: 'versioned-1',
          title: 'Alkuperäinen tapahtuma',
          start: DateTime(2027, 1, 15, 10),
          end: DateTime(2027, 1, 15, 11),
          category: EventCategory.shared,
        );

  CalendarEvent? event;
  int revision = 3;
  int? lastUpdateRevision;
  int? lastDeleteRevision;
  int updateCount = 0;
  int deleteCount = 0;

  void externalEdit() {
    final current = event!;
    event = CalendarEvent(
      id: current.id,
      title: 'Toisen käyttäjän muokkaus',
      start: current.start,
      end: current.end,
      category: current.category,
    );
    revision++;
  }

  @override
  Future<VersionedCalendarEvent?> getVersionedCalendarEventById(String id) async {
    final current = event;
    if (current == null || current.id != id) return null;
    return VersionedCalendarEvent(event: current, revision: revision);
  }

  @override
  Future<CalendarEvent?> getEventById(String id) async =>
      (await getVersionedCalendarEventById(id))?.event;

  @override
  Future<List<CalendarEvent>> getEventsInRange(
    DateTime start,
    DateTime end,
  ) async => event == null ? [] : [event!];

  @override
  Future<List<CalendarEvent>> getEventsForDay(DateTime date) async =>
      event == null ? [] : [event!];

  @override
  Future<void> addEvent(CalendarEvent event) async =>
      throw UnsupportedError('Test double does not create events.');

  @override
  Future<void> updateEvent(CalendarEvent event) async =>
      throw UnsupportedError('Unversioned updates are forbidden.');

  @override
  Future<void> deleteEvent(String id) async =>
      throw UnsupportedError('Unversioned deletes are forbidden.');

  @override
  Future<void> updateEventIfRevision(
    CalendarEvent updated, {
    required int expectedRevision,
  }) async {
    lastUpdateRevision = expectedRevision;
    final current = event;
    if (current == null) {
      throw FirestoreEventNotFoundException(updated.id);
    }
    if (expectedRevision != revision) {
      throw FirestoreEventConflictException(
        updated.id,
        expectedRevision,
        revision,
      );
    }
    event = updated;
    revision++;
    updateCount++;
  }

  @override
  Future<void> deleteEventIfRevision(
    String id, {
    required int expectedRevision,
  }) async {
    lastDeleteRevision = expectedRevision;
    if (event == null) throw FirestoreEventNotFoundException(id);
    if (expectedRevision != revision) {
      throw FirestoreEventConflictException(id, expectedRevision, revision);
    }
    event = null;
    deleteCount++;
  }
}
