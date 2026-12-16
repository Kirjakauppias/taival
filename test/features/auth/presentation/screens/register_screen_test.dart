import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/features/auth/data/auth_failure.dart';
import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/screens/register_screen.dart';

import '../../data/fake_auth_repository.dart';

/// Simuloi AuthRepository-rajapintaa.
class MockAuthRepository extends Mock implements AuthRepository {}

/// Rakentaa RegisterScreen-näkymän testattavaksi.
Future<void> pumpRegisterScreen(
  WidgetTester tester, {
  required AuthRepository repository,
  ValueChanged<AppUser>? onRegistered,
  VoidCallback? onSignIn,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RegisterScreen(
        authRepository: repository,
        onRegistered: onRegistered,
        onSignIn: onSignIn,
      ),
    ),
  );
}

/// Täyttää rekisteröitymislomakkeen.
///
/// Oletusarvoisesti syötetään kelvolliset tiedot.
/// Yksittäistä arvoa voi muuttaa eri testitapauksissa.
Future<void> fillRegistrationForm(
  WidgetTester tester, {
  String email = 'test@example.com',
  String password = 'salasana123',
  String confirmation = 'salasana123',
}) async {
  await tester.enterText(find.byKey(const Key('register-email')), email);

  await tester.enterText(find.byKey(const Key('register-password')), password);

  await tester.enterText(
    find.byKey(const Key('register-confirm-password')),
    confirmation,
  );
}

/// Painaa rekisteröitymispainiketta.
///
/// ensureVisible huolehtii siitä, että painike
/// löytyy myös pienikokoisessa testinäkymässä.
Future<void> submitRegistration(WidgetTester tester) async {
  final button = find.byKey(const Key('register-submit'));

  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
}

void main() {
  group('RegisterScreen', () {
    testWidgets('shows errors for empty fields', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpRegisterScreen(tester, repository: repository);

      await submitRegistration(tester);

      expect(find.text('Anna sähköpostiosoite.'), findsOneWidget);
      expect(find.text('Anna salasana.'), findsOneWidget);
      expect(find.text('Vahvista salasana.'), findsOneWidget);

      expect(repository.currentUser, isNull);
    });

    testWidgets('rejects invalid email', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpRegisterScreen(tester, repository: repository);

      await fillRegistrationForm(tester, email: 'virheellinen');

      await submitRegistration(tester);

      expect(find.text('Anna kelvollinen sähköpostiosoite.'), findsOneWidget);

      expect(repository.currentUser, isNull);
    });

    testWidgets('rejects password shorter than six characters', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpRegisterScreen(tester, repository: repository);

      await fillRegistrationForm(
        tester,
        password: '12345',
        confirmation: '12345',
      );

      await submitRegistration(tester);

      expect(
        find.text('Salasanassa on oltava vähintään 6 merkkiä.'),
        findsOneWidget,
      );

      expect(repository.currentUser, isNull);
    });

    testWidgets('rejects mismatching passwords', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpRegisterScreen(tester, repository: repository);

      await fillRegistrationForm(tester, confirmation: 'erilainensalasana');

      await submitRegistration(tester);

      expect(find.text('Salasanat eivät täsmää.'), findsOneWidget);

      expect(repository.currentUser, isNull);
    });

    testWidgets('registers user successfully', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      AppUser? registeredUser;

      await pumpRegisterScreen(
        tester,
        repository: repository,
        onRegistered: (user) {
          registeredUser = user;
        },
      );

      await fillRegistrationForm(tester, email: '  test@example.com  ');

      await submitRegistration(tester);
      await tester.pumpAndSettle();

      expect(find.text('Käyttäjätili luotiin onnistuneesti.'), findsOneWidget);

      expect(registeredUser, isNotNull);
      expect(registeredUser?.uid, 'fake-user');
      expect(registeredUser?.email, 'test@example.com');

      expect(repository.currentUser, registeredUser);
    });

    testWidgets('shows error when email is already in use', (tester) async {
      final repository = MockAuthRepository();

      when(
        () => repository.registerWithEmailAndPassword(
          email: 'test@example.com',
          password: 'salasana123',
        ),
      ).thenAnswer((_) async {
        throw const AuthFailure(AuthFailureCode.emailAlreadyInUse);
      });

      await pumpRegisterScreen(tester, repository: repository);

      await fillRegistrationForm(tester);
      await submitRegistration(tester);
      await tester.pumpAndSettle();

      expect(find.text('Sähköpostiosoite on jo käytössä.'), findsOneWidget);

      expect(find.byKey(const Key('register-success')), findsNothing);
    });

    testWidgets('toggles visibility of both password fields', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpRegisterScreen(tester, repository: repository);

      final passwordField = find.descendant(
        of: find.byKey(const Key('register-password')),
        matching: find.byType(TextField),
      );

      final confirmationField = find.descendant(
        of: find.byKey(const Key('register-confirm-password')),
        matching: find.byType(TextField),
      );

      // Molemmat salasanat on aluksi piilotettu.
      expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
      expect(tester.widget<TextField>(confirmationField).obscureText, isTrue);

      await tester.tap(find.byTooltip('Näytä salasana'));
      await tester.pump();

      // Molemmat salasanat näytetään.
      expect(tester.widget<TextField>(passwordField).obscureText, isFalse);
      expect(tester.widget<TextField>(confirmationField).obscureText, isFalse);

      await tester.tap(find.byTooltip('Piilota salasana'));
      await tester.pump();

      expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
      expect(tester.widget<TextField>(confirmationField).obscureText, isTrue);
    });

    testWidgets('prevents duplicate registration submissions', (tester) async {
      final repository = MockAuthRepository();
      final pendingRegistration = Completer<AppUser>();

      when(
        () => repository.registerWithEmailAndPassword(
          email: 'test@example.com',
          password: 'salasana123',
        ),
      ).thenAnswer((_) => pendingRegistration.future);

      await pumpRegisterScreen(tester, repository: repository);

      await fillRegistrationForm(tester);
      await submitRegistration(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      final button = tester.widget<FilledButton>(
        find.byKey(const Key('register-submit')),
      );

      // Painike on poistettu käytöstä odotuksen aikana.
      expect(button.onPressed, isNull);

      verify(
        () => repository.registerWithEmailAndPassword(
          email: 'test@example.com',
          password: 'salasana123',
        ),
      ).called(1);

      pendingRegistration.complete(
        AppUser(uid: 'user-123', email: 'test@example.com'),
      );

      await tester.pumpAndSettle();

      expect(find.text('Käyttäjätili luotiin onnistuneesti.'), findsOneWidget);
    });

    testWidgets('calls sign-in callback', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      var signInCalls = 0;

      await pumpRegisterScreen(
        tester,
        repository: repository,
        onSignIn: () {
          signInCalls++;
        },
      );

      final button = find.byKey(const Key('register-sign-in'));

      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();

      expect(signInCalls, 1);
    });

    testWidgets('does not notify after screen is disposed', (tester) async {
      final repository = MockAuthRepository();
      final pendingRegistration = Completer<AppUser>();

      var callbackCalled = false;

      when(
        () => repository.registerWithEmailAndPassword(
          email: 'test@example.com',
          password: 'salasana123',
        ),
      ).thenAnswer((_) => pendingRegistration.future);

      await pumpRegisterScreen(
        tester,
        repository: repository,
        onRegistered: (_) {
          callbackCalled = true;
        },
      );

      await fillRegistrationForm(tester);
      await submitRegistration(tester);

      // Näkymä poistetaan ennen rekisteröinnin valmistumista.
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));

      pendingRegistration.complete(AppUser(uid: 'user-123'));

      await tester.pump();

      expect(callbackCalled, isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}
