import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/events/data/event_storage.dart';
import 'package:taival/features/events/data/local_event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Testikäyttöön tarkoitettu tallennusadapteri.
/// Sama tallennettu merkkijono voidaan jakaa eri
/// LocalEventRepository-instanssien kesken.
class _MemoryEventStorage implements EventStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async {
    this.value = value;
  }
}

CalendarEvent _event(
  String id, {
  DateTime? start,
  DateTime? end,
  EventCategory category = EventCategory.personalA,
}) {
  return CalendarEvent(
    id: id,
    title: 'Event $id',
    start: start ?? DateTime(2026, 12, 1, 10),
    end: end ?? DateTime(2026, 12, 1, 11),
    category: category,
  );
}

void main() {
  late _MemoryEventStorage storage;
  late LocalEventRepository repository;

  setUp(() {
    storage = _MemoryEventStorage();
    repository = LocalEventRepository(storage: storage);
  });

  group('LocalEventRepository', () {
    test('starts with an empty event collection', () async {
      final result = await repository.getEventsForDay(DateTime(2026, 12, 1));

      expect(result, isEmpty);
    });

    test('persists an event across repository instances', () async {
      final event = CalendarEvent(
        id: 'shared-001',
        title: 'Dinner',
        description: 'Together',
        start: DateTime(2026, 12, 5, 18),
        end: DateTime(2026, 12, 5, 20),
        category: EventCategory.shared,
      );

      await repository.addEvent(event);

      // Luodaan uusi repository mutta käytetään samaa tallennusta.
      final restoredRepository = LocalEventRepository(storage: storage);

      final restored = await restoredRepository.getEventById('shared-001');

      expect(restored, isNotNull);
      expect(restored!.title, 'Dinner');
      expect(restored.description, 'Together');
      expect(restored.start, event.start);
      expect(restored.end, event.end);
      expect(restored.category, EventCategory.shared);
      expect(restored.isAllDay, isFalse);
    });

    test('returns null for a missing event', () async {
      final result = await repository.getEventById('missing');
      expect(result, isNull);
    });

    test('rejects duplicate event IDs', () async {
      final event = _event('duplicate');

      await repository.addEvent(event);

      await expectLater(repository.addEvent(event), throwsStateError);
    });

    test('updates an existing event', () async {
      await repository.addEvent(_event('edit-001'));

      final updated = CalendarEvent(
        id: 'edit-001',
        title: 'Updated event',
        start: DateTime(2026, 12, 2, 14),
        end: DateTime(2026, 12, 2, 16),
        category: EventCategory.personalB,
      );

      await repository.updateEvent(updated);

      final restoredRepository = LocalEventRepository(storage: storage);

      final result = await restoredRepository.getEventById('edit-001');

      expect(result!.title, 'Updated event');
      expect(result.start, updated.start);
      expect(result.category, EventCategory.personalB);
    });

    test('rejects updating a missing event', () async {
      await expectLater(
        repository.updateEvent(_event('missing')),
        throwsStateError,
      );
    });

    test('deletes an existing event', () async {
      await repository.addEvent(_event('delete-001'));

      await repository.deleteEvent('delete-001');

      final restoredRepository = LocalEventRepository(storage: storage);

      expect(await restoredRepository.getEventById('delete-001'), isNull);
    });

    test('rejects deleting a missing event', () async {
      await expectLater(repository.deleteEvent('missing'), throwsStateError);
    });

    test('returns overlapping events in chronological order', () async {
      await repository.addEvent(
        _event(
          'later',
          start: DateTime(2026, 12, 2, 9),
          end: DateTime(2026, 12, 2, 11),
        ),
      );

      await repository.addEvent(
        _event(
          'overnight',
          start: DateTime(2026, 12, 1, 22),
          end: DateTime(2026, 12, 2, 2),
        ),
      );

      await repository.addEvent(
        _event(
          'ended',
          start: DateTime(2026, 12, 1, 10),
          end: DateTime(2026, 12, 2),
        ),
      );

      final result = await repository.getEventsInRange(
        DateTime(2026, 12, 2),
        DateTime(2026, 12, 3),
      );

      // ended ei kuulu tuloksiin, sillä sen loppuraja
      // on täsmälleen haettavan aikavälin alku.
      expect(result.map((event) => event.id).toList(), ['overnight', 'later']);
    });

    test('includes multi-day all-day events', () async {
      await repository.addEvent(
        CalendarEvent(
          id: 'trip',
          title: 'Trip',
          start: DateTime(2026, 12, 10),
          end: DateTime(2026, 12, 13),
          category: EventCategory.shared,
          isAllDay: true,
        ),
      );

      expect(
        await repository.getEventsForDay(DateTime(2026, 12, 12)),
        hasLength(1),
      );

      expect(await repository.getEventsForDay(DateTime(2026, 12, 13)), isEmpty);
    });

    test('rejects invalid date ranges', () async {
      await expectLater(
        repository.getEventsInRange(
          DateTime(2026, 12, 2),
          DateTime(2026, 12, 1),
        ),
        throwsArgumentError,
      );
    });

    test('returns an unmodifiable event list', () async {
      await repository.addEvent(_event('first'));

      final events = await repository.getEventsForDay(DateTime(2026, 12, 1));

      expect(() => events.clear(), throwsUnsupportedError);
    });

    test('does not overwrite corrupted stored data', () async {
      storage.value = '{"invalid":"structure"}';

      await expectLater(
        repository.addEvent(_event('new')),
        throwsFormatException,
      );

      expect(storage.value, '{"invalid":"structure"}');
    });
  });
}
