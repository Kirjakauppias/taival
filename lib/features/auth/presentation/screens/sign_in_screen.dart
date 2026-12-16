import 'package:flutter/material.dart';

import '../../data/auth_failure.dart';
import '../../data/auth_repository.dart';
import '../../models/app_user.dart';
import '../auth_error_message.dart';

/// Käyttäjän kirjautumisnäkymä.
///
/// Repository annetaan konstruktorissa, jolloin näkymä
/// voidaan testata ilman oikeaa Firebase-yhteyttä.
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.authRepository,
    this.onSignedIn,
    this.onRegister,
    this.onForgotPassword,
  });

  final AuthRepository authRepository;

  /// Ilmoittaa onnistuneesta kirjautumisesta.
  final ValueChanged<AppUser>? onSignedIn;

  /// Tulevan rekisteröitymisnäkymän avaus.
  final VoidCallback? onRegister;

  /// Tulevan salasanan palautusnäkymän avaus.
  final VoidCallback? onForgotPassword;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSubmitting = false;
  bool _passwordVisible = false;

  String? _errorMessage;
  bool _signedInSuccessfully = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Tarkistaa sähköpostin alustavan oikeellisuuden.
  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Anna sähköpostiosoite.';
    }

    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!emailPattern.hasMatch(email)) {
      return 'Anna kelvollinen sähköpostiosoite.';
    }

    return null;
  }

  /// Tarkistaa, ettei salasana ole tyhjä.
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Anna salasana.';
    }

    return null;
  }

  /// Suorittaa kirjautumisen AuthRepositoryn kautta.
  Future<void> _submit() async {
    // Estetään päällekkäiset kirjautumisyritykset.
    if (_isSubmitting) return;

    // Tarkistetaan lomakkeen kentät.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _signedInSuccessfully = false;
    });

    try {
      final user = await widget.authRepository.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      // Widget on voitu poistaa odotuksen aikana.
      if (!mounted) return;

      setState(() {
        _signedInSuccessfully = true;
      });

      // Navigoinnin toteutamme myöhemmässä vaiheessa.
      widget.onSignedIn?.call(user);
    } on AuthFailure catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = authErrorMessage(error.code);
      });
    } catch (_) {
      if (!mounted) return;

      // Yllättävistä virheistä ei näytetä sisäisiä tietoja.
      setState(() {
        _errorMessage = 'Kirjautuminen epäonnistui. Yritä uudelleen.';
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
      appBar: AppBar(title: const Text('Kirjaudu sisään')),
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
                    Text(
                      'Tervetuloa Taivaliin',
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Kirjaudu sisään sähköpostilla ja salasanalla.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 32),

                    TextFormField(
                      key: const Key('sign-in-email'),
                      controller: _emailController,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Sähköposti',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateEmail,
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      key: const Key('sign-in-password'),
                      controller: _passwordController,
                      enabled: !_isSubmitting,
                      obscureText: !_passwordVisible,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        _submit();
                      },
                      decoration: InputDecoration(
                        labelText: 'Salasana',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: _passwordVisible
                              ? 'Piilota salasana'
                              : 'Näytä salasana',
                          onPressed: () {
                            setState(() {
                              _passwordVisible = !_passwordVisible;
                            });
                          },
                          icon: Icon(
                            _passwordVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: _validatePassword,
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        key: const Key('sign-in-error'),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],

                    if (_signedInSuccessfully) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Kirjautuminen onnistui.',
                        key: Key('sign-in-success'),
                      ),
                    ],

                    const SizedBox(height: 24),

                    FilledButton(
                      key: const Key('sign-in-submit'),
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
                            : const Text('Kirjaudu sisään'),
                      ),
                    ),

                    if (widget.onForgotPassword != null) ...[
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _isSubmitting
                            ? null
                            : widget.onForgotPassword,
                        child: const Text('Unohtuiko salasana?'),
                      ),
                    ],

                    if (widget.onRegister != null) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _isSubmitting ? null : widget.onRegister,
                        child: const Text('Luo käyttäjätili'),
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
