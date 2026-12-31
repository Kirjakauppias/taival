# Firestore event repository – Issue #55

**Status:** Implemented on feature branch; not connected to the active calendar.

## Scope

- `FirestoreEventRepository` reads shared events with `getEventById`, `getEventsInRange`, `getEventsForDay`, and revision-preserving `getVersionedEventById` / `getVersionedEventsInRange`.
- `addEvent` creates a document with revision 1. The SDK write source checks that the document does not exist inside a transaction before creating it.
- `updateVersionedEvent(event, expectedRevision: ...)` loads the latest document inside a Firestore transaction, checks that the stored revision equals the value originally observed by the user, and writes a document using `FirestoreEventCodec.toUpdateData`.
- `deleteVersionedEvent(id, expectedRevision: ...)` checks the same revision under a transaction before deleting.
- The legacy `updateEvent` and `deleteEvent` API methods throw `UnsupportedError`. **Do not bypass this guard or substitute a fresh revision fetched during save**: doing so would lose the stale-edit protection.
- `FirestoreEventReadSource` and `FirestoreEventWriteSource` separate SDK calls from repository logic for unit testing.

## Caller contract

1. Read via `getVersionedEventById` (or `getVersionedEventsInRange`).
2. Preserve the revision associated with that read in the edit/deletion workflow.
3. Call `updateVersionedEvent` or `deleteVersionedEvent` with that original revision.
4. On `FirestoreEventConflictException`, reload the event and ask the user to review newer changes. Never automatically retry with the newly fetched revision.
5. On `FirestoreEventNotFoundException`, inform the user that the event was removed.
6. On `FirestoreEventAlreadyExistsException`, generate a new event identifier or explain the duplicate; never overwrite.
7. On Firebase errors (network, permission denied, unavailable), report failure and preserve the user's unsaved input.

The authenticated UID is normally obtained from `FirebaseAuth.instance.currentUser`. Firestore Security Rules, not a UID string provided by the caller, are the final authorization boundary. Test constructors may inject an actor and fake sources.

## Known deployment boundaries

- **No application wiring, browser-local migration, live sync or Firebase deployment** in this step. The current `LocalEventRepository` and `taival.events.v1` remain unchanged.
- Transactional writes require network connectivity. The SDK retries concurrent transactions, and the callback rechecks revision on each retry.
- Unit tests use an in-memory write source to verify repository behavior. They do **not** prove SDK transaction behavior, rules compatibility, offline semantics, Firestore indexes or cross-client concurrency. Seven emulator-backed Flutter Web SDK integration tests passed on 2026-12-31. The strengthened outsider test must be rerun before merge; independent concurrent sessions, offline behavior and cache isolation remain unverified.
- The two-UID allowlist is enforced by `firestore.rules` and must be deployed separately only after explicit production review.
- Reading a date-only value uses the client's local calendar timezone. Confirm Europe/Helsinki behavior (including DST) before enabling use from devices in other timezones.
- Timed and all-day interval queries can require composite Firestore indexes; proposed indexes are recorded in `firestore.indexes.json`. The emulator does not enforce composite index requirements; verify them against a non-production Firestore project before activation.

## Local verification

```powershell
flutter analyze
flutter test test/features/events/data/firestore_event_repository_test.dart
flutter test test/features/events/data/firestore_event_write_test.dart
flutter test
flutter build web
npm.cmd run test:rules
npm.cmd run test:firestore:integration
```

Record actual results before merging. Do not interpret the existing JavaScript rules tests as tests of the Dart SDK write adapter.
