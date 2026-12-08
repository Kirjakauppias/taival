import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../features/events/data/event_repository.dart';

/// Taival-sovelluksen pääwidget.
class TaivalApp extends StatefulWidget {
  const TaivalApp({super.key, this.repository, this.firebaseAvailable = true});

  /// Mahdollistaa testitietovaraston antamisen sovellukselle.
  final EventRepository? repository;

  /// Kertoo, onnistuiko Firebase-alustus.
  /// Oletusarvo true säilyttää vanhojen widget-testien toiminnan.
  final bool firebaseAvailable;

  @override
  State<TaivalApp> createState() => _TaivalAppState();
}

class _TaivalAppState extends State<TaivalApp> {
  // Luodaan reititin kerran tämän widgetin elinkaaren aikana.
  late final GoRouter _router = AppRouter.createRouter(
    repository: widget.repository,
  );

  @override
  void dispose() {
    // Vapautetaan reitittimen resurssit.
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Taival',

      debugShowCheckedModeBanner: false,

      // Flutterin valmiit suomenkieliset käännökset.
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],

      // Sovelluksen tukemat kielet.
      supportedLocales: const [Locale('fi')],

      // Säilytetään olemassa olevat teemat.
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,

      // Otetaan uusi reititysjärjestelmä käyttöön.
      routerConfig: _router,

      builder: (context, child) {
        // Firebase toimii: näytetään sovellus normaalisti.
        if (widget.firebaseAvailable) {
          return child ?? const SizedBox.shrink();
        }

        // Firebase ei käynnistynyt: ilmoitetaan ongelmasta,
        // mutta säilytetään paikallisen kalenterin käyttö.
        return Column(
          children: [
            Material(
              color: Theme.of(context).colorScheme.errorContainer,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Firebase ei ole käytettävissä. '
                    'Kalenteria voi edelleen käyttää paikallisesti.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        );
      },
    );
  }
}
