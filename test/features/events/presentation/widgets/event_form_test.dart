import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';
import 'package:taival/features/events/presentation/widgets/event_form.dart';

/// Luo testattavan EventForm-widgetin.
Future<void> pumpEventForm(
  WidgetTester tester, {
  required ValueChanged<CalendarEvent> onSaved,
  VoidCallback? onCancel,
  CalendarEvent? initialEvent,
  TimeOfDay initialStartTime = const TimeOfDay(hour: 9, minute: 0),
  TimeOfDay initialEndTime = const TimeOfDay(hour: 10, minute: 0),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: EventForm(
          initialDate: DateTime(2026, 12, 10),
          initialEvent: initialEvent,
          initialStartTime: initialStartTime,
          initialEndTime: initialEndTime,
          onSaved: onSaved,
          onCancel: onCancel ?? () {},
        ),
      ),
    ),
  );
}

/// Painaa tallennuspainiketta myös silloin,
/// kun se sijaitsee näkyvän alueen alapuolella.
Future<void> tapSave(WidgetTester tester) async {
  final button = find.byKey(const Key('event-save'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
}

void main() {
  group('EventForm', () {
    testWidgets('rejects an empty title', (tester) async {
      CalendarEvent? savedEvent;

      await pumpEventForm(tester, onSaved: (event) => savedEvent = event);

      await tapSave(tester);

      expect(find.text('Anna tapahtumalle otsikko.'), findsOneWidget);
      expect(savedEvent, isNull);
    });

    testWidgets('creates a valid timed event', (tester) async {
      CalendarEvent? savedEvent;

      await pumpEventForm(tester, onSaved: (event) => savedEvent = event);

      await tester.enterText(
        find.byKey(const Key('event-title')),
        '  Kokous  ',
      );

      await tester.enterText(
        find.byKey(const Key('event-description')),
        '  Projektin suunnittelu  ',
      );

      await tapSave(tester);

      expect(savedEvent, isNotNull);
      expect(savedEvent!.id, isNotEmpty);
      expect(savedEvent!.title, 'Kokous');
      expect(savedEvent!.description, 'Projektin suunnittelu');
      expect(savedEvent!.start, DateTime(2026, 12, 10, 9));
      expect(savedEvent!.end, DateTime(2026, 12, 10, 10));
      expect(savedEvent!.category, EventCategory.personalA);
      expect(savedEvent!.isAllDay, isFalse);
    });

    testWidgets('creates an all-day event', (tester) async {
      CalendarEvent? savedEvent;

      await pumpEventForm(tester, onSaved: (event) => savedEvent = event);

      await tester.enterText(
        find.byKey(const Key('event-title')),
        'Vapaapäivä',
      );

      final allDay = find.byKey(const Key('event-all-day'));

      await tester.ensureVisible(allDay);
      await tester.tap(allDay);
      await tester.pumpAndSettle();

      // Koko päivän tapahtuma ei tarvitse kellonaikoja.
      expect(find.byKey(const Key('event-start-time')), findsNothing);

      await tapSave(tester);

      expect(savedEvent, isNotNull);
      expect(savedEvent!.isAllDay, isTrue);
      expect(savedEvent!.start, DateTime(2026, 12, 10));
      expect(savedEvent!.end, DateTime(2026, 12, 11));
    });

    testWidgets('rejects an invalid time range', (tester) async {
      CalendarEvent? savedEvent;

      await pumpEventForm(
        tester,
        initialStartTime: const TimeOfDay(hour: 9, minute: 0),
        initialEndTime: const TimeOfDay(hour: 8, minute: 0),
        onSaved: (event) => savedEvent = event,
      );

      await tester.enterText(
        find.byKey(const Key('event-title')),
        'Virheellinen tapahtuma',
      );

      await tapSave(tester);

      expect(find.byKey(const Key('event-range-error')), findsOneWidget);
      expect(savedEvent, isNull);
    });

    testWidgets('preserves the ID when editing', (tester) async {
      final original = CalendarEvent(
        id: 'existing-001',
        title: 'Alkuperäinen tapahtuma',
        start: DateTime(2026, 12, 10, 12),
        end: DateTime(2026, 12, 10, 13),
        category: EventCategory.shared,
      );

      CalendarEvent? savedEvent;

      await pumpEventForm(
        tester,
        initialEvent: original,
        onSaved: (event) => savedEvent = event,
      );

      await tester.enterText(
        find.byKey(const Key('event-title')),
        'Muokattu tapahtuma',
      );

      await tapSave(tester);

      expect(savedEvent, isNotNull);
      expect(savedEvent!.id, 'existing-001');
      expect(savedEvent!.title, 'Muokattu tapahtuma');
      expect(savedEvent!.category, EventCategory.shared);
      expect(savedEvent!.start, original.start);
    });

    testWidgets('supports category selection', (tester) async {
      CalendarEvent? savedEvent;

      await pumpEventForm(tester, onSaved: (event) => savedEvent = event);

      await tester.enterText(
        find.byKey(const Key('event-title')),
        'Yhteinen meno',
      );

      final dropdown = find.byKey(const Key('event-category'));

      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Yhteiset menot').last);
      await tester.pumpAndSettle();

      await tapSave(tester);

      expect(savedEvent!.category, EventCategory.shared);
    });

    testWidgets('calls cancel callback', (tester) async {
      var cancelled = false;

      await pumpEventForm(
        tester,
        onSaved: (_) {},
        onCancel: () => cancelled = true,
      );

      final cancelButton = find.byKey(const Key('event-cancel'));

      await tester.ensureVisible(cancelButton);
      await tester.tap(cancelButton);

      expect(cancelled, isTrue);
    });
  });
}
