import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/calendar_event.dart';
import '../models/event_category.dart';

/// Firestore-dokumentti sekä revision ja audit-kentät.
/// CalendarEvent pysyy riippumattomana pilvitallennuksesta.
class FirestoreEventRecord {
  const FirestoreEventRecord({
    required this.event,
    required this.revision,
    required this.createdBy,
    required this.updatedBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final CalendarEvent event;
  final int revision;
  final String createdBy;
  final String updatedBy;
  final Timestamp createdAt;
  final Timestamp updatedAt;
}

/// Puhdas v1 Firestore -dokumentin muunnin, ei verkko-operaatioita.
abstract final class FirestoreEventCodec {
  static const schemaVersion = 1;
  static const maxSafeRevision = 9007199254740991;

  static const _fields = <String>{
    'title',
    'description',
    'start',
    'end',
    'startDate',
    'endDate',
    'category',
    'isAllDay',
    'createdBy',
    'updatedBy',
    'createdAt',
    'updatedAt',
    'schemaVersion',
    'revision',
  };

  static FirestoreEventRecord fromDocument(
    String documentId,
    Map<String, dynamic> data,
  ) {
    if (documentId.trim().isEmpty ||
        data.keys.toSet().difference(_fields).isNotEmpty ||
        _fields.difference(data.keys.toSet()).isNotEmpty) {
      throw const FormatException('Invalid Firestore document ID or fields.');
    }

    final title = _requiredString(data, 'title');
    final description = data['description'];
    if (title.trim().isEmpty ||
        title.length > 200 ||
        (description != null &&
            (description is! String || description.length > 2000))) {
      throw const FormatException('Invalid title or description.');
    }

    final category = switch (_requiredString(data, 'category')) {
      'workShift' => EventCategory.workShift,
      'personalA' => EventCategory.personalA,
      'personalB' => EventCategory.personalB,
      'shared' => EventCategory.shared,
      _ => throw const FormatException('Unknown category.'),
    };
    final isAllDay = data['isAllDay'];
    if (isAllDay is! bool) {
      throw const FormatException('Invalid isAllDay.');
    }

    final DateTime start;
    final DateTime end;
    if (isAllDay) {
      if (data['start'] != null || data['end'] != null) {
        throw const FormatException('Invalid all-day time fields.');
      }
      start = _parseDate(_requiredString(data, 'startDate'));
      end = _parseDate(_requiredString(data, 'endDate'));
    } else {
      if (data['start'] is! Timestamp ||
          data['end'] is! Timestamp ||
          data['startDate'] != null ||
          data['endDate'] != null) {
        throw const FormatException('Invalid timed event fields.');
      }
      start = (data['start'] as Timestamp).toDate().toLocal();
      end = (data['end'] as Timestamp).toDate().toLocal();
    }
    if (!start.isBefore(end)) {
      throw const FormatException('Invalid event interval.');
    }

    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    final revision = data['revision'];
    final createdBy = _requiredString(data, 'createdBy');
    final updatedBy = _requiredString(data, 'updatedBy');
    if (createdBy.trim().isEmpty ||
        updatedBy.trim().isEmpty ||
        createdAt is! Timestamp ||
        updatedAt is! Timestamp ||
        data['schemaVersion'] is! int ||
        data['schemaVersion'] != schemaVersion ||
        revision is! int ||
        revision < 1 ||
        revision > maxSafeRevision) {
      throw const FormatException('Invalid audit or revision metadata.');
    }

    return FirestoreEventRecord(
      event: CalendarEvent(
        id: documentId,
        title: title,
        description: description as String?,
        start: start,
        end: end,
        category: category,
        isAllDay: isAllDay,
      ),
      revision: revision,
      createdBy: createdBy,
      updatedBy: updatedBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Firestore-säännöt odottavat serverTimestamp-arvoja luontiaikoihin.
  static Map<String, dynamic> toCreateData(
    CalendarEvent event, {
    required String actorUid,
  }) {
    _validateUid(actorUid);
    return {
      ..._eventData(event),
      'createdBy': actorUid,
      'updatedBy': actorUid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'schemaVersion': schemaVersion,
      'revision': 1,
    };
  }

  /// Kutsujan on tarkistettava original.revision transaktiossa.
  /// Pelkkä revision kasvattaminen ei estä vanhentunutta muokkausta.
  static Map<String, dynamic> toUpdateData(
    CalendarEvent event, {
    required FirestoreEventRecord original,
    required String actorUid,
  }) {
    _validateUid(actorUid);
    if (event.id != original.event.id ||
        original.revision < 1 ||
        original.revision >= maxSafeRevision) {
      throw ArgumentError('Invalid event identity or revision.');
    }
    return {
      ..._eventData(event),
      'createdBy': original.createdBy,
      'updatedBy': actorUid,
      'createdAt': original.createdAt,
      'updatedAt': FieldValue.serverTimestamp(),
      'schemaVersion': schemaVersion,
      'revision': original.revision + 1,
    };
  }

  static Map<String, dynamic> _eventData(CalendarEvent event) {
    if (event.id.trim().isEmpty ||
        event.title.trim().isEmpty ||
        event.title.length > 200 ||
        (event.description != null && event.description!.length > 2000) ||
        !event.start.isBefore(event.end)) {
      throw ArgumentError('Invalid event data.');
    }

    if (event.isAllDay) {
      if (!_isMidnight(event.start) || !_isMidnight(event.end)) {
        throw ArgumentError('All-day boundaries must be midnight.');
      }
      final startDate = _dateString(event.start);
      final endDate = _dateString(event.end);
      if (event.start.year < 1 ||
          event.start.year > 9999 ||
          event.end.year < 1 ||
          event.end.year > 9999) {
        throw ArgumentError('All-day year must be between 1 and 9999.');
      }
      if (startDate.compareTo(endDate) >= 0) {
        throw ArgumentError('All-day date range is invalid.');
      }
      return {
        'title': event.title,
        'description': event.description,
        'start': null,
        'end': null,
        'startDate': startDate,
        'endDate': endDate,
        'category': event.category.name,
        'isAllDay': true,
      };
    }

    return {
      'title': event.title,
      'description': event.description,
      'start': Timestamp.fromDate(event.start),
      'end': Timestamp.fromDate(event.end),
      'startDate': null,
      'endDate': null,
      'category': event.category.name,
      'isAllDay': false,
    };
  }

  static String _requiredString(Map<String, dynamic> data, String field) {
    final value = data[field];
    if (value is! String) {
      throw FormatException('Invalid string field: $field');
    }
    return value;
  }

  static void _validateUid(String uid) {
    if (uid.trim().isEmpty) {
      throw ArgumentError.value(uid, 'actorUid', 'UID is required.');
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

  static final _isoDate = RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$');

  static DateTime _parseDate(String value) {
    if (!_isoDate.hasMatch(value)) {
      throw const FormatException('Date must be YYYY-MM-DD.');
    }
    final year = int.parse(value.substring(0, 4));
    final month = int.parse(value.substring(5, 7));
    final day = int.parse(value.substring(8, 10));
    if (year < 1 || month < 1 || month > 12 || day < 1 || day > 31) {
      throw const FormatException('Invalid calendar date.');
    }
    // DateTime normalisoi esimerkiksi helmikuun 30. päivän maaliskuuksi.
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw const FormatException('Impossible calendar date.');
    }
    return parsed;
  }
}
