import 'package:flutter/material.dart';

import '../../data/auth_failure.dart';
import '../../data/auth_repository.dart';
import '../auth_error_message.dart';

/// Salasanan palautusnäkymä.
///
/// Käyttää AuthRepository-rajapintaa, joten näkymä voidaan
/// testata ilman oikeaa Firebase-yhteyttä.
class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({
    super.key,
    required this.authRepository,
    this.onSignIn,
  });

  final AuthRepository authRepository;

  /// Palaa kirjautumisnäkymään.
  final VoidCallback? onSignIn;

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isSubmitting = false;
  bool _requestCompleted = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  /// Tarkistaa sähköpostiosoitteen alustavan muodon.
  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Anna sähköpostiosoite.';
    }

    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!pattern.hasMatch(email)) {
      return 'Anna kelvollinen sähköpostiosoite.';
    }

    return null;
  }

  /// Näyttää turvallisen onnistumisilmoituksen.
  ///
  /// Emme kerro, löytyykö sähköpostiosoitteella
  /// todella käyttäjätili.
  void _showCompletion() {
    setState(() {
      _requestCompleted = true;
      _errorMessage = null;
    });
  }

  /// Lähettää salasanan palautuspyynnön.
  Future<void> _submit() async {
    // Estetään päällekkäiset pyynnöt.
    if (_isSubmitting) return;

    // Tarkistetaan lomake ennen repository-kutsua.
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _requestCompleted = false;
      _errorMessage = null;
    });

    try {
      await widget.authRepository.sendPasswordResetEmail(
        email: _emailController.text.trim(),
      );

      if (!mounted) return;

      _showCompletion();
    } on AuthFailure catch (error) {
      if (!mounted) return;

      // Käyttäjätilin olemassaoloa ei paljasteta.
      // Repository voi yhdistää user-not-found-virheen
      // invalidCredentials-virhetyyppiin.
      if (error.code == AuthFailureCode.invalidCredentials) {
        _showCompletion();
      } else {
        setState(() {
          _errorMessage = authErrorMessage(error.code);
        });
      }
    } catch (_) {
      if (!mounted) return;

      // Sisäisiä virhetietoja ei näytetä käyttäjälle.
      setState(() {
        _errorMessage =
            'Palautuspyynnön käsittely epäonnistui. '
            'Yritä uudelleen.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Salasanan palautus')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_reset,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Unohtuiko salasana?',
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Anna sähköpostiosoitteesi, niin voit '
                      'pyytää ohjeet salasanan vaihtamiseen.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 32),

                    TextFormField(
                      key: const Key('password-reset-email'),
                      controller: _emailController,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      autocorrect: false,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Sähköposti',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateEmail,
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        key: const Key('password-reset-error'),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],

                    if (_requestCompleted) ...[
                      const SizedBox(height: 16),

                      Text(
                        'Jos osoitteeseen on liitetty käyttäjätili, '
                        'saat salasanan palautusohjeet '
                        'sähköpostiisi.',
                        key: const Key('password-reset-success'),
                        style: TextStyle(color: theme.colorScheme.primary),
                      ),
                    ],

                    const SizedBox(height: 24),

                    FilledButton(
                      key: const Key('password-reset-submit'),
                      onPressed: _isSubmitting ? null : _submit,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Lähetä palautusohjeet'),
                      ),
                    ),

                    if (widget.onSignIn != null) ...[
                      const SizedBox(height: 16),

                      TextButton(
                        key: const Key('password-reset-sign-in'),
                        onPressed: _isSubmitting ? null : widget.onSignIn,
                        child: const Text('Takaisin kirjautumiseen'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
