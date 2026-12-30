import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taival/app/app.dart';
import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';
import 'package:taival/features/auth/presentation/auth_session_scope.dart';
import 'package:taival/features/auth/presentation/controllers/auth_controller.dart';
import 'package:taival/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:taival/features/calendar/presentation/calendar_screen.dart';
import 'package:taival/features/events/data/calendar_event_codec.dart';

import '../../calendar/presentation/calendar_test_helper.dart';
import '../data/fake_auth_repository.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  group('TaivalApp authentication integration', () {
    testWidgets('signed-out session exposes login, not calendar', (
      tester,
    ) async {
      final eventRepository = await createSampleRepository();
      final authRepository = FakeAuthRepository();

      addTearDown(authRepository.dispose);

      await tester.pumpWidget(
        TaivalApp(repository: eventRepository, authRepository: authRepository),
      );

      await tester.pumpAndSettle();

      final context = tester.element(find.byType(SignInScreen));

      final controller = AuthSessionScope.of(context);

      expect(controller.status, AuthSessionStatus.signedOut);
      expect(controller.isSignedIn, isFalse);

      // Yksityinen kalenteri ei näy ilman vahvistettua istuntoa.
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(CalendarScreen), findsNothing);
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

      // Uloskirjautuminen sulkee kalenterin heti.
      expect(find.byType(CalendarScreen), findsNothing);
      expect(find.byType(SignInScreen), findsOneWidget);
    });

    testWidgets('keeps event data unchanged across sign-in and sign-out', (
      tester,
    ) async {
      final eventRepository = await createSampleRepository();
      final authRepository = FakeAuthRepository();
      addTearDown(authRepository.dispose);

      // Luetaan kaikki testitapahtumat samasta paikallisesta tietovarastosta.
      final rangeStart = DateTime(2026, 1, 1);
      final rangeEnd = DateTime(2027, 1, 1);
      final initialEvents = await eventRepository.getEventsInRange(
        rangeStart,
        rangeEnd,
      );
      final initialSnapshot = initialEvents
          .map(CalendarEventCodec.toJson)
          .toList();

      // Varmistetaan, ettei verrata vahingossa kahta tyhjää listaa.
      expect(initialSnapshot, isNotEmpty);

      await tester.pumpWidget(
        TaivalApp(repository: eventRepository, authRepository: authRepository),
      );
      await tester.pumpAndSettle();

      await authRepository.signInWithEmailAndPassword(
        email: 'test@example.com',
        password: 'test-password',
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(CalendarScreen));
      final controller = AuthSessionScope.of(context);
      expect(controller.isSignedIn, isTrue);

      // Verrataan kaikkia tallennettuja kenttiä (tunniste, ajat,
      // otsikko, kuvaus, kategoria ja koko päivän -tieto).
      final signedInEvents = await eventRepository.getEventsInRange(
        rangeStart,
        rangeEnd,
      );
      expect(
        signedInEvents.map(CalendarEventCodec.toJson).toList(),
        equals(initialSnapshot),
      );

      await authRepository.signOut();
      await tester.pumpAndSettle();

      expect(controller.status, AuthSessionStatus.signedOut);
      expect(find.byType(CalendarScreen), findsNothing);
      expect(find.byType(SignInScreen), findsOneWidget);

      final signedOutEvents = await eventRepository.getEventsInRange(
        rangeStart,
        rangeEnd,
      );
      expect(
        signedOutEvents.map(CalendarEventCodec.toJson).toList(),
        equals(initialSnapshot),
      );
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

      final context = tester.element(find.byType(MaterialApp));

      final controller = AuthSessionScope.of(context);

      expect(controller.status, AuthSessionStatus.unavailable);

      verifyNever(() => authRepository.authStateChanges());

      expect(
        find.textContaining('Firebase ei ole käytettävissä'),
        findsOneWidget,
      );

      expect(find.byType(CalendarScreen), findsNothing);
    });
  });
}
