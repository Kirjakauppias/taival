# Firestore FlutterFire SDK integration tests (Issue #55)

## What is actually tested

These are **Flutter Web integration tests using the real FlutterFire plugins** connected to local Firebase Authentication and Firestore emulators. They are separate from:
- `flutter test`: local Dart/Flutter unit and widget tests;
- `npm.cmd run test:rules`: Node.js Firebase Security Rules tests.

The integration suite covers:
- User A creates an event; user B modifies it and audit data is preserved.
- Two **independent named Firebase apps**, each with its own Firebase Auth session and Firestore SDK instance, can read the same approved event.
- Two simultaneous update transactions from independent A and B sessions against revision 1 yield exactly one success and one rejected write; the final document has revision 2.
- When B edits from an independent session, A's deletion using the originally observed revision fails; after explicitly fetching the latest revision, deletion succeeds.
- User A's stale edit is rejected without changing the saved event.
- A stale delete is rejected; deletion with the current revision succeeds.
- Duplicate event IDs cannot overwrite existing documents.
- Overnight timed and multi-day all-day events can be queried through actual Firestore queries.
- An authenticated, non-approved account receives permission-denied errors for reads and writes.
- Unauthenticated mutations are blocked.
- Missing event updates and deletions produce typed errors.

Important concurrency detail: the losing SDK transaction may return a typed
`FirestoreEventConflictException` **or** a Firestore SDK contention/permission
error (`aborted`, `failed-precondition`, `permission-denied`). Server-side
Security Rules can reject the losing revision-2 write before the SDK retries
the transaction. The concurrent test asserts the stronger data-safety invariant:
exactly one winner and exactly one revision increment, and reports unexpected
errors explicitly. Sequential stale-write tests still require a typed conflict.

This test suite does **not** yet test loss of network connectivity, truly separate browser profiles/windows, realtime listeners, offline/auth cache isolation, or production Firestore indexes. These tests use **two separate named Firebase apps inside the same Chrome test run**, not two distinct browser windows. These remain review items before rollout.

## Strict isolation

- Firebase project: **`demo-taival-integration`**, never `taival-dev`.
- Emulators: Authentication at **127.0.0.1:9099** and Firestore at **127.0.0.1:8080**.
- Test startup requires `--dart-define=TAIVAL_FIRESTORE_EMULATOR_TEST=true`.
- The browser test initializes **two separate named Firebase apps**, each with its own Auth SDK session and Firestore SDK instance, with synthetic Firebase options.
- `scripts/seed_firestore_integration.mjs` creates three *fake* Authentication users and seeds `_internal/approvedUsers` with exactly two UIDs. It refuses to run without the local emulator host environment variables.
- No production credentials, real UIDs or private calendars are used.
- Do not use any Firebase CLI deploy command for this test.

## Running on Windows 11 / PowerShell

From the repository root, on `feat/event-backend-integration`:

```powershell
git pull --ff-only origin feat/event-backend-integration
flutter pub get
npm.cmd install
flutter analyze
```

The `integration_test` SDK dependency can modify `pubspec.lock`; inspect and commit this change after verification.

**ChromeDriver:** Install ChromeDriver matching the Chrome browser version and make `chromedriver` available in PATH. Flutter's `flutter drive -d chrome` web integration workflow requires a WebDriver server listening on port 4444. Firefox alone does not satisfy this Chrome target. See the [Flutter integration testing documentation](https://docs.flutter.dev/testing/integration-tests).

In **PowerShell terminal 1**, start WebDriver:

```powershell
chromedriver --port=4444
```

Leave this terminal running while testing.

In **PowerShell terminal 2**, run the complete integration command:

```powershell
npm.cmd run test:firestore:integration
```

That script launches **both local emulators**, seeds demo users/approval, executes **`flutter drive` against Chrome**, and shuts down the emulators when complete.

The suite must run with a browser, not the default Dart VM `flutter test` environment. Do **not** run `flutter test integration_test/firestore_event_repository_test.dart` without configuring a browser and emulators.

For regression verification:

```powershell
flutter test
flutter build web
npm.cmd run test:rules
git diff --check
git status
```

## Expected and unexpected results

- All integration cases pass with the browser running against the emulators.
- The outsider account is **denied** by Firestore Security Rules; this is an expected negative test.
- `FAILED_PRECONDITION` / index errors indicate queries require index review. The proposed composite indexes are kept in `firestore.indexes.json` but are **not deployed**.
- Connection refused means the matching emulator or ChromeDriver is not running.
- A missing ChromeDriver or mismatched Chrome/ChromeDriver version is an environment setup problem, not an event repository assertion.
- If any test fails, preserve the full Flutter and emulator output; do not merge PR #58 until reviewed.

## Boundaries

The active calendar still uses `LocalEventRepository` and the browser-local `taival.events.v1` key. No migration, automatic sync, rules deployment, or real Firebase UID provisioning is performed by these tests.
