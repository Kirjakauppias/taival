import 'dart:async';

import 'package:taival/features/auth/data/auth_repository.dart';
import 'package:taival/features/auth/models/app_user.dart';

/// Testikäyttöön tarkoitettu tunnistautumisrepository.
///
/// Ei käytä Firebasea eikä oikeita käyttäjätunnuksia.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? initialUser}) : _currentUser = initialUser;

  /// Lähettää kirjautumistilan muutokset kuuntelijoille.
  final _changes = StreamController<AppUser?>.broadcast();

  /// Muistissa oleva kirjautunut käyttäjä.
  AppUser? _currentUser;

  /// Viimeisin salasanan palautusosoite.
  String? lastPasswordResetEmail;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> authStateChanges() {
    return Stream.multi((controller) {
      // Uusi kuuntelija saa nykyisen kirjautumistilan.
      controller.add(_currentUser);

      // Välitetään tulevat muutokset kuuntelijalle.
      final subscription = _changes.stream.listen(controller.add);

      // Lopetetaan välitys, kun kuuntelija poistuu.
      controller.onCancel = subscription.cancel;
    });
  }

  /// Päivittää kirjautumistilan ja ilmoittaa muutoksesta.
  void _setCurrentUser(AppUser? user) {
    _currentUser = user;
    _changes.add(user);
  }

  @override
  Future<AppUser> registerWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    // Testiversio ei tarkista oikeita tunnuksia.
    final user = AppUser(uid: 'fake-user', email: email);

    _setCurrentUser(user);
    return user;
  }

  @override
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final user = AppUser(uid: 'fake-user', email: email);

    _setCurrentUser(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    // Tallennetaan testissä tarkistettava sähköpostiosoite.
    lastPasswordResetEmail = email;
  }

  @override
  Future<void> signOut() async {
    _setCurrentUser(null);
  }

  /// Vapauttaa testitoteutuksen käyttämät resurssit.
  Future<void> dispose() async {
    await _changes.close();
  }
}
