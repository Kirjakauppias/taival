import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app/app.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/firebase_auth_repository.dart';
import 'firebase_options.dart';

/// Taival-sovelluksen käynnistyspiste.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  usePathUrlStrategy();

  bool firebaseAvailable = false;

  // Oletusarvoisesti tunnistautumisrepositorya ei ole.
  AuthRepository? authRepository;

  try {
    final app = await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    firebaseAvailable = true;

    // FirebaseAuthRepository luodaan vasta onnistuneen
    // Firebase-alustuksen jälkeen.
    authRepository = FirebaseAuthRepository();

    debugPrint(
      'Firebase alustettu onnistuneesti! '
      'Project ID: ${app.options.projectId}',
    );
  } catch (error) {
    debugPrint('Firebase initialization failed: $error');

    // Ei avata kalenteria ilman toimivaa tunnistautumista.
    firebaseAvailable = false;
    authRepository = null;
  }

  runApp(
    TaivalApp(
      firebaseAvailable: firebaseAvailable,
      authRepository: authRepository,
    ),
  );
}
