/// Yksinkertainen rajapinta tapahtumien tallennukseen.
///
/// Tapahtumat tallennetaan yhtenä JSON-merkkijonona.
///
/// Rajapinta ei tunne Flutteria, selainta tai
/// varsinaista CalendarEvent-mallia.
abstract interface class EventStorage {
  /// Lukee tallennetun JSON-merkkijonon.
  ///
  /// Palauttaa null, jos tallennettua dataa ei ole.
  Future<String?> read();

  /// Kirjoittaa JSON-merkkijonon tallennustilaan.
  Future<void> write(String value);
}
