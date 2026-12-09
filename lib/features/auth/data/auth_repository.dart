import '../models/app_user.dart';

/// Määrittelee käyttäjien tunnistautumiseen liittyvät toiminnot.
///
/// Rajapinta ei ole riippuvainen Firebase-kirjastosta.
/// Varsinainen Firebase-toteutus tehdään erillisessä luokassa.
abstract interface class AuthRepository {
  /// Palauttaa nykyisen kirjautuneen käyttäjän.
  ///
  /// Null tarkoittaa, ettei käyttäjä ole kirjautunut.
  AppUser? get currentUser;

  /// Ilmoittaa käyttäjän kirjautumistilan muutoksista.
  ///
  /// Stream lähettää AppUser-olion kirjautuneesta käyttäjästä
  /// ja null-arvon, kun käyttäjä kirjautuu ulos.
  Stream<AppUser?> authStateChanges();

  /// Rekisteröi uuden käyttäjän sähköpostilla ja salasanalla.
  Future<AppUser> registerWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Kirjaa olemassa olevan käyttäjän sisään.
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Lähettää salasanan palautusviestin sähköpostiin.
  Future<void> sendPasswordResetEmail({required String email});

  /// Kirjaa nykyisen käyttäjän ulos.
  Future<void> signOut();
}
