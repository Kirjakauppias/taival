import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/app/router/app_router.dart';
import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/controllers/auth_controller.dart';
import 'package:taival/features/auth/presentation/screens/settings_screen.dart';

import 'features/auth/data/fake_auth_repository.dart';
import 'features/calendar/presentation/calendar_test_helper.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  group('Private calendar authentication routing', () {
    for (final protectedPath in [
      '/',
      AppRoutes.calendar,
      AppRoutes.events,
      AppRoutes.settings,
      '/unknown-path',
    ]) {
      testWidgets('signed-out visitor cannot open $protectedPath', (
        tester,
      ) async {
        final auth = FakeAuthRepository();
        final controller = AuthController(authRepository: auth);
        final events = await createSampleRepository();
        final router = AppRouter.createRouter(
          initialLocation: protectedPath,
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

        expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
        expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
        expect(find.text('Kuukausikalenteri'), findsNothing);
        expect(find.byType(SettingsScreen), findsNothing);
        expect(find.text('Menot-näkymä rakennetaan myöhemmin.'), findsNothing);
      });
    }

    testWidgets('direct registration URL redirects to login without sign-up', (
      tester,
    ) async {
      final auth = FakeAuthRepository();
      final controller = AuthController(authRepository: auth);
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.register,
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

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
      expect(find.byKey(const Key('register-email')), findsNothing);
      expect(find.text('Luo käyttäjätili'), findsNothing);
      expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    });

    testWidgets('login exposes recovery, not registration', (tester) async {
      final auth = FakeAuthRepository();
      final controller = AuthController(authRepository: auth);
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.login,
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

      expect(find.text('Luo käyttäjätili'), findsNothing);
      await tester.tap(find.text('Unohtuiko salasana?'));
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.forgotPassword,
      );
      expect(find.byKey(const Key('password-reset-email')), findsOneWidget);
    });

    testWidgets('password recovery stays accessible without sign-in', (
      tester,
    ) async {
      final auth = FakeAuthRepository();
      final controller = AuthController(authRepository: auth);
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.forgotPassword,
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

      expect(find.byKey(const Key('password-reset-email')), findsOneWidget);
      expect(find.text('Kuukausikalenteri'), findsNothing);
    });

    for (final protectedPath in [
      AppRoutes.calendar,
      AppRoutes.events,
      AppRoutes.settings,
    ]) {
      testWidgets('signed-in user can open $protectedPath', (tester) async {
        final auth = FakeAuthRepository(
          initialUser: AppUser(uid: 'approved-test-user'),
        );
        final controller = AuthController(authRepository: auth);
        final events = await createSampleRepository();
        final router = AppRouter.createRouter(
          initialLocation: protectedPath,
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

        expect(router.routeInformationProvider.value.uri.path, protectedPath);
        expect(controller.isSignedIn, isTrue);
        expect(find.byKey(const Key('sign-in-email')), findsNothing);

        if (protectedPath == AppRoutes.calendar) {
          expect(find.text('Kuukausikalenteri'), findsOneWidget);
        } else if (protectedPath == AppRoutes.events) {
          expect(
            find.text('Menot-näkymä rakennetaan myöhemmin.'),
            findsOneWidget,
          );
        } else {
          expect(find.byType(SettingsScreen), findsOneWidget);
          expect(find.byKey(const Key('settings-signed-in')), findsOneWidget);
        }
      });
    }

    testWidgets('authenticated user cannot open registration', (tester) async {
      final auth = FakeAuthRepository(
        initialUser: AppUser(uid: 'approved-test-user'),
      );
      final controller = AuthController(authRepository: auth);
      final events = await createSampleRepository();
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.register,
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

      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.calendar,
      );
      expect(find.byKey(const Key('register-email')), findsNothing);
    });

    testWidgets('successful login restores protected target route', (
      tester,
    ) async {
      final auth = FakeAuthRepository();
      final controller = AuthController(authRepository: auth);
      final events = await createSampleRepository();
      final router = AppRouter.createRouter(
        initialLocation: Uri(
          path: AppRoutes.login,
          queryParameters: {'from': AppRoutes.events},
        ).toString(),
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
        'test-password',
      );
      await tester.tap(find.byKey(const Key('sign-in-submit')));
      await tester.pumpAndSettle();

      expect(controller.isSignedIn, isTrue);
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.events);
      expect(find.text('Menot-näkymä rakennetaan myöhemmin.'), findsOneWidget);
    });

    testWidgets('signed-out after sign-out cannot see settings', (
      tester,
    ) async {
      final auth = FakeAuthRepository(
        initialUser: AppUser(uid: 'approved-test-user'),
      );
      final controller = AuthController(authRepository: auth);
      final events = await createSampleRepository();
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

      expect(find.byType(SettingsScreen), findsOneWidget);
      await auth.signOut();
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    });

    testWidgets('initializing a protected route does not expose calendar', (
      tester,
    ) async {
      final changes = StreamController<AppUser?>.broadcast();
      final auth = MockAuthRepository();
      when(() => auth.authStateChanges()).thenAnswer((_) => changes.stream);
      final controller = AuthController(authRepository: auth);
      final events = await createSampleRepository();
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.calendar,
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
      await tester.pump();

      expect(controller.isInitializing, isTrue);
      expect(find.text('Tarkistetaan kirjautumistilaa...'), findsOneWidget);
      expect(find.text('Kuukausikalenteri'), findsNothing);

      changes.add(null);
      await tester.pumpAndSettle();

      expect(controller.status, AuthSessionStatus.signedOut);
      expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
      expect(find.text('Kuukausikalenteri'), findsNothing);
    });

    testWidgets('restored session opens original settings deep link', (
      tester,
    ) async {
      final changes = StreamController<AppUser?>.broadcast();
      final auth = MockAuthRepository();
      when(() => auth.authStateChanges()).thenAnswer((_) => changes.stream);
      final controller = AuthController(authRepository: auth);
      final events = await createSampleRepository();
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.settings,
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
      await tester.pump();

      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.byKey(const Key('register-email')), findsNothing);

      changes.add(AppUser(uid: 'approved-test-user'));
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.settings,
      );
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('Firebase unavailable cannot unlock protected routes', (
      tester,
    ) async {
      final events = await createSampleRepository();
      final controller = AuthController.unavailable();
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.calendar,
        repository: events,
        authController: controller,
      );

      addTearDown(() {
        router.dispose();
        controller.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
      expect(
        find.textContaining('Firebase ei ole käytettävissä'),
        findsOneWidget,
      );
      expect(find.text('Kuukausikalenteri'), findsNothing);
      expect(find.text('Siirry kalenteriin'), findsNothing);
    });

    testWidgets('auth stream error blocks calendar and offers retry', (
      tester,
    ) async {
      final changes = StreamController<AppUser?>.broadcast();
      final auth = MockAuthRepository();
      when(() => auth.authStateChanges()).thenAnswer((_) => changes.stream);
      final controller = AuthController(authRepository: auth);
      final events = await createSampleRepository();
      final router = AppRouter.createRouter(
        initialLocation: AppRoutes.calendar,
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
      await tester.pump();

      changes.addError(StateError('internal token error'));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
      expect(find.byKey(const Key('auth-session-retry')), findsOneWidget);
      expect(find.text('Kuukausikalenteri'), findsNothing);
    });
  });
}
