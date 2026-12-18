import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/screens/password_reset_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/settings_screen.dart';
import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/events/data/event_repository.dart';
import '../layout/taival_shell.dart';

/// Taival-sovelluksen URL-reitit.
class AppRoutes {
  AppRoutes._();

  static const String calendar = '/calendar';
  static const String events = '/events';
  static const String settings = '/settings';

  // Tunnistautumiseen liittyvät julkiset reitit.
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
}

/// Taivalin keskitetty reititysmääritys.
class AppRouter {
  AppRouter._();

  static GoRouter createRouter({
    String? initialLocation,
    EventRepository? repository,
    AuthRepository? authRepository,
    AuthController? authController,
  }) {
    return GoRouter(
      initialLocation: initialLocation ?? AppRoutes.calendar,

      // Kun AuthController ilmoittaa kirjautumistilan
      // muutoksesta, go_router arvioi uudelleen ohjaukset.
      refreshListenable: authController,

      redirect: (context, state) {
        final isAccountForm =
            state.matchedLocation == AppRoutes.login ||
            state.matchedLocation == AppRoutes.register;

        // Kirjautuneen käyttäjän ei tarvitse avata
        // kirjautumis- tai rekisteröitymislomaketta.
        if (authController?.isSignedIn == true && isAccountForm) {
          return AppRoutes.calendar;
        }

        // Muuten jatketaan pyydetylle reitille.
        return null;
      },

      errorBuilder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Taival')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Sivua ei löytynyt.'),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => context.go(AppRoutes.calendar),
                  child: const Text('Takaisin kalenteriin'),
                ),
              ],
            ),
          ),
        );
      },

      routes: [
        // Sovelluksen juuriosoite.
        GoRoute(path: '/', redirect: (context, state) => AppRoutes.calendar),

        // KIRJAUTUMINEN
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) {
            final auth = authRepository;

            // Firebase ei käytettävissä:
            // ei käynnistetä kirjautumistoimintoja.
            if (auth == null) {
              return const _AuthUnavailablePage();
            }

            // Näkymä kuuntelee istunnon tilaa itse.
            // Pelkkä GoRouter.refreshListenable ei takaa, että
            // saman reitin builder rakennetaan uudelleen.
            return _AuthInitializationGate(
              controller: authController,
              child: SignInScreen(
                authRepository: auth,

                onSignedIn: (_) => context.go(AppRoutes.calendar),

                onRegister: () => context.go(AppRoutes.register),

                onForgotPassword: () => context.go(AppRoutes.forgotPassword),
              ),
            );
          },
        ),

        // REKISTERÖITYMINEN
        GoRoute(
          path: AppRoutes.register,
          builder: (context, state) {
            final auth = authRepository;

            if (auth == null) {
              return const _AuthUnavailablePage();
            }

            // Sama reaktiivinen alustussuoja kuin kirjautumisreitillä.
            return _AuthInitializationGate(
              controller: authController,
              child: RegisterScreen(
                authRepository: auth,

                onRegistered: (_) => context.go(AppRoutes.calendar),

                onSignIn: () => context.go(AppRoutes.login),
              ),
            );
          },
        ),

        // SALASANAN PALAUTUS
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (context, state) {
            final auth = authRepository;

            if (auth == null) {
              return const _AuthUnavailablePage();
            }

            return PasswordResetScreen(
              authRepository: auth,

              onSignIn: () => context.go(AppRoutes.login),
            );
          },
        ),

        // Nykyinen sovellusrunko säilyy ennallaan.
        ShellRoute(
          builder: (context, state, child) {
            return TaivalShell(location: state.uri.path, child: child);
          },
          routes: [
            GoRoute(
              path: AppRoutes.calendar,
              builder: (context, state) {
                return CalendarScreen(repository: repository);
              },
            ),

            GoRoute(
              path: AppRoutes.events,
              builder: (context, state) {
                return const Center(
                  child: Text('Menot-näkymä rakennetaan myöhemmin.'),
                );
              },
            ),

            GoRoute(
              path: AppRoutes.settings,
              builder: (context, state) {
                return SettingsScreen(
                  authController: authController,
                  authRepository: authRepository,

                  onLogin: () {
                    context.go(AppRoutes.login);
                  },

                  onRegister: () {
                    context.go(AppRoutes.register);
                  },
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// Reagoi istunnon muutoksiin myös silloin, kun reitti pysyy samana.
///
/// Näin kirjautumaton käyttäjä pääsee lomakkeeseen heti, kun
/// Firebase on palauttanut kirjautumistilan. Jo kirjautuneen
/// käyttäjän lomake ei ehdi välähtää alustuksen aikana.
class _AuthInitializationGate extends StatelessWidget {
  const _AuthInitializationGate({
    required this.controller,
    required this.child,
  });

  final AuthController? controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final authController = controller;

    // Reititin voidaan luoda myös testeissä ilman istunto-ohjainta.
    if (authController == null) {
      return child;
    }

    return AnimatedBuilder(
      animation: authController,
      child: child,
      builder: (context, child) {
        if (authController.isInitializing) {
          return const _AuthInitializingPage();
        }

        return child!;
      },
    );
  }
}

/// Näytetään kirjautumis- ja rekisteröitymisreiteillä istunnon
/// ensimmäistä tilapäivitystä odotettaessa.
///
/// Vieraskäyttäjän kalenteriin ei kohdisteta latausestoa.
class _AuthInitializingPage extends StatelessWidget {
  const _AuthInitializingPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Taival')),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Tarkistetaan kirjautumistilaa...'),
          ],
        ),
      ),
    );
  }
}

/// Turvallinen varanäkymä, kun tunnistautuminen ei toimi.
class _AuthUnavailablePage extends StatelessWidget {
  const _AuthUnavailablePage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kirjautuminen')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48),

              const SizedBox(height: 16),

              const Text(
                'Kirjautuminen ei ole käytettävissä.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              const Text(
                'Voit edelleen käyttää paikallista kalenteria.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              FilledButton(
                onPressed: () => context.go(AppRoutes.calendar),
                child: const Text('Siirry kalenteriin'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
