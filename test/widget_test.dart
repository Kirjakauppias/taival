import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taival/app/app.dart';
import 'features/calendar/presentation/calendar_test_helper.dart';

void main() {
  testWidgets('Taival displays the initial calendar screen', (
    WidgetTester tester,
  ) async {
    // Luodaan testiä varten oma tapahtumatietovarasto.
    final repository = await createSampleRepository();

    // TaivalApp käyttää testitietovarastoa
    // oikean selaintallennuksen sijasta.
    await tester.pumpWidget(TaivalApp(repository: repository));

    // Odotetaan reitittimen ja tapahtumien latautumista.
    await tester.pumpAndSettle();

    // Tarkistetaan, että MaterialApp on olemassa.
    expect(find.byType(MaterialApp), findsOneWidget);

    // Tarkistetaan sovelluksen otsikko.
    expect(find.text('Taival'), findsOneWidget);

    // Tarkistetaan kalenterin aloitusteksi.
    expect(find.text('Kuukausikalenteri'), findsOneWidget);
  });
}
