import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/app/app.dart';
import 'package:taival/features/auth/models/app_user.dart';

import 'features/auth/data/fake_auth_repository.dart';
import 'features/calendar/presentation/calendar_test_helper.dart';

void main() {
  testWidgets('Taival initially displays private login to signed-out user', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    final events = await createSampleRepository();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      TaivalApp(repository: events, authRepository: auth),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    expect(find.text('Kuukausikalenteri'), findsNothing);
    expect(find.text('Luo käyttäjätili'), findsNothing);
  });

  testWidgets('Taival displays calendar to signed-in user', (tester) async {
    final auth = FakeAuthRepository(
      initialUser: AppUser(uid: 'approved-test-user'),
    );
    final events = await createSampleRepository();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      TaivalApp(repository: events, authRepository: auth),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Kuukausikalenteri'), findsOneWidget);
  });
}
