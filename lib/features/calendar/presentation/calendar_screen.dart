import 'package:flutter/material.dart';

import 'package:taival/app/theme/app_colors.dart';
import 'package:taival/features/calendar/presentation/widgets/month_view.dart';
import 'package:taival/features/calendar/utils/calendar_date_utils.dart';
import 'package:taival/features/events/data/sample_event_repository.dart';
import 'package:taival/features/calendar/presentation/widgets/daily_event_list.dart';
import 'package:taival/features/calendar/presentation/widgets/week_view.dart';
import 'package:taival/features/calendar/presentation/widgets/event_category_filter.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Kalenterin käytettävissä olevat näkymät.
enum CalendarViewType { month, week }

/// Kalenterinäkymä ja sen tilan hallinta.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, this.initialDate});

  // Valinnainen aloituspäivä helpottaa testaamista.
  final DateTime? initialDate;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  // Paikallinen testitietovarasto.
  final SampleEventRepository _repository = SampleEventRepository();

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

    _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  /// Siirrytään edelliseen tai seuraavaan kuukauteen.
  void _changeMonth(int offset) {
    setState(() {
      _selectedDate = CalendarDateUtils.moveByMonths(_selectedDate, offset);

      _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
    });
  }

  /// Päivitetään käyttäjän valitsema päivä.
  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = CalendarDateUtils.dateOnly(date);

      _visibleMonth = DateTime(date.year, date.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Lasketaan valitun päivän kalenteriviikko.
    final weekDates = CalendarDateUtils.weekDates(_selectedDate);

    // Kuukausinäkymässä haetaan koko näkyvä kuukausiruudukko.
    // Viikkonäkymässä haetaan vain seitsemän päivää.
    final visibleDates = _viewType == CalendarViewType.month
        ? CalendarDateUtils.monthGrid(_visibleMonth)
        : weekDates;

    final lastVisibleDate = visibleDates.last;

    // Haetaan koko näkyvän ruudukon tapahtumat.
    final events = _repository.getEventsInRange(
      visibleDates.first,
      DateTime(
        lastVisibleDate.year,
        lastVisibleDate.month,
        lastVisibleDate.day + 1,
      ),
    );

    final selectedEvents = _repository.getEventsForDay(_selectedDate);

    // Suodatetaan näkyvän kalenterijakson tapahtumat.
    final filteredEvents = events
        .where((event) {
          return _selectedCategories.contains(event.category);
        })
        .toList(growable: false);

    // Suodatetaan valitun päivän tapahtumat.
    final filteredSelectedEvents = selectedEvents
        .where((event) {
          return _selectedCategories.contains(event.category);
        })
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
                            : _formatWeekRange(weekDates.first, weekDates.last),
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

                // Näytetään vain yksi kalenterinäkymä kerrallaan.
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

                // Selittävä viesti, jos kaikki kategoriat on piilotettu.
                if (_selectedCategories.isEmpty) ...[
                  const Text(
                    'Kaikki tapahtumakategoriat on piilotettu. '
                    'Valitse vähintään yksi kategoria.',
                  ),
                  const SizedBox(height: 12),
                ],

                // Valitun päivän suodatetut tapahtumat.
                DailyEventList(
                  selectedDate: _selectedDate,
                  events: filteredSelectedEvents,
                ),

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
