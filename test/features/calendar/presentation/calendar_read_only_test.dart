import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/calendar/presentation/calendar_screen.dart';
import 'package:taival/features/events/data/event_backend_selection.dart';

import 'calendar_test_helper.dart';

void main() {
  testWidgets(
    'Firestore preview shows events but disables all calendar edits',
    (tester) async {
      final source = await createSampleRepository();
      final preview = ReadOnlyEventRepository(source);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CalendarScreen(
              initialDate: DateTime(2026, 12, 1),
              repository: preview,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('calendar-read-only-notice')),
        findsOneWidget,
      );
      final addButton = tester.widget<FilledButton>(
        find.byKey(const Key('calendar-add-event')),
      );
      expect(addButton.onPressed, isNull);
      expect(
        find.byKey(const Key('event-item-personal-a-001')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('event-edit-personal-a-001')), findsNothing);
      expect(
        find.byKey(const Key('event-delete-personal-a-001')),
        findsNothing,
      );
    },
  );
}
