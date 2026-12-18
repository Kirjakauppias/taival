import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/controllers/auth_controller.dart';

import '../../data/fake_auth_repository.dart';

/// Simuloitu repository poikkeustilanteita varten.
class MockAuthRepository extends Mock implements AuthRepository {}

/// Antaa asynkronisille stream-tapahtumille aikaa välittyä.
Future<void> flushAuthEvents() async {
  await Future<void>.delayed(Duration.zero);
}

void main() {
  group('AuthController', () {
    // TESTI 1
    test('initializes and resolves signed-out state', () async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      final controller = AuthController(authRepository: repository);
      addTearDown(controller.dispose);

      // Alussa odotetaan streamin ensimmäistä tapahtumaa.
      expect(controller.status, AuthSessionStatus.initializing);

      expect(controller.isInitializing, isTrue);
      expect(controller.user, isNull);

      await flushAuthEvents();

      expect(controller.status, AuthSessionStatus.signedOut);

      expect(controller.isSignedIn, isFalse);
      expect(controller.errorMessage, isNull);
    });

    // TESTI 2
    test('restores an existing signed-in session', () async {
      final user = AppUser(uid: 'user-123', email: 'test@example.com');

      final repository = FakeAuthRepository(initialUser: user);
      addTearDown(repository.dispose);

      final controller = AuthController(authRepository: repository);
      addTearDown(controller.dispose);

      await flushAuthEvents();

      expect(controller.status, AuthSessionStatus.signedIn);

      expect(controller.user, user);
      expect(controller.isSignedIn, isTrue);
    });

    // TESTI 3
    test('reacts to sign-in and sign-out changes', () async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      final controller = AuthController(authRepository: repository);
      addTearDown(controller.dispose);

      final observedStates = <AuthSessionStatus>[];

      controller.addListener(() {
        observedStates.add(controller.status);
      });

      await flushAuthEvents();

      await repository.signInWithEmailAndPassword(
        email: 'test@example.com',
        password: 'test-password',
      );

      await flushAuthEvents();

      expect(controller.isSignedIn, isTrue);
      expect(controller.user?.email, 'test@example.com');

      await repository.signOut();

      await flushAuthEvents();

      expect(controller.isSignedIn, isFalse);
      expect(controller.user, isNull);

      expect(observedStates, [
        AuthSessionStatus.signedOut,
        AuthSessionStatus.signedIn,
        AuthSessionStatus.signedOut,
      ]);
    });

    // TESTI 4
    test('supports Firebase-unavailable state', () {
      final controller = AuthController.unavailable();
      addTearDown(controller.dispose);

      expect(controller.status, AuthSessionStatus.unavailable);

      expect(controller.isAvailable, isFalse);
      expect(controller.isSignedIn, isFalse);
      expect(controller.user, isNull);
    });

    // TESTI 5
    test('does not notify for identical user state', () async {
      final user = AppUser(uid: 'fake-user', email: 'test@example.com');

      final repository = FakeAuthRepository(initialUser: user);
      addTearDown(repository.dispose);

      final controller = AuthController(authRepository: repository);
      addTearDown(controller.dispose);

      await flushAuthEvents();

      var notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      // FakeRepository muodostaa samat tiedot sisältävän
      // uuden AppUser-olion.
      await repository.signInWithEmailAndPassword(
        email: 'test@example.com',
        password: 'test-password',
      );

      await flushAuthEvents();

      // Sama tila ei aiheuta ylimääräistä ilmoitusta.
      expect(notifications, 0);
      expect(controller.isSignedIn, isTrue);
    });

    // TESTI 6
    test('handles stream errors and recovers', () async {
      final events = StreamController<AppUser?>.broadcast();

      final repository = MockAuthRepository();

      when(
        () => repository.authStateChanges(),
      ).thenAnswer((_) => events.stream);

      final controller = AuthController(authRepository: repository);

      addTearDown(() async {
        controller.dispose();
        await events.close();
      });

      // Simuloidaan streamin virhe.
      events.addError(StateError('Internal token error'));

      await flushAuthEvents();

      expect(controller.status, AuthSessionStatus.error);

      expect(controller.user, isNull);

      expect(
        controller.errorMessage,
        'Kirjautumistilan seuranta epäonnistui. '
        'Yritä uudelleen.',
      );

      // Sisäistä virhetekstiä ei näytetä.
      expect(controller.errorMessage, isNot(contains('Internal token error')));

      // Stream voi toipua myöhemmällä tapahtumalla.
      final user = AppUser(uid: 'user-123');

      events.add(user);

      await flushAuthEvents();

      expect(controller.status, AuthSessionStatus.signedIn);

      expect(controller.user, user);
      expect(controller.errorMessage, isNull);
    });

    // TESTI 7
    test('can retry after stream error', () async {
      final events = StreamController<AppUser?>.broadcast();
      final repository = MockAuthRepository();

      when(
        () => repository.authStateChanges(),
      ).thenAnswer((_) => events.stream);

      final controller = AuthController(authRepository: repository);

      addTearDown(() async {
        controller.dispose();
        await events.close();
      });

      events.addError(StateError('Network failure'));

      await flushAuthEvents();

      expect(controller.status, AuthSessionStatus.error);

      // Aloitetaan kuuntelu uudelleen.
      await controller.retry();

      expect(controller.status, AuthSessionStatus.initializing);

      // Uusi stream lähettää kirjautumattoman tilan.
      events.add(null);

      await flushAuthEvents();

      expect(controller.status, AuthSessionStatus.signedOut);

      // Repositoryn stream-metodia kutsuttiin kahdesti.
      verify(() => repository.authStateChanges()).called(2);
    });

    // TESTI 8
    test('does not notify after disposal', () async {
      final events = StreamController<AppUser?>.broadcast();
      final repository = MockAuthRepository();

      when(
        () => repository.authStateChanges(),
      ).thenAnswer((_) => events.stream);

      final controller = AuthController(authRepository: repository);

      addTearDown(events.close);

      var notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      // Ohjain poistetaan ennen seuraavaa stream-tapahtumaa.
      controller.dispose();

      events.add(AppUser(uid: 'user-123'));

      await flushAuthEvents();

      expect(notifications, 0);
      expect(controller.status, AuthSessionStatus.initializing);
    });

    // TESTI 9
    test('handles synchronous stream setup error', () async {
      final events = StreamController<AppUser?>.broadcast();
      final repository = MockAuthRepository();

      var attempts = 0;

      when(() => repository.authStateChanges()).thenAnswer((_) {
        attempts++;

        if (attempts == 1) {
          throw StateError('Stream initialization failed');
        }

        return events.stream;
      });

      final controller = AuthController(authRepository: repository);

      addTearDown(() async {
        controller.dispose();
        await events.close();
      });

      // Ensimmäinen yritys epäonnistui.
      expect(controller.status, AuthSessionStatus.error);

      await controller.retry();

      expect(controller.status, AuthSessionStatus.initializing);

      events.add(null);

      await flushAuthEvents();

      expect(controller.status, AuthSessionStatus.signedOut);

      expect(attempts, 2);
    });
  });
}
