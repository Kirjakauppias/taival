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
  late FirebaseAuth independentAuth;
  late FirestoreEventRepository independentRepository;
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

    // A second named Firebase app owns a truly independent Auth session.
    final secondApp = await Firebase.initializeApp(
      name: 'taival-independent-session-b',
      options: const FirebaseOptions(
        apiKey: 'emulator-only-api-key',
        appId: '1:123456789:web:0123456789abcdef012345',
        messagingSenderId: '123456789',
        projectId: _projectId,
        authDomain: 'demo-taival-integration.firebaseapp.com',
      ),
    );
    independentAuth = FirebaseAuth.instanceFor(app: secondApp);
    await independentAuth.useAuthEmulator('127.0.0.1', 9099);
    final secondFirestore = FirebaseFirestore.instanceFor(app: secondApp);
    secondFirestore.useFirestoreEmulator('127.0.0.1', 8080);
    independentRepository = FirestoreEventRepository(
      firestore: secondFirestore,
      currentUid: () => independentAuth.currentUser?.uid,
    );
  });

  setUp(() async {
    currentTestId = '${DateTime.now().microsecondsSinceEpoch}-${testCounter++}';
    await auth.signOut();
    await independentAuth.signOut();
  });

  Future<void> signIn(String email) async {
    await auth.signInWithEmailAndPassword(email: email, password: _password);
  }

  Future<void> signInIndependent(String email) async {
    await independentAuth.signInWithEmailAndPassword(
      email: email,
      password: _password,
    );
  }

  testWidgets('independent A and B sessions can read the same document', (
    tester,
  ) async {
    await signIn(_a);
    await signInIndependent(_b);

    final uidA = auth.currentUser!.uid;
    final uidB = independentAuth.currentUser!.uid;
    expect(uidA, isNot(uidB));

    final original = _timed(uniqueId('sdk-independent-read'));
    await repository.addEvent(original);
    final fromA = (await repository.getVersionedEventById(original.id))!;
    final fromB = (await independentRepository.getVersionedEventById(
      original.id,
    ))!;

    expect(fromA.revision, 1);
    expect(fromB.revision, 1);
    expect(fromB.event.title, original.title);
    expect(fromB.createdBy, uidA);
    expect(auth.currentUser!.uid, uidA);
    expect(independentAuth.currentUser!.uid, uidB);
  });

  testWidgets('simultaneous independent client updates cannot both win', (
    tester,
  ) async {
    await signIn(_a);
    await signInIndependent(_b);
    final event = _timed(uniqueId('sdk-independent-race'));
    await repository.addEvent(event);

    final first = (await repository.getVersionedEventById(event.id))!;
    final second = (await independentRepository.getVersionedEventById(
      event.id,
    ))!;
    expect(first.revision, 1);
    expect(second.revision, 1);

    // Launch both independent transactions without sequential awaits.
    Future<Object?> attempt(
      FirestoreEventRepository client,
      String title,
      int revision,
    ) async {
      try {
        await client.updateVersionedEvent(
          _timed(event.id, title: title),
          expectedRevision: revision,
        );
        return null;
      } catch (error) {
        return error;
      }
    }

    final outcomes = await Future.wait([
      attempt(repository, 'A simultaneous edit', first.revision),
      attempt(independentRepository, 'B simultaneous edit', second.revision),
    ]);
    // Capture complete diagnostics before asserting. Simultaneous SDK
    // transactions can fail differently from sequential stale-revision
    // attempts, and no rejected write may be mistaken for success.
    final outcomeSummary = [
      for (var i = 0; i < outcomes.length; i++)
        'client ${i == 0 ? 'A' : 'B'}: '
            '${outcomes[i] == null ? 'success' : '${outcomes[i].runtimeType}: ${outcomes[i]}'}',
    ].join(' | ');

    final finalA = (await repository.getVersionedEventById(event.id))!;
    final finalB = (await independentRepository.getVersionedEventById(
      event.id,
    ))!;

    // Printed by Flutter's Chrome integration runner, even when assertions
    // fail. Never log real credentials or tokens.
    // ignore: avoid_print
    print(
      'CONCURRENT_UPDATE_DIAGNOSTICS $outcomeSummary '
      'finalA.revision=${finalA.revision} '
      'finalA.title=${finalA.event.title} '
      'finalB.revision=${finalB.revision} '
      'finalB.title=${finalB.event.title}',
    );

    final successes = outcomes.where((error) => error == null).length;
    expect(
      successes,
      1,
      reason:
          'Expected one successful transaction. $outcomeSummary '
          'final revisions: A=${finalA.revision}, B=${finalB.revision}',
    );

    final failed = outcomes.where((error) => error != null).single!;
    final sdkContention =
        failed is FirebaseException &&
        (failed.code == 'aborted' ||
            failed.code == 'failed-precondition' ||
            failed.code == 'permission-denied');
    expect(
      failed is FirestoreEventConflictException || sdkContention,
      isTrue,
      reason:
          'Unexpected losing transaction error: '
          '${failed.runtimeType}: $failed',
    );
    expect(finalA.revision, 2);
    expect(finalB.revision, 2);
    expect(finalA.event.title, finalB.event.title);
    expect([
      'A simultaneous edit',
      'B simultaneous edit',
    ], contains(finalA.event.title));
  });

  testWidgets('independent B edit rejects A stale delete until refreshed', (
    tester,
  ) async {
    await signIn(_a);
    await signInIndependent(_b);
    final event = _timed(uniqueId('sdk-independent-delete'));
    await repository.addEvent(event);
    final observedByA = (await repository.getVersionedEventById(event.id))!;
    final observedByB = (await independentRepository.getVersionedEventById(
      event.id,
    ))!;

    await independentRepository.updateVersionedEvent(
      _timed(event.id, title: 'B changed the event'),
      expectedRevision: observedByB.revision,
    );
    await expectLater(
      repository.deleteVersionedEvent(
        event.id,
        expectedRevision: observedByA.revision,
      ),
      throwsA(isA<FirestoreEventConflictException>()),
    );
    final latest = (await repository.getVersionedEventById(event.id))!;
    expect(latest.event.title, 'B changed the event');
    expect(latest.revision, 2);
    await repository.deleteVersionedEvent(
      event.id,
      expectedRevision: latest.revision,
    );
    expect(await independentRepository.getEventById(event.id), isNull);
  });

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
