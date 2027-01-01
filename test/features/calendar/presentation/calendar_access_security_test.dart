import 'dart:async';
import 'dart:collection';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/calendar/data/calendar_access_verifier.dart';
import 'package:taival/features/calendar/presentation/calendar_screen.dart';
import 'package:taival/features/events/data/event_repository.dart';
import 'package:taival/features/events/models/calendar_event.dart';
import 'package:taival/features/events/models/event_category.dart';

class _FakeVerifier implements CalendarAccessVerifier {
  final Queue<Completer<void>> checks = Queue<Completer<void>>();
  int attempts = 0;

  @override
  Future<void> verifyAccess() {
    attempts++;
    final pending = Completer<void>();
    checks.add(pending);
    return pending.future;
  }

  void allow() => checks.removeFirst().complete();

  void deny() => checks.removeFirst().completeError(
    FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
  );

  void offline() => checks.removeFirst().completeError(
    FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
  );
}

class _FakeRepository implements EventRepository {
  _FakeRepository(this.today);

  final DateTime today;
  int loads = 0;
  final List<Completer<List<CalendarEvent>>> pending = [];

  CalendarEvent get event => CalendarEvent(
    id: 'private-test',
    title: 'Private calendar widget probe',
    start: DateTime(today.year, today.month, today.day),
    end: DateTime(today.year, today.month, today.day + 1),
    isAllDay: true,
    category: EventCategory.shared,
  );

  @override
  Future<List<CalendarEvent>> getEventsInRange(DateTime start, DateTime end) {
    loads++;
    final future = Completer<List<CalendarEvent>>();
    pending.add(future);
    return future.future;
  }

  void returnEvents() => pending.removeAt(0).complete([event]);

  @override
  Future<List<CalendarEvent>> getEventsForDay(DateTime date) async => [event];

  @override
  Future<CalendarEvent?> getEventById(String id) async => event;

  @override
  Future<void> addEvent(CalendarEvent event) => throw UnimplementedError();

  @override
  Future<void> updateEvent(CalendarEvent event) => throw UnimplementedError();

  @override
  Future<void> deleteEvent(String id) => throw UnimplementedError();
}

void main() {
  testWidgets('remote events hidden until server check, on revocation and offline', (tester) async {
    final today = DateTime(2027, 1, 15);
    final verifier = _FakeVerifier();
    final events = _FakeRepository(today);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CalendarScreen(
          initialDate: today,
          repository: events,
          accessVerifier: verifier,
        ),
      ),
    ));
    expect(find.text('Private calendar widget probe'), findsNothing);
    expect(find.text('Tarkistetaan kalenterin käyttöoikeutta...'), findsOneWidget);
    expect(events.loads, 0);

    verifier.allow();
    await tester.pump();
    expect(events.loads, 1);
    events.returnEvents();
    await tester.pump();
    expect(find.text('Private calendar widget probe'), findsWidgets);

    // Polling runs every 15 s. It immediately masks the old UI and
    // invalidates in-flight results while performing a server-only check.
    await tester.pump(const Duration(seconds: 15));
    expect(find.text('Private calendar widget probe'), findsNothing);
    verifier.deny();
    await tester.pump();
    expect(find.text('Käyttöoikeus kalenteriin on päättynyt.'), findsOneWidget);
    expect(find.text('Private calendar widget probe'), findsNothing);

    await tester.tap(find.text('Tarkista uudelleen'));
    await tester.pump();
    verifier.allow();
    await tester.pump();
    expect(events.loads, 2);
    events.returnEvents();
    await tester.pump();
    expect(find.text('Private calendar widget probe'), findsWidgets);

    await tester.pump(const Duration(seconds: 15));
    verifier.offline();
    await tester.pump();
    expect(find.textContaining('Yhteys katkesi.'), findsOneWidget);
    expect(find.text('Private calendar widget probe'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('stale event query cannot repopulate calendar during revalidation', (tester) async {
    final today = DateTime(2027, 1, 15);
    final verifier = _FakeVerifier();
    final events = _FakeRepository(today);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CalendarScreen(
          initialDate: today,
          repository: events,
          accessVerifier: verifier,
        ),
      ),
    ));
    verifier.allow();
    await tester.pump();
    expect(events.loads, 1);

    // Complete the original event request after the periodic access check
    // starts. Verify the second check really was launched before denying it,
    // rather than accidentally completing a stale verifier request.
    await tester.pump(const Duration(seconds: 15));
    expect(verifier.attempts, 2, reason: 'Scheduled server revalidation must start.');
    expect(verifier.checks.length, 1,
        reason: 'Only the current server approval check may remain pending.');

    events.returnEvents();
    await tester.pump();
    expect(find.text('Private calendar widget probe'), findsNothing);

    verifier.deny();
    // The test intentionally resolves an event query and an approval request
    // in the same frame. Give the async error handler and the subsequent
    // widget rebuild separate scheduler turns (without advancing the fake
    // clock far enough to trigger another periodic access check).
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Käyttöoikeus kalenteriin on päättynyt.'),
      findsOneWidget,
      reason: 'Denied second server check must hide the pending-event UI. '
          'Current text widgets: ${tester.widgetList<Text>(find.byType(Text)).map((w) => w.data).whereType<String>().toList()}',
    );
    expect(find.text('Private calendar widget probe'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
