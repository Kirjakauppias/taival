import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/app/router/app_router.dart';
import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/controllers/auth_controller.dart';

import 'features/auth/data/fake_auth_repository.dart';
import 'features/calendar/presentation/calendar_test_helper.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  group('Authentication routing', () {
    // TESTI 1
    testWidgets('guest can open login screen', (tester) async {
      final auth = FakeAuthRepository();
      final events = await createSampleRepository();

      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.login,
        authRepository: auth,
        repository: events,
      );

      addTearDown(() async {
        router.dispose();
        await auth.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    });

    // TESTI 2
    testWidgets('login navigates to registration', (tester) async {
      final auth = FakeAuthRepository();

      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.login,
        authRepository: auth,
      );

      addTearDown(() async {
        router.dispose();
        await auth.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      await tester.pumpAndSettle();

      final registerButton = find.text('Luo käyttäjätili');

      await tester.ensureVisible(registerButton);
      await tester.tap(registerButton);
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.register,
      );

      expect(find.byKey(const Key('register-email')), findsOneWidget);
    });

    // TESTI 3
    testWidgets('login navigates to password reset', (tester) async {
      final auth = FakeAuthRepository();

      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.login,
        authRepository: auth,
      );

      addTearDown(() async {
        router.dispose();
        await auth.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      await tester.pumpAndSettle();

      final resetButton = find.text('Unohtuiko salasana?');

      await tester.ensureVisible(resetButton);
      await tester.tap(resetButton);
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.forgotPassword,
      );

      expect(find.byKey(const Key('password-reset-email')), findsOneWidget);
    });

    // TESTI 4
    testWidgets('unavailable auth still allows calendar', (tester) async {
      final events = await createSampleRepository();

      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.login,
        repository: events,
      );

      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      await tester.pumpAndSettle();

      expect(find.text('Kirjautuminen ei ole käytettävissä.'), findsOneWidget);

      await tester.tap(find.text('Siirry kalenteriin'));

      await tester.pumpAndSettle();

      expect(find.text('Kuukausikalenteri'), findsOneWidget);
    });

    // TESTI 5
    testWidgets('successful login navigates to calendar', (tester) async {
      final auth = FakeAuthRepository();
      final events = await createSampleRepository();

      final controller = AuthController(authRepository: auth);

      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.login,
        repository: events,
        authRepository: auth,
        authController: controller,
      );

      addTearDown(() async {
        router.dispose();
        controller.dispose();
        await auth.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('sign-in-email')),
        'test@example.com',
      );

      await tester.enterText(
        find.byKey(const Key('sign-in-password')),
        'salasana123',
      );

      final submit = find.byKey(const Key('sign-in-submit'));

      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(controller.isSignedIn, isTrue);

      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.calendar,
      );

      expect(find.text('Kuukausikalenteri'), findsOneWidget);
    });

    // TESTI 6
    testWidgets('existing session bypasses login screen', (tester) async {
      final auth = FakeAuthRepository(
        initialUser: AppUser(uid: 'user-123', email: 'test@example.com'),
      );

      final events = await createSampleRepository();

      final controller = AuthController(authRepository: auth);

      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.login,
        repository: events,
        authRepository: auth,
        authController: controller,
      );

      addTearDown(() async {
        router.dispose();
        controller.dispose();
        await auth.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      await tester.pumpAndSettle();

      expect(controller.isSignedIn, isTrue);

      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.calendar,
      );

      expect(find.byKey(const Key('sign-in-email')), findsNothing);
    });


    // TESTIT 8–9: hitaasti palautuva kirjautunut istunto.
    // Sama suoja tarvitaan sekä /login- että /register-reitillä.
    for (final accountRoute in [AppRoutes.login, AppRoutes.register]) {
      testWidgets(
        'restored session never shows the account form on $accountRoute',
        (tester) async {
          final changes = StreamController<AppUser?>.broadcast();
          final auth = MockAuthRepository();

          when(
            () => auth.authStateChanges(),
          ).thenAnswer((_) => changes.stream);

          final controller = AuthController(authRepository: auth);
          final events = await createSampleRepository();
          final router = AppRouter.createRouter(
            initialLocation: accountRoute,
            repository: events,
            authRepository: auth,
            authController: controller,
          );

          addTearDown(() async {
            router.dispose();
            controller.dispose();
            await changes.close();
          });

          await tester.pumpWidget(MaterialApp.router(routerConfig: router));
          // Ei pumpAndSettle(): latausindikaattori animoi jatkuvasti.
          await tester.pump();

          expect(controller.isInitializing, isTrue);
          expect(
            find.text('Tarkistetaan kirjautumistilaa...'),
            findsOneWidget,
          );
          expect(find.byKey(const Key('sign-in-email')), findsNothing);
          expect(find.byKey(const Key('register-email')), findsNothing);

          // Firebase palauttaa aiemmin kirjautuneen käyttäjän viiveellä.
          changes.add(
            AppUser(uid: 'restored-user', email: 'test@example.com'),
          );
          await tester.pumpAndSettle();

          expect(controller.isSignedIn, isTrue);
          expect(
            router.routeInformationProvider.value.uri.path,
            AppRoutes.calendar,
          );
          expect(find.text('Kuukausikalenteri'), findsOneWidget);
          expect(find.byKey(const Key('sign-in-email')), findsNothing);
          expect(find.byKey(const Key('register-email')), findsNothing);
        },
      );
    }

    // TESTI 10: kirjautumaton vieras näkee lomakkeen vasta alustuksen jälkeen.
    testWidgets('login form appears after signed-out session resolves', (
      tester,
    ) async {
      final changes = StreamController<AppUser?>.broadcast();
      final auth = MockAuthRepository();

      when(
        () => auth.authStateChanges(),
      ).thenAnswer((_) => changes.stream);

      final controller = AuthController(authRepository: auth);
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.login,
        authRepository: auth,
        authController: controller,
      );

      addTearDown(() async {
        router.dispose();
        controller.dispose();
        await changes.close();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();

      expect(
        find.text('Tarkistetaan kirjautumistilaa...'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('sign-in-email')), findsNothing);

      changes.add(null);
      await tester.pumpAndSettle();

      expect(controller.status, AuthSessionStatus.signedOut);
      expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
      expect(
        find.text('Tarkistetaan kirjautumistilaa...'),
        findsNothing,
      );
    });

    // TESTI 7

    testWidgets('settings login button opens login route', (tester) async {
      final auth = FakeAuthRepository();
      final events = await createSampleRepository();

      final controller = AuthController(authRepository: auth);

      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.settings,
        repository: events,
        authRepository: auth,
        authController: controller,
      );

      addTearDown(() async {
        router.dispose();
        controller.dispose();
        await auth.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      await tester.pumpAndSettle();

      // Siirrytään asetuksista kirjautumisnäkymään.
      await tester.tap(find.byKey(const Key('settings-login')));

      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);

      expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    });
  });
}
