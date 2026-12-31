import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/calendar_event.dart';
import 'event_repository.dart';
import 'firestore_event_codec.dart';
import 'firestore_event_read_source.dart';

/// Firestore-tapahtumien lukutoteutus.
///
/// Ei ole vielä tuotantokäytössä: LocalEventRepository pysyy käytössä.
/// Muokkaus ja poisto estetään, kunnes niiden odotetun revision
/// tarkistavat transaktiot ovat valmiit.
class FirestoreEventRepository implements EventRepository {
  FirestoreEventRepository({
    FirebaseFirestore? firestore,
    FirestoreEventReadSource? readSource,
  }) : _readSource =
           readSource ??
           FirestoreSdkEventReadSource(firestore ?? FirebaseFirestore.instance);

  final FirestoreEventReadSource _readSource;

  /// Lukee dokumentin yhdessä sen revisio- ja audit-metatietojen kanssa.
  Future<FirestoreEventRecord?> getVersionedEventById(String id) async {
    _validateId(id);
    final document = await _readSource.getById(id);
    if (document == null) return null;
    return FirestoreEventCodec.fromDocument(document.id, document.data);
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

  /// Fail closed: no write can proceed without a revision-aware API.
  @override
  Future<void> addEvent(CalendarEvent event) async {
    throw UnsupportedError('Firestore event creation is not implemented.');
  }

  @override
  Future<void> updateEvent(CalendarEvent event) async {
    throw UnsupportedError(
      'Use revision-aware Firestore transactions for updates.',
    );
  }

  @override
  Future<void> deleteEvent(String id) async {
    throw UnsupportedError(
      'Use revision-aware Firestore transactions for deletion.',
    );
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
