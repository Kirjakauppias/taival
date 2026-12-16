import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/features/auth/data/auth_failure.dart';
import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/widgets/sign_out_button.dart';

import '../../data/fake_auth_repository.dart';

/// Testikäyttöön tarkoitettu AuthRepository-mock.
class MockAuthRepository extends Mock implements AuthRepository {}

/// Rakentaa uloskirjautumiskomponentin testattavaksi.
Future<void> pumpSignOutButton(
  WidgetTester tester, {
  required AuthRepository repository,
  VoidCallback? onSignedOut,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SignOutButton(
            authRepository: repository,
            onSignedOut: onSignedOut,
          ),
        ),
      ),
    ),
  );
}

/// Avaa uloskirjautumisen vahvistusikkunan.
Future<void> openSignOutDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('sign-out-submit')));

  await tester.pumpAndSettle();
}

/// Vahvistaa uloskirjautumisen.
///
/// Käytetään pump()-metodia, koska varsinainen
/// uloskirjautuminen voi olla vielä kesken.
Future<void> confirmSignOut(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('sign-out-confirm')));

  await tester.pump();
}

void main() {
  group('SignOutButton', () {
    // TESTI 1
    testWidgets('shows sign-out button initially', (tester) async {
      final repository = FakeAuthRepository(
        initialUser: AppUser(uid: 'user-123'),
      );
      addTearDown(repository.dispose);

      await pumpSignOutButton(tester, repository: repository);

      expect(find.byKey(const Key('sign-out-submit')), findsOneWidget);

      expect(find.text('Kirjaudu ulos'), findsOneWidget);

      expect(find.byType(AlertDialog), findsNothing);
    });

    // TESTI 2
    testWidgets('cancel keeps user signed in', (tester) async {
      final repository = FakeAuthRepository(
        initialUser: AppUser(uid: 'user-123'),
      );
      addTearDown(repository.dispose);

      var callbackCalls = 0;

      await pumpSignOutButton(
        tester,
        repository: repository,
        onSignedOut: () => callbackCalls++,
      );

      await openSignOutDialog(tester);

      expect(find.text('Kirjaudutaanko ulos?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sign-out-cancel')));

      await tester.pumpAndSettle();

      // Uloskirjautuminen ei tapahtunut.
      expect(repository.currentUser?.uid, 'user-123');
      expect(callbackCalls, 0);

      expect(find.byKey(const Key('sign-out-submit')), findsOneWidget);
    });

    // TESTI 3
    testWidgets('dialog cannot be dismissed by tapping outside', (
      tester,
    ) async {
      final repository = FakeAuthRepository(
        initialUser: AppUser(uid: 'user-123'),
      );
      addTearDown(repository.dispose);

      await pumpSignOutButton(tester, repository: repository);

      await openSignOutDialog(tester);

      // Painetaan dialogin ulkopuolelle.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      // Dialogi pysyy avoinna.
      expect(find.byType(AlertDialog), findsOneWidget);

      expect(repository.currentUser, isNotNull);
    });

    // TESTI 4
    testWidgets('signs out successfully after confirmation', (tester) async {
      final repository = FakeAuthRepository(
        initialUser: AppUser(uid: 'user-123'),
      );
      addTearDown(repository.dispose);

      var callbackCalls = 0;

      await pumpSignOutButton(
        tester,
        repository: repository,
        onSignedOut: () => callbackCalls++,
      );

      await openSignOutDialog(tester);
      await confirmSignOut(tester);
      await tester.pumpAndSettle();

      // Käyttäjä on kirjattu ulos.
      expect(repository.currentUser, isNull);

      // Callback kutsuttiin kerran.
      expect(callbackCalls, 1);

      expect(find.byKey(const Key('sign-out-success')), findsOneWidget);

      // Painike poistuu onnistuneen uloskirjautumisen jälkeen.
      expect(find.byKey(const Key('sign-out-submit')), findsNothing);
    });

    // TESTI 5
    testWidgets('shows Finnish message for AuthFailure', (tester) async {
      final repository = MockAuthRepository();

      when(() => repository.signOut()).thenAnswer((_) async {
        throw const AuthFailure(AuthFailureCode.networkUnavailable);
      });

      await pumpSignOutButton(tester, repository: repository);

      await openSignOutDialog(tester);
      await confirmSignOut(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Verkkoyhteydessä on ongelma. Yritä uudelleen.'),
        findsOneWidget,
      );

      // Onnistumisilmoitusta ei näytetä.
      expect(find.byKey(const Key('sign-out-success')), findsNothing);

      // Uudelleen yrittäminen on mahdollista.
      expect(find.byKey(const Key('sign-out-submit')), findsOneWidget);
    });

    // TESTI 6
    testWidgets('handles unexpected errors safely', (tester) async {
      final repository = MockAuthRepository();

      when(() => repository.signOut()).thenAnswer((_) async {
        throw StateError('Internal sign-out failure');
      });

      await pumpSignOutButton(tester, repository: repository);

      await openSignOutDialog(tester);
      await confirmSignOut(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Uloskirjautuminen epäonnistui. Yritä uudelleen.'),
        findsOneWidget,
      );

      // Sisäistä virhetekstiä ei näytetä.
      expect(find.textContaining('Internal sign-out failure'), findsNothing);
    });

    // TESTI 7
    testWidgets('prevents duplicate sign-out requests', (tester) async {
      final repository = MockAuthRepository();

      // Uloskirjautuminen valmistuu vasta,
      // kun testi kutsuu complete().
      final pendingSignOut = Completer<void>();

      when(() => repository.signOut()).thenAnswer((_) => pendingSignOut.future);

      await pumpSignOutButton(tester, repository: repository);

      await openSignOutDialog(tester);
      await confirmSignOut(tester);

      // Varmistetaan, että dialogin sulkeutuminen
      // ja uloskirjautumisen aloitus on käsitelty.
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      final button = tester.widget<OutlinedButton>(
        find.byKey(const Key('sign-out-submit')),
      );

      // Painiketta ei voi käyttää kesken pyynnön.
      expect(button.onPressed, isNull);

      verify(() => repository.signOut()).called(1);

      // Valmistetaan keskeneräinen uloskirjautuminen.
      pendingSignOut.complete();

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sign-out-success')), findsOneWidget);
    });

    // TESTI 8
    testWidgets('does not update disposed widget', (tester) async {
      final repository = MockAuthRepository();
      final pendingSignOut = Completer<void>();

      var callbackCalled = false;

      when(() => repository.signOut()).thenAnswer((_) => pendingSignOut.future);

      await pumpSignOutButton(
        tester,
        repository: repository,
        onSignedOut: () => callbackCalled = true,
      );

      await openSignOutDialog(tester);
      await confirmSignOut(tester);

      // Poistetaan SignOutButton widget-puusta.
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));

      // Uloskirjautuminen valmistuu vasta tämän jälkeen.
      pendingSignOut.complete();

      await tester.pump();

      // Poistettu komponentti ei saa kutsua callbackia.
      expect(callbackCalled, isFalse);

      // Eikä aiheuttaa Flutter-poikkeusta.
      expect(tester.takeException(), isNull);
    });
  });
}
