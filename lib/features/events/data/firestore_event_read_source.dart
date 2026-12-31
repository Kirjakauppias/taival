import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore-dokumentin tunniste ja raaka kenttäsisältö.
class FirestoreEventDocument {
  const FirestoreEventDocument({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;
}

/// Eristää Firestore-SDK:n kyselyt helposti testattavasta repositoriosta.
abstract interface class FirestoreEventReadSource {
  Future<FirestoreEventDocument?> getById(String id);

  Future<List<FirestoreEventDocument>> getTimedOverlaps(
    DateTime start,
    DateTime end,
  );

  Future<List<FirestoreEventDocument>> getAllDayOverlaps(
    String startDateInclusive,
    String endDateExclusive,
  );
}

/// Lukee vain yhteisen kalenterin events-alikokoelmaa.
///
/// Indeksien tarve on tarkistettava Firestore Emulatorissa ennen käyttöönottoa.
class FirestoreSdkEventReadSource implements FirestoreEventReadSource {
  FirestoreSdkEventReadSource(FirebaseFirestore firestore)
    : _events = firestore.collection('calendars/shared/events');

  final CollectionReference<Map<String, dynamic>> _events;

  @override
  Future<FirestoreEventDocument?> getById(String id) async {
    final snapshot = await _events.doc(id).get();
    final data = snapshot.data();
    return !snapshot.exists || data == null
        ? null
        : FirestoreEventDocument(id: snapshot.id, data: data);
  }

  @override
  Future<List<FirestoreEventDocument>> getTimedOverlaps(
    DateTime start,
    DateTime end,
  ) async {
    final snapshot = await _events
        .where('isAllDay', isEqualTo: false)
        .where('start', isLessThan: Timestamp.fromDate(end))
        .where('end', isGreaterThan: Timestamp.fromDate(start))
        .get();
    return [
      for (final doc in snapshot.docs)
        FirestoreEventDocument(id: doc.id, data: doc.data()),
    ];
  }

  @override
  Future<List<FirestoreEventDocument>> getAllDayOverlaps(
    String startDateInclusive,
    String endDateExclusive,
  ) async {
    final snapshot = await _events
        .where('isAllDay', isEqualTo: true)
        .where('startDate', isLessThan: endDateExclusive)
        .where('endDate', isGreaterThan: startDateInclusive)
        .get();
    return [
      for (final doc in snapshot.docs)
        FirestoreEventDocument(id: doc.id, data: doc.data()),
    ];
  }
}
