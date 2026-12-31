import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_event_codec.dart';
import 'firestore_event_read_source.dart';
import 'firestore_event_write_errors.dart';

/// The write adapter guarantees atomic revision checks and document existence
/// checks. Payload builders execute inside the transaction, after its read.
abstract interface class FirestoreEventWriteSource {
  Future<void> createIfAbsent(String id, Map<String, dynamic> data);

  Future<void> updateIfRevision(
    String id,
    int expectedRevision,
    Map<String, dynamic> Function(FirestoreEventDocument current) buildData,
  );

  Future<void> deleteIfRevision(String id, int expectedRevision);
}

/// The production SDK implementation. Never writes without reading the
/// current document in a transaction. The Firestore security rules still
/// enforce the two-UID allowlist independently of this client-side adapter.
class FirestoreSdkEventWriteSource implements FirestoreEventWriteSource {
  FirestoreSdkEventWriteSource(FirebaseFirestore firestore)
    : _events = firestore.collection('calendars/shared/events'),
      _firestore = firestore;

  final FirebaseFirestore _firestore;
  final CollectionReference<Map<String, dynamic>> _events;

  @override
  Future<void> createIfAbsent(String id, Map<String, dynamic> data) async {
    final ref = _events.doc(id);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (snapshot.exists) {
        throw FirestoreEventAlreadyExistsException(id);
      }
      transaction.set(ref, data);
    });
  }

  @override
  Future<void> updateIfRevision(
    String id,
    int expectedRevision,
    Map<String, dynamic> Function(FirestoreEventDocument current) buildData,
  ) async {
    final ref = _events.doc(id);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        throw FirestoreEventNotFoundException(id);
      }
      final data = snapshot.data();
      if (data == null) {
        throw const FormatException('Existing event has no document data.');
      }

      // Parse the full document, not only its revision. Fail closed if its
      // stored schema is malformed, even on a deletion or partial update.
      final actual = FirestoreEventCodec.fromDocument(id, data).revision;
      if (actual != expectedRevision) {
        throw FirestoreEventConflictException(id, expectedRevision, actual);
      }

      // Read first, then write: Firebase retries this transaction if the
      // document changes concurrently, and the callback rechecks revision.
      transaction.update(
        ref,
        buildData(FirestoreEventDocument(id: id, data: data)),
      );
    });
  }

  @override
  Future<void> deleteIfRevision(String id, int expectedRevision) async {
    final ref = _events.doc(id);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        throw FirestoreEventNotFoundException(id);
      }
      final data = snapshot.data();
      if (data == null) {
        throw const FormatException('Existing event has no document data.');
      }
      final actual = FirestoreEventCodec.fromDocument(id, data).revision;
      if (actual != expectedRevision) {
        throw FirestoreEventConflictException(id, expectedRevision, actual);
      }
      transaction.delete(ref);
    });
  }
}
