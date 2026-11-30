

import '../models/calendar_event.dart';

/// Määrittelee kalenteritapahtumien tietovaraston rajapinnan.
///
/// Rajapinta ei ota kantaa siihen, tallennetaanko tapahtumat
/// selaimen paikalliseen tallennustilaan vai pilvipalveluun.
///
/// Kaikki operaatiot ovat asynkronisia.
abstract interface class EventRepository {
  /// Palauttaa kaikki annetun aikavälin kanssa
  /// päällekkäiset tapahtumat aikajärjestyksessä.
  ///
  /// Aikavälin loppuraja [end] ei sisälly aikaväliin.
  ///
  /// Heittää ArgumentError-poikkeuksen,
  /// jos [end] ei ole [start]-ajan jälkeen.
  Future<List<CalendarEvent>> getEventsInRange(
    DateTime start,
    DateTime end,
  );

  /// Palauttaa tietyn kalenteripäivän tapahtumat.
  ///
  /// Mukaan kuuluvat myös yön yli jatkuvat
  /// ja usean päivän mittaiset tapahtumat.
  Future<List<CalendarEvent>> getEventsForDay(DateTime date);

  /// Hakee tapahtuman sen yksilöllisen tunnisteen perusteella.
  ///
  /// Palauttaa null, jos tapahtumaa ei löydy.
  Future<CalendarEvent?> getEventById(String id);

  /// Lisää uuden tapahtuman tietovarastoon.
  ///
  /// Heittää StateError-poikkeuksen,
  /// jos samalla tunnisteella on jo tapahtuma.
  Future<void> addEvent(CalendarEvent event);

  /// Päivittää olemassa olevan tapahtuman.
  ///
  /// Heittää StateError-poikkeuksen,
  /// jos tapahtumaa ei löydy.
  Future<void> updateEvent(CalendarEvent event);

  /// Poistaa tapahtuman sen tunnisteen perusteella.
  ///
  /// Heittää StateError-poikkeuksen,
  /// jos tapahtumaa ei löydy.
  Future<void> deleteEvent(String id);
}
