import 'package:flutter/material.dart';

import '../../data/auth_failure.dart';
import '../../data/auth_repository.dart';
import '../auth_error_message.dart';

/// Uloskirjautumispainike vahvistusdialogilla.
///
/// Ei tunne Firebase SDK:ta eikä sovelluksen reititystä.
/// Toimii pelkästään AuthRepository-rajapinnan kautta.
class SignOutButton extends StatefulWidget {
  const SignOutButton({
    super.key,
    required this.authRepository,
    this.onSignedOut,
  });

  final AuthRepository authRepository;

  /// Kutsutaan onnistuneen uloskirjautumisen jälkeen.
  final VoidCallback? onSignedOut;

  @override
  State<SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends State<SignOutButton> {
  bool _isSigningOut = false;
  bool _signedOut = false;

  String? _errorMessage;

  /// Pyytää käyttäjältä vahvistuksen.
  Future<void> _confirmSignOut() async {
    if (_isSigningOut || _signedOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Kirjaudutaanko ulos?'),
          content: const Text(
            'Haluatko varmasti kirjautua ulos? '
            'Paikallisesti tallennetut kalenteritapahtumat '
            'säilyvät tässä selaimessa.',
          ),
          actions: [
            TextButton(
              key: const Key('sign-out-cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Peruuta'),
            ),
            FilledButton(
              key: const Key('sign-out-confirm'),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Kirjaudu ulos'),
            ),
          ],
        );
      },
    );

    // Käyttäjä peruutti tai widget poistui.
    if (!mounted || confirmed != true) return;

    await _signOut();
  }

  /// Suorittaa varsinaisen uloskirjautumisen.
  Future<void> _signOut() async {
    if (_isSigningOut || _signedOut) return;

    setState(() {
      _isSigningOut = true;
      _errorMessage = null;
    });

    try {
      await widget.authRepository.signOut();

      if (!mounted) return;

      setState(() {
        _signedOut = true;
      });

      // Tuleva reititys voi käsitellä tämän callbackin.
      widget.onSignedOut?.call();
    } on AuthFailure catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = authErrorMessage(error.code);
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Uloskirjautuminen epäonnistui. '
            'Yritä uudelleen.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSigningOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_signedOut)
          const Text('Olet kirjautunut ulos.', key: Key('sign-out-success'))
        else
          OutlinedButton.icon(
            key: const Key('sign-out-submit'),
            onPressed: _isSigningOut ? null : _confirmSignOut,
            icon: _isSigningOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            label: Text(
              _isSigningOut ? 'Kirjaudutaan ulos...' : 'Kirjaudu ulos',
            ),
          ),

        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            key: const Key('sign-out-error'),
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
      ],
    );
  }
}
