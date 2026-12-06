import 'dart:async';

import 'package:flutter/material.dart';

import '../data/event_repository.dart';
import '../models/calendar_event.dart';
import 'widgets/event_form.dart';

/// Uuden tapahtuman luontinäkymä.
///
/// EventForm vastaa tietojen syöttämisestä ja validoinnista.
/// EventCreateScreen huolehtii tapahtuman tallentamisesta.
class EventCreateScreen extends StatefulWidget {
  const EventCreateScreen({
    super.key,
    required this.repository,
    required this.initialDate,
  });

  /// Tapahtumien tallennusrajapinta.
  final EventRepository repository;

  /// Kalenterista valittu aloituspäivä.
  final DateTime initialDate;

  @override
  State<EventCreateScreen> createState() => _EventCreateScreenState();
}

class _EventCreateScreenState extends State<EventCreateScreen> {
  /// Estää päällekkäiset tallennusyritykset.
  bool _isSaving = false;

  /// Tallennuksen mahdollinen virheilmoitus.
  String? _saveError;

  /// Tallentaa EventForm-lomakkeelta saadun tapahtuman.
  Future<void> _saveEvent(CalendarEvent event) async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      // Tallennetaan tapahtuma asynkronisesti.
      await widget.repository.addEvent(event);
    } catch (_) {
      if (!mounted) return;

      // Virheen jälkeen lomake jää näkyviin.
      // Käyttäjä voi yrittää tallennusta uudelleen.
      setState(() {
        _isSaving = false;
        _saveError = 'Tallennus epäonnistui. Yritä uudelleen.';
      });

      return;
    }

    if (!mounted) return;

    // Palautetaan tallennettu tapahtuma kalenterille.
    // Kalenteri voi päivittää näkymän oikeaan päivään.
    Navigator.of(context).pop<CalendarEvent>(event);
  }

  /// Peruuttaa tapahtuman lisäämisen.
  void _cancel() {
    if (_isSaving) return;

    Navigator.of(context).pop<CalendarEvent>();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Estetään paluu kesken tallennuksen.
      canPop: !_isSaving,

      child: Scaffold(
        appBar: AppBar(title: const Text('Lisää tapahtuma')),

        body: Column(
          children: [
            // Tallennuksen etenemisilmaisin.
            if (_isSaving)
              const LinearProgressIndicator(key: Key('event-create-saving')),

            // Mahdollinen tallennusvirhe.
            if (_saveError != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _saveError!,
                  key: const Key('event-create-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),

            // Varsinainen tapahtumalomake.
            Expanded(
              child: AbsorbPointer(
                absorbing: _isSaving,

                child: EventForm(
                  key: const Key('event-create-form'),

                  // Esitäytetään kalenterista valittu päivä.
                  initialDate: widget.initialDate,

                  // Tapahtuma tallennetaan vasta validoinnin
                  // onnistuttua.
                  onSaved: (event) {
                    unawaited(_saveEvent(event));
                  },

                  onCancel: _cancel,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
