import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/auth/models/app_user.dart';

void main() {
  group('AppUser', () {
    test('Creates a user with required fields', () {
      final user = AppUser(uid: 'user-123');

      expect(user.uid, 'user-123');
      expect(user.email, isNull);
      expect(user.displayName, isNull);
      expect(user.isEmailVerified, isFalse);
    });

    test('Creates a user with optional fields', () {
      final user = AppUser(
        uid: 'user-123',
        email: 'test@example.com',
        displayName: 'Test User',
        isEmailVerified: true,
      );

      expect(user.email, 'test@example.com');
      expect(user.displayName, 'Test User');
      expect(user.isEmailVerified, isTrue);
    });

    test('Rejects an empty UID', () {
      expect(() => AppUser(uid: ''), throwsArgumentError);
    });

    test('Rejects a whitespace-only UID', () {
      expect(() => AppUser(uid: '   '), throwsArgumentError);
    });

    test('Users with identical values are equal', () {
      final first = AppUser(uid: 'user-123', email: 'test@example.com');

      final second = AppUser(uid: 'user-123', email: 'test@example.com');

      expect(first, equals(second));
      expect(first.hashCode, second.hashCode);
    });

    test('Users with different values are not equal', () {
      final first = AppUser(uid: 'user-123');
      final second = AppUser(uid: 'user-456');

      expect(first, isNot(equals(second)));
    });
  });
}
