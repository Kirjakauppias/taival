import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/features/auth/data/auth_failure.dart';
import 'package:taival/features/auth/data/firebase_auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';

// Mock-oliot jäljittelevät Firebase SDK:n olioita.
class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

class MockUserCredential extends Mock implements UserCredential {}

void main() {
  late MockFirebaseAuth firebaseAuth;
  late MockUser firebaseUser;
  late MockUserCredential credential;
  late FirebaseAuthRepository repository;

  setUp(() {
    // Jokainen testi saa omat, toisista testeistä
    // riippumattomat mock-olionsa.
    firebaseAuth = MockFirebaseAuth();
    firebaseUser = MockUser();
    credential = MockUserCredential();

    // Annetaan repositorylle mockattu FirebaseAuth.
    repository = FirebaseAuthRepository(firebaseAuth: firebaseAuth);

    // Määritellään testikäyttäjän tiedot.
    when(() => firebaseUser.uid).thenReturn('user-123');
    when(() => firebaseUser.email).thenReturn('test@example.com');
    when(() => firebaseUser.displayName).thenReturn('Test User');
    when(() => firebaseUser.emailVerified).thenReturn(true);

    // Firebase palauttaa kirjautuessa UserCredential-olion,
    // jonka user-kenttä sisältää käyttäjän.
    when(() => credential.user).thenReturn(firebaseUser);
  });

  group('FirebaseAuthRepository', () {
    test('currentUser returns null when signed out', () {
      when(() => firebaseAuth.currentUser).thenReturn(null);

      expect(repository.currentUser, isNull);
    });

    test('currentUser converts Firebase User to AppUser', () {
      when(() => firebaseAuth.currentUser).thenReturn(firebaseUser);

      final user = repository.currentUser;

      expect(user, isA<AppUser>());
      expect(user?.uid, 'user-123');
      expect(user?.email, 'test@example.com');
      expect(user?.displayName, 'Test User');
      expect(user?.isEmailVerified, isTrue);
    });

    test('authStateChanges maps authentication states', () async {
      when(() => firebaseAuth.authStateChanges()).thenAnswer(
        (_) => Stream<User?>.fromIterable([null, firebaseUser, null]),
      );

      final states = await repository.authStateChanges().toList();

      expect(states.length, 3);
      expect(states[0], isNull);
      expect(states[1]?.uid, 'user-123');
      expect(states[2], isNull);
    });

    test('registerWithEmailAndPassword returns AppUser', () async {
      when(
        () => firebaseAuth.createUserWithEmailAndPassword(
          email: 'test@example.com',
          password: 'test-password',
        ),
      ).thenAnswer((_) async => credential);

      final user = await repository.registerWithEmailAndPassword(
        email: 'test@example.com',
        password: 'test-password',
      );

      expect(user.uid, 'user-123');
      expect(user.email, 'test@example.com');

      verify(
        () => firebaseAuth.createUserWithEmailAndPassword(
          email: 'test@example.com',
          password: 'test-password',
        ),
      ).called(1);
    });

    test('signInWithEmailAndPassword returns AppUser', () async {
      when(
        () => firebaseAuth.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'test-password',
        ),
      ).thenAnswer((_) async => credential);

      final user = await repository.signInWithEmailAndPassword(
        email: 'test@example.com',
        password: 'test-password',
      );

      expect(user.uid, 'user-123');
      expect(user.isEmailVerified, isTrue);
    });

    test('sendPasswordResetEmail calls Firebase', () async {
      when(
        () => firebaseAuth.sendPasswordResetEmail(email: 'test@example.com'),
      ).thenAnswer((_) async {});

      await repository.sendPasswordResetEmail(email: 'test@example.com');

      verify(
        () => firebaseAuth.sendPasswordResetEmail(email: 'test@example.com'),
      ).called(1);
    });

    test('signOut calls Firebase', () async {
      when(() => firebaseAuth.signOut()).thenAnswer((_) async {});

      await repository.signOut();

      verify(() => firebaseAuth.signOut()).called(1);
    });

    test('sign-in errors are mapped to AuthFailure', () async {
      when(
        () => firebaseAuth.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'wrong-password',
        ),
      ).thenThrow(FirebaseAuthException(code: 'invalid-credential'));

      await expectLater(
        repository.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'wrong-password',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (error) => error.code,
            'code',
            AuthFailureCode.invalidCredentials,
          ),
        ),
      );
    });

    test('registration errors are mapped to AuthFailure', () async {
      when(
        () => firebaseAuth.createUserWithEmailAndPassword(
          email: 'test@example.com',
          password: 'weak',
        ),
      ).thenThrow(FirebaseAuthException(code: 'weak-password'));

      await expectLater(
        repository.registerWithEmailAndPassword(
          email: 'test@example.com',
          password: 'weak',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (error) => error.code,
            'code',
            AuthFailureCode.weakPassword,
          ),
        ),
      );
    });

    test('missing credential user produces AuthFailure', () async {
      when(() => credential.user).thenReturn(null);

      when(
        () => firebaseAuth.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'test-password',
        ),
      ).thenAnswer((_) async => credential);

      await expectLater(
        repository.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'test-password',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (error) => error.code,
            'code',
            AuthFailureCode.unknown,
          ),
        ),
      );
    });
  });
}
