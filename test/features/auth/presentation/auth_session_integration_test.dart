import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/app/app.dart';
import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/auth_session_scope.dart';
import 'package:taival/features/auth/presentation/controllers/auth_controller.dart';
import 'package:taival/features/calendar/presentation/calendar_screen.dart';

import '../../calendar/presentation/calendar_test_helper.dart';
import '../data/fake_auth_repository.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  group('TaivalApp authentication integration', () {
    testWidgets('exposes signed-out session to the calendar', (tester) async {
      final eventRepository = await createSampleRepository();
      final authRepository = FakeAuthRepository();

      addTearDown(authRepository.dispose);

      await tester.pumpWidget(
        TaivalApp(repository: eventRepository, authRepository: authRepository),
      );

      await tester.pumpAndSettle();

      final context = tester.element(find.byType(CalendarScreen));

      final controller = AuthSessionScope.of(context);

      expect(controller.status, AuthSessionStatus.signedOut);

      expect(controller.isSignedIn, isFalse);

      // Kalenteri toimii kirjautumattomana.
      expect(find.text('Kuukausikalenteri'), findsOneWidget);
    });

    testWidgets('responds to authentication changes', (tester) async {
      final eventRepository = await createSampleRepository();

      final authRepository = FakeAuthRepository(
        initialUser: AppUser(uid: 'user-123', email: 'test@example.com'),
      );

      addTearDown(authRepository.dispose);

      await tester.pumpWidget(
        TaivalApp(repository: eventRepository, authRepository: authRepository),
      );

      await tester.pumpAndSettle();

      final context = tester.element(find.byType(CalendarScreen));

      final controller = AuthSessionScope.of(context);

      // Aluksi käyttäjä on kirjautunut.
      expect(controller.isSignedIn, isTrue);
      expect(controller.user?.uid, 'user-123');

      // Simuloidaan uloskirjautuminen.
      await authRepository.signOut();

      await tester.pumpAndSettle();

      expect(controller.status, AuthSessionStatus.signedOut);

      // Kalenteri säilyy käytettävissä.
      expect(find.text('Kuukausikalenteri'), findsOneWidget);
    });

    testWidgets('does not use auth repository when Firebase is unavailable', (
      tester,
    ) async {
      final eventRepository = await createSampleRepository();
      final authRepository = MockAuthRepository();

      await tester.pumpWidget(
        TaivalApp(
          repository: eventRepository,
          authRepository: authRepository,
          firebaseAvailable: false,
        ),
      );

      await tester.pumpAndSettle();

      final context = tester.element(find.byType(CalendarScreen));

      final controller = AuthSessionScope.of(context);

      expect(controller.status, AuthSessionStatus.unavailable);

      verifyNever(() => authRepository.authStateChanges());

      expect(
        find.textContaining('Firebase ei ole käytettävissä'),
        findsOneWidget,
      );

      expect(find.text('Kuukausikalenteri'), findsOneWidget);
    });
  });
}
