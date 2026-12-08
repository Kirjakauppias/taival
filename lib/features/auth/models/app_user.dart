/// Kuvaa Taival-sovelluksen kirjautunutta käyttäjää.
///
/// Malli ei ole riippuvainen Firebase-kirjastosta.
/// Firebase-käyttäjän tiedot muunnetaan myöhemmin
/// tämän mallin mukaisiksi.
class AppUser {
  /// Luo käyttäjän ja tarkistaa käyttäjätunnisteen.
  AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.isEmailVerified = false,
  }) {
    if (uid.trim().isEmpty) {
      throw ArgumentError.value(uid, 'uid', 'User ID cannot be empty.');
    }
  }

  /// Firebasen käyttäjälle antama yksilöllinen tunniste.
  final String uid;

  /// Käyttäjän sähköpostiosoite.
  final String? email;

  /// Käyttäjän mahdollinen näyttönimi.
  final String? displayName;

  /// Onko käyttäjän sähköpostiosoite vahvistettu?
  final bool isEmailVerified;

  /// Vertaa käyttäjäolioiden sisältämiä tietoja.
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppUser &&
            other.uid == uid &&
            other.email == email &&
            other.displayName == displayName &&
            other.isEmailVerified == isEmailVerified;
  }

  /// Luo olion tiedoista hajautusarvon.
  @override
  int get hashCode => Object.hash(uid, email, displayName, isEmailVerified);
}
