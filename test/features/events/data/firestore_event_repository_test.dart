import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/events/data/firestore_event_read_source.dart';
import 'package:taival/features/events/data/firestore_event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

class _FakeEventReadSource implements FirestoreEventReadSource {
  final Map<String, FirestoreEventDocument> documents = {};
  List<FirestoreEventDocument> timed = [];
  List<FirestoreEventDocument> allDay = [];
  DateTime? timedStart;
  DateTime? timedEnd;
  String? dayStart;
  String? dayEnd;
  Object? failure;

  @override
  Future<FirestoreEventDocument?> getById(String id) async {
    if (failure != null) throw failure!;
    return documents[id];
  }

  @override
  Future<List<FirestoreEventDocument>> getTimedOverlaps(
    DateTime start,
    DateTime end,
  ) async {
    if (failure != null) throw failure!;
    timedStart = start;
    timedEnd = end;
    return timed;
  }

  @override
  Future<List<FirestoreEventDocument>> getAllDayOverlaps(
    String startDateInclusive,
    String endDateExclusive,
  ) async {
    if (failure != null) throw failure!;
    dayStart = startDateInclusive;
    dayEnd = endDateExclusive;
    return allDay;
  }
}

FirestoreEventDocument _timed(
  String id,
  DateTime start,
  DateTime end, {
  int revision = 1,
}) => FirestoreEventDocument(
  id: id,
  data: _data(
    start: Timestamp.fromDate(start),
    end: Timestamp.fromDate(end),
    revision: revision,
  ),
);

FirestoreEventDocument _allDay(String id, String startDate, String endDate) =>
    FirestoreEventDocument(
      id: id,
      data: _data(isAllDay: true, startDate: startDate, endDate: endDate),
    );

Map<String, dynamic> _data({
  bool isAllDay = false,
  Timestamp? start,
  Timestamp? end,
  String? startDate,
  String? endDate,
  int revision = 1,
}) => {
  'title': 'Kalenterimerkintä',
  'description': null,
  'start': start,
  'end': end,
  'startDate': startDate,
  'endDate': endDate,
  'category': 'shared',
  'isAllDay': isAllDay,
  'createdBy': 'emulator-a',
  'updatedBy': 'emulator-a',
  'createdAt': Timestamp.fromDate(DateTime.utc(2027, 1, 1)),
  'updatedAt': Timestamp.fromDate(DateTime.utc(2027, 1, 1)),
  'schemaVersion': 1,
  'revision': revision,
};

void main() {
  late _FakeEventReadSource source;
  late FirestoreEventRepository repository;

  setUp(() {
    source = _FakeEventReadSource();
    repository = FirestoreEventRepository(readSource: source);
  });

  test('getById returns null for missing documents', () async {
    expect(await repository.getEventById('missing'), isNull);
    expect(await repository.getVersionedEventById('missing'), isNull);
    await expectLater(repository.getEventById('a/b'), throwsArgumentError);
  });

  test('versioned ID reads preserve audit fields and revision', () async {
    source.documents['one'] = _timed(
      'one',
      DateTime(2027, 1, 1, 10),
      DateTime(2027, 1, 1, 11),
      revision: 5,
    );
    final record = await repository.getVersionedEventById('one');
    expect(record!.event.id, 'one');
    expect(record.revision, 5);
    expect(record.createdBy, 'emulator-a');
    expect((await repository.getEventById('one'))?.title, 'Kalenterimerkintä');
  });

  test(
    'range merges both query kinds, filters, sorts, and preserves revision',
    () async {
      source.timed = [
        _timed('z', DateTime(2027, 1, 2, 9), DateTime(2027, 1, 2, 10)),
        _timed(
          'b',
          DateTime(2027, 1, 1, 22),
          DateTime(2027, 1, 2, 2),
          revision: 4,
        ),
        _timed('outside', DateTime(2027, 1, 3, 10), DateTime(2027, 1, 3, 11)),
      ];
      source.allDay = [
        _allDay('a', '2027-01-02', '2027-01-03'),
        _allDay('ended', '2027-01-01', '2027-01-02'),
      ];
      final start = DateTime(2027, 1, 2);
      final end = DateTime(2027, 1, 3);
      final records = await repository.getVersionedEventsInRange(start, end);
      expect(records.map((record) => record.event.id).toList(), [
        'b',
        'a',
        'z',
      ]);
      expect(records.first.revision, 4);
      expect(source.timedStart, start);
      expect(source.timedEnd, end);
      expect(source.dayStart, '2027-01-02');
      expect(source.dayEnd, '2027-01-03');
      expect(() => records.clear(), throwsUnsupportedError);
    },
  );

  test(
    'non-midnight range end includes the final calendar day in day query',
    () async {
      await repository.getEventsInRange(
        DateTime(2027, 3, 27, 16),
        DateTime(2027, 3, 28, 12),
      );
      expect(source.dayStart, '2027-03-27');
      expect(source.dayEnd, '2027-03-29');
    },
  );

  test('daily query uses exclusive next local midnight', () async {
    source.allDay = [_allDay('trip', '2027-03-27', '2027-03-29')];
    final events = await repository.getEventsForDay(DateTime(2027, 3, 28, 16));
    expect(events.map((event) => event.id), ['trip']);
    expect(source.dayStart, '2027-03-28');
    expect(source.dayEnd, '2027-03-29');
  });

  test('rejects invalid ranges without querying the data source', () async {
    await expectLater(
      repository.getEventsInRange(DateTime(2027, 1, 2), DateTime(2027, 1, 2)),
      throwsArgumentError,
    );
    expect(source.timedStart, isNull);
  });

  test('malformed remote documents fail explicitly', () async {
    source.timed = [
      FirestoreEventDocument(id: 'bad', data: {'title': 'Missing fields'}),
    ];
    await expectLater(
      repository.getEventsForDay(DateTime(2027, 1, 2)),
      throwsFormatException,
    );
  });

  test('duplicate document IDs cannot be silently merged', () async {
    source.timed = [
      _timed('x', DateTime(2027, 1, 2, 12), DateTime(2027, 1, 2, 13)),
    ];
    source.allDay = [_allDay('x', '2027-01-02', '2027-01-03')];
    await expectLater(
      repository.getEventsForDay(DateTime(2027, 1, 2)),
      throwsFormatException,
    );
  });

  test('remote errors propagate to the caller', () async {
    source.failure = StateError('offline');
    await expectLater(repository.getEventById('x'), throwsStateError);
    await expectLater(
      repository.getEventsForDay(DateTime(2027, 1, 2)),
      throwsStateError,
    );
  });

  test('writes are disabled pending concurrency-aware transactions', () async {
    final event = CalendarEvent(
      id: 'one',
      title: 'Test',
      start: DateTime(2027, 1, 2, 10),
      end: DateTime(2027, 1, 2, 11),
      category: EventCategory.shared,
    );
    await expectLater(repository.addEvent(event), throwsUnsupportedError);
    await expectLater(repository.updateEvent(event), throwsUnsupportedError);
    await expectLater(repository.deleteEvent(event.id), throwsUnsupportedError);
  });
}
