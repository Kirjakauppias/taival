import 'package:flutter/foundation.dart';

import '../../../events/data/event_repository.dart';
import '../../../events/models/calendar_event.dart';

/// Hallitsee kalenterin tapahtumien asynkronista lataamista.
///
/// Controller erottaa tietovaraston käsittelyn
/// varsinaisista Flutter-kalenteriwidgeteistä.
class CalendarEventsController extends ChangeNotifier {
  CalendarEventsController(this.repository);

  /// Tapahtumien tietovarastorajapinta.
  final EventRepository repository;

  /// Näkyvän kalenterijakson tapahtumat.
  List<CalendarEvent> _events = const [];

  List<CalendarEvent> get events => _events;

  /// Onko tapahtumien lataaminen kesken?
  bool _isLoading = false;

  bool get isLoading => _isLoading;

  /// Mahdollinen latausvirhe.
  Object? _error;

  Object? get error => _error;

  /// Viimeksi ladattu aikaväli.
  DateTime? _rangeStart;
  DateTime? _rangeEnd;

  /// Jokainen lataus saa oman järjestysnumeronsa.
  int _requestId = 0;

  bool _disposed = false;

  /// Hakee tapahtumat annetulle aikavälille.
  Future<void> loadRange(DateTime start, DateTime end) async {
    if (!start.isBefore(end)) {
      throw ArgumentError('Range end must be after range start.');
    }

    _rangeStart = start;
    _rangeEnd = end;

    // Uusi lataus mitätöi aiemmat keskeneräiset lataukset.
    final requestId = ++_requestId;

    _isLoading = true;
    _error = null;
    _events = const [];

    notifyListeners();

    try {
      final result = await repository.getEventsInRange(start, end);

      // Vanhan latauksen tulos hylätään,
      // jos uudempi lataus on jo käynnistetty.
      if (_disposed || requestId != _requestId) {
        return;
      }

      _events = List<CalendarEvent>.unmodifiable(result);
    } catch (error) {
      if (_disposed || requestId != _requestId) {
        return;
      }

      _error = error;
    } finally {
      if (!_disposed && requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Removes all event data immediately and invalidates outstanding loads.
  /// This is a UI memory reset, not a remote wipe of SDK/browser caches.
  void clear() {
    if (_disposed) return;
    _requestId++;
    _events = const [];
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  /// Lataa viimeksi käytetyn aikavälin uudelleen.
  ///
  /// Tätä kutsutaan myöhemmin aina onnistuneen
  /// lisäämisen, muokkaamisen tai poistamisen jälkeen.
  Future<void> refresh() async {
    final start = _rangeStart;
    final end = _rangeEnd;

    if (start == null || end == null) return;

    await loadRange(start, end);
  }

  /// Poimii ladatuista tapahtumista yhden päivän tapahtumat.
  ///
  /// Myös yön yli ja usean päivän mittaiset
  /// tapahtumat huomioidaan.
  List<CalendarEvent> eventsForDay(DateTime date) {
    final dayStart = DateTime(date.year, date.month, date.day);

    final dayEnd = DateTime(date.year, date.month, date.day + 1);

    return List<CalendarEvent>.unmodifiable(
      _events.where(
        (event) => event.start.isBefore(dayEnd) && event.end.isAfter(dayStart),
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;

    // Mitätöidään keskeneräiset lataukset.
    _requestId++;

    super.dispose();
  }
}
