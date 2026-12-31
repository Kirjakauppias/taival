import 'package:flutter/material.dart';

import '../data/event_repository.dart';
import '../data/versioned_event_repository.dart';
import '../data/firestore_event_write_errors.dart';
import '../models/calendar_event.dart';
import 'widgets/event_form.dart';

/// Näyttö olemassa olevan kalenteritapahtuman muokkaamiseen.
class EventEditScreen extends StatefulWidget {
  const EventEditScreen({
    super.key,
    required this.eventId,
    required this.repository,
    required this.onCancel,
    this.onSaved,
  });

  /// Muokattavan tapahtuman yksilöllinen tunniste.
  final String eventId;

  /// Tapahtumien hakemiseen ja päivittämiseen käytettävä rajapinta.
  final EventRepository repository;

  /// Kutsutaan, kun käyttäjä peruuttaa muokkauksen.
  final VoidCallback onCancel;

  /// Kutsutaan onnistuneen tallennuksen jälkeen.
  final ValueChanged<CalendarEvent>? onSaved;

  @override
  State<EventEditScreen> createState() => _EventEditScreenState();
}

class _EventEditScreenState extends State<EventEditScreen> {
  late Future<CalendarEvent?> _eventFuture;

  bool _isSaving = false;
  bool _saveSucceeded = false;
  String? _saveError;
  int? _observedRevision;

  @override
  void initState() {
    super.initState();

    // Haetaan tapahtuma vain kerran näkymän avautuessa.
    _eventFuture = _loadEvent();
  }

  @override
  void didUpdateWidget(covariant EventEditScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Jos näkymään annetaan toinen tapahtuma tai repository,
    // sen tiedot pitää ladata uudelleen.
    if (oldWidget.eventId != widget.eventId ||
        oldWidget.repository != widget.repository) {
      _eventFuture = widget.repository.getEventById(widget.eventId);
      _isSaving = false;
      _saveSucceeded = false;
      _saveError = null;
    }
  }

  Future<CalendarEvent?> _loadEvent() async {
    final repository = widget.repository;
    final eventId = widget.eventId;
    _observedRevision = null;
    if (repository is VersionedEventRepository) {
      final snapshot = await repository.getVersionedCalendarEventById(eventId);
      if (_isCurrentRequest(eventId, repository)) {
        _observedRevision = snapshot?.revision;
      }
      return snapshot?.event;
    }
    return repository.getEventById(eventId);
  }

  /// Yrittää ladata tapahtuman uudelleen.
  void _retryLoad() {
    setState(() {
      _eventFuture = widget.repository.getEventById(widget.eventId);
      _saveError = null;
      _saveSucceeded = false;
    });
  }

  /// Tarkistaa, käsitelläänkö edelleen samaa tapahtumaa.
  ///
  /// Tämä suojaa näkymää tilanteessa, jossa käyttäjä vaihtaa
  /// toiseen tapahtumaan kesken asynkronisen tallennuksen.
  bool _isCurrentRequest(String eventId, EventRepository repository) {
    return mounted &&
        widget.eventId == eventId &&
        identical(widget.repository, repository);
  }

  /// Tallentaa EventForm-lomakkeelta saadun tapahtuman.
  Future<void> _saveEvent(CalendarEvent updatedEvent) async {
    // Estetään useat samanaikaiset tallennusyritykset.
    if (_isSaving) return;

    // Muokkaus ei saa vaihtaa tapahtuman tunnistetta.
    if (updatedEvent.id != widget.eventId) {
      setState(() {
        _saveError = 'Tapahtuman tunniste ei täsmää.';
        _saveSucceeded = false;
      });
      return;
    }

    final currentId = widget.eventId;
    final currentRepository = widget.repository;
    final observedRevision = _observedRevision;

    setState(() {
      _isSaving = true;
      _saveError = null;
      _saveSucceeded = false;
    });

    try {
      // Päivitetään tapahtuma, ei lisätä uutta.
      if (currentRepository is VersionedEventRepository) {
        if (observedRevision == null) {
          throw StateError('Missing revision for event update.');
        }
        await currentRepository.updateEventIfRevision(
          updatedEvent,
          expectedRevision: observedRevision,
        );
      } else {
        await currentRepository.updateEvent(updatedEvent);
      }
    } catch (error) {
      if (!_isCurrentRequest(currentId, currentRepository)) {
        return;
      }

      // Virheen jälkeen lomaketta ei tyhjennetä.
      // Käyttäjä voi korjata tietoja tai yrittää uudelleen.
      setState(() {
        _isSaving = false;
        _saveError = error is FirestoreEventConflictException
            ? 'Tapahtumaa on muokattu toisella laitteella. '
                  'Muutoksiasi ei tallennettu. Voit tarkistaa uusimman version '
                  'lataamalla tapahtuman uudelleen.'
            : error is FirestoreEventNotFoundException
            ? 'Tapahtuma on poistettu toisella laitteella. '
                  'Muutoksiasi ei tallennettu.'
            : 'Tallennus epäonnistui. '
                  'Tarkista, että tapahtuma on edelleen olemassa, '
                  'ja yritä uudelleen.';
      });
      return;
    }

    if (!_isCurrentRequest(currentId, currentRepository)) {
      return;
    }

    setState(() {
      _isSaving = false;
      _saveSucceeded = true;
      _saveError = null;
    });

    // Ilmoitetaan onnistumisesta näkymän käyttäjälle.
    widget.onSaved?.call(updatedEvent);
  }

  /// Näyttää virheilmoituksen ja toimintopainikkeet.
  Widget _buildLoadMessage({
    required String message,
    required String messageKey,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, key: Key(messageKey), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              children: [
                OutlinedButton(
                  key: const Key('event-edit-retry'),
                  onPressed: _retryLoad,
                  child: const Text('Yritä uudelleen'),
                ),
                TextButton(
                  onPressed: widget.onCancel,
                  child: const Text('Peruuta'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Rakentaa varsinaisen muokkauslomakkeen.
  Widget _buildEditor(CalendarEvent event) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        if (_isSaving)
          const LinearProgressIndicator(key: Key('event-edit-saving')),

        if (_saveSucceeded)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Muutokset tallennettu.',
              key: const Key('event-edit-success'),
              style: TextStyle(color: colorScheme.primary),
            ),
          ),

        if (_saveError != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              _saveError!,
              key: const Key('event-edit-save-error'),
              style: TextStyle(color: colorScheme.error),
            ),
          ),

        if (_saveError != null && widget.repository is VersionedEventRepository)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('event-edit-reload-latest'),
              onPressed: _isSaving ? null : _retryLoad,
              child: const Text(
                'Lataa uusin versio (hylkää lomakkeen muutokset)',
              ),
            ),
          ),

        Expanded(
          // Estetään lomakkeen käyttäminen tallennuksen aikana.
          child: AbsorbPointer(
            key: const Key('event-edit-absorber'),
            absorbing: _isSaving,
            child: EventForm(
              key: ValueKey('edit-${event.id}-${_observedRevision ?? 'local'}'),
              initialEvent: event,
              onSaved: _saveEvent,
              onCancel: widget.onCancel,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tapahtuman muokkaus')),
      body: FutureBuilder<CalendarEvent?>(
        future: _eventFuture,
        builder: (context, snapshot) {
          // Tapahtuman haku on kesken.
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(key: Key('event-edit-loading')),
            );
          }

          // Tallennustilasta lukeminen epäonnistui.
          if (snapshot.hasError) {
            return _buildLoadMessage(
              message: 'Tapahtuman lataaminen epäonnistui.',
              messageKey: 'event-edit-load-error',
            );
          }

          final event = snapshot.data;

          // Annetulla ID:llä ei löytynyt tapahtumaa.
          if (event == null) {
            return _buildLoadMessage(
              message: 'Tapahtumaa ei löytynyt.',
              messageKey: 'event-edit-not-found',
            );
          }

          return _buildEditor(event);
        },
      ),
    );
  }
}
