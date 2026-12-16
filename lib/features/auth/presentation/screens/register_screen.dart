import 'package:flutter/material.dart';

import '../../data/auth_failure.dart';
import '../../data/auth_repository.dart';
import '../../models/app_user.dart';
import '../auth_error_message.dart';

/// Uuden käyttäjätilin rekisteröitymisnäkymä.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    required this.authRepository,
    this.onRegistered,
    this.onSignIn,
  });

  /// Käyttäjien tunnistautumisesta vastaava rajapinta.
  final AuthRepository authRepository;

  /// Kutsutaan onnistuneen rekisteröitymisen jälkeen.
  final ValueChanged<AppUser>? onRegistered;

  /// Kutsutaan, kun käyttäjä haluaa kirjautua sisään.
  final VoidCallback? onSignIn;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Lomakkeen tekstikenttien ohjaimet.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Käyttöliittymän tilamuuttujat.
  bool _isSubmitting = false;
  bool _passwordVisible = false;
  bool _registeredSuccessfully = false;

  String? _errorMessage;

  @override
  void dispose() {
    // Vapautetaan tekstikenttien ohjaimet.
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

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

  /// Tarkistaa salasanan.
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Anna salasana.';
    }

    if (value.length < 6) {
      return 'Salasanassa on oltava vähintään 6 merkkiä.';
    }

    return null;
  }

  /// Tarkistaa, että salasanat ovat samat.
  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Vahvista salasana.';
    }

    if (value != _passwordController.text) {
      return 'Salasanat eivät täsmää.';
    }

    return null;
  }

  /// Suorittaa uuden käyttäjän rekisteröitymisen.
  Future<void> _submit() async {
    // Estetään samanaikaiset rekisteröitymispyynnöt.
    if (_isSubmitting) return;

    // Lomakkeen validointi ennen verkkopyyntöä.
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _registeredSuccessfully = false;
    });

    try {
      // Firebaseen yhteydessä oleva toteutus
      // määritellään AuthRepository-rajapinnan kautta.
      final user = await widget.authRepository.registerWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      setState(() {
        _registeredSuccessfully = true;
      });

      // Ilmoitetaan onnistumisesta kutsuvalle näkymälle.
      widget.onRegistered?.call(user);
    } on AuthFailure catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = authErrorMessage(error.code);
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Käyttäjätilin luominen epäonnistui. '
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
      appBar: AppBar(title: const Text('Luo käyttäjätili')),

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
                      'Liity Taivaliin',
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Luo käyttäjätili sähköpostiosoitteella '
                      'ja salasanalla.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 32),

                    // SÄHKÖPOSTIOSOITE
                    TextFormField(
                      key: const Key('register-email'),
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

                    // SALASANA
                    TextFormField(
                      key: const Key('register-password'),
                      controller: _passwordController,
                      enabled: !_isSubmitting,
                      obscureText: !_passwordVisible,
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Salasana',
                        helperText: 'Vähintään 6 merkkiä',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: _passwordVisible
                              ? 'Piilota salasana'
                              : 'Näytä salasana',
                          onPressed: _isSubmitting
                              ? null
                              : () {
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

                    const SizedBox(height: 16),

                    // SALASANAN VAHVISTUS
                    TextFormField(
                      key: const Key('register-confirm-password'),
                      controller: _confirmPasswordController,
                      enabled: !_isSubmitting,
                      obscureText: !_passwordVisible,
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        _submit();
                      },
                      decoration: const InputDecoration(
                        labelText: 'Vahvista salasana',
                        prefixIcon: Icon(Icons.lock_reset_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateConfirmPassword,
                    ),

                    // REKISTERÖITYMISEN VIRHEILMOITUS
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),

                      Text(
                        _errorMessage!,
                        key: const Key('register-error'),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],

                    // ONNISTUMISILMOITUS
                    if (_registeredSuccessfully) ...[
                      const SizedBox(height: 16),

                      const Text(
                        'Käyttäjätili luotiin onnistuneesti.',
                        key: Key('register-success'),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // REKISTERÖITYMISPAINIKE
                    FilledButton(
                      key: const Key('register-submit'),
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
                            : const Text('Luo käyttäjätili'),
                      ),
                    ),

                    // SIIRTYMINEN KIRJAUTUMISEEN
                    if (widget.onSignIn != null) ...[
                      const SizedBox(height: 16),

                      TextButton(
                        key: const Key('register-sign-in'),
                        onPressed: _isSubmitting ? null : widget.onSignIn,
                        child: const Text(
                          'Onko sinulla jo käyttäjätili? Kirjaudu sisään.',
                        ),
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
