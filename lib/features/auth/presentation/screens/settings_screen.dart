import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../controllers/auth_controller.dart';
import '../widgets/sign_out_button.dart';

/// Taivalin asetukset ja käyttäjätilin hallinta.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.onLogin,
    required this.onRegister,
    this.authController,
    this.authRepository,
  });

  final AuthController? authController;
  final AuthRepository? authRepository;

  /// Navigointi kirjautumiseen.
  final VoidCallback onLogin;

  /// Navigointi rekisteröitymiseen.
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final controller = authController;

    // Ilman controlleria näytetään varatila.
    if (controller == null) {
      return _buildContent(context);
    }

    // AnimatedBuilder kuuntelee ChangeNotifieria.
    // Käyttöliittymä päivittyy kirjautumistilan muuttuessa.
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => _buildContent(context),
    );
  }

  /// Rakentaa asetusten yhteisen ulkoasun.
  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Asetukset', style: theme.textTheme.headlineMedium),

              const SizedBox(height: 24),

              const Divider(),

              const SizedBox(height: 16),

              Text('Käyttäjätili', style: theme.textTheme.titleLarge),

              const SizedBox(height: 16),

              _buildAuthenticationSection(context),
            ],
          ),
        ),
      ),
    );
  }

  /// Näyttää istunnon tilaa vastaavat toiminnot.
  Widget _buildAuthenticationSection(BuildContext context) {
    final controller = authController;
    final repository = authRepository;

    // Firebase ei käytettävissä.
    if (controller == null ||
        repository == null ||
        controller.status == AuthSessionStatus.unavailable) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Kirjautuminen ei ole käytettävissä.'),
          SizedBox(height: 8),
          Text('Voit edelleen käyttää paikallista kalenteria.'),
        ],
      );
    }

    // Alustaminen on vielä kesken.
    if (controller.status == AuthSessionStatus.initializing) {
      return const Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Text('Tarkistetaan kirjautumistilaa...'),
        ],
      );
    }

    // Kirjautumistilan seuraamisessa tapahtui virhe.
    if (controller.status == AuthSessionStatus.error) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            controller.errorMessage ??
                'Kirjautumistilan selvittäminen epäonnistui.',
            key: const Key('settings-auth-error'),
          ),

          const SizedBox(height: 12),

          OutlinedButton(
            key: const Key('settings-auth-retry'),
            onPressed: controller.retry,
            child: const Text('Yritä uudelleen'),
          ),
        ],
      );
    }

    // Käyttäjä on kirjautunut sisään.
    if (controller.isSignedIn) {
      final email = controller.user?.email;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Olet kirjautunut sisään.',
            key: Key('settings-signed-in'),
          ),

          const SizedBox(height: 12),

          if (email != null)
            Text('Sähköposti: $email', key: const Key('settings-user-email')),

          const SizedBox(height: 20),

          SignOutButton(authRepository: repository),

          const SizedBox(height: 16),

          const Text(
            'Kalenteritapahtumat tallennetaan edelleen '
            'paikallisesti tähän selaimeen.',
          ),
        ],
      );
    }

    // Käyttäjä ei ole kirjautunut sisään.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Et ole kirjautunut sisään.',
          key: Key('settings-signed-out'),
        ),

        const SizedBox(height: 16),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              key: const Key('settings-login'),
              onPressed: onLogin,
              icon: const Icon(Icons.login),
              label: const Text('Kirjaudu sisään'),
            ),

            OutlinedButton(
              key: const Key('settings-register'),
              onPressed: onRegister,
              child: const Text('Luo käyttäjätili'),
            ),
          ],
        ),

        const SizedBox(height: 16),

        const Text('Voit käyttää kalenteria myös ilman käyttäjätiliä.'),
      ],
    );
  }
}
