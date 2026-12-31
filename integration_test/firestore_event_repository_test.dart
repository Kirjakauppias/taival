import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:taival/features/events/data/firestore_event_repository.dart';
import 'package:taival/features/events/data/firestore_event_write_errors.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Real FlutterFire SDK tests against LOCAL emulators only.
///
/// This test MUST NOT initialize the repository's taival-dev Firebase project.
/// The dedicated project ID starts with 'demo-' and has no production backend.
const _enabled = bool.fromEnvironment('TAIVAL_FIRESTORE_EMULATOR_TEST');
const _projectId = 'demo-taival-integration';
const _password = 'LocalTestOnly_2027!';
const _a = 'taival-a@example.test';
const _b = 'taival-b@example.test';
const _outsider = 'taival-outsider@example.test';

CalendarEvent _timed(String id, {String title = 'Yövuoro'}) => CalendarEvent(
  id: id,
  title: title,
  start: DateTime(2027, 1, 15, 22),
  end: DateTime(2027, 1, 16, 2),
  category: EventCategory.workShift,
);

CalendarEvent _allDay(String id) => CalendarEvent(
  id: id,
  title: 'Talviloma',
  start: DateTime(2027, 3, 27),
  end: DateTime(2027, 3, 30),
  isAllDay: true,
  category: EventCategory.shared,
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseAuth auth;
  late FirebaseFirestore firestore;
  late FirestoreEventRepository repository;
  late String currentTestId;
  var testCounter = 0;

  String uniqueId(String label) => '$label-$currentTestId';

  setUpAll(() async {
    if (!_enabled || !_projectId.startsWith('demo-')) {
      throw StateError(
        'Refusing Firestore integration tests without explicit emulator flag.',
      );
    }

    final app = await Firebase.initializeApp(
      name: 'taival-firestore-integration',
      options: const FirebaseOptions(
        apiKey: 'emulator-only-api-key',
        appId: '1:123456789:web:0123456789abcdef012345',
        messagingSenderId: '123456789',
        projectId: _projectId,
        authDomain: 'demo-taival-integration.firebaseapp.com',
      ),
    );
    auth = FirebaseAuth.instanceFor(app: app);
    await auth.useAuthEmulator('127.0.0.1', 9099);

    firestore = FirebaseFirestore.instanceFor(app: app);
    firestore.useFirestoreEmulator('127.0.0.1', 8080);
    repository = FirestoreEventRepository(
      firestore: firestore,
      currentUid: () => auth.currentUser?.uid,
    );
  });

  setUp(() async {
    currentTestId = '${DateTime.now().microsecondsSinceEpoch}-${testCounter++}';
    await auth.signOut();
  });

  Future<void> signIn(String email) async {
    await auth.signInWithEmailAndPassword(email: email, password: _password);
  }

  testWidgets('approved A creates; B edits; A stale update is rejected', (
    tester,
  ) async {
    await signIn(_a);
    final original = _timed(uniqueId('sdk-cross-edit'));
    await repository.addEvent(original);
    final first = (await repository.getVersionedEventById(original.id))!;
    expect(first.revision, 1);
    expect(first.createdBy, auth.currentUser!.uid);

    await signIn(_b);
    await repository.updateVersionedEvent(
      _timed(original.id, title: 'Edited by B'),
      expectedRevision: first.revision,
    );
    final second = (await repository.getVersionedEventById(original.id))!;
    expect(second.revision, 2);
    expect(second.createdBy, first.createdBy);
    expect(second.updatedBy, auth.currentUser!.uid);

    await signIn(_a);
    await expectLater(
      repository.updateVersionedEvent(
        _timed(original.id, title: 'Stale A change'),
        expectedRevision: first.revision,
      ),
      throwsA(isA<FirestoreEventConflictException>()),
    );
    final finalEvent = (await repository.getVersionedEventById(original.id))!;
    expect(finalEvent.event.title, 'Edited by B');
    expect(finalEvent.revision, 2);
  });

  testWidgets('outdated deletion is rejected; current deletion succeeds', (
    tester,
  ) async {
    await signIn(_a);
    final event = _timed(uniqueId('sdk-stale-delete'));
    await repository.addEvent(event);
    final original = (await repository.getVersionedEventById(event.id))!;

    await signIn(_b);
    await repository.updateVersionedEvent(
      _timed(event.id, title: 'Newer edit'),
      expectedRevision: original.revision,
    );

    await signIn(_a);
    await expectLater(
      repository.deleteVersionedEvent(
        event.id,
        expectedRevision: original.revision,
      ),
      throwsA(isA<FirestoreEventConflictException>()),
    );
    expect(await repository.getEventById(event.id), isNotNull);
    await repository.deleteVersionedEvent(event.id, expectedRevision: 2);
    expect(await repository.getEventById(event.id), isNull);
  });

  testWidgets('duplicate document IDs cannot overwrite existing events', (
    tester,
  ) async {
    await signIn(_a);
    await repository.addEvent(_timed(uniqueId('sdk-duplicate')));
    await expectLater(
      repository.addEvent(
        _timed(uniqueId('sdk-duplicate'), title: 'Must not overwrite'),
      ),
      throwsA(isA<FirestoreEventAlreadyExistsException>()),
    );
    expect(
      (await repository.getEventById(uniqueId('sdk-duplicate')))!.title,
      'Yövuoro',
    );
  });

  testWidgets('timed overnight and date-only all-day range queries work', (
    tester,
  ) async {
    await signIn(_a);
    await repository.addEvent(_timed(uniqueId('sdk-overnight')));
    await repository.addEvent(_allDay(uniqueId('sdk-all-day')));

    final overnight = await repository.getEventsForDay(DateTime(2027, 1, 16));
    expect(
      overnight.any((event) => event.id == uniqueId('sdk-overnight')),
      isTrue,
    );

    final holiday = await repository.getEventsForDay(DateTime(2027, 3, 28));
    expect(holiday.any((event) => event.id == uniqueId('sdk-all-day')), isTrue);
    final outside = await repository.getEventsForDay(DateTime(2027, 3, 30));
    expect(
      outside.any((event) => event.id == uniqueId('sdk-all-day')),
      isFalse,
    );
  });

  testWidgets('unapproved UID cannot read or create shared events', (
    tester,
  ) async {
    await signIn(_a);
    final existing = _timed(uniqueId('sdk-protected'));
    await repository.addEvent(existing);
    expect(await repository.getEventById(existing.id), isNotNull);
    await auth.signOut();
    await signIn(_outsider);
    await expectLater(
      repository.getEventById(existing.id),
      throwsA(
        predicate<Object>(
          (error) => error.toString().contains('permission-denied'),
          'permission-denied error from Firestore Web SDK',
        ),
      ),
    );
    await expectLater(
      repository.addEvent(_timed(uniqueId('sdk-outsider'))),
      throwsA(
        predicate<Object>(
          (error) => error.toString().contains('permission-denied'),
          'permission-denied error from Firestore Web SDK',
        ),
      ),
    );
  });

  testWidgets('signed-out user cannot create, update or delete', (
    tester,
  ) async {
    await expectLater(
      repository.addEvent(_timed(uniqueId('sdk-signed-out'))),
      throwsStateError,
    );
    await expectLater(
      repository.updateVersionedEvent(
        _timed(uniqueId('sdk-signed-out')),
        expectedRevision: 1,
      ),
      throwsStateError,
    );
    await expectLater(
      repository.deleteVersionedEvent(
        uniqueId('sdk-signed-out'),
        expectedRevision: 1,
      ),
      throwsStateError,
    );
  });

  testWidgets('missing updates and deletes return typed not-found errors', (
    tester,
  ) async {
    await signIn(_a);
    await expectLater(
      repository.updateVersionedEvent(
        _timed(uniqueId('sdk-does-not-exist')),
        expectedRevision: 1,
      ),
      throwsA(isA<FirestoreEventNotFoundException>()),
    );
    await expectLater(
      repository.deleteVersionedEvent(
        uniqueId('sdk-does-not-exist'),
        expectedRevision: 1,
      ),
      throwsA(isA<FirestoreEventNotFoundException>()),
    );
  });
}
