import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/features/calendar/presentation/calendar_screen.dart';
import 'package:taival/features/events/models/event_category.dart';

void main() {
  /// Rakentaa kalenterin testattavaksi.
  Widget createTestApp() {
    return MaterialApp(
      home: Scaffold(body: CalendarScreen(initialDate: DateTime(2026, 12, 11))),
    );
  }

  /// Vierittää widgetin näkyviin ja painaa sitä.
  ///
  /// Tarvitaan, koska suodattimet sijaitsevat
  /// kalenterin ja tapahtumaluettelon alapuolella.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    // Vieritetään widget testinäytölle.
    await tester.ensureVisible(finder);

    // Odotetaan vierityksen valmistumista.
    await tester.pumpAndSettle();

    // Painetaan widgetiä.
    await tester.tap(finder);

    // Odotetaan käyttöliittymän päivittymistä.
    await tester.pumpAndSettle();
  }

  group('Event Category Filtering', () {
    testWidgets('All categories are selected by default', (tester) async {
      await tester.pumpWidget(createTestApp());

      for (final category in EventCategory.values) {
        final chip = tester.widget<FilterChip>(
          find.byKey(Key('category-filter-${category.name}')),
        );

        expect(chip.selected, isTrue);
      }

      // 11.12. sisältää matkan ja yövuoron.
      expect(find.text('Tapahtumia: 2'), findsOneWidget);
    });

    testWidgets('Filtering hides matching events', (tester) async {
      await tester.pumpWidget(createTestApp());

      // Piilotetaan työvuorot.

      await tapVisible(
        tester,
        find.byKey(const Key('category-filter-workShift')),
      );

      // Matka jää näkyviin, yövuoro poistuu.
      expect(find.text('Yhteinen matka'), findsOneWidget);
      expect(find.text('Yövuoro'), findsNothing);
      expect(find.text('Tapahtumia: 1'), findsOneWidget);

      // Kuukausikalenterin työvuoropiste katoaa.
      expect(
        find.byKey(const Key('event-dot-2026-12-11-workShift')),
        findsNothing,
      );

      // Palautetaan työvuorot näkyviin.

      await tapVisible(
        tester,
        find.byKey(const Key('category-filter-workShift')),
      );

      expect(find.text('Yövuoro'), findsOneWidget);
      expect(find.text('Tapahtumia: 2'), findsOneWidget);
    });

    testWidgets('Can clear and restore all categories', (tester) async {
      await tester.pumpWidget(createTestApp());

      await tapVisible(tester, find.byKey(const Key('clear-all-categories')));

      await tester.pumpAndSettle();

      expect(find.text('Tapahtumia: 0'), findsOneWidget);

      expect(
        find.textContaining('Kaikki tapahtumakategoriat on piilotettu.'),
        findsOneWidget,
      );

      for (final category in EventCategory.values) {
        final chip = tester.widget<FilterChip>(
          find.byKey(Key('category-filter-${category.name}')),
        );

        expect(chip.selected, isFalse);
      }

      await tapVisible(tester, find.byKey(const Key('select-all-categories')));

      await tester.pumpAndSettle();

      expect(find.text('Tapahtumia: 2'), findsOneWidget);
      expect(find.text('Yövuoro'), findsOneWidget);
    });

    testWidgets('Filters persist when switching views', (tester) async {
      await tester.pumpWidget(createTestApp());

      // Piilotetaan työvuorot.
      await tapVisible(
        tester,
        find.byKey(const Key('category-filter-workShift')),
      );
      await tester.pumpAndSettle();

      // Vaihdetaan viikkonäkymään.
      await tapVisible(tester, find.text('Viikko'));
      await tester.pumpAndSettle();

      expect(find.text('Tapahtumia: 1'), findsOneWidget);
      expect(find.text('Yövuoro'), findsNothing);

      // Viikkokalenterin työvuoropiste puuttuu.
      expect(
        find.byKey(const Key('week-event-dot-2026-12-11-workShift')),
        findsNothing,
      );

      // Yhteisen menon piste näkyy.
      expect(
        find.byKey(const Key('week-event-dot-2026-12-11-shared')),
        findsOneWidget,
      );

      // Palataan kuukausinäkymään.
      await tapVisible(tester, find.text('Kuukausi'));
      await tester.pumpAndSettle();

      final workShiftChip = tester.widget<FilterChip>(
        find.byKey(const Key('category-filter-workShift')),
      );

      expect(workShiftChip.selected, isFalse);
      expect(find.text('Tapahtumia: 1'), findsOneWidget);
    });
  });
}
