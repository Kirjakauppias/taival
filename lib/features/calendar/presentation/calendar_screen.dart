import 'package:flutter/material.dart';

import 'package:taival/app/theme/app_colors.dart';
import 'package:taival/features/calendar/presentation/widgets/month_view.dart';
import 'package:taival/features/calendar/utils/calendar_date_utils.dart';
import 'package:taival/features/events/data/sample_event_repository.dart';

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

  /// Muotoillaan päivä suomalaisittain.
  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final visibleDates = CalendarDateUtils.monthGrid(_visibleMonth);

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

                // Kuukausien välillä siirtyminen.
                Row(
                  children: [
                    IconButton(
                      key: const Key('previous-month'),
                      tooltip: 'Edellinen kuukausi',
                      onPressed: () => _changeMonth(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),

                    Expanded(
                      child: Center(
                        child: Text(
                          '${monthNames[_visibleMonth.month - 1]} '
                          '${_visibleMonth.year}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),

                    IconButton(
                      key: const Key('next-month'),
                      tooltip: 'Seuraava kuukausi',
                      onPressed: () => _changeMonth(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Kuukausikalenterin ruudukko.
                MonthView(
                  visibleMonth: _visibleMonth,
                  selectedDate: _selectedDate,
                  events: events,
                  onDateSelected: _selectDate,
                ),

                const SizedBox(height: 24),

                // Valitun päivän yhteenveto.
                Text(
                  'Valittu päivä: ${_formatDate(_selectedDate)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),

                const SizedBox(height: 8),

                Text('Tapahtumia: ${selectedEvents.length}'),

                const SizedBox(height: 20),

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
