import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/app/router/app_router.dart';
import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/controllers/auth_controller.dart';
import 'package:taival/features/auth/presentation/screens/settings_screen.dart';

import 'features/auth/data/fake_auth_repository.dart';
import 'features/calendar/presentation/calendar_test_helper.dart';

void main() {
  testWidgets('Signed-in user sees calendar route', (tester) async {
    final auth = FakeAuthRepository(initialUser: AppUser(uid: 'test-user'));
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
      await auth.dispose();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Kuukausikalenteri'), findsOneWidget);
  });

  testWidgets('Signed-in user sees events navigation', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final auth = FakeAuthRepository(initialUser: AppUser(uid: 'test-user'));
    final controller = AuthController(authRepository: auth);
    final router = AppRouter.createRouter(
      initialLocation: AppRoutes.events,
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

    expect(find.text('Menot-näkymä rakennetaan myöhemmin.'), findsOneWidget);
    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(navigationBar.selectedIndex, 1);
  });

  testWidgets('Signed-in navigation updates active route', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final auth = FakeAuthRepository(initialUser: AppUser(uid: 'test-user'));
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
      await auth.dispose();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Asetukset'));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.settings);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.text('Asetukset'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('settings-signed-in')), findsOneWidget);
  });

  testWidgets('Signed-in unknown route shows error page', (tester) async {
    final auth = FakeAuthRepository(initialUser: AppUser(uid: 'test-user'));
    final controller = AuthController(authRepository: auth);
    final events = await createSampleRepository();
    final router = AppRouter.createRouter(
      initialLocation: '/tuntematon',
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

    expect(find.text('Sivua ei löytynyt.'), findsOneWidget);

    await tester.tap(find.text('Takaisin kalenteriin'));
    await tester.pumpAndSettle();

    expect(find.text('Kuukausikalenteri'), findsOneWidget);
  });
}
