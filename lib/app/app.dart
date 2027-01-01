import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../features/calendar/data/calendar_access_verifier.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/auth_session_scope.dart';
import '../features/auth/presentation/controllers/auth_controller.dart';
import '../features/events/data/event_repository.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

/// Taival-sovelluksen pääwidget.
class TaivalApp extends StatefulWidget {
  const TaivalApp({
    super.key,
    this.repository,
    this.accessVerifier,
    this.authRepository,
    this.firebaseAvailable = true,
  });

  /// Kalenteritapahtumien tietovarasto.
  final EventRepository? repository;

  final CalendarAccessVerifier? accessVerifier;

  /// Tunnistautumisesta vastaava tietovarasto.
  ///
  /// Testeissä tähän voidaan antaa FakeAuthRepository.
  final AuthRepository? authRepository;

  /// Onnistuiko Firebase-alustus?
  final bool firebaseAvailable;

  @override
  State<TaivalApp> createState() => _TaivalAppState();
}

class _TaivalAppState extends State<TaivalApp> {
  late final AuthController _authController;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    // AuthController luodaan vain kerran sovelluksen
    // elinkaaren aikana.
    if (widget.firebaseAvailable && widget.authRepository != null) {
      _authController = AuthController(authRepository: widget.authRepository!);
    } else {
      // Firebase ei ole käytettävissä: tunnistautuminen ei onnistu.
      // Suojattuja kalenterireittejä ei tällöin avata.
      _authController = AuthController.unavailable();
    }

    _router = AppRouter.createRouter(
      repository: widget.repository,
      accessVerifier: widget.accessVerifier,
      authRepository: widget.firebaseAvailable ? widget.authRepository : null,
      authController: _authController,
    );
  }

  @override
  void dispose() {
    // Vapautetaan sovelluksen omistamat resurssit.
    _router.dispose();
    _authController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthSessionScope(
      controller: _authController,

      child: MaterialApp.router(
        title: 'Taival',
        debugShowCheckedModeBanner: false,

        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],

        supportedLocales: const [Locale('fi')],

        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,

        // Turvallinen varanäkymä määritellään reitittimessä.
        // Firebase-virhe ei enää avaa vieraskalenteria.
        routerConfig: _router,
      ),
    );
  }
}
