import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taival/features/events/presentation/event_edit_screen.dart';

import 'versioned_repository_test_helper.dart';

Future<void> _save(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final button = find.byKey(const Key('event-save'));
  final scrollable = find
      .ancestor(of: button, matching: find.byType(Scrollable))
      .first;
  await tester.scrollUntilVisible(
    button.hitTestable(),
    120,
    scrollable: scrollable,
  );
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('edit preserves initial revision and refuses stale overwrite', (
    tester,
  ) async {
    final repository = FakeVersionedEventRepository();
    var saved = false;
    await tester.pumpWidget(
      MaterialApp(
        home: EventEditScreen(
          eventId: 'versioned-1',
          repository: repository,
          onCancel: () {},
          onSaved: (_) => saved = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('event-title')),
      'Oma tallentamaton muokkaus',
    );
    repository.externalEdit();
    await _save(tester);

    expect(repository.lastUpdateRevision, 3);
    expect(repository.updateCount, 0);
    expect(repository.revision, 4);
    expect(repository.event!.title, 'Toisen käyttäjän muokkaus');
    expect(saved, isFalse);
    expect(find.byKey(const Key('event-edit-save-error')), findsOneWidget);
    expect(find.text('Oma tallentamaton muokkaus'), findsOneWidget);

    await tester.tap(find.byKey(const Key('event-edit-reload-latest')));
    await tester.pumpAndSettle();
    expect(find.text('Toisen käyttäjän muokkaus'), findsOneWidget);
  });

  testWidgets('edit uses snapshot revision on successful save', (tester) async {
    final repository = FakeVersionedEventRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: EventEditScreen(
          eventId: 'versioned-1',
          repository: repository,
          onCancel: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('event-title')),
      'Uusi tapahtuman otsikko',
    );
    await _save(tester);
    expect(repository.lastUpdateRevision, 3);
    expect(repository.updateCount, 1);
    expect(repository.revision, 4);
    expect(repository.event!.title, 'Uusi tapahtuman otsikko');
  });
}
