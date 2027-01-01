import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/calendar_event.dart';
import 'firestore_event_codec.dart';
import 'firestore_event_read_source.dart';
import 'firestore_event_write_source.dart';
import 'versioned_event_repository.dart';

/// Firestore-tapahtumien repositorio, ei vielä liitetty käyttöliittymään.
///
/// LocalEventRepository pysyy tuotantokalenterin tallennuksena.
/// Versioimattomat update/delete-metodit estetään, jotta käyttöliittymä
/// ei voi ohittaa konfliktien havaitsemista.
class FirestoreEventRepository implements VersionedEventRepository {
  FirestoreEventRepository({
    FirebaseFirestore? firestore,
    FirestoreEventReadSource? readSource,
    FirestoreEventWriteSource? writeSource,
    String? Function()? currentUid,
  }) : _readSource =
           readSource ??
           FirestoreSdkEventReadSource(firestore ?? FirebaseFirestore.instance),
       _injectedWriteSource = writeSource,
       _firestore = firestore,
       _currentUid = currentUid ?? _defaultCurrentUid;

  final FirestoreEventReadSource _readSource;
  final FirestoreEventWriteSource? _injectedWriteSource;
  final FirebaseFirestore? _firestore;
  final String? Function() _currentUid;

  // Lazy construction keeps mocked read-only tests independent of Firebase
  // initialization. A real repository uses one FirebaseFirestore instance.
  late final FirestoreEventWriteSource _writes =
      _injectedWriteSource ??
      FirestoreSdkEventWriteSource(_firestore ?? FirebaseFirestore.instance);

  static String? _defaultCurrentUid() => FirebaseAuth.instance.currentUser?.uid;

  String _authenticatedUid() {
    final uid = _currentUid();
    if (uid == null || uid.trim().isEmpty) {
      throw StateError('Sign in before writing Firestore events.');
    }
    return uid;
  }

  /// Lukee dokumentin yhdessä sen revisio- ja audit-metatietojen kanssa.
  Future<FirestoreEventRecord?> getVersionedEventById(String id) async {
    _validateId(id);
    final document = await _readSource.getById(id);
    if (document == null) return null;
    return FirestoreEventCodec.fromDocument(document.id, document.data);
  }

  @override
  Future<VersionedCalendarEvent?> getVersionedCalendarEventById(
    String id,
  ) async {
    final record = await getVersionedEventById(id);
    return record == null
        ? null
        : VersionedCalendarEvent(
            event: record.event,
            revision: record.revision,
          );
  }

  /// Palauttaa myös revision, jota tulevan muokkaus-/poistotransaktion
  /// on verrattava käyttäjän alun perin näkemään revisioon.
  Future<List<FirestoreEventRecord>> getVersionedEventsInRange(
    DateTime start,
    DateTime end,
  ) async {
    if (!start.isBefore(end)) {
      throw ArgumentError('Range end must be after range start.');
    }

    // Timed events are absolute instants. All-day dates are *local*
    // calendar-day labels and must not be interpreted as UTC midnights.
    final localStart = start.toLocal();
    final localEnd = end.toLocal();
    final startDate = _dateString(localStart);
    final endDate = _dateString(
      _isMidnight(localEnd)
          ? localEnd
          : DateTime(localEnd.year, localEnd.month, localEnd.day + 1),
    );

    final results = await Future.wait([
      _readSource.getTimedOverlaps(start, end),
      _readSource.getAllDayOverlaps(startDate, endDate),
    ]);

    final seen = <String>{};
    final records = <FirestoreEventRecord>[];
    for (final documents in results) {
      for (final document in documents) {
        if (!seen.add(document.id)) {
          throw FormatException('Duplicate Firestore event: ${document.id}');
        }
        final record = FirestoreEventCodec.fromDocument(
          document.id,
          document.data,
        );
        // Retain the same half-open interval semantics as LocalEventRepository.
        // Also guards against inconsistent remote query results.
        if (record.event.start.isBefore(end) &&
            record.event.end.isAfter(start)) {
          records.add(record);
        }
      }
    }

    records.sort((a, b) {
      final time = a.event.start.compareTo(b.event.start);
      return time != 0 ? time : a.event.id.compareTo(b.event.id);
    });
    return List<FirestoreEventRecord>.unmodifiable(records);
  }

  @override
  Future<CalendarEvent?> getEventById(String id) async =>
      (await getVersionedEventById(id))?.event;

  @override
  Future<List<CalendarEvent>> getEventsInRange(
    DateTime start,
    DateTime end,
  ) async {
    final records = await getVersionedEventsInRange(start, end);
    return List<CalendarEvent>.unmodifiable([
      for (final record in records) record.event,
    ]);
  }

  @override
  Future<List<CalendarEvent>> getEventsForDay(DateTime date) =>
      getEventsInRange(
        DateTime(date.year, date.month, date.day),
        DateTime(date.year, date.month, date.day + 1),
      );

  /// Creates revision 1 without overwriting an existing event.
  ///
  /// The SDK source checks existence inside a Firestore transaction. A
  /// signed-in user is required, and Security Rules independently verify UID.
  @override
  Future<void> addEvent(CalendarEvent event) async {
    _validateId(event.id);
    final uid = _authenticatedUid();
    final data = FirestoreEventCodec.toCreateData(event, actorUid: uid);
    await _writes.createIfAbsent(event.id, data);
  }

  /// Update only the event revision originally observed in the UI.
  ///
  /// A transaction compares the current revision to expectedRevision and
  /// builds the update payload from current, immutable creation metadata.
  Future<void> updateVersionedEvent(
    CalendarEvent event, {
    required int expectedRevision,
  }) async {
    _validateId(event.id);
    _validateRevision(expectedRevision);
    final uid = _authenticatedUid();
    await _writes.updateIfRevision(event.id, expectedRevision, (current) {
      final original = FirestoreEventCodec.fromDocument(
        current.id,
        current.data,
      );
      return FirestoreEventCodec.toUpdateData(
        event,
        original: original,
        actorUid: uid,
      );
    });
  }

  /// Delete is rejected if the event changed since it was opened.
  Future<void> deleteVersionedEvent(
    String id, {
    required int expectedRevision,
  }) async {
    _validateId(id);
    _validateRevision(expectedRevision);
    _authenticatedUid();
    await _writes.deleteIfRevision(id, expectedRevision);
  }

  @override
  Future<void> updateEventIfRevision(
    CalendarEvent event, {
    required int expectedRevision,
  }) => updateVersionedEvent(event, expectedRevision: expectedRevision);

  @override
  Future<void> deleteEventIfRevision(
    String id, {
    required int expectedRevision,
  }) => deleteVersionedEvent(id, expectedRevision: expectedRevision);

  /// Fail closed: legacy API has no expected revision.
  @override
  Future<void> updateEvent(CalendarEvent event) async {
    throw UnsupportedError(
      'Use updateVersionedEvent with the originally read revision.',
    );
  }

  /// Fail closed: legacy API has no expected revision.
  @override
  Future<void> deleteEvent(String id) async {
    throw UnsupportedError(
      'Use deleteVersionedEvent with the originally read revision.',
    );
  }

  static void _validateRevision(int revision) {
    if (revision < 1 || revision > FirestoreEventCodec.maxSafeRevision) {
      throw ArgumentError.value(
        revision,
        'expectedRevision',
        'Revision must be a positive JavaScript-safe integer.',
      );
    }
  }

  static void _validateId(String id) {
    if (id.trim().isEmpty || id.contains('/')) {
      throw ArgumentError.value(id, 'id', 'Invalid Firestore document ID.');
    }
  }

  static bool _isMidnight(DateTime date) =>
      date.hour == 0 &&
      date.minute == 0 &&
      date.second == 0 &&
      date.millisecond == 0 &&
      date.microsecond == 0;

  static String _dateString(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
