import 'package:taival/features/events/models/calendar_event.dart';

/// Kalenterin päivämäärien käsittelyn apufunktiot.
class CalendarDateUtils {
  CalendarDateUtils._();

  /// Palauttaa päivämäärän ilman kellonaikaa.
  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Tarkistaa, ovatko kaksi päivämäärää sama päivä.
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Muodostaa kuukausiruudukon päivämäärät.
  ///
  /// Viikko alkaa maanantaista.
  /// Ruudukossa on 28, 35 tai 42 päivää.
  static List<DateTime> monthGrid(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);

    // Kuinka monta päivää on ennen kuukauden ensimmäistä
    // päivää, kun viikko alkaa maanantaista?
    final offset = firstDay.weekday - DateTime.monday;

    // Kuukauden viimeinen päivä.
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    // Pyöristetään tarvittavien solujen määrä
    // seuraavaan seitsemällä jaolliseen lukuun.
    final cellCount = ((offset + daysInMonth + 6) ~/ 7) * 7;

    return List.generate(
      cellCount,
      (index) => DateTime(month.year, month.month, 1 - offset + index),
      growable: false,
    );
  }

  /// Siirtää päivämäärää kokonaisia kuukausia.
  ///
  /// Jos kohdekuukaudessa ei ole samaa päivää,
  /// valitaan kuukauden viimeinen päivä.
  static DateTime moveByMonths(DateTime date, int months) {
    final targetMonth = DateTime(date.year, date.month + months);

    final lastDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;

    final day = date.day > lastDay ? lastDay : date.day;

    return DateTime(targetMonth.year, targetMonth.month, day);
  }

  /// Tarkistaa, osuuko tapahtuma annetulle päivälle.
  ///
  /// Tapahtuman loppu ei sisälly aikaväliin.
  static bool eventOccursOnDay(CalendarEvent event, DateTime date) {
    final dayStart = dateOnly(date);
    final dayEnd = DateTime(date.year, date.month, date.day + 1);

    return event.start.isBefore(dayEnd) && event.end.isAfter(dayStart);
  }

  /// Päivämäärän ISO-muotoinen tunniste.
  static String dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  /// Palauttaa annetun päivän kalenteriviikon päivämäärät.
  ///
  /// Viikko alkaa maanantaina ja päättyy sunnuntaina.
  /// Lista sisältää aina seitsemän päivää.
  static List<DateTime> weekDates(DateTime date) {
    // DateTime.weekday:
    // maanantai = 1, sunnuntai = 7.
    final daysFromMonday = date.weekday - DateTime.monday;

    // Muodostetaan viikon maanantai klo 00.00.
    final monday = DateTime(date.year, date.month, date.day - daysFromMonday);

    // Luodaan seitsemän kalenteripäivää.
    return List.generate(
      7,
      (index) => DateTime(monday.year, monday.month, monday.day + index),
      growable: false,
    );
  }
}
