import 'package:cloud_firestore/cloud_firestore.dart';

/// Server-only approval probe. Never trust a cached approval or cached
/// calendar document to decide whether sensitive events can be displayed.
/// The Firestore Security Rules authorize this GET using the two-UID allowlist.
abstract interface class CalendarAccessVerifier {
  Future<void> verifyAccess();
}

class FirestoreCalendarAccessVerifier implements CalendarAccessVerifier {
  const FirestoreCalendarAccessVerifier(this.firestore);

  final FirebaseFirestore firestore;

  @override
  Future<void> verifyAccess() async {
    await firestore
        .doc('calendars/shared')
        .get(const GetOptions(source: Source.server));
  }
}
