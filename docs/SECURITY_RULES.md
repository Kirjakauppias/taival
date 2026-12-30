# Firestore two-person authorization — Issue #48

This document describes a **security foundation only**, not an enabled cloud calendar.
The existing Taival Flutter Web app still uses browser-local event storage
(`taival.events.v1`). No Firestore SDK, event repository or synchronization is
added to the Flutter application by Issue #48.

## Authorization boundary

The tracked `firestore.rules` file is intentionally **deny-first**:

- Firebase Console/Admin SDK owns exactly one approval document at
  `_internal/approvedUsers`.
- Its required fields are `userAUid` and `userBUid`, each a nonempty string,
  and their values must be **different** Firebase Authentication UIDs.
- Only a signed-in user whose `request.auth.uid` matches one of those two
  fields may perform **get** on the single document `calendars/shared`.
- No browser or mobile client can read, list or modify the approval document.
  Its existence and contents are checked internally by Firestore Rules.
- **No** client can list calendars, write the shared calendar document, or
  read/write any event document. All other paths are denied.
- If the approval document is absent, malformed, or contains duplicate UIDs,
  access fails closed.

Even though a production administrator can write arbitrary Firestore data using
the Firebase Console or trusted Admin SDK, client Security Rules cannot elevate
themselves to administrator rights. Never use frontend `isSignedIn`, a selected
event category or a user-controlled collection to grant remote permissions.

## Local verification (Windows PowerShell)

### Prerequisites

- Node.js 22 or newer and npm.
- Java 21 (or a compatible JDK supported by your installed Firestore Emulator).
- An internet connection for the **first** npm install and the first Emulator
  download. These downloads are tools, not connections to a production database.
- The existing Flutter SDK, if also checking the app regression suite.

In the repository root (`C:\Projects\taival`), on
`feat/firestore-two-user-rules`:

```powershell
node --version
npm --version
java -version
npm install
npm run test:rules
```

`npm install` creates `package-lock.json`. **Commit that lockfile** after
successful installation and review so future tests reproduce the dependency
versions. Do not commit `node_modules/`.

The `test:rules` npm script runs a **local Firestore Emulator** using
`firebase emulators:exec --project demo-taival-rules --only firestore`.
The `demo-` prefix deliberately selects a simulated Firebase project; the
test creates invented accounts using `@firebase/rules-unit-testing` and
writes fixture records with rules disabled **only inside the local emulator**.
No sign-in to `taival-dev` or real user UID is required.

The tests cover approved and outsider/anonymous reads, missing or broken
approval records, duplicate UIDs, approval-document tampering, illegal list
queries, forbidden writes, inaccessible nested events and immediate access
revocation after changing an approval slot.

If port 8080 is already occupied, stop the other service or intentionally
change `emulators.firestore.port` in `firebase.json`; the testing library
discovers the emulator address set by Firebase CLI.

After tests, verify that Flutter remains unchanged:

```powershell
flutter analyze
flutter test
flutter build web
git status
```

The Node-based emulator tests are **not included** in `flutter test`; both
test suites must pass.

## Live Firebase project: not configured or deployed by this issue

**Do not run `firebase deploy --only firestore:rules` as part of this test
workflow.** A deployment would affect a real database and must be planned
separately after the rules have passed emulator tests.

Before a future authorized deployment:

1. Verify the intended Firebase project and the two accounts under Firebase
   Authentication. Disable unapproved extra accounts as appropriate. Do not
   paste real UIDs, email addresses, passwords or service-account credentials
   into GitHub or this documentation.
2. In the correct Firestore database, an administrator creates
   `_internal/approvedUsers` with `userAUid` and `userBUid` populated
   from the two intended Firebase Authentication UID values. **Do not** let
   either end-user create or modify this document through the client SDK.
3. Deploy reviewed rules through the Firebase CLI with an explicitly selected
   project only after confirming the database, administrative configuration and
   rollback plan. Missing configuration must keep all client reads denied.
4. Use a genuine third-party authenticated test account in a separate
   controlled environment (or emulator) to verify denial. Confirm disabling or
   replacing one approved UID revokes its access.
5. Before remote events are enabled, design a complete event schema and
   read/write/list authorization policy; validate it with additional Emulator
   Suite negative tests and collection-query tests. Do not widen these rules
   merely to make prototype synchronization work.

**Warning:** This authorization protects only the specifically allowed
Firestore metadata document. The application itself still checks general
Firebase login status and stores all local events in the browser's storage
profile. Neither the per-account privacy of local records nor the
cross-device sharing of events is implemented here.

## Sources

- [Firebase: Firestore Security Rules conditions](https://firebase.google.com/docs/firestore/security/rules-conditions)
- [Firebase: Test Firestore rules with the emulator](https://firebase.google.com/docs/firestore/security/test-rules-emulator)
- [Firebase: Install and configure Emulator Suite](https://firebase.google.com/docs/emulator-suite/install_and_configure)
- [Issue #48](https://github.com/Kirjakauppias/taival/issues/48)
