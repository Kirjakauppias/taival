import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/events/data/firestore_event_codec.dart';
import 'package:taival/features/events/data/firestore_event_read_source.dart';
import 'package:taival/features/events/data/firestore_event_repository.dart';
import 'package:taival/features/events/data/firestore_event_write_errors.dart';
import 'package:taival/features/events/data/firestore_event_write_source.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

/// In-memory transaction simulation for contract tests. Real SDK atomicity,
/// Security Rules and offline behavior still require emulator integration.
class _MemoryWriteSource
    implements FirestoreEventReadSource, FirestoreEventWriteSource {
  final Map<String, FirestoreEventDocument> documents = {};
  Object? failure;
  int writeCount = 0;
  static final _now = Timestamp.fromDate(DateTime.utc(2027, 1, 2));

  Map<String, dynamic> _resolve(Map<String, dynamic> values) => {
    for (final entry in values.entries)
      entry.key: entry.value is FieldValue ? _now : entry.value,
  };

  void _maybeFail() {
    if (failure != null) throw failure!;
  }

  @override
  Future<FirestoreEventDocument?> getById(String id) async {
    _maybeFail();
    return documents[id];
  }

  @override
  Future<List<FirestoreEventDocument>> getTimedOverlaps(
    DateTime start,
    DateTime end,
  ) async {
    _maybeFail();
    return [
      for (final doc in documents.values)
        if (doc.data['isAllDay'] == false &&
            (doc.data['start'] as Timestamp).toDate().isBefore(end) &&
            (doc.data['end'] as Timestamp).toDate().isAfter(start))
          doc,
    ];
  }

  @override
  Future<List<FirestoreEventDocument>> getAllDayOverlaps(
    String startDateInclusive,
    String endDateExclusive,
  ) async {
    _maybeFail();
    return [
      for (final doc in documents.values)
        if (doc.data['isAllDay'] == true &&
            (doc.data['startDate'] as String).compareTo(endDateExclusive) < 0 &&
            (doc.data['endDate'] as String).compareTo(startDateInclusive) > 0)
          doc,
    ];
  }

  @override
  Future<void> createIfAbsent(String id, Map<String, dynamic> data) async {
    _maybeFail();
    if (documents.containsKey(id)) {
      throw FirestoreEventAlreadyExistsException(id);
    }
    final values = _resolve(data);
    FirestoreEventCodec.fromDocument(id, values);
    documents[id] = FirestoreEventDocument(id: id, data: values);
    writeCount++;
  }

  @override
  Future<void> updateIfRevision(
    String id,
    int expectedRevision,
    Map<String, dynamic> Function(FirestoreEventDocument current) buildData,
  ) async {
    _maybeFail();
    final current = documents[id];
    if (current == null) throw FirestoreEventNotFoundException(id);
    final actual = FirestoreEventCodec.fromDocument(
      current.id,
      current.data,
    ).revision;
    if (actual != expectedRevision) {
      throw FirestoreEventConflictException(id, expectedRevision, actual);
    }
    final values = _resolve(buildData(current));
    FirestoreEventCodec.fromDocument(id, values);
    documents[id] = FirestoreEventDocument(id: id, data: values);
    writeCount++;
  }

  @override
  Future<void> deleteIfRevision(String id, int expectedRevision) async {
    _maybeFail();
    final current = documents[id];
    if (current == null) throw FirestoreEventNotFoundException(id);
    final actual = FirestoreEventCodec.fromDocument(
      current.id,
      current.data,
    ).revision;
    if (actual != expectedRevision) {
      throw FirestoreEventConflictException(id, expectedRevision, actual);
    }
    documents.remove(id);
    writeCount++;
  }
}

CalendarEvent _event(String id, {String title = 'Työvuoro'}) => CalendarEvent(
  id: id,
  title: title,
  start: DateTime(2027, 1, 2, 10),
  end: DateTime(2027, 1, 2, 11),
  category: EventCategory.workShift,
);

void main() {
  late _MemoryWriteSource store;
  late String? uid;
  late FirestoreEventRepository repository;

  setUp(() {
    store = _MemoryWriteSource();
    uid = 'emulator-a';
    repository = FirestoreEventRepository(
      readSource: store,
      writeSource: store,
      currentUid: () => uid,
    );
  });

  test('creates revision one and preserves the creator UID', () async {
    await repository.addEvent(_event('new'));
    final record = await repository.getVersionedEventById('new');

    expect(record, isNotNull);
    expect(record!.revision, 1);
    expect(record.createdBy, 'emulator-a');
    expect(record.updatedBy, 'emulator-a');
    expect(record.createdAt, isA<Timestamp>());
    expect(record.updatedAt, isA<Timestamp>());
    expect(store.writeCount, 1);
  });

  test('duplicate create is rejected without replacing the document', () async {
    await repository.addEvent(_event('existing'));
    await expectLater(
      repository.addEvent(_event('existing', title: 'Replaced?')),
      throwsA(isA<FirestoreEventAlreadyExistsException>()),
    );
    expect((await repository.getEventById('existing'))!.title, 'Työvuoro');
    expect(store.writeCount, 1);
  });

  test(
    'second approved editor can update while preserving original author',
    () async {
      await repository.addEvent(_event('shared'));
      final before = (await repository.getVersionedEventById('shared'))!;
      uid = 'emulator-b';

      await repository.updateVersionedEvent(
        _event('shared', title: 'Päivitetty'),
        expectedRevision: before.revision,
      );
      final after = (await repository.getVersionedEventById('shared'))!;

      expect(after.event.title, 'Päivitetty');
      expect(after.revision, 2);
      expect(after.createdBy, 'emulator-a');
      expect(after.updatedBy, 'emulator-b');
      expect(after.createdAt, before.createdAt);
      expect(store.writeCount, 2);
    },
  );

  test('stale update fails and leaves the newer content untouched', () async {
    await repository.addEvent(_event('stale-update'));
    final readRevision = (await repository.getVersionedEventById(
      'stale-update',
    ))!.revision;
    await repository.updateVersionedEvent(
      _event('stale-update', title: 'New content'),
      expectedRevision: readRevision,
    );
    await expectLater(
      repository.updateVersionedEvent(
        _event('stale-update', title: 'Stale content'),
        expectedRevision: readRevision,
      ),
      throwsA(isA<FirestoreEventConflictException>()),
    );
    expect(
      (await repository.getEventById('stale-update'))!.title,
      'New content',
    );
    expect(store.writeCount, 2);
  });

  test('stale delete fails; current revision delete succeeds', () async {
    await repository.addEvent(_event('stale-delete'));
    final original = (await repository.getVersionedEventById(
      'stale-delete',
    ))!.revision;
    await repository.updateVersionedEvent(
      _event('stale-delete', title: 'Edited by another user'),
      expectedRevision: original,
    );

    await expectLater(
      repository.deleteVersionedEvent(
        'stale-delete',
        expectedRevision: original,
      ),
      throwsA(isA<FirestoreEventConflictException>()),
    );
    expect(await repository.getEventById('stale-delete'), isNotNull);
    await repository.deleteVersionedEvent(
      'stale-delete',
      expectedRevision: original + 1,
    );
    expect(await repository.getEventById('stale-delete'), isNull);
    expect(store.writeCount, 3);
  });

  test('missing update and delete fail explicitly', () async {
    await expectLater(
      repository.updateVersionedEvent(_event('missing'), expectedRevision: 1),
      throwsA(isA<FirestoreEventNotFoundException>()),
    );
    await expectLater(
      repository.deleteVersionedEvent('missing', expectedRevision: 1),
      throwsA(isA<FirestoreEventNotFoundException>()),
    );
    expect(store.writeCount, 0);
  });

  test(
    'unauthenticated writes fail before reaching the write source',
    () async {
      uid = null;
      await expectLater(
        repository.addEvent(_event('unauth')),
        throwsStateError,
      );
      await expectLater(
        repository.updateVersionedEvent(_event('unauth'), expectedRevision: 1),
        throwsStateError,
      );
      await expectLater(
        repository.deleteVersionedEvent('unauth', expectedRevision: 1),
        throwsStateError,
      );
      expect(store.writeCount, 0);
    },
  );

  test('invalid revisions and IDs fail before writing', () async {
    await expectLater(
      repository.updateVersionedEvent(_event('x'), expectedRevision: 0),
      throwsArgumentError,
    );
    await expectLater(
      repository.deleteVersionedEvent('x', expectedRevision: 0),
      throwsArgumentError,
    );
    await expectLater(
      repository.updateVersionedEvent(
        _event('x'),
        expectedRevision: 9007199254740992,
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.deleteVersionedEvent('x', expectedRevision: 9007199254740992),
      throwsArgumentError,
    );
    await expectLater(
      repository.deleteVersionedEvent('x/y', expectedRevision: 1),
      throwsArgumentError,
    );
    await expectLater(repository.addEvent(_event('x/y')), throwsArgumentError);
    expect(store.writeCount, 0);
  });

  test(
    'malformed stored metadata fails closed on updates and deletes',
    () async {
      store.documents['bad'] = const FirestoreEventDocument(
        id: 'bad',
        data: {'revision': 1},
      );
      await expectLater(
        repository.updateVersionedEvent(_event('bad'), expectedRevision: 1),
        throwsFormatException,
      );
      await expectLater(
        repository.deleteVersionedEvent('bad', expectedRevision: 1),
        throwsFormatException,
      );
      expect(store.documents.containsKey('bad'), isTrue);
      expect(store.writeCount, 0);
    },
  );

  test('remote write errors propagate without false success', () async {
    store.failure = StateError('offline');
    await expectLater(repository.addEvent(_event('offline')), throwsStateError);
    await expectLater(
      repository.updateVersionedEvent(_event('offline'), expectedRevision: 1),
      throwsStateError,
    );
    await expectLater(
      repository.deleteVersionedEvent('offline', expectedRevision: 1),
      throwsStateError,
    );
    expect(store.writeCount, 0);
  });

  test('legacy unversioned update and delete are never allowed', () async {
    await repository.addEvent(_event('legacy'));
    await expectLater(
      repository.updateEvent(_event('legacy')),
      throwsUnsupportedError,
    );
    await expectLater(repository.deleteEvent('legacy'), throwsUnsupportedError);
    expect((await repository.getVersionedEventById('legacy'))!.revision, 1);
    expect(store.writeCount, 1);
  });
}
