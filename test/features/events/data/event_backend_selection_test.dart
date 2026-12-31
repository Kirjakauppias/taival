import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/events/data/event_backend_selection.dart';
import 'package:taival/features/events/data/event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

class _Repository implements EventRepository {
  final event = CalendarEvent(
    id: 'existing',
    title: 'Calendar entry',
    start: DateTime(2027, 1, 4, 10),
    end: DateTime(2027, 1, 4, 11),
    category: EventCategory.shared,
  );

  int writeCount = 0;

  @override
  Future<CalendarEvent?> getEventById(String id) async =>
      id == event.id ? event : null;

  @override
  Future<List<CalendarEvent>> getEventsForDay(DateTime date) async => [event];

  @override
  Future<List<CalendarEvent>> getEventsInRange(
    DateTime start,
    DateTime end,
  ) async => [event];

  @override
  Future<void> addEvent(CalendarEvent event) async {
    writeCount++;
  }

  @override
  Future<void> updateEvent(CalendarEvent event) async {
    writeCount++;
  }

  @override
  Future<void> deleteEvent(String id) async {
    writeCount++;
  }
}

void main() {
  test('default local mode never selects remote even when provided', () {
    final local = _Repository();
    final remote = _Repository();
    const selection = EventBackendSelection(
      mode: EventBackendMode.local,
      projectId: 'taival-dev',
      emulatorsEnabled: false,
    );
    expect(selection.select(local: local, firestore: remote), same(local));
    expect(EventBackendSelection.parse('local'), EventBackendMode.local);
  });

  test('unknown backend is rejected, not silently switched to local', () {
    expect(
      () => EventBackendSelection.parse('firestore'),
      throwsArgumentError,
    );
  });

  test('remote mode rejects missing emulator opt-in and live project', () {
    const noEmulators = EventBackendSelection(
      mode: EventBackendMode.firestoreEmulatorReadOnly,
      projectId: EventBackendSelection.demoProjectId,
      emulatorsEnabled: false,
    );
    const liveProject = EventBackendSelection(
      mode: EventBackendMode.firestoreEmulatorReadOnly,
      projectId: 'taival-dev',
      emulatorsEnabled: true,
    );
    expect(noEmulators.validate, throwsStateError);
    expect(liveProject.validate, throwsStateError);
  });

  test('remote mode requires a repository, never falls back to local', () {
    const selection = EventBackendSelection(
      mode: EventBackendMode.firestoreEmulatorReadOnly,
      projectId: EventBackendSelection.demoProjectId,
      emulatorsEnabled: true,
    );
    expect(
      () => selection.select(local: _Repository()),
      throwsStateError,
    );
  });

  test('emulator preview delegates reads and rejects all writes', () async {
    final local = _Repository();
    final remote = _Repository();
    const selection = EventBackendSelection(
      mode: EventBackendMode.firestoreEmulatorReadOnly,
      projectId: EventBackendSelection.demoProjectId,
      emulatorsEnabled: true,
    );
    final selected = selection.select(local: local, firestore: remote);
    expect(selected, isA<ReadOnlyEventRepository>());
    final record = await selected.getEventById('existing');
    expect(record, same(remote.event));
    expect(await selected.getEventsForDay(DateTime(2027, 1, 4)), [remote.event]);
    expect(
      await selected.getEventsInRange(
        DateTime(2027, 1, 4),
        DateTime(2027, 1, 5),
      ),
      [remote.event],
    );
    await expectLater(selected.addEvent(remote.event), throwsUnsupportedError);
    await expectLater(selected.updateEvent(remote.event), throwsUnsupportedError);
    await expectLater(
      selected.deleteEvent('existing'),
      throwsUnsupportedError,
    );
    expect(remote.writeCount, 0);
    expect(local.writeCount, 0);
  });
}
