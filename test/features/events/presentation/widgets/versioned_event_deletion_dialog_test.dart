import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/events/presentation/widgets/event_deletion_dialog.dart';

import '../versioned_repository_test_helper.dart';

Future<void> _open(
  WidgetTester tester,
  FakeVersionedEventRepository repository,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => FilledButton(
            key: const Key('open-versioned-delete'),
            onPressed: () {
              showEventDeletionDialog(
                context: context,
                event: repository.event!,
                repository: repository,
              );
            },
            child: const Text('Avaa poisto'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('open-versioned-delete')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('delete compares revision captured before confirmation', (
    tester,
  ) async {
    final repository = FakeVersionedEventRepository();
    await _open(tester, repository);
    repository.externalEdit();
    await tester.tap(find.byKey(const Key('event-deletion-confirm')));
    await tester.pumpAndSettle();

    expect(repository.lastDeleteRevision, 3);
    expect(repository.revision, 4);
    expect(repository.event, isNotNull);
    expect(repository.deleteCount, 0);
    expect(find.byKey(const Key('event-deletion-error')), findsOneWidget);
    expect(find.textContaining('Poisto estettiin'), findsOneWidget);

    await tester.tap(find.byKey(const Key('event-deletion-reload-latest')));
    await tester.pumpAndSettle();
    expect(find.text('Toisen käyttäjän muokkaus'), findsOneWidget);
    await tester.tap(find.byKey(const Key('event-deletion-confirm')));
    await tester.pumpAndSettle();
    expect(repository.lastDeleteRevision, 4);
    expect(repository.event, isNull);
    expect(repository.deleteCount, 1);
  });

  testWidgets('delete succeeds with the original snapshot revision', (
    tester,
  ) async {
    final repository = FakeVersionedEventRepository();
    await _open(tester, repository);
    await tester.tap(find.byKey(const Key('event-deletion-confirm')));
    await tester.pumpAndSettle();
    expect(repository.lastDeleteRevision, 3);
    expect(repository.deleteCount, 1);
    expect(repository.event, isNull);
  });
}
