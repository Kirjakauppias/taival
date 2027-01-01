import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app/app.dart';
import 'features/calendar/data/calendar_access_verifier.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/firebase_auth_repository.dart';
import 'features/events/data/event_backend_selection.dart';
import 'features/events/data/event_repository.dart';
import 'features/events/data/firestore_event_repository.dart';
import 'features/events/data/local_event_repository.dart';
import 'features/events/data/shared_preferences_event_storage.dart';
import 'firebase_options.dart';

/// Explicitly opt in to a local, read-only Firestore preview:
/// --dart-define=TAIVAL_EVENT_BACKEND=firestore-emulator-readonly
/// --dart-define=TAIVAL_USE_LOCAL_EMULATORS=true
///
/// Never connect the preview to the real taival-dev Firebase project.
const _backendName = String.fromEnvironment(
  'TAIVAL_EVENT_BACKEND',
  defaultValue: 'local',
);
const _useLocalEmulators = bool.fromEnvironment('TAIVAL_USE_LOCAL_EMULATORS');

const _demoOptions = FirebaseOptions(
  apiKey: 'emulator-only-api-key',
  appId: '1:123456789:web:0123456789abcdef012345',
  messagingSenderId: '123456789',
  projectId: EventBackendSelection.demoProjectId,
  authDomain: 'demo-taival-integration.firebaseapp.com',
);

/// Taival-sovelluksen käynnistyspiste.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  bool firebaseAvailable = false;
  AuthRepository? authRepository;
  EventRepository? eventRepository;
  CalendarAccessVerifier? accessVerifier;

  try {
    final mode = EventBackendSelection.parse(_backendName);
    // The local backend ignores the emulator flag; cloud preview requires it.
    final selectedProject = mode == EventBackendMode.firestoreEmulatorReadOnly
        ? EventBackendSelection.demoProjectId
        : DefaultFirebaseOptions.currentPlatform.projectId;
    final selection = EventBackendSelection(
      mode: mode,
      projectId: selectedProject,
      emulatorsEnabled: _useLocalEmulators,
    );
    selection.validate();

    final app = await Firebase.initializeApp(
      options: mode == EventBackendMode.firestoreEmulatorReadOnly
          ? _demoOptions
          : DefaultFirebaseOptions.currentPlatform,
    );
    final auth = FirebaseAuth.instanceFor(app: app);

    if (mode == EventBackendMode.firestoreEmulatorReadOnly) {
      // Both emulators are mandatory. Never use live Auth with emulator data.
      await auth.useAuthEmulator('127.0.0.1', 9099);
      final firestore = FirebaseFirestore.instanceFor(app: app);
      firestore.useFirestoreEmulator('127.0.0.1', 8080);
      accessVerifier = FirestoreCalendarAccessVerifier(firestore);
      eventRepository = selection.select(
        local: LocalEventRepository(storage: SharedPreferencesEventStorage()),
        firestore: FirestoreEventRepository(
          firestore: firestore,
          currentUid: () => auth.currentUser?.uid,
        ),
      );
    }

    authRepository = FirebaseAuthRepository(firebaseAuth: auth);
    firebaseAvailable = true;
    debugPrint(
      'Firebase initialized: ${app.options.projectId}; backend: $_backendName',
    );
  } catch (error) {
    debugPrint('Firebase/backend initialization failed: $error');
    // Fail closed rather than accidentally selecting a different backend.
    firebaseAvailable = false;
    authRepository = null;
    eventRepository = null;
    accessVerifier = null;
  }

  runApp(
    TaivalApp(
      firebaseAvailable: firebaseAvailable,
      authRepository: authRepository,
      repository: eventRepository,
      accessVerifier: accessVerifier,
    ),
  );
}
