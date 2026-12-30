import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/app/app.dart';
import 'features/calendar/presentation/calendar_test_helper.dart';

void main() {
  testWidgets('Firebase failure never unlocks the private calendar', (
    tester,
  ) async {
    final events = await createSampleRepository();

    await tester.pumpWidget(
      TaivalApp(repository: events, firebaseAvailable: false),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Firebase ei ole käytettävissä'),
      findsOneWidget,
    );
    expect(find.text('Kuukausikalenteri'), findsNothing);
    expect(find.text('Siirry kalenteriin'), findsNothing);
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
