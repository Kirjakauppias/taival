import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/app/router/app_router.dart';
import 'features/calendar/presentation/calendar_test_helper.dart';
import 'package:taival/features/auth/presentation/screens/settings_screen.dart';

void main() {
  testWidgets('Calendar route displays the calendar screen', (
    WidgetTester tester,
  ) async {
    // Luodaan erillinen muistipohjainen tietovarasto.
    final repository = await createSampleRepository();

    // Annetaan tietovarasto reitittimelle.
    final router = AppRouter.createRouter(
      initialLocation: AppRoutes.calendar,
      repository: repository,
    );

    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await tester.pumpAndSettle();

    expect(find.text('Kuukausikalenteri'), findsOneWidget);
  });

  testWidgets('Events route displays events and selects navigation', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    final router = AppRouter.createRouter(initialLocation: AppRoutes.events);

    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await tester.pumpAndSettle();

    expect(find.text('Menot-näkymä rakennetaan myöhemmin.'), findsOneWidget);

    // Menot on toinen navigointikohde.
    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 1);
  });

  testWidgets('Navigation updates the active route', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    // Luodaan erillinen muistipohjainen tietovarasto.
    final repository = await createSampleRepository();
    // Annetaan tietovarasto reitittimelle.
    final router = AppRouter.createRouter(
      initialLocation: AppRoutes.calendar,
      repository: repository,
    );

    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await tester.pumpAndSettle();

    // Siirrytään asetuksiin.
    await tester.tap(find.text('Asetukset'));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.settings);

    // SettingsScreen on avattu.
    expect(find.byType(SettingsScreen), findsOneWidget);

    // Otsikko löytyy nimenomaan SettingsScreen-widgetin sisältä.
    expect(
      find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.text('Asetukset'),
      ),
      findsOneWidget,
    );

    // Tarkistetaan, että oikea asetussivu avautui.

    expect(find.text('Kirjautuminen ei ole käytettävissä.'), findsOneWidget);
  });

  testWidgets('Unknown route displays error page', (WidgetTester tester) async {
    // Luodaan erillinen muistipohjainen tietovarasto.
    final repository = await createSampleRepository();
    final router = AppRouter.createRouter(
      initialLocation: '/tuntematon',
      repository: repository,
    );

    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await tester.pumpAndSettle();

    expect(find.text('Sivua ei löytynyt.'), findsOneWidget);

    // Virhesivulta pääsee takaisin kalenteriin.
    await tester.tap(find.text('Takaisin kalenteriin'));
    await tester.pumpAndSettle();

    expect(find.text('Kuukausikalenteri'), findsOneWidget);
  });
}
