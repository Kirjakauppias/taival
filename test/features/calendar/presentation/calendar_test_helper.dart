import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/presentation/calendar_screen.dart';
import 'package:taival/features/events/data/event_storage.dart';
import 'package:taival/features/events/data/local_event_repository.dart';
import 'package:taival/features/events/data/sample_event_repository.dart';

/// Testeissä käytettävä tallennusadapteri.
/// Tiedot säilyvät vain tämän olion muistissa.
class _MemoryEventStorage implements EventStorage {
  String? _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String value) async {
    _value = value;
  }
}

/// Luo tietovaraston, jossa ovat vanhat testitapahtumat.
///
/// Jokainen kutsu saa oman, erillisen tallennustilansa.
Future<LocalEventRepository> createSampleRepository() async {
  final repository = LocalEventRepository(storage: _MemoryEventStorage());

  final sampleEvents = SampleEventRepository().getAllEvents();

  for (final event in sampleEvents) {
    await repository.addEvent(event);
  }

  return repository;
}

/// Rakentaa CalendarScreen-widgetin testitietovarastolla.
Future<void> pumpSampleCalendar(
  WidgetTester tester,
  DateTime initialDate,
) async {
  final repository = await createSampleRepository();

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: CalendarScreen(initialDate: initialDate, repository: repository),
      ),
    ),
  );

  await tester.pumpAndSettle();
}
