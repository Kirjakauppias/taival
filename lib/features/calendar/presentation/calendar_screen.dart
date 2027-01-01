import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:taival/features/auth/presentation/controllers/auth_controller.dart';
import 'package:taival/features/calendar/data/calendar_access_verifier.dart';
import 'dart:async';

import 'package:taival/app/theme/app_colors.dart';
import 'package:taival/features/calendar/presentation/widgets/month_view.dart';
import 'package:taival/features/calendar/presentation/widgets/daily_event_list.dart';
import 'package:taival/features/calendar/presentation/widgets/week_view.dart';
import 'package:taival/features/calendar/presentation/widgets/event_category_filter.dart';
import 'package:taival/features/calendar/presentation/controllers/calendar_events_controller.dart';
import 'package:taival/features/calendar/utils/calendar_date_utils.dart';
import 'package:taival/features/events/data/event_repository.dart';
import 'package:taival/features/events/data/event_backend_selection.dart';
import 'package:taival/features/events/data/local_event_repository.dart';
import 'package:taival/features/events/data/shared_preferences_event_storage.dart';
import 'package:taival/features/events/models/event_category.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/presentation/event_create_screen.dart';
import 'package:taival/features/events/presentation/event_edit_screen.dart';
import 'package:taival/features/events/presentation/widgets/event_deletion_dialog.dart';

/// Kalenterin käytettävissä olevat näkymät.
enum CalendarViewType { month, week }

enum _CalendarAccessState { checking, allowed, denied, connectionError }

/// Kalenterinäkymä ja sen tilan hallinta.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    this.initialDate,
    this.repository,
    this.accessVerifier,
    this.authController,
  });

  /// Only the emulator Firestore preview supplies this server-only guard.
  final CalendarAccessVerifier? accessVerifier;
  final AuthController? authController;

  /// Valinnainen aloituspäivä testaamista varten.
  final DateTime? initialDate;

  /// Valinnainen tietovarasto.
  ///
  /// Tuotantosovellus käyttää LocalEventRepositorya.
  /// Testit voivat antaa oman EventRepository-toteutuksensa.
  final EventRepository? repository;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _accessInterval = Duration(seconds: 15);
  static const _accessTimeout = Duration(seconds: 8);
  Timer? _accessTimer;
  int _accessGeneration = 0;
  String? _observedUid;
  bool _checkingAccess = false;
  _CalendarAccessState _accessState = _CalendarAccessState.checking;
  bool get _readOnly => _eventsController.repository is ReadOnlyEventRepository;

  /// Asynkronisen tapahtumalatauksen hallinta.
  late CalendarEventsController _eventsController;

  /// Viimeksi pyydetty kalenterin aikaväli.
  ///
  /// Näiden avulla vältetään turhat tietovarastokyselyt,
  /// kun käyttäjä esimerkiksi vaihtaa vain valittua päivää.
  DateTime? _requestedRangeStart;
  DateTime? _requestedRangeEnd;

  late DateTime _selectedDate;
  late DateTime _visibleMonth;

  // Oletuksena näytetään kuukausikalenteri.
  CalendarViewType _viewType = CalendarViewType.month;

  static const monthNames = [
    'Tammikuu',
    'Helmikuu',
    'Maaliskuu',
    'Huhtikuu',
    'Toukokuu',
    'Kesäkuu',
    'Heinäkuu',
    'Elokuu',
    'Syyskuu',
    'Lokakuu',
    'Marraskuu',
    'Joulukuu',
  ];

  /// Näkyviin valitut tapahtumakategoriat.
  ///
  /// Oletuksena kaikki kategoriat ovat näkyvissä.
  Set<EventCategory> _selectedCategories = EventCategory.values.toSet();

  @override
  void initState() {
    super.initState();

    // Oletuksena valitaan nykyinen päivä.
    _selectedDate = CalendarDateUtils.dateOnly(
      widget.initialDate ?? DateTime.now(),
    );
    // Asetetaan kalenterin näkyvä kuukausi.
    _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);

    // Luodaan controller
    _eventsController = _createEventsController();

    _observedUid = widget.authController?.user?.uid;
    widget.authController?.addListener(_onAuthChanged);
    if (widget.accessVerifier == null) {
      _accessState = _CalendarAccessState.allowed;
      _loadVisibleRange();
    } else {
      _accessTimer = Timer.periodic(_accessInterval, (_) {
        unawaited(_verifyAccess());
      });
      if (widget.authController == null ||
          widget.authController!.isSignedIn) {
        unawaited(_verifyAccess());
      }
    }
  }

  /// Invalidate requests and remove already rendered events when the signed-in
  /// identity changes or ends. This cannot erase data held by a device.
  void _onAuthChanged() {
    if (!mounted) return;
    final userId = widget.authController?.isSignedIn == true
        ? widget.authController?.user?.uid
        : null;
    if (userId == _observedUid && userId != null) return;
    // Revoke the old identity's in-flight results even if a different
    // account signs in without first going through a signed-out frame.
    _observedUid = userId;
    _accessGeneration++;
    _eventsController.clear();
    setState(() {
      _accessState = widget.accessVerifier == null && userId != null
          ? _CalendarAccessState.allowed
          : _CalendarAccessState.checking;
    });
    if (userId != null && widget.accessVerifier != null) {
      unawaited(_verifyAccess());
    }
  }

  /// A server-only check: cached Firestore results can never grant access.
  /// If the server cannot be reached, hide all remote calendar data.
  Future<void> _verifyAccess() async {
    final verifier = widget.accessVerifier;
    if (verifier == null || !mounted || _checkingAccess ||
        (widget.authController != null &&
            widget.authController!.isSignedIn == false)) {
      return;
    }
    _checkingAccess = true;
    final generation = ++_accessGeneration;
    _eventsController.clear();
    setState(() => _accessState = _CalendarAccessState.checking);
    try {
      await verifier.verifyAccess().timeout(_accessTimeout);
      if (!mounted || generation != _accessGeneration ||
          (widget.authController != null &&
              !widget.authController!.isSignedIn)) {
        return;
      }
      setState(() => _accessState = _CalendarAccessState.allowed);
      _requestedRangeStart = null;
      _requestedRangeEnd = null;
      _loadVisibleRange();
    } on FirebaseException catch (error) {
      if (!mounted || generation != _accessGeneration) return;
      _eventsController.clear();
      setState(() {
        _accessState = error.code == 'permission-denied'
            ? _CalendarAccessState.denied
            : _CalendarAccessState.connectionError;
      });
    } catch (_) {
      if (!mounted || generation != _accessGeneration) return;
      _eventsController.clear();
      setState(() => _accessState = _CalendarAccessState.connectionError);
    } finally {
      _checkingAccess = false;
      // An account switch may have invalidated this check while it was
      // running. Do not wait for the next timer tick to verify the new UID.
      if (mounted && generation != _accessGeneration &&
          widget.authController?.isSignedIn == true) {
        unawaited(_verifyAccess());
      }
    }
  }

  /// Siirrytään edelliseen tai seuraavaan kuukauteen.
  void _changeMonth(int offset) {
    setState(() {
      _selectedDate = CalendarDateUtils.moveByMonths(_selectedDate, offset);

      _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
    });

    // Pyydetään uuden kuukauden tapahtumat.
    _loadVisibleRange();
  }

  /// Päivitetään käyttäjän valitsema päivä.
  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = CalendarDateUtils.dateOnly(date);

      _visibleMonth = DateTime(date.year, date.month);
    });

    // Controller ei tee uutta hakua, jos näkyvä
    // aikaväli pysyi samana.
    _loadVisibleRange();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _eventsController,
      builder: (context, _) {
        final weekDates = CalendarDateUtils.weekDates(_selectedDate);

        // Tapahtumat saadaan controllerin muistissa
        // olevasta viimeisimmästä lataustuloksesta.
        final events = _eventsController.events;

        final selectedEvents = _eventsController.eventsForDay(_selectedDate);

        final filteredEvents = events
            .where((event) => _selectedCategories.contains(event.category))
            .toList(growable: false);

        final filteredSelectedEvents = selectedEvents
            .where((event) => _selectedCategories.contains(event.category))
            .toList(growable: false);

        return SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Kuukausikalenteri',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),

                    const SizedBox(height: 8),

                    if (_readOnly) ...[
                      const Text(
                        'Firestore-emulaattorin esikatselu – vain luku. '
                        'Lisääminen, muokkaaminen ja poistaminen on estetty.',
                        key: Key('calendar-read-only-notice'),
                      ),
                      const SizedBox(height: 12),
                    ],

                    Align(
                      alignment: Alignment.centerRight,

                      child: FilledButton.icon(
                        key: const Key('calendar-add-event'),

                        onPressed: _readOnly ? null : _openEventCreateScreen,

                        icon: const Icon(Icons.add),

                        label: const Text('Lisää tapahtuma'),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Kuukausi- ja viikkonäkymän valitsin.
                    SegmentedButton<CalendarViewType>(
                      key: const Key('calendar-view-selector'),
                      segments: const [
                        ButtonSegment<CalendarViewType>(
                          value: CalendarViewType.month,
                          label: Text('Kuukausi'),
                        ),
                        ButtonSegment<CalendarViewType>(
                          value: CalendarViewType.week,
                          label: Text('Viikko'),
                        ),
                      ],
                      selected: {_viewType},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) {
                        _changeView(selection.first);
                      },
                    ),

                    const SizedBox(height: 16),

                    // Kuukauden tai viikon navigointi.
                    Row(
                      children: [
                        IconButton(
                          key: Key(
                            _viewType == CalendarViewType.month
                                ? 'previous-month'
                                : 'previous-week',
                          ),
                          tooltip: _viewType == CalendarViewType.month
                              ? 'Edellinen kuukausi'
                              : 'Edellinen viikko',
                          onPressed: () {
                            if (_viewType == CalendarViewType.month) {
                              _changeMonth(-1);
                            } else {
                              _changeWeek(-1);
                            }
                          },
                          icon: const Icon(Icons.chevron_left),
                        ),

                        Expanded(
                          child: Text(
                            _viewType == CalendarViewType.month
                                ? '${monthNames[_visibleMonth.month - 1]} '
                                      '${_visibleMonth.year}'
                                : _formatWeekRange(
                                    weekDates.first,
                                    weekDates.last,
                                  ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),

                        IconButton(
                          key: Key(
                            _viewType == CalendarViewType.month
                                ? 'next-month'
                                : 'next-week',
                          ),
                          tooltip: _viewType == CalendarViewType.month
                              ? 'Seuraava kuukausi'
                              : 'Seuraava viikko',
                          onPressed: () {
                            if (_viewType == CalendarViewType.month) {
                              _changeMonth(1);
                            } else {
                              _changeWeek(1);
                            }
                          },
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Never render previously downloaded events while
                    // approval is unverified, denied, or server unreachable.
                    if (_accessState != _CalendarAccessState.allowed) ...[
                      Text(
                        switch (_accessState) {
                          _CalendarAccessState.checking =>
                            'Tarkistetaan kalenterin käyttöoikeutta...',
                          _CalendarAccessState.denied =>
                            'Käyttöoikeus kalenteriin on päättynyt.',
                          _CalendarAccessState.connectionError =>
                            'Yhteys katkesi. Kalenterin käyttöoikeutta ei voida tarkistaa.',
                          _CalendarAccessState.allowed => '',
                        },
                        key: const Key('calendar-access-status'),
                      ),
                      if (_accessState != _CalendarAccessState.checking)
                        OutlinedButton(
                          key: const Key('calendar-access-retry'),
                          onPressed: () => unawaited(_verifyAccess()),
                          child: const Text('Tarkista uudelleen'),
                        ),
                    ]
                    // Lataus on vielä kesken.
                    else if (_eventsController.isLoading) ...[
                      const LinearProgressIndicator(
                        key: Key('calendar-events-loading'),
                      ),
                      const SizedBox(height: 12),
                      const Text('Ladataan tapahtumia...'),
                    ]
                    // Tietovaraston lukeminen epäonnistui.
                    else if (_eventsController.error != null) ...[
                      Text(
                        'Tapahtumien lataaminen epäonnistui.',
                        key: const Key('calendar-events-error'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          key: const Key('calendar-events-retry'),
                          onPressed: () {
                            unawaited(_eventsController.refresh());
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Yritä uudelleen'),
                        ),
                      ),
                    ]
                    // Tapahtumat on ladattu onnistuneesti.
                    else ...[
                      if (_viewType == CalendarViewType.month)
                        MonthView(
                          visibleMonth: _visibleMonth,
                          selectedDate: _selectedDate,
                          events: filteredEvents,
                          onDateSelected: _selectDate,
                        )
                      else
                        WeekView(
                          selectedDate: _selectedDate,
                          events: filteredEvents,
                          onDateSelected: _selectDate,
                        ),

                      if (_selectedCategories.isEmpty) ...[
                        const Text(
                          'Kaikki tapahtumakategoriat on piilotettu. '
                          'Valitse vähintään yksi kategoria.',
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Päivän tapahtumat tulevat samasta lataustuloksesta
                      // kuin kuukausi- ja viikkonäkymän merkinnät.
                      DailyEventList(
                        selectedDate: _selectedDate,
                        events: filteredSelectedEvents,
                        onEdit: _readOnly ? null : _openEventEditScreen,
                        onDelete: _readOnly ? null : _deleteCalendarEvent,
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Erotetaan suodattimet tapahtumaluettelosta.
                    const Divider(),

                    const SizedBox(height: 12),

                    // Tapahtumakategorioiden suodattimet.
                    EventCategoryFilter(
                      selectedCategories: _selectedCategories,
                      onChanged: _changeCategories,
                    ),

                    // Värien selitteet.
                    const Wrap(
                      spacing: 16,
                      runSpacing: 10,
                      children: [
                        _CategoryLegend(
                          label: 'Työvuorot',
                          color: AppColors.workShift,
                        ),
                        _CategoryLegend(
                          label: 'Omat menot',
                          color: AppColors.personalA,
                        ),
                        _CategoryLegend(
                          label: 'Kumppanin menot',
                          color: AppColors.personalB,
                        ),
                        _CategoryLegend(
                          label: 'Yhteiset menot',
                          color: AppColors.sharedEvent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Siirrytään edelliseen tai seuraavaan viikkoon.
  ///
  /// Valittu viikonpäivä säilyy samana.
  void _changeWeek(int offset) {
    final newDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day + offset * 7,
    );

    // Käytetään olemassa olevaa päivän valintametodia.
    _selectDate(newDate);
  }

  /// Vaihdetaan kuukausi- ja viikkonäkymän välillä.
  void _changeView(CalendarViewType view) {
    setState(() {
      _viewType = view;

      // Varmistetaan, että kuukausinäkymä avautuu
      // valitun päivämäärän kuukauteen.
      _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
    });

    _loadVisibleRange();
  }

  /// Muotoillaan viikkonäkymän päivämääräväli.
  String _formatWeekRange(DateTime first, DateTime last) {
    // Jos viikko ulottuu kahdelle kalenterivuodelle,
    // näytetään molemmat vuosiluvut.
    if (first.year != last.year) {
      return '${first.day}.${first.month}.${first.year}'
          '–${last.day}.${last.month}.${last.year}';
    }

    return '${first.day}.${first.month}.'
        '–${last.day}.${last.month}.${last.year}';
  }

  /// Päivittää näkyviin valitut tapahtumakategoriat.
  void _changeCategories(Set<EventCategory> categories) {
    setState(() {
      _selectedCategories = {...categories};
    });
  }

  /// Luo tapahtumien latausta hallitsevan controllerin.
  CalendarEventsController _createEventsController() {
    // Tuotannossa käytetään selaimen pysyvää tallennusta.
    // Testeissä käytetään widgetille annettua repositorya.
    final repository =
        widget.repository ??
        LocalEventRepository(storage: SharedPreferencesEventStorage());

    return CalendarEventsController(repository);
  }

  /// Laskee kalenterissa näkyvän aikavälin ja lataa
  /// tapahtumat vain silloin, kun aikaväli vaihtuu.
  void _loadVisibleRange() {
    if (_accessState != _CalendarAccessState.allowed) return;
    final dates = _viewType == CalendarViewType.month
        ? CalendarDateUtils.monthGrid(_visibleMonth)
        : CalendarDateUtils.weekDates(_selectedDate);

    final first = dates.first;
    final last = dates.last;

    // Aikavälin loppuraja on poissulkeva.
    final rangeStart = DateTime(first.year, first.month, first.day);

    final rangeEnd = DateTime(last.year, last.month, last.day + 1);

    // Samaa aikaväliä ei ladata tarpeettomasti uudelleen.
    if (_requestedRangeStart == rangeStart && _requestedRangeEnd == rangeEnd) {
      return;
    }

    _requestedRangeStart = rangeStart;
    _requestedRangeEnd = rangeEnd;

    // Lataus on asynkroninen.
    // Controller ilmoittaa valmistumisesta kuuntelijoille.
    unawaited(_eventsController.loadRange(rangeStart, rangeEnd));
  }

  /// Avaa uuden tapahtuman lisäämisnäkymän.
  Future<void> _openEventCreateScreen() async {
    // Navigoidaan lomakkeeseen ja odotetaan sen tulosta.
    final createdEvent = await Navigator.of(context).push<CalendarEvent>(
      MaterialPageRoute<CalendarEvent>(
        builder: (context) => EventCreateScreen(
          repository: _eventsController.repository,
          initialDate: _selectedDate,
        ),
      ),
    );

    // Null tarkoittaa, että käyttäjä peruutti.
    if (!mounted || createdEvent == null) {
      return;
    }

    // Tallennettu tapahtuma saattaa olla eri kuukaudessa
    // kuin aiemmin valittu päivä.
    final previousRangeStart = _requestedRangeStart;
    final previousRangeEnd = _requestedRangeEnd;

    setState(() {
      _selectedDate = CalendarDateUtils.dateOnly(createdEvent.start);

      _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
    });

    // Ladataan oikean kalenterijakson tiedot.
    _loadVisibleRange();

    // Jos aikaväli ei vaihtunut, _loadVisibleRange()
    // ei käynnistä uutta latausta. Tällöin pakotetaan
    // nykyisen jakson päivitys.
    if (previousRangeStart == _requestedRangeStart &&
        previousRangeEnd == _requestedRangeEnd) {
      unawaited(_eventsController.refresh());
    }

    // Tallennus on jo onnistunut, joten voidaan
    // ilmoittaa onnistumisesta käyttäjälle.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Tapahtuma lisätty.')));
  }

  /// Avaa valitun tapahtuman muokkausnäkymän.
  Future<void> _openEventEditScreen(CalendarEvent event) async {
    // Avataan valmis EventEditScreen.
    // Paluuarvo on päivitetty tapahtuma tai null,
    // jos käyttäjä peruuttaa muokkauksen.
    final updatedEvent = await Navigator.of(context).push<CalendarEvent>(
      MaterialPageRoute<CalendarEvent>(
        builder: (editContext) => EventEditScreen(
          eventId: event.id,
          repository: _eventsController.repository,

          // Peruuttaminen sulkee muokkausnäkymän.
          onCancel: () {
            Navigator.of(editContext).pop();
          },

          // EventEditScreen tallentaa ensin tapahtuman.
          // Onnistumisen jälkeen palataan kalenteriin.
          onSaved: (savedEvent) {
            Navigator.of(editContext).pop(savedEvent);
          },
        ),
      ),
    );

    // Jos muokkaus peruutettiin tai kalenteri on
    // poistettu widget-puusta, ei tehdä mitään.
    if (!mounted || updatedEvent == null) {
      return;
    }

    // Tallennetaan nykyinen haettu aikaväli vertailua varten.
    final previousRangeStart = _requestedRangeStart;
    final previousRangeEnd = _requestedRangeEnd;

    // Siirrytään päivitetyn tapahtuman aloituspäivään.
    // Tämä on tärkeää, jos päivämäärää muutettiin.
    setState(() {
      _selectedDate = CalendarDateUtils.dateOnly(updatedEvent.start);

      _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
    });

    // Pyydetään nykyisen näkyvän jakson tapahtumat.
    _loadVisibleRange();

    // Jos näkyvä aikaväli pysyi samana,
    // pakotetaan sen tapahtumien uudelleenlataus.
    if (previousRangeStart == _requestedRangeStart &&
        previousRangeEnd == _requestedRangeEnd) {
      await _eventsController.refresh();
    }

    if (!mounted) return;

    // Ilmoitetaan onnistuneesta muokkauksesta.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Tapahtuma päivitetty.')));
  }

  /// Avaa tapahtuman poistamisen vahvistusdialogin.
  ///
  /// Itse poistaminen tapahtuu EventDeletionDialogissa.
  /// Tämä metodi vastaa kalenterin päivittämisestä.
  Future<void> _deleteCalendarEvent(CalendarEvent event) async {
    // Näytetään vahvistusdialogi.
    final deleted = await showEventDeletionDialog(
      context: context,
      event: event,
      repository: _eventsController.repository,
    );

    // Käyttäjä peruutti tai CalendarScreen on poistettu.
    if (!mounted || !deleted) {
      return;
    }

    // Tapahtuma poistettiin onnistuneesti.
    // Ladataan näkyvän kalenterijakson tapahtumat uudelleen.
    await _eventsController.refresh();

    if (!mounted) return;

    // Poistaminen onnistui, mutta tapahtumien
    // uudelleenlataaminen voi silti epäonnistua.
    if (_eventsController.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tapahtuma poistettiin, mutta kalenterin '
            'päivittäminen epäonnistui.',
          ),
        ),
      );
      return;
    }

    // Ilmoitetaan onnistuneesta poistamisesta.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Tapahtuma poistettu.')));
  }

  /// Jos testin tai ylätason widgetin repository vaihtuu,
  /// luodaan controller uudelleen.
  @override
  void didUpdateWidget(covariant CalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.authController, widget.authController)) {
      oldWidget.authController?.removeListener(_onAuthChanged);
      widget.authController?.addListener(_onAuthChanged);
      _onAuthChanged();
    }
    if (!identical(oldWidget.accessVerifier, widget.accessVerifier)) {
      _accessTimer?.cancel();
      _accessGeneration++;
      _accessState = widget.accessVerifier == null
          ? _CalendarAccessState.allowed
          : _CalendarAccessState.checking;
      _eventsController.clear();
      if (widget.accessVerifier != null) {
        _accessTimer = Timer.periodic(_accessInterval, (_) {
          unawaited(_verifyAccess());
        });
        unawaited(_verifyAccess());
      } else {
        _accessTimer = null;
      }
    }
    if (!identical(oldWidget.repository, widget.repository)) {
      _eventsController.dispose();

      _eventsController = _createEventsController();

      _requestedRangeStart = null;
      _requestedRangeEnd = null;

      _loadVisibleRange();
    }
  }

  @override
  void dispose() {
    _accessTimer?.cancel();
    _accessGeneration++;
    widget.authController?.removeListener(_onAuthChanged);
    // Vapautetaan kuuntelijat ja mitätöidään
    // mahdolliset keskeneräiset lataukset.
    _eventsController.dispose();
    super.dispose();
  }
}

/// Yksittäisen tapahtumakategorian väriselite.
class _CategoryLegend extends StatelessWidget {
  const _CategoryLegend({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}
