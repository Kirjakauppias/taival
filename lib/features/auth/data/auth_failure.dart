/// Taivalin tunnistautumisvirheiden tyypit.
enum AuthFailureCode {
  invalidEmail,
  invalidCredentials,
  emailAlreadyInUse,
  weakPassword,
  userDisabled,
  tooManyRequests,
  networkUnavailable,
  operationNotAllowed,
  unknown,
}

/// Sovellustason tunnistautumisvirhe.
class AuthFailure implements Exception {
  const AuthFailure(this.code);

  final AuthFailureCode code;

  /// Muuntaa Firebase-virhekoodin sovelluksen virhetyypiksi.
  factory AuthFailure.fromFirebaseCode(String code) {
    return switch (code) {
      'invalid-email' => const AuthFailure(AuthFailureCode.invalidEmail),

      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => const AuthFailure(AuthFailureCode.invalidCredentials),

      'email-already-in-use' => const AuthFailure(
        AuthFailureCode.emailAlreadyInUse,
      ),

      'weak-password' => const AuthFailure(AuthFailureCode.weakPassword),

      'user-disabled' => const AuthFailure(AuthFailureCode.userDisabled),

      'too-many-requests' => const AuthFailure(AuthFailureCode.tooManyRequests),

      'network-request-failed' => const AuthFailure(
        AuthFailureCode.networkUnavailable,
      ),

      'operation-not-allowed' => const AuthFailure(
        AuthFailureCode.operationNotAllowed,
      ),

      _ => const AuthFailure(AuthFailureCode.unknown),
    };
  }

  @override
  String toString() => 'AuthFailure(${code.name})';
}
