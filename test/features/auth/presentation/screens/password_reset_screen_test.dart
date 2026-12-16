import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/features/auth/data/auth_failure.dart';
import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/presentation/screens/password_reset_screen.dart';

import '../../data/fake_auth_repository.dart';

/// Firebase-yhteyden korvaava mock-repository.
class MockAuthRepository extends Mock implements AuthRepository {}

/// Rakentaa PasswordResetScreen-näkymän testattavaksi.
Future<void> pumpPasswordResetScreen(
  WidgetTester tester, {
  required AuthRepository repository,
  VoidCallback? onSignIn,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: PasswordResetScreen(authRepository: repository, onSignIn: onSignIn),
    ),
  );
}

/// Syöttää sähköpostiosoitteen lomakkeeseen.
Future<void> enterResetEmail(WidgetTester tester, String email) async {
  await tester.enterText(find.byKey(const Key('password-reset-email')), email);
}

/// Lähettää salasanan palautuspyynnön.
Future<void> submitPasswordReset(WidgetTester tester) async {
  final button = find.byKey(const Key('password-reset-submit'));

  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
}

void main() {
  group('PasswordResetScreen', () {
    // TESTI 1
    testWidgets('rejects empty email', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpPasswordResetScreen(tester, repository: repository);

      await submitPasswordReset(tester);

      expect(find.text('Anna sähköpostiosoite.'), findsOneWidget);

      // Repositorylle ei lähetetty palautuspyyntöä.
      expect(repository.lastPasswordResetEmail, isNull);
    });

    // TESTI 2
    testWidgets('rejects invalid email', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpPasswordResetScreen(tester, repository: repository);

      await enterResetEmail(tester, 'virheellinen-osoite');

      await submitPasswordReset(tester);

      expect(find.text('Anna kelvollinen sähköpostiosoite.'), findsOneWidget);

      expect(repository.lastPasswordResetEmail, isNull);
    });

    // TESTI 3
    testWidgets('sends password reset request successfully', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await pumpPasswordResetScreen(tester, repository: repository);

      await enterResetEmail(tester, '  test@example.com  ');

      await submitPasswordReset(tester);
      await tester.pumpAndSettle();

      // Sähköpostiosoitteen välilyönnit poistetaan.
      expect(repository.lastPasswordResetEmail, 'test@example.com');

      // Näytetään neutraali onnistumisilmoitus.
      expect(find.byKey(const Key('password-reset-success')), findsOneWidget);

      expect(find.byKey(const Key('password-reset-error')), findsNothing);
    });

    // TESTI 4
    testWidgets('does not reveal whether account exists', (tester) async {
      final repository = MockAuthRepository();

      // Simuloidaan tuntematonta käyttäjää vastaava virhe.
      when(
        () => repository.sendPasswordResetEmail(email: 'unknown@example.com'),
      ).thenAnswer((_) async {
        throw const AuthFailure(AuthFailureCode.invalidCredentials);
      });

      await pumpPasswordResetScreen(tester, repository: repository);

      await enterResetEmail(tester, 'unknown@example.com');

      await submitPasswordReset(tester);
      await tester.pumpAndSettle();

      // Käyttäjälle ei paljasteta, onko tili olemassa.
      expect(find.byKey(const Key('password-reset-success')), findsOneWidget);

      expect(
        find.text('Sähköposti tai salasana on virheellinen.'),
        findsNothing,
      );
    });

    // TESTI 5
    testWidgets('shows network error in Finnish', (tester) async {
      final repository = MockAuthRepository();

      when(
        () => repository.sendPasswordResetEmail(email: 'test@example.com'),
      ).thenAnswer((_) async {
        throw const AuthFailure(AuthFailureCode.networkUnavailable);
      });

      await pumpPasswordResetScreen(tester, repository: repository);

      await enterResetEmail(tester, 'test@example.com');

      await submitPasswordReset(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Verkkoyhteydessä on ongelma. Yritä uudelleen.'),
        findsOneWidget,
      );

      expect(find.byKey(const Key('password-reset-success')), findsNothing);
    });

    // TESTI 6
    testWidgets('handles unexpected errors safely', (tester) async {
      final repository = MockAuthRepository();

      when(
        () => repository.sendPasswordResetEmail(email: 'test@example.com'),
      ).thenAnswer((_) async {
        throw StateError('Internal test error');
      });

      await pumpPasswordResetScreen(tester, repository: repository);

      await enterResetEmail(tester, 'test@example.com');

      await submitPasswordReset(tester);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Palautuspyynnön käsittely epäonnistui. '
          'Yritä uudelleen.',
        ),
        findsOneWidget,
      );

      // Sisäistä virhetekstiä ei näytetä.
      expect(find.textContaining('Internal test error'), findsNothing);
    });

    // TESTI 7
    testWidgets('prevents duplicate requests while loading', (tester) async {
      final repository = MockAuthRepository();

      // Pyyntö pysyy keskeneräisenä,
      // kunnes testi päättää sen.
      final pendingReset = Completer<void>();

      when(
        () => repository.sendPasswordResetEmail(email: 'test@example.com'),
      ).thenAnswer((_) => pendingReset.future);

      await pumpPasswordResetScreen(tester, repository: repository);

      await enterResetEmail(tester, 'test@example.com');

      await submitPasswordReset(tester);

      // Latausilmaisin näytetään.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Painike on poistettu käytöstä.
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('password-reset-submit')),
      );

      expect(button.onPressed, isNull);

      // Vain yksi repository-kutsu tehtiin.
      verify(
        () => repository.sendPasswordResetEmail(email: 'test@example.com'),
      ).called(1);

      // Valmistetaan keskeneräinen pyyntö.
      pendingReset.complete();

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('password-reset-success')), findsOneWidget);
    });

    // TESTI 8
    testWidgets('calls sign-in callback', (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      var signInCalls = 0;

      await pumpPasswordResetScreen(
        tester,
        repository: repository,
        onSignIn: () {
          signInCalls++;
        },
      );

      final button = find.byKey(const Key('password-reset-sign-in'));

      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();

      expect(signInCalls, 1);
    });

    // TESTI 9
    testWidgets('does not update disposed screen', (tester) async {
      final repository = MockAuthRepository();
      final pendingReset = Completer<void>();

      when(
        () => repository.sendPasswordResetEmail(email: 'test@example.com'),
      ).thenAnswer((_) => pendingReset.future);

      await pumpPasswordResetScreen(tester, repository: repository);

      await enterResetEmail(tester, 'test@example.com');

      await submitPasswordReset(tester);

      // Poistetaan palautusnäkymä widget-puusta.
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));

      // Verkkopyyntö valmistuu vasta tämän jälkeen.
      pendingReset.complete();

      await tester.pump();

      // Poistettua widgetiä ei saa päivittää.
      expect(tester.takeException(), isNull);

      expect(find.byKey(const Key('password-reset-success')), findsNothing);
    });
  });
}
