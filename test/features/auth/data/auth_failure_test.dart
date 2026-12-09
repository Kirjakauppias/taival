import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/auth/data/auth_failure.dart';

void main() {
  group('AuthFailure', () {
    // Firebase-virhekoodit ja niitä vastaavat
    // Taival-sovelluksen omat virhetyypit.
    final cases = <String, AuthFailureCode>{
      'invalid-email': AuthFailureCode.invalidEmail,
      'invalid-credential': AuthFailureCode.invalidCredentials,
      'wrong-password': AuthFailureCode.invalidCredentials,
      'user-not-found': AuthFailureCode.invalidCredentials,
      'email-already-in-use': AuthFailureCode.emailAlreadyInUse,
      'weak-password': AuthFailureCode.weakPassword,
      'user-disabled': AuthFailureCode.userDisabled,
      'too-many-requests': AuthFailureCode.tooManyRequests,
      'network-request-failed': AuthFailureCode.networkUnavailable,
      'operation-not-allowed': AuthFailureCode.operationNotAllowed,
      'unexpected-error': AuthFailureCode.unknown,
    };

    // Luodaan jokaiselle Firebase-virhekoodille
    // oma automaattinen testi.
    for (final entry in cases.entries) {
      test('maps ${entry.key} correctly', () {
        final failure = AuthFailure.fromFirebaseCode(entry.key);

        expect(failure.code, entry.value);
      });
    }

    test('toString returns a readable error identifier', () {
      const failure = AuthFailure(AuthFailureCode.invalidCredentials);

      expect(failure.toString(), 'AuthFailure(invalidCredentials)');
    });
  });
}
