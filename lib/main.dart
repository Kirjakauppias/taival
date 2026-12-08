import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app/app.dart';
import 'firebase_options.dart';

/// Taival-sovelluksen käynnistyspiste.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  usePathUrlStrategy();

  // Tieto Firebase-alustuksen onnistumisesta.
  bool firebaseAvailable = false;

  try {
    final app = await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    firebaseAvailable = true;

    // Tulostetaan onnistuminen ja käytössä oleva Firebase-projekti.
    debugPrint(
      'Firebase alustettu onnistuneesti! '
      'Project ID: ${app.options.projectId}',
    );
  } catch (error) {
    debugPrint('Firebase initialization failed: $error');
  }

  // Paikallinen kalenteri käynnistyy myös ilman Firebasea.
  runApp(TaivalApp(firebaseAvailable: firebaseAvailable));
}
