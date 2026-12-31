import 'package:flutter/material.dart';

import '../../data/event_repository.dart';
import '../../data/versioned_event_repository.dart';
import '../../data/firestore_event_write_errors.dart';
import '../../models/calendar_event.dart';

/// Avaa tapahtuman poistamisen vahvistusdialogin.
///
/// Palauttaa:
/// - true: tapahtuma poistettiin onnistuneesti
/// - false: poisto peruutettiin tai dialogi suljettiin
Future<bool> showEventDeletionDialog({
  required BuildContext context,
  required CalendarEvent event,
  required EventRepository repository,
}) async {
  final result = await showDialog<bool>(
    context: context,

    // Ulkopuolelle napauttaminen ei sulje dialogia.
    barrierDismissible: false,

    builder: (dialogContext) {
      return EventDeletionDialog(event: event, repository: repository);
    },
  );

  return result ?? false;
}

/// Dialogi, joka vahvistaa tapahtuman poistamisen.
class EventDeletionDialog extends StatefulWidget {
  const EventDeletionDialog({
    super.key,
    required this.event,
    required this.repository,
  });

  /// Poistettava tapahtuma.
  final CalendarEvent event;

  /// Tapahtumien tietovarastorajapinta.
  final EventRepository repository;

  @override
  State<EventDeletionDialog> createState() => _EventDeletionDialogState();
}

class _EventDeletionDialogState extends State<EventDeletionDialog> {
  /// Onko poistaminen kesken?
  bool _isDeleting = false;

  /// Mahdollinen virheilmoitus.
  String? _errorMessage;
  bool _isLoadingRevision = false;
  int? _observedRevision;
  CalendarEvent? _observedEvent;

  @override
  void initState() {
    super.initState();
    _loadVersionedSnapshot();
  }

  /// Read at dialog open, not at delete confirmation.
  Future<void> _loadVersionedSnapshot() async {
    final repository = widget.repository;
    if (repository is! VersionedEventRepository) return;

    setState(() {
      _isLoadingRevision = true;
      _errorMessage = null;
      _observedRevision = null;
      _observedEvent = null;
    });
    try {
      final snapshot = await repository.getVersionedCalendarEventById(
        widget.event.id,
      );
      if (!mounted) return;
      setState(() {
        _isLoadingRevision = false;
        _observedRevision = snapshot?.revision;
        _observedEvent = snapshot?.event;
        if (snapshot == null) {
          _errorMessage = 'Tapahtuma on jo poistettu.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingRevision = false;
        _errorMessage = 'Tapahtuman uusimman version lataus epäonnistui.';
      });
    }
  }

  bool get _canDelete =>
      !_isDeleting &&
      !_isLoadingRevision &&
      (widget.repository is! VersionedEventRepository ||
          _observedRevision != null);

  /// Sulkee dialogin peruuttamalla poistamisen.
  void _cancel() {
    if (_isDeleting) return;

    Navigator.of(context).pop(false);
  }

  /// Poistaa tapahtuman käyttäjän vahvistuksen jälkeen.
  Future<void> _deleteEvent() async {
    // Estetään samanaikaiset poistopyynnöt.
    if (!_canDelete) return;

    final observedRevision = _observedRevision;
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    try {
      // Varsinainen asynkroninen poisto.
      final repository = widget.repository;
      if (repository is VersionedEventRepository) {
        if (observedRevision == null) {
          throw StateError('Missing revision for event delete.');
        }
        await repository.deleteEventIfRevision(
          widget.event.id,
          expectedRevision: observedRevision,
        );
      } else {
        await repository.deleteEvent(widget.event.id);
      }

      // Widget saatetaan poistaa käyttöliittymästä
      // kesken asynkronisen operaation.
      if (!mounted) return;

      // true tarkoittaa onnistunutta poistamista.
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      // Tunnistetaan LocalEventRepositoryn
      // ilmoittama puuttuva tapahtuma.
      final eventNotFound =
          error is StateError &&
          error.message.toString().startsWith('Event not found:');

      setState(() {
        _isDeleting = false;

        if (error is FirestoreEventConflictException) {
          _observedRevision = null;
          _errorMessage =
              'Tapahtumaa on muokattu toisella laitteella. '
              'Poisto estettiin. Tarkista uusin versio ennen uutta yritystä.';
        } else if (error is FirestoreEventNotFoundException || eventNotFound) {
          _errorMessage =
              'Tapahtumaa ei löytynyt. '
              'Se on voitu poistaa jo aiemmin.';
        } else {
          _errorMessage =
              'Poistaminen epäonnistui. '
              'Yritä uudelleen.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      // Estetään järjestelmän takaisin-toiminto
      // poistamisen aikana.
      canPop: !_isDeleting,

      child: AlertDialog(
        title: const Text(
          'Poistetaanko tapahtuma?',
          key: Key('event-deletion-title'),
        ),

        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Haluatko varmasti poistaa seuraavan '
                'tapahtuman?',
              ),

              const SizedBox(height: 12),

              Text(
                (_observedEvent ?? widget.event).title,
                key: const Key('event-deletion-event-name'),
                style: Theme.of(context).textTheme.titleMedium,
              ),

              const SizedBox(height: 12),

              const Text('Poistettua tapahtumaa ei voi palauttaa.'),

              if (_isLoadingRevision) ...[
                const LinearProgressIndicator(
                  key: Key('event-deletion-loading-revision'),
                ),
                const SizedBox(height: 8),
                const Text('Tarkistetaan tapahtuman versiota...'),
              ],

              // Näytetään latausilmaisin vain
              // poistamisen aikana.
              if (_isDeleting) ...[
                const SizedBox(height: 16),

                const LinearProgressIndicator(
                  key: Key('event-deletion-loading'),
                ),

                const SizedBox(height: 8),

                const Text('Poistetaan tapahtumaa...'),
              ],

              if (_errorMessage != null &&
                  widget.repository is VersionedEventRepository &&
                  !_isDeleting)
                TextButton(
                  key: const Key('event-deletion-reload-latest'),
                  onPressed: _loadVersionedSnapshot,
                  child: const Text('Lataa uusin versio'),
                ),

              // Virhetilanteessa dialogi pysyy auki.
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),

                Text(
                  _errorMessage!,
                  key: const Key('event-deletion-error'),
                  style: TextStyle(color: colorScheme.error),
                ),
              ],
            ],
          ),
        ),

        actions: [
          TextButton(
            key: const Key('event-deletion-cancel'),

            // Peruuttaminen on estetty kesken poiston.
            onPressed: _isDeleting ? null : _cancel,

            child: const Text('Peruuta'),
          ),

          FilledButton.icon(
            key: const Key('event-deletion-confirm'),

            // Poistopainike on pois käytöstä
            // kun poistaminen on käynnissä.
            onPressed: _canDelete ? _deleteEvent : null,

            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),

            icon: const Icon(Icons.delete_outline),

            label: Text(_isDeleting ? 'Poistetaan...' : 'Poista tapahtuma'),
          ),
        ],
      ),
    );
  }
}
