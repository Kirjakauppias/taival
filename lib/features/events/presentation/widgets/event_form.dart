import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../models/calendar_event.dart';
import '../../models/event_category.dart';

/// Uuden tapahtuman lisäämiseen ja myöhemmin
/// myös olemassa olevan tapahtuman muokkaamiseen
/// tarkoitettu lomake.
class EventForm extends StatefulWidget {
  const EventForm({
    super.key,
    required this.onSaved,
    required this.onCancel,
    this.initialDate,
    this.initialEvent,
    this.initialStartTime = const TimeOfDay(hour: 9, minute: 0),
    this.initialEndTime = const TimeOfDay(hour: 10, minute: 0),
  });

  /// Kutsutaan, kun lomake on läpäissyt validoinnin.
  /// Vastaanottaja päättää, miten tapahtuma tallennetaan.
  final ValueChanged<CalendarEvent> onSaved;

  /// Kutsutaan, kun käyttäjä peruuttaa.
  final VoidCallback onCancel;

  /// Uuden tapahtuman ehdotettu aloituspäivä.
  final DateTime? initialDate;

  /// Muokattava tapahtuma. Null tarkoittaa uutta tapahtumaa.
  final CalendarEvent? initialEvent;

  /// Uuden tapahtuman oletuskellonajat.
  final TimeOfDay initialStartTime;
  final TimeOfDay initialEndTime;

  @override
  State<EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<EventForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late EventCategory _category;
  late DateTime _startDate;
  late DateTime _endDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  late bool _isAllDay;

  String? _rangeError;

  @override
  void initState() {
    super.initState();

    final event = widget.initialEvent;
    final initialDate = event?.start ?? widget.initialDate ?? DateTime.now();

    _titleController = TextEditingController(text: event?.title ?? '');

    _descriptionController = TextEditingController(
      text: event?.description ?? '',
    );

    _category = event?.category ?? EventCategory.personalA;
    _isAllDay = event?.isAllDay ?? false;

    _startDate = DateTime(initialDate.year, initialDate.month, initialDate.day);

    // CalendarEvent käyttää poissulkevaa loppupäivää.
    // Muokkauslomakkeessa näytetään kuitenkin viimeinen
    // päivä, joka kuuluu koko päivän tapahtumaan.
    final displayedEnd = event == null
        ? initialDate
        : event.isAllDay
        ? DateTime(event.end.year, event.end.month, event.end.day - 1)
        : event.end;

    _endDate = DateTime(
      displayedEnd.year,
      displayedEnd.month,
      displayedEnd.day,
    );

    _startTime = event == null
        ? widget.initialStartTime
        : TimeOfDay.fromDateTime(event.start);

    _endTime = event == null
        ? widget.initialEndTime
        : TimeOfDay.fromDateTime(event.end);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Tapahtumakategorian nimi käyttöliittymässä.
  String _categoryLabel(EventCategory category) {
    return switch (category) {
      EventCategory.workShift => 'Työvuorot',
      EventCategory.personalA => 'Omat menot',
      EventCategory.personalB => 'Kumppanin menot',
      EventCategory.shared => 'Yhteiset menot',
    };
  }

  /// Muotoilee päivämäärän muotoon pp.kk.vvvv.
  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  /// Muotoilee kellonajan muotoon hh.mm.
  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour.$minute';
  }

  /// Yhdistää valitun päivän ja kellonajan.
  DateTime _combine(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  /// Näyttää Flutterin päivämäärävalitsimen.
  Future<void> _pickDate(bool isStart) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      helpText: isStart ? 'Valitse aloituspäivä' : 'Valitse päättymispäivä',
    );

    if (!mounted || selected == null) return;

    setState(() {
      if (isStart) {
        _startDate = selected;

        // Kun aloituspäivä siirtyy eteenpäin,
        // siirretään tarvittaessa myös loppupäivä.
        if (_endDate.isBefore(selected)) {
          _endDate = selected;
        }
      } else {
        _endDate = selected;
      }

      _rangeError = null;
    });
  }

  /// Näyttää Flutterin kellonaikavalitsimen.
  Future<void> _pickTime(bool isStart) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );

    if (!mounted || selected == null) return;

    setState(() {
      if (isStart) {
        _startTime = selected;
      } else {
        _endTime = selected;
      }

      _rangeError = null;
    });
  }

  /// Tarkistaa tiedot ja muodostaa CalendarEvent-olion.
  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    late final DateTime start;
    late final DateTime end;

    if (_isAllDay) {
      // Koko päivän tapahtuma alkaa keskiyöllä.
      start = DateTime(_startDate.year, _startDate.month, _startDate.day);

      // Käyttäjän valitsema loppupäivä kuuluu tapahtumaan.
      // Mallille annetaan seuraava keskiyö.
      end = DateTime(_endDate.year, _endDate.month, _endDate.day + 1);
    } else {
      start = _combine(_startDate, _startTime);
      end = _combine(_endDate, _endTime);
    }

    if (!start.isBefore(end)) {
      setState(() {
        _rangeError = 'Päättymisajan on oltava alkamisajan jälkeen.';
      });
      return;
    }

    setState(() {
      _rangeError = null;
    });

    final description = _descriptionController.text.trim();

    final event = CalendarEvent(
      id: widget.initialEvent?.id ?? const Uuid().v4(),
      title: _titleController.text.trim(),
      description: description.isEmpty ? null : description,
      start: start,
      end: end,
      category: _category,
      isAllDay: _isAllDay,
    );

    widget.onSaved(event);
  }

  /// Päivämäärän valintakenttä.
  Widget _dateField({
    required String label,
    required String buttonKey,
    required DateTime date,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 230,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: Key(buttonKey),
              onPressed: onPressed,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(_formatDate(date)),
            ),
          ),
        ],
      ),
    );
  }

  /// Kellonajan valintakenttä.
  Widget _timeField({
    required String label,
    required String buttonKey,
    required TimeOfDay time,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 230,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: Key(buttonKey),
              onPressed: onPressed,
              icon: const Icon(Icons.schedule),
              label: Text(_formatTime(time)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialEvent != null;

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isEditing ? 'Muokkaa tapahtumaa' : 'Uusi tapahtuma',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),

                  const SizedBox(height: 24),

                  TextFormField(
                    key: const Key('event-title'),
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Otsikko *',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 100,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Anna tapahtumalle otsikko.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    key: const Key('event-description'),
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Kuvaus (valinnainen)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                    maxLength: 1000,
                  ),

                  const SizedBox(height: 12),

                  DropdownButtonFormField<EventCategory>(
                    key: const Key('event-category'),
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'Kategoria',
                      border: OutlineInputBorder(),
                    ),
                    items: EventCategory.values.map((category) {
                      return DropdownMenuItem(
                        value: category,
                        child: Text(_categoryLabel(category)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _category = value;
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  SwitchListTile.adaptive(
                    key: const Key('event-all-day'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Koko päivän tapahtuma'),
                    value: _isAllDay,
                    onChanged: (value) {
                      setState(() {
                        _isAllDay = value;
                        _rangeError = null;
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      _dateField(
                        label: 'Alkupäivä',
                        buttonKey: 'event-start-date',
                        date: _startDate,
                        onPressed: () => _pickDate(true),
                      ),
                      _dateField(
                        label: 'Loppupäivä',
                        buttonKey: 'event-end-date',
                        date: _endDate,
                        onPressed: () => _pickDate(false),
                      ),
                    ],
                  ),

                  if (!_isAllDay) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      children: [
                        _timeField(
                          label: 'Alkuaika',
                          buttonKey: 'event-start-time',
                          time: _startTime,
                          onPressed: () => _pickTime(true),
                        ),
                        _timeField(
                          label: 'Loppuaika',
                          buttonKey: 'event-end-time',
                          time: _endTime,
                          onPressed: () => _pickTime(false),
                        ),
                      ],
                    ),
                  ],

                  if (_rangeError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _rangeError!,
                      key: const Key('event-range-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      OutlinedButton(
                        key: const Key('event-cancel'),
                        onPressed: widget.onCancel,
                        child: const Text('Peruuta'),
                      ),
                      FilledButton(
                        key: const Key('event-save'),
                        onPressed: _submit,
                        child: Text(
                          isEditing ? 'Tallenna muutokset' : 'Lisää tapahtuma',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
