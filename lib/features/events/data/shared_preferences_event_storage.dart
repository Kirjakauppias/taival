import 'package:shared_preferences/shared_preferences.dart';

import 'event_storage.dart';

/// Toteuttaa tapahtumien paikallisen tallennuksen
/// shared_preferences-paketilla.
///
/// Flutter Webissä tiedot tallennetaan selaimeen.
class SharedPreferencesEventStorage implements EventStorage {
  SharedPreferencesEventStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  /// Tallennettujen tapahtumien avain.
  ///
  /// Versiotunnus mahdollistaa myöhemmin
  /// tallennusrakenteen hallitut muutokset.
  static const String storageKey = 'taival.events.v1';

  final SharedPreferencesAsync _preferences;

  /// Lukee tapahtumien JSON-merkkijonon.
  @override
  Future<String?> read() {
    return _preferences.getString(storageKey);
  }

  /// Tallentaa tapahtumien JSON-merkkijonon.
  @override
  Future<void> write(String value) {
    return _preferences.setString(storageKey, value);
  }
}
