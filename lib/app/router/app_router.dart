import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/calendar/data/calendar_access_verifier.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/screens/password_reset_screen.dart';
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
  // Vanha reitti säilytetään vain turvallista uudelleenohjausta varten.
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
}

/// Taivalin keskitetty reititysmääritys.
class AppRouter {
  AppRouter._();

  static GoRouter createRouter({
    String? initialLocation,
    EventRepository? repository,
    CalendarAccessVerifier? accessVerifier,
    AuthRepository? authRepository,
    AuthController? authController,
  }) {
    return GoRouter(
      // Kirjautumaton vierailija näkee vain kirjautumissivun.
      initialLocation: initialLocation ?? AppRoutes.login,

      // Kun AuthController ilmoittaa kirjautumistilan
      // muutoksesta, go_router arvioi uudelleen ohjaukset.
      refreshListenable: authController,

      redirect: (context, state) {
        final path = state.uri.path;
        final isSignedIn = authController?.isSignedIn == true;

        // Rekisteröinti on suljettu myös suoraan URL:n kautta.
        if (path == AppRoutes.register) {
          return isSignedIn ? AppRoutes.calendar : AppRoutes.login;
        }

        if (path == '/') {
          return isSignedIn ? AppRoutes.calendar : AppRoutes.login;
        }

        // Sallitut julkiset reitit.
        if (path == AppRoutes.login) {
          // Palautetaan käyttäjä halutulle yksityiselle reitille
          // kirjautumisen tai tallennetun istunnon palautumisen jälkeen.
          if (isSignedIn) {
            return _safeReturnTarget(state.uri.queryParameters['from']);
          }
          return null;
        }
        if (path == AppRoutes.forgotPassword) {
          return null;
        }

        // Kaikki sovellusreitit, myös tuntemattomat, ovat suljettuja
        // kirjautumattomalta ja istunnon alustamisen aikana.
        if (!isSignedIn) {
          return _loginLocationFor(path);
        }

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

                onSignedIn: (_) => context.go(
                  _safeReturnTarget(state.uri.queryParameters['from']),
                ),

                onForgotPassword: () => context.go(AppRoutes.forgotPassword),
              ),
            );
          },
        ),

        // /register ei näytä rekisteröitymislomaketta.
        GoRoute(
          path: AppRoutes.register,
          redirect: (context, state) => AppRoutes.login,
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
                return CalendarScreen(
                  repository: repository,
                  accessVerifier: accessVerifier,
                  authController: authController,
                );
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

                  onLogin: () => context.go(AppRoutes.login),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

// Hyväksytään kirjautumisen jälkeiseksi kohteeksi vain tunnetut
// yksityiset reitit. Näin ?from-parametri ei ole avoin redirect.
String _safeReturnTarget(String? from) {
  switch (from) {
    case AppRoutes.calendar:
      return AppRoutes.calendar;
    case AppRoutes.events:
      return AppRoutes.events;
    case AppRoutes.settings:
      return AppRoutes.settings;
    default:
      return AppRoutes.calendar;
  }
}

String _loginLocationFor(String attemptedPath) {
  if (attemptedPath == AppRoutes.calendar ||
      attemptedPath == AppRoutes.events ||
      attemptedPath == AppRoutes.settings) {
    return Uri(
      path: AppRoutes.login,
      queryParameters: {'from': attemptedPath},
    ).toString();
  }

  return AppRoutes.login;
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
        if (authController.isInitializing || authController.isSignedIn) {
          // Kirjautunut käyttäjä ohjataan heti pois login-reitiltä.
          return const _AuthInitializingPage();
        }
        if (authController.status == AuthSessionStatus.error) {
          return _AuthSessionErrorPage(controller: authController);
        }
        if (authController.status == AuthSessionStatus.unavailable) {
          return const _AuthUnavailablePage();
        }

        return child!;
      },
    );
  }
}

/// Näytetään kirjautumis- ja rekisteröitymisreiteillä istunnon
/// ensimmäistä tilapäivitystä odotettaessa.
///
/// Suojattu kalenteri ei rakennu ennen vahvistettua istuntoa.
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

/// Kirjautumisen seurannan virheen aikana ei näytetä kalenteria.
class _AuthSessionErrorPage extends StatelessWidget {
  const _AuthSessionErrorPage({required this.controller});

  final AuthController controller;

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
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 16),
              Text(
                controller.errorMessage ??
                    'Kirjautumistilan tarkistus epäonnistui.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('auth-session-retry'),
                onPressed: controller.retry,
                child: const Text('Yritä uudelleen'),
              ),
            ],
          ),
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
                'Firebase ei ole käytettävissä. Kirjautuminen ei onnistu.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              const Text(
                'Kalenteri on suojattu. Päivitä sivu myöhemmin '
                'ja yritä kirjautumista uudelleen.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
