import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/features/auth/data/auth_failure.dart';
import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/screens/sign_in_screen.dart';

import '../../data/fake_auth_repository.dart';

/// Simuloi AuthRepository-rajapintaa.
/// Mocktail antaa meidän määritellä metodien vastaukset.
class MockAuthRepository extends Mock implements AuthRepository {}

/// Rakentaa kirjautumisnäkymän widget-testejä varten.
Future<void> pumpSignInScreen(
  WidgetTester tester, {
  required AuthRepository repository,
  ValueChanged<AppUser>? onSignedIn,
  VoidCallback? onRegister,
  VoidCallback? onForgotPassword,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: SignInScreen(
        authRepository: repository,
        onSignedIn: onSignedIn,
        onRegister: onRegister,
        onForgotPassword: onForgotPassword,
      ),
    ),
  );
}

void main() {
  group('SignInScreen', () {
    testWidgets('shows validation errors for empty fields', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpSignInScreen(tester, repository: repository);

      // Painetaan kirjautumispainiketta ilman syötteitä.
      await tester.tap(find.byKey(const Key('sign-in-submit')));
      await tester.pump();

      expect(find.text('Anna sähköpostiosoite.'), findsOneWidget);

      expect(find.text('Anna salasana.'), findsOneWidget);

      // Kirjautumista ei tapahtunut.
      expect(repository.currentUser, isNull);
    });

    testWidgets('rejects invalid email address', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpSignInScreen(tester, repository: repository);

      await tester.enterText(
        find.byKey(const Key('sign-in-email')),
        'virheellinen-osoite',
      );

      await tester.enterText(
        find.byKey(const Key('sign-in-password')),
        'salasana123',
      );

      await tester.tap(find.byKey(const Key('sign-in-submit')));
      await tester.pump();

      expect(find.text('Anna kelvollinen sähköpostiosoite.'), findsOneWidget);

      expect(repository.currentUser, isNull);
    });

    testWidgets('signs in and returns AppUser', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      AppUser? signedInUser;

      await pumpSignInScreen(
        tester,
        repository: repository,
        onSignedIn: (user) {
          signedInUser = user;
        },
      );

      // Sähköpostin ympärillä on tarkoituksella välilyöntejä.
      await tester.enterText(
        find.byKey(const Key('sign-in-email')),
        '  test@example.com  ',
      );

      await tester.enterText(
        find.byKey(const Key('sign-in-password')),
        'salasana123',
      );

      await tester.tap(find.byKey(const Key('sign-in-submit')));

      await tester.pumpAndSettle();

      // Onnistuneesta kirjautumisesta ilmoitetaan.
      expect(find.text('Kirjautuminen onnistui.'), findsOneWidget);

      // Callback saa kirjautuneen käyttäjän.
      expect(signedInUser, isNotNull);
      expect(signedInUser?.uid, 'fake-user');

      // Sähköpostin ympärillä olevat välilyönnit poistetaan.
      expect(signedInUser?.email, 'test@example.com');

      expect(repository.currentUser, signedInUser);
    });

    testWidgets('toggles password visibility', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpSignInScreen(tester, repository: repository);

      // Etsitään salasanakentän sisällä oleva TextField.
      final passwordTextField = find.descendant(
        of: find.byKey(const Key('sign-in-password')),
        matching: find.byType(TextField),
      );

      // Salasana on oletusarvoisesti piilotettu.
      expect(tester.widget<TextField>(passwordTextField).obscureText, isTrue);

      // Painetaan salasanan näkyvyyskuvaketta.
      await tester.tap(find.byTooltip('Näytä salasana'));
      await tester.pump();

      // Salasanan pitäisi nyt näkyä.
      expect(tester.widget<TextField>(passwordTextField).obscureText, isFalse);

      // Piilotetaan salasana uudelleen.
      await tester.tap(find.byTooltip('Piilota salasana'));
      await tester.pump();

      // Salasanan pitäisi olla jälleen piilotettu.
      expect(tester.widget<TextField>(passwordTextField).obscureText, isTrue);
    });

    testWidgets('shows Finnish message for authentication failure', (
      tester,
    ) async {
      final repository = MockAuthRepository();

      // Määritellään kirjautuminen epäonnistumaan.
      when(
        () => repository.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'vaarasalasana',
        ),
      ).thenAnswer((_) async {
        throw const AuthFailure(AuthFailureCode.invalidCredentials);
      });

      await pumpSignInScreen(tester, repository: repository);

      await tester.enterText(
        find.byKey(const Key('sign-in-email')),
        'test@example.com',
      );

      await tester.enterText(
        find.byKey(const Key('sign-in-password')),
        'vaarasalasana',
      );

      await tester.tap(find.byKey(const Key('sign-in-submit')));

      await tester.pumpAndSettle();

      expect(
        find.text('Sähköposti tai salasana on virheellinen.'),
        findsOneWidget,
      );

      // Käyttöliittymä ei näytä Firebase-virhekoodia.
      expect(find.textContaining('invalid-credential'), findsNothing);
    });

    testWidgets('prevents duplicate submissions while loading', (tester) async {
      final repository = MockAuthRepository();

      // Completerillä hallitaan sitä, milloin kirjautuminen
      // valmistuu. Tällä simuloidaan hidasta verkkopyyntöä.
      final pendingSignIn = Completer<AppUser>();

      when(
        () => repository.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'salasana123',
        ),
      ).thenAnswer((_) => pendingSignIn.future);

      await pumpSignInScreen(tester, repository: repository);

      await tester.enterText(
        find.byKey(const Key('sign-in-email')),
        'test@example.com',
      );

      await tester.enterText(
        find.byKey(const Key('sign-in-password')),
        'salasana123',
      );

      await tester.tap(find.byKey(const Key('sign-in-submit')));
      await tester.pump();

      // Kirjautuminen on edelleen kesken.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Painikkeen on oltava pois käytöstä.
      final submitButton = tester.widget<FilledButton>(
        find.byKey(const Key('sign-in-submit')),
      );

      expect(submitButton.onPressed, isNull);

      // Klikataan uudelleen. Uutta pyyntöä ei saa syntyä.
      await tester.tap(find.byKey(const Key('sign-in-submit')));
      await tester.pump();

      verify(
        () => repository.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'salasana123',
        ),
      ).called(1);

      // Päätetään odottava kirjautuminen.
      pendingSignIn.complete(
        AppUser(uid: 'user-123', email: 'test@example.com'),
      );

      await tester.pumpAndSettle();

      expect(find.text('Kirjautuminen onnistui.'), findsOneWidget);
    });

    testWidgets('does not notify after screen is disposed', (tester) async {
      final repository = MockAuthRepository();
      final pendingSignIn = Completer<AppUser>();

      var callbackCalled = false;

      when(
        () => repository.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'salasana123',
        ),
      ).thenAnswer((_) => pendingSignIn.future);

      await pumpSignInScreen(
        tester,
        repository: repository,
        onSignedIn: (_) {
          callbackCalled = true;
        },
      );

      await tester.enterText(
        find.byKey(const Key('sign-in-email')),
        'test@example.com',
      );

      await tester.enterText(
        find.byKey(const Key('sign-in-password')),
        'salasana123',
      );

      await tester.tap(find.byKey(const Key('sign-in-submit')));
      await tester.pump();

      // Poistetaan SignInScreen widget-puusta.
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));

      // Verkkopyyntö valmistuu vasta näkymän poistuttua.
      pendingSignIn.complete(AppUser(uid: 'user-123'));

      await tester.pump();

      // Poistettu näkymä ei saa käynnistää navigointia.
      expect(callbackCalled, isFalse);

      expect(tester.takeException(), isNull);
    });

    testWidgets('calls registration and password reset callbacks', (
      tester,
    ) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      var registerCalls = 0;
      var resetCalls = 0;

      await pumpSignInScreen(
        tester,
        repository: repository,
        onRegister: () => registerCalls++,
        onForgotPassword: () => resetCalls++,
      );

      final registerButton = find.text('Luo käyttäjätili');
      final resetButton = find.text('Unohtuiko salasana?');

      await tester.ensureVisible(registerButton);
      await tester.tap(registerButton);
      await tester.pump();

      expect(registerCalls, 1);

      await tester.ensureVisible(resetButton);
      await tester.tap(resetButton);
      await tester.pump();

      expect(resetCalls, 1);
    });
  });
}
