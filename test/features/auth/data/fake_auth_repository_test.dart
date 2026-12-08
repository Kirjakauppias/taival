import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_repository.dart';

void main() {
  group('FakeAuthRepository', () {
    test('Registers a user', () async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      final user = await repository.registerWithEmailAndPassword(
        email: 'test@example.com',
        password: 'test-password',
      );

      expect(user.uid, 'fake-user');
      expect(user.email, 'test@example.com');
      expect(repository.currentUser, user);
    });

    test('Emits signed-out, signed-in and signed-out states', () async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      // Aloitetaan kirjautumistilan seuraaminen.
      final expectation = expectLater(
        repository.authStateChanges(),
        emitsInOrder([isNull, isNotNull, isNull]),
      );

      // Kirjaudutaan sisään.
      await repository.signInWithEmailAndPassword(
        email: 'test@example.com',
        password: 'test-password',
      );

      // Kirjaudutaan ulos.
      await repository.signOut();

      // Varmistetaan kirjautumistilan muutokset.
      await expectation;

      expect(repository.currentUser, isNull);
    });

    test('Records password reset email', () async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);

      await repository.sendPasswordResetEmail(email: 'test@example.com');

      expect(repository.lastPasswordResetEmail, 'test@example.com');
    });
  });
}
