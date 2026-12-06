import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/presentation/calendar_screen.dart';
import 'package:taival/features/events/data/event_storage.dart';
import 'package:taival/features/events/data/local_event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Testissä käytettävä tallennus.
class _MemoryEventStorage implements EventStorage {
  String? _value;
  bool failNextWrite = false;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String value) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('Simulated storage error');
    }

    _value = value;
  }
}

/// Testissä käytettävä alkuperäinen tapahtuma.
CalendarEvent _sampleEvent() {
  return CalendarEvent(
    id: 'edit-001',
    title: 'Alkuperäinen meno',
    description: 'Vanha kuvaus',
    start: DateTime(2026, 12, 10, 9),
    end: DateTime(2026, 12, 10, 10),
    category: EventCategory.personalA,
  );
}

/// Rakentaa kalenterin ja lisää alkuperäisen tapahtuman.
Future<LocalEventRepository> _pumpCalendar(
  WidgetTester tester,
  _MemoryEventStorage storage,
) async {
  // Muokkauslomake mahtuu kokonaan testi-ikkunaan.
  await tester.binding.setSurfaceSize(const Size(1100, 1000));

  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });

  final repository = LocalEventRepository(storage: storage);

  await repository.addEvent(_sampleEvent());

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: CalendarScreen(
          initialDate: DateTime(2026, 12, 10),
          repository: repository,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repository;
}

/// Avaa tapahtuman muokkausnäkymän.
Future<void> _openEditor(WidgetTester tester) async {
  final editButton = find.byKey(const Key('event-edit-edit-001'));

  await tester.ensureVisible(editButton);
  await tester.pumpAndSettle();

  await tester.tap(editButton);
  await tester.pumpAndSettle();
}

/// Tallentaa muokatun tapahtuman.
Future<void> _tapSave(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();

  final saveButton = find.byKey(const Key('event-save'));

  await tester.ensureVisible(saveButton);
  await tester.pumpAndSettle();

  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Edits an event and refreshes the calendar', (tester) async {
    final storage = _MemoryEventStorage();
    final repository = await _pumpCalendar(tester, storage);

    await _openEditor(tester);

    expect(find.text('Tapahtuman muokkaus'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('event-title')),
      'Päivitetty meno',
    );

    await _tapSave(tester);

    // Päivitetty otsikko näkyy kalenterissa.
    expect(find.text('Päivitetty meno'), findsOneWidget);
    expect(find.text('Tapahtumia: 1'), findsOneWidget);

    // Tarkistetaan tietovarastoon tallennetut tiedot.
    final updated = await repository.getEventById('edit-001');

    expect(updated, isNotNull);
    expect(updated!.title, 'Päivitetty meno');
    expect(updated.id, 'edit-001');
  });

  testWidgets('Cancelling edit preserves the original event', (tester) async {
    final storage = _MemoryEventStorage();
    final repository = await _pumpCalendar(tester, storage);

    await _openEditor(tester);

    await tester.enterText(
      find.byKey(const Key('event-title')),
      'Tallentamaton muutos',
    );

    final cancelButton = find.byKey(const Key('event-cancel'));

    await tester.ensureVisible(cancelButton);
    await tester.tap(cancelButton);
    await tester.pumpAndSettle();

    expect(find.text('Alkuperäinen meno'), findsOneWidget);
    expect(find.text('Tallentamaton muutos'), findsNothing);

    final stored = await repository.getEventById('edit-001');

    expect(stored!.title, 'Alkuperäinen meno');
  });

  testWidgets('Failed edit can be retried', (tester) async {
    final storage = _MemoryEventStorage();
    final repository = await _pumpCalendar(tester, storage);

    await _openEditor(tester);

    await tester.enterText(
      find.byKey(const Key('event-title')),
      'Korjattu meno',
    );

    // Seuraava tallennus epäonnistuu.
    storage.failNextWrite = true;

    await _tapSave(tester);

    expect(find.byKey(const Key('event-edit-save-error')), findsOneWidget);

    // Alkuperäinen tapahtuma on vielä tallessa.
    final beforeRetry = await repository.getEventById('edit-001');

    expect(beforeRetry!.title, 'Alkuperäinen meno');

    // Uusi tallennusyritys onnistuu.
    await _tapSave(tester);

    final afterRetry = await repository.getEventById('edit-001');

    expect(afterRetry!.title, 'Korjattu meno');
    expect(find.text('Korjattu meno'), findsOneWidget);
  });
}
