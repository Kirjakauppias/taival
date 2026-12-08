import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/app/app.dart';

import 'features/calendar/presentation/calendar_test_helper.dart';

void main() {
  testWidgets('Calendar remains available when Firebase is unavailable', (
    WidgetTester tester,
  ) async {
    // Luodaan testitietovarasto ilman Firebasea.
    final repository = await createSampleRepository();

    // Simuloidaan tilannetta, jossa Firebase-alustus
    // ei ole onnistunut.
    await tester.pumpWidget(
      TaivalApp(repository: repository, firebaseAvailable: false),
    );

    // Odotetaan sovelluksen ja kalenterin latautumista.
    await tester.pumpAndSettle();

    // Firebase-varoituksen pitää näkyä.
    expect(
      find.textContaining('Firebase ei ole käytettävissä.'),
      findsOneWidget,
    );

    // Kalenterin on silti oltava käytettävissä.
    expect(find.text('Kuukausikalenteri'), findsOneWidget);

    // Sovelluksen navigointirakenne on olemassa.
    expect(find.byType(MaterialApp), findsOneWidget);

    // Widgettien rakentaminen ei saa aiheuttaa virheitä.
    expect(tester.takeException(), isNull);
  });
}
