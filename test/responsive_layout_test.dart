import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/app/app.dart';
import 'package:taival/features/auth/models/app_user.dart';

import 'features/auth/data/fake_auth_repository.dart';
import 'features/calendar/presentation/calendar_test_helper.dart';

void main() {
  testWidgets('Mobile layout displays NavigationBar', (
    WidgetTester tester,
  ) async {
    // Simuloidaan mobiilinäytön kokoa.
    await tester.binding.setSurfaceSize(const Size(390, 844));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    // Luodaan testiä varten oma tapahtumatietovarasto.
    final repository = await createSampleRepository();

    // Yksityinen kalenteri näkyy vasta kirjautuneelle käyttäjälle.
    // Käytetään testissä simuloitua istuntoa ilman Firebase-yhteyttä.
    final auth = FakeAuthRepository(
      initialUser: AppUser(uid: 'layout-test-user'),
    );
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      TaivalApp(repository: repository, authRepository: auth),
    );

    // Odotetaan reitittimen ja tapahtumien latautumista.
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Taival'), findsOneWidget);
  });

  testWidgets('Desktop layout displays NavigationRail', (
    WidgetTester tester,
  ) async {
    // Simuloidaan leveää selainikkunaa.
    await tester.binding.setSurfaceSize(const Size(1200, 800));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    // Luodaan testiä varten oma tapahtumatietovarasto.
    final repository = await createSampleRepository();

    // Yksityinen kalenteri näkyy vasta kirjautuneelle käyttäjälle.
    // Käytetään testissä simuloitua istuntoa ilman Firebase-yhteyttä.
    final auth = FakeAuthRepository(
      initialUser: AppUser(uid: 'layout-test-user'),
    );
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      TaivalApp(repository: repository, authRepository: auth),
    );

    // Odotetaan reitittimen ja tapahtumien latautumista.
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Mobile navigation changes displayed content', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    // Luodaan testiä varten oma tapahtumatietovarasto.
    final repository = await createSampleRepository();

    // Yksityinen kalenteri näkyy vasta kirjautuneelle käyttäjälle.
    // Käytetään testissä simuloitua istuntoa ilman Firebase-yhteyttä.
    final auth = FakeAuthRepository(
      initialUser: AppUser(uid: 'layout-test-user'),
    );
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      TaivalApp(repository: repository, authRepository: auth),
    );

    // Odotetaan reitittimen ja tapahtumien latautumista.
    await tester.pumpAndSettle();

    // Aluksi näytetään kalenteri.
    expect(find.text('Kuukausikalenteri'), findsOneWidget);

    // Valitaan Menot.
    await tester.tap(find.text('Menot'));
    await tester.pumpAndSettle();

    expect(find.text('Menot-näkymä rakennetaan myöhemmin.'), findsOneWidget);

    // Tarkistetaan, ettei layout-virheitä syntynyt.
    expect(tester.takeException(), isNull);
  });
}
