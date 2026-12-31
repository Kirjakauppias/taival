import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/events/data/firestore_event_codec.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

Map<String, dynamic> document({
  bool allDay = false,
  Map<String, dynamic> changes = const {},
}) {
  final start = DateTime.utc(2027, 3, 27, 21);
  final end = DateTime.utc(2027, 3, 28, 1);
  return {
    'title': 'Yhteinen tapahtuma',
    'description': null,
    'start': allDay ? null : Timestamp.fromDate(start),
    'end': allDay ? null : Timestamp.fromDate(end),
    'startDate': allDay ? '2027-03-27' : null,
    'endDate': allDay ? '2027-03-29' : null,
    'category': 'shared',
    'isAllDay': allDay,
    'createdBy': 'emulator-user-a',
    'updatedBy': 'emulator-user-b',
    'createdAt': Timestamp.fromDate(DateTime.utc(2027, 3, 1)),
    'updatedAt': Timestamp.fromDate(DateTime.utc(2027, 3, 2)),
    'schemaVersion': 1,
    'revision': 3,
    ...changes,
  };
}

void main() {
  group('FirestoreEventCodec reading', () {
    test('decodes UTC instants to local DateTime and keeps revision', () {
      final result = FirestoreEventCodec.fromDocument('event-1', document());

      expect(result.event.id, 'event-1');
      expect(result.event.category, EventCategory.shared);
      expect(result.event.start.toUtc(), DateTime.utc(2027, 3, 27, 21));
      expect(result.event.end.toUtc(), DateTime.utc(2027, 3, 28, 1));
      expect(result.revision, 3);
      expect(result.createdBy, 'emulator-user-a');
      expect(result.updatedBy, 'emulator-user-b');
    });

    test('decodes all-day ranges without converting dates via UTC', () {
      final result = FirestoreEventCodec.fromDocument(
        'day-event',
        document(allDay: true),
      );

      expect(result.event.isAllDay, isTrue);
      expect(result.event.start.year, 2027);
      expect(result.event.start.month, 3);
      expect(result.event.start.day, 27);
      expect(result.event.end.year, 2027);
      expect(result.event.end.month, 3);
      expect(result.event.end.day, 29);
      expect(result.event.start.hour, 0);
      expect(result.event.end.hour, 0);
    });

    test('accepts a leap day and rejects impossible calendar dates', () {
      final leapDay = FirestoreEventCodec.fromDocument(
        'leap',
        document(
          allDay: true,
          changes: {'startDate': '2028-02-29', 'endDate': '2028-03-01'},
        ),
      );
      expect(leapDay.event.start.day, 29);

      for (final invalid in [
        '2027-02-29',
        '2027-02-30',
        '2027-13-01',
        '2027-01-00',
        '2027-1-01',
        '2027-04-31',
      ]) {
        expect(
          () => FirestoreEventCodec.fromDocument(
            'invalid',
            document(allDay: true, changes: {'startDate': invalid}),
          ),
          throwsFormatException,
          reason: invalid,
        );
      }
    });

    test('rejects unknown, missing and malformed fields', () {
      final wrong = <Map<String, dynamic>>[
        document(changes: {'extra': 42}),
        {...document()}..remove('description'),
        document(changes: {'title': '   '}),
        document(changes: {'title': 'x' * 201}),
        document(changes: {'description': 'x' * 2001}),
        document(changes: {'category': 'unknown'}),
        document(changes: {'category': 4}),
        document(changes: {'schemaVersion': 2}),
        document(changes: {'revision': 0}),
        document(changes: {'revision': 9007199254740992}),
        document(changes: {'revision': '2'}),
        document(changes: {'createdBy': ''}),
        document(changes: {'updatedAt': 'not-a-timestamp'}),
        document(changes: {'startDate': '2027-03-27'}),
        document(changes: {'start': null}),
        document(changes: {'end': document()['start']}),
        document(allDay: true, changes: {'start': document()['start']}),
        document(allDay: true, changes: {'endDate': '2027-03-27'}),
      ];
      for (final data in wrong) {
        expect(
          () => FirestoreEventCodec.fromDocument('invalid', data),
          throwsFormatException,
          reason: data.toString(),
        );
      }
      expect(
        () => FirestoreEventCodec.fromDocument('  ', document()),
        throwsFormatException,
      );
    });
  });

  group('FirestoreEventCodec writing', () {
    test('create payload uses server timestamps and starts revision at 1', () {
      final event = CalendarEvent(
        id: 'new',
        title: 'Yövuoro',
        start: DateTime(2027, 3, 27, 22),
        end: DateTime(2027, 3, 28, 2),
        category: EventCategory.workShift,
      );
      final data = FirestoreEventCodec.toCreateData(
        event,
        actorUid: 'emulator-user-a',
      );

      expect(data['createdBy'], 'emulator-user-a');
      expect(data['updatedBy'], 'emulator-user-a');
      expect(data['revision'], 1);
      expect(data['schemaVersion'], 1);
      expect(data['createdAt'], isA<FieldValue>());
      expect(data['updatedAt'], isA<FieldValue>());
      expect(data['start'], isA<Timestamp>());
      expect(data['end'], isA<Timestamp>());
      expect(
        (data['start'] as Timestamp).toDate().toUtc(),
        event.start.toUtc(),
      );
      expect(data['startDate'], isNull);
      expect(data.keys, hasLength(14));
    });

    test('all-day write uses date labels and not Timestamp values', () {
      final event = CalendarEvent(
        id: 'holiday',
        title: 'Pitkä vapaa',
        start: DateTime(2027, 3, 27),
        end: DateTime(2027, 3, 29),
        category: EventCategory.personalA,
        isAllDay: true,
      );
      final data = FirestoreEventCodec.toCreateData(event, actorUid: 'a');
      expect(data['startDate'], '2027-03-27');
      expect(data['endDate'], '2027-03-29');
      expect(data['start'], isNull);
      expect(data['end'], isNull);
    });

    test('rejects all-day years outside the four-digit calendar range', () {
      for (final year in [0, 10000]) {
        final event = CalendarEvent(
          id: 'invalid-year',
          title: 'Invalid year',
          start: DateTime(year, 1, 1),
          end: DateTime(year, 1, 2),
          category: EventCategory.shared,
          isAllDay: true,
        );
        expect(
          () => FirestoreEventCodec.toCreateData(event, actorUid: 'a'),
          throwsArgumentError,
        );
        final original = FirestoreEventCodec.fromDocument(event.id, document());
        expect(
          () => FirestoreEventCodec.toUpdateData(
            event,
            original: original,
            actorUid: 'a',
          ),
          throwsArgumentError,
        );
      }
    });

    test('update retains creation audit and increments revision', () {
      final original = FirestoreEventCodec.fromDocument('x', document());
      final updated = CalendarEvent(
        id: 'x',
        title: 'Päivitetty',
        start: original.event.start,
        end: original.event.end,
        category: EventCategory.personalB,
      );
      final data = FirestoreEventCodec.toUpdateData(
        updated,
        original: original,
        actorUid: 'emulator-user-b',
      );
      expect(data['createdBy'], original.createdBy);
      expect(data['createdAt'], original.createdAt);
      expect(data['updatedBy'], 'emulator-user-b');
      expect(data['updatedAt'], isA<FieldValue>());
      expect(data['revision'], 4);
      expect(data['category'], 'personalB');
    });

    test(
      'rejects revision increments beyond JavaScript safe integer range',
      () {
        const maxSafeRevision = 9007199254740991;
        final original = FirestoreEventCodec.fromDocument(
          'limit',
          document(changes: {'revision': maxSafeRevision}),
        );

        expect(
          () => FirestoreEventCodec.toUpdateData(
            original.event,
            original: original,
            actorUid: 'emulator-user-b',
          ),
          throwsArgumentError,
        );
      },
    );

    test('rejects invalid writes and an altered document identity', () {
      final original = FirestoreEventCodec.fromDocument('x', document());
      final event = original.event;
      expect(
        () => FirestoreEventCodec.toCreateData(event, actorUid: ' '),
        throwsArgumentError,
      );
      expect(
        () => FirestoreEventCodec.toCreateData(
          CalendarEvent(
            id: 'large',
            title: 'x' * 201,
            start: event.start,
            end: event.end,
            category: event.category,
          ),
          actorUid: 'a',
        ),
        throwsArgumentError,
      );
      expect(
        () => FirestoreEventCodec.toUpdateData(
          CalendarEvent(
            id: 'different',
            title: event.title,
            start: event.start,
            end: event.end,
            category: event.category,
          ),
          original: original,
          actorUid: 'a',
        ),
        throwsArgumentError,
      );
    });
  });
}
