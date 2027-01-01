# Event backend integration – first safe increment (#57)

## Current behavior

Taival's default event storage is unchanged: `CalendarScreen` constructs
`LocalEventRepository(SharedPreferencesEventStorage())` when no repository is
injected. The browser-local key `taival.events.v1` is neither migrated nor
deleted. Auth and routing behavior remain unchanged in normal mode.

This increment adds an explicit backend selection in `lib/main.dart` via
`EventBackendSelection`. There is **no production Firestore backend option**.

| Backend | Configuration | Behavior |
| --- | --- | --- |
| Local (default) | No dart-defines | Existing local read/write UI |
| Firestore emulator preview | Both defines below | Local demo Auth/Firestore emulators only; **read-only calendar** |
| Unknown/unsafe option | Anything else | Fail closed; do not silently select a different backend |

## Local preview steps

1. Start **both** Auth and Firestore Firebase emulators for the synthetic
   `demo-taival-integration` project, seed the two fake approved UIDs and
   synthetic events. One supported option is running the existing
   `npm.cmd run test:firestore:integration` command for isolated SDK testing.
   That command starts/stops emulators automatically; for interactive preview,
   run them persistently in a separate terminal and seed once.
2. Launch Flutter Web with **both** options:

   ```powershell
   flutter run -d chrome --dart-define=TAIVAL_EVENT_BACKEND=firestore-emulator-readonly --dart-define=TAIVAL_USE_LOCAL_EMULATORS=true
   ```

3. Sign in using only emulator-generated test identities. The preview
   connects to `127.0.0.1:9099` (Auth) and `127.0.0.1:8080` (Firestore).
   The Firebase project is hard-coded to `demo-taival-integration`, not
   the real `taival-dev` project.

**Never run emulator preview using real account credentials.** No real
Firestore documents or production Security Rules are changed.

## Safety decisions

- A single mode is chosen at application startup. No automatic fallback or
  merging of the two event data stores.
- The Firestore mode requires the exact demo project ID and a distinct
  emulator opt-in. The entrypoint always points both SDKs at localhost.
- The read-only adapter throws `UnsupportedError` on all mutations.
  Create/edit/delete UI actions are hidden or disabled in preview.
- No client-side switch to remote storage exists in Settings.
- No production Firestore event CRUD, migration or sync is enabled.

## Revision-aware UI groundwork (implemented but not activated)

- `VersionedEventRepository` is an optional capability alongside the existing
  `EventRepository` interface. `FirestoreEventRepository` implements both.
- `EventEditScreen` captures the revision from the initial versioned read, then
  passes that **same** revision to the transactional update. A conflict keeps
  unsaved form edits visible; explicit reload discards them and fetches the
  latest revision.
- `EventDeletionDialog` captures a revision when the confirmation dialog opens,
  displays the fetched event details, and refuses a stale confirmation. Explicit
  refresh is required to fetch a new revision.
- Local repositories retain their legacy behavior. Firestore emulator preview
  remains strictly read-only; these UI changes do not activate any cloud writes.
- Widget tests use a fake revision-aware repository to simulate concurrent edits
  and deletion conflicts without real Firebase accounts.

## Two independent Firebase SDK sessions (test implementation)

The Flutter Web emulator integration suite now creates two **named Firebase apps**
with independent `FirebaseAuth` and `FirebaseFirestore` instances. It exercises
A/B reads, two concurrently initiated revision-1 updates (exactly one may
succeed), and stale deletion after B edits. This is a true independent SDK
session test but **not** a two-browser-window test. Run with
`npm.cmd run test:firestore:integration` using ChromeDriver and both emulators.
Until it passes locally, the new cases are pending verification.

## Follow-up before write-enabled integration

- Confirm the new two-auth-session emulator integration tests pass in Chrome;
  then separately test the full revision-aware UI end-to-end in two actual
  browser windows before allowing the emulator UI to write.
- Guard logout/auth changes, cache isolation, pending operations and network
  errors; test independent browser sessions.
- Complete security TODOs, investigate indexes and actual production
  readiness separately.

## Verification

Run the new unit tests first:

```powershell
flutter analyze
flutter test test/features/events/data/event_backend_selection_test.dart
flutter test test/features/events/presentation/versioned_event_edit_screen_test.dart
flutter test test/features/events/presentation/widgets/versioned_event_deletion_dialog_test.dart
flutter test
flutter build web
npm.cmd run test:rules
```

Manual checks: launch normal mode and confirm full local CRUD; launch
emulator preview and confirm read-only notice, disabled creation,
hidden edit/delete actions, and only synthetic emulator data.
