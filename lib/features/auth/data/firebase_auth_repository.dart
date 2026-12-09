import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'auth_failure.dart';
import 'auth_repository.dart';

/// Firebase Authenticationia käyttävä AuthRepository-toteutus.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? firebaseAuth})
    : _auth = firebaseAuth ?? FirebaseAuth.instance;

  /// Firebase Authentication -palvelun instanssi.
  final FirebaseAuth _auth;

  /// Muuntaa Firebase User -olion Taivalin AppUser-malliksi.
  AppUser _toAppUser(User user) {
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      isEmailVerified: user.emailVerified,
    );
  }

  /// Nykyinen kirjautunut käyttäjä.
  @override
  AppUser? get currentUser {
    final user = _auth.currentUser;

    if (user == null) {
      return null;
    }

    return _toAppUser(user);
  }

  /// Kirjautumistilan muutokset.
  @override
  Stream<AppUser?> authStateChanges() {
    return _auth.authStateChanges().map((user) {
      if (user == null) {
        return null;
      }

      return _toAppUser(user);
    });
  }

  /// Rekisteröi uuden käyttäjän Firebaseen.
  @override
  Future<AppUser> registerWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _handleErrors(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw const AuthFailure(AuthFailureCode.unknown);
      }

      return _toAppUser(user);
    });
  }

  /// Kirjaa käyttäjän sisään.
  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _handleErrors(() async {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw const AuthFailure(AuthFailureCode.unknown);
      }

      return _toAppUser(user);
    });
  }

  /// Lähettää salasanan palautusviestin.
  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _handleErrors(() => _auth.sendPasswordResetEmail(email: email));
  }

  /// Kirjaa käyttäjän ulos.
  @override
  Future<void> signOut() {
    return _handleErrors(_auth.signOut);
  }

  /// Käsittelee Firebase Authentication -poikkeukset.
  Future<T> _handleErrors<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure.fromFirebaseCode(error.code);
    }
  }
}
