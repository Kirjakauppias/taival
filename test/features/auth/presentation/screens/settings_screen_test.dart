import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/controllers/auth_controller.dart';
import 'package:taival/features/auth/presentation/screens/settings_screen.dart';

import '../../data/fake_auth_repository.dart';

void main() {
  group('SettingsScreen', () {
    // TESTI 1
    testWidgets('shows login actions when signed out', (tester) async {
      final repository = FakeAuthRepository();

      final controller = AuthController(authRepository: repository);

      addTearDown(() async {
        controller.dispose();
        await repository.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsScreen(
              authController: controller,
              authRepository: repository,
              onLogin: () {},
              onRegister: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings-signed-out')), findsOneWidget);

      expect(find.byKey(const Key('settings-login')), findsOneWidget);

      expect(find.byKey(const Key('settings-register')), findsOneWidget);
    });

    // TESTI 2
    testWidgets('shows signed-in user email', (tester) async {
      final repository = FakeAuthRepository(
        initialUser: AppUser(uid: 'user-123', email: 'test@example.com'),
      );

      final controller = AuthController(authRepository: repository);

      addTearDown(() async {
        controller.dispose();
        await repository.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsScreen(
              authController: controller,
              authRepository: repository,
              onLogin: () {},
              onRegister: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Sähköposti: test@example.com'), findsOneWidget);

      expect(find.byKey(const Key('sign-out-submit')), findsOneWidget);
    });

    // TESTI 3
    testWidgets('updates UI after sign-out', (tester) async {
      final repository = FakeAuthRepository(
        initialUser: AppUser(uid: 'user-123'),
      );

      final controller = AuthController(authRepository: repository);

      addTearDown(() async {
        controller.dispose();
        await repository.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsScreen(
              authController: controller,
              authRepository: repository,
              onLogin: () {},
              onRegister: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Avataan vahvistusdialogi.
      await tester.tap(find.byKey(const Key('sign-out-submit')));

      await tester.pumpAndSettle();

      // Vahvistetaan uloskirjautuminen.
      await tester.tap(find.byKey(const Key('sign-out-confirm')));

      await tester.pumpAndSettle();

      expect(repository.currentUser, isNull);

      expect(find.byKey(const Key('settings-signed-out')), findsOneWidget);

      expect(find.byKey(const Key('settings-login')), findsOneWidget);
    });

    // TESTI 4
    testWidgets('shows unavailable state without Firebase', (tester) async {
      final controller = AuthController.unavailable();

      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsScreen(
              authController: controller,
              onLogin: () {},
              onRegister: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Kirjautuminen ei ole käytettävissä.'), findsOneWidget);

      expect(find.byKey(const Key('settings-login')), findsNothing);
    });
  });
}
