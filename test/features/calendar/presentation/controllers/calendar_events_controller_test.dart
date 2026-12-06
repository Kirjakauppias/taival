import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/presentation/controllers/calendar_events_controller.dart';
import 'package:taival/features/events/data/event_repository.dart';
import 'package:taival/features/events/data/event_storage.dart';
import 'package:taival/features/events/data/local_event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Yksinkertainen muistissa toimiva tallennusadapteri.
class _MemoryStorage implements EventStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String data) async {
    value = data;
  }
}

/// Testitapahtuma.
CalendarEvent _event(String id, DateTime start, DateTime end) {
  return CalendarEvent(
    id: id,
    title: 'Tapahtuma $id',
    start: start,
    end: end,
    category: EventCategory.shared,
  );
}

/// Tietovarasto, jonka latausten valmistumista
/// voidaan hallita testeissä.
class _ControlledRepository implements EventRepository {
  _ControlledRepository(this.responses);

  final List<Future<List<CalendarEvent>>> responses;

  @override
  Future<List<CalendarEvent>> getEventsInRange(DateTime start, DateTime end) {
    return responses.removeAt(0);
  }

  @override
  Future<List<CalendarEvent>> getEventsForDay(DateTime date) {
    throw UnimplementedError();
  }

  @override
  Future<CalendarEvent?> getEventById(String id) {
    throw UnimplementedError();
  }

  @override
  Future<void> addEvent(CalendarEvent event) {
    throw UnimplementedError();
  }

  @override
  Future<void> updateEvent(CalendarEvent event) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteEvent(String id) {
    throw UnimplementedError();
  }
}

void main() {
  group('CalendarEventsController', () {
    test('loads events from the repository', () async {
      final storage = _MemoryStorage();
      final repository = LocalEventRepository(storage: storage);

      await repository.addEvent(
        _event('first', DateTime(2026, 12, 10, 9), DateTime(2026, 12, 10, 10)),
      );

      final controller = CalendarEventsController(repository);

      await controller.loadRange(DateTime(2026, 12, 1), DateTime(2027, 1, 1));

      expect(controller.isLoading, isFalse);
      expect(controller.error, isNull);
      expect(controller.events, hasLength(1));
      expect(controller.events.first.id, 'first');

      controller.dispose();
    });

    test('includes overnight events for both days', () async {
      final storage = _MemoryStorage();
      final repository = LocalEventRepository(storage: storage);

      await repository.addEvent(
        _event(
          'overnight',
          DateTime(2026, 12, 10, 22),
          DateTime(2026, 12, 11, 6),
        ),
      );

      final controller = CalendarEventsController(repository);

      await controller.loadRange(DateTime(2026, 12, 1), DateTime(2027, 1, 1));

      expect(controller.eventsForDay(DateTime(2026, 12, 10)), hasLength(1));

      expect(controller.eventsForDay(DateTime(2026, 12, 11)), hasLength(1));

      expect(controller.eventsForDay(DateTime(2026, 12, 12)), isEmpty);

      controller.dispose();
    });

    test('refresh loads newly added events', () async {
      final storage = _MemoryStorage();
      final repository = LocalEventRepository(storage: storage);
      final controller = CalendarEventsController(repository);

      await controller.loadRange(DateTime(2026, 12, 1), DateTime(2027, 1, 1));

      expect(controller.events, isEmpty);

      await repository.addEvent(
        _event(
          'new-event',
          DateTime(2026, 12, 15, 12),
          DateTime(2026, 12, 15, 13),
        ),
      );

      await controller.refresh();

      expect(controller.events, hasLength(1));
      expect(controller.events.first.id, 'new-event');

      controller.dispose();
    });

    test('rejects invalid date ranges', () async {
      final storage = _MemoryStorage();
      final repository = LocalEventRepository(storage: storage);
      final controller = CalendarEventsController(repository);

      await expectLater(
        controller.loadRange(DateTime(2026, 12, 31), DateTime(2026, 12, 1)),
        throwsArgumentError,
      );

      controller.dispose();
    });

    test('ignores results from outdated requests', () async {
      final first = Completer<List<CalendarEvent>>();
      final second = Completer<List<CalendarEvent>>();

      final repository = _ControlledRepository([first.future, second.future]);

      final controller = CalendarEventsController(repository);

      // Aloitetaan joulukuun lataus.
      final firstLoad = controller.loadRange(
        DateTime(2026, 12, 1),
        DateTime(2027, 1, 1),
      );

      // Käyttäjä vaihtaa tammikuuhun
      // ennen joulukuun latauksen valmistumista.
      final secondLoad = controller.loadRange(
        DateTime(2027, 1, 1),
        DateTime(2027, 2, 1),
      );

      second.complete([
        _event('january', DateTime(2027, 1, 10, 9), DateTime(2027, 1, 10, 10)),
      ]);

      await secondLoad;

      // Vanha joulukuun lataus valmistuu vasta nyt.
      first.complete([
        _event(
          'december',
          DateTime(2026, 12, 10, 9),
          DateTime(2026, 12, 10, 10),
        ),
      ]);

      await firstLoad;

      // Tammikuun tapahtumat säilyvät näkyvissä.
      expect(controller.events.single.id, 'january');
      expect(controller.isLoading, isFalse);

      controller.dispose();
    });
  });
}
