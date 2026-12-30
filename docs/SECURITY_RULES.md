# Firestore two-person authorization — Issues #48 and #53

This document describes the two-person security foundation (Issue #48) and proposed event CRUD rules (Issue #53), **not an enabled cloud calendar**.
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
- Clients cannot list calendars or write the shared calendar metadata document.
- Issue #53 additionally allows approved users to **get, list, create, update and delete**
  documents strictly under `calendars/shared/events/{eventId}`.
- Event writes must satisfy a strict field schema, timestamps, author/editor UID
  checks, category, time representation, and revision increments. All other paths
  are denied.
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
`feat/firestore-event-crud-rules`:

```powershell
node --version
npm --version
java -version
npm.cmd ci
npm.cmd run test:rules
```

`npm.cmd ci` installs dependencies from the committed `package-lock.json`.
Do not commit `node_modules/`.

The `test:rules` npm script runs a **local Firestore Emulator** using
`firebase emulators:exec --project demo-taival-rules --only firestore`.
The `demo-` prefix deliberately selects a simulated Firebase project; the
test creates invented accounts using `@firebase/rules-unit-testing` and
writes fixture records with rules disabled **only inside the local emulator**.
No sign-in to `taival-dev` or real user UID is required.

The tests cover approved and outsider/anonymous reads, missing or broken
approval records, duplicate UIDs, approval-document tampering, forbidden
metadata writes, event CRUD and validation, and immediate revocation after
changing an approval slot. Issue #53's first local test run passed **23/23**
on 2026-12-30; Flutter regression checks separately passed **219/219** plus
analyze and web build.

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
5. Before remote events are enabled, review the Issue #51 event schema,
   Issue #53 rule implementation, and all positive/negative emulator tests.
   Explicitly verify range queries/indexes, local event handling, and future
   client repository transactions before allowing cloud persistence.

**Warning:** No production rules deployment is authorized here. On the Issue
#53 feature branch, event CRUD permissions are tested **only in the emulator**;
these permissions do not exist in production until a separate reviewed deploy.
The Flutter app still checks general Firebase login status and stores events
locally, with no cross-device synchronization or per-UID privacy of local records.

**Known limitations for follow-up implementation:** The date-only regex checks
shape and month/day bounds but is not a full Gregorian calendar validator
(e.g., February 30 needs application-side rejection). Security Rules enforce
revision increments for updates; they cannot by themselves ensure the writer
used the revision originally seen in the UI. Future repository writes must
use expected-revision transactions, including delete-conflict handling. The
current delete rule permits authorized deletion without a revision precondition.
No remote sync or offline conflict resolution is implemented.

## Sources

- [Firebase: Firestore Security Rules conditions](https://firebase.google.com/docs/firestore/security/rules-conditions)
- [Firebase: Test Firestore rules with the emulator](https://firebase.google.com/docs/firestore/security/test-rules-emulator)
- [Firebase: Install and configure Emulator Suite](https://firebase.google.com/docs/emulator-suite/install_and_configure)
- [Issue #48](https://github.com/Kirjakauppias/taival/issues/48)
- [Issue #51](https://github.com/Kirjakauppias/taival/issues/51)
- [Issue #53](https://github.com/Kirjakauppias/taival/issues/53)
