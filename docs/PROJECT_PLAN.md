# Taival – Project Plan

**Project:** Taival  
**Current development milestone:** v0.5.0 – Authentication & Shared Calendar Foundation  
**Status:** Issues #36, #38, #40, #42, #44, #46 and #48 are completed. PRs #47, #49 and #50 have been merged. Firebase Authentication and private, login-only application access are implemented. The two-UID Firestore Security Rules foundation has been tested with the local emulator. Cloud event CRUD and synchronization are not yet implemented.
**Latest published release:** [v0.4.0 – Event Management](https://github.com/Kirjakauppias/taival/releases/tag/v0.4.0), pre-release published 2026-12-06  
**Last updated:** 2026-12-30

> **Scope boundary:** The current app runs at `pubspec.yaml` version `0.4.0+3` and stores events locally in the browser. v0.5.0 introduces authenticated identity and collaboration architecture without automatic migration or cloud event synchronization. The initial remote shared-event repository and synchronization are deferred to v0.6.0.

## 1. Overview

Taival is a responsive Flutter Web application intended to let two people coordinate work shifts, personal activities and joint plans in a browser. Its long-term vision is a shared calendar accessible from Android and iPhone browsers, as well as desktops. Taival is developed incrementally and documented as a software development portfolio project.

The project has two completed feature stages and a new architecture milestone:

- **v0.3.0 – Calendar Core (published):** responsive month/week calendar, selected-day event list and category filtering, originally based on predefined `SampleEventRepository` data.
- **v0.4.0 – Event Management (published):** asynchronous repository abstraction, browser-local persistent events and create/edit/delete workflows integrated into the calendar.
- **v0.5.0 – Authentication & Shared Calendar Foundation (in development):** email/password identity, an `AuthRepository` abstraction, authentication UI, navigation integration, shared-calendar membership models and security test strategy.

**Important boundary:** v0.4.0 stores events locally in the user's browser. Sign-in in v0.5.0 will **not** by itself make events accessible from another device.

## 2. Project Goals

1. Deliver a clear and accessible calendar for work shifts, personal events and shared activities.
2. Maintain responsive month and week views that work on desktop and mobile browsers.
3. Enable reliable event creation, modification, removal and local persistence.
4. Keep presentation, state management, event models and data storage separated.
5. Establish automated tests and an issue/branch/PR workflow suitable for a portfolio project.
6. Introduce authenticated collaboration and synchronization only in a dedicated, security-conscious future phase.

## 3. Event Categories

| Category | Description |
| --- | --- |
| Work shifts (`workShift`) | User A's work schedule |
| Personal events A (`personalA`) | User A's individual activities |
| Personal events B (`personalB`) | User B's individual activities |
| Shared events (`shared`) | Activities involving both people |

Categories have distinct colors. All are visible by default. Category filters change only what is displayed and do not alter persisted events. The categories do not currently define accounts, ownership or access rights.

## 4. Functional Requirements and Current Delivery

### Calendar Core – implemented in v0.3.0

- [x] Responsive monthly view with Monday-first calendar weeks.
- [x] Seven-day Monday–Sunday weekly view.
- [x] Previous/next month and week navigation.
- [x] Date selection and preservation when switching views.
- [x] Current-day highlighting and category-colored event indicators.
- [x] Selected-day event list with titles, dates/times, categories and optional descriptions.
- [x] Timed, all-day, overnight and multi-day event display.
- [x] Category filters, including **Select all** and **Clear all**.
- [x] Local sample events retained for development and isolated tests.

### Event Management – published in v0.4.0

- [x] Asynchronous `EventRepository` contract for querying and CRUD operations.
- [x] `LocalEventRepository`, JSON codec and `EventStorage` abstraction.
- [x] Browser-local persistent storage through `SharedPreferencesEventStorage`.
- [x] Asynchronous calendar loading for the visible month or week.
- [x] Loading, empty, error and retry states; protection against stale responses.
- [x] Reusable validated `EventForm`, including timed and all-day events.
- [x] Create events from the selected calendar date.
- [x] Edit existing events while preserving their IDs.
- [x] Delete events with explicit confirmation and cancellation.
- [x] Feedback for save/delete progress, errors and successful actions.
- [x] Refresh calendar indicators and daily lists after successful changes.
- [x] Automated tests for event repositories, loading and calendar CRUD integration.
- [x] Manual Chrome checks for create/edit/delete workflows and persistence after page refresh.

**Current primary workflow (Issue #46 branch):** sign in using a Firebase Console-managed account → open `/calendar` → select a date → create or edit/delete an event. Data persists only in the current browser's local storage context. The published v0.4.0 pre-release predates the new sign-in requirement.

### Outside v0.4.0 scope – not implemented in the published v0.4.0 release

- [x] Firebase email/password authentication and private UI routing added in v0.5.0 development (Issues #40–#46); **trusted exact-UID cloud authorization still pending**. Public user registration is no longer planned.
- [ ] Shared calendar membership and per-user access permissions.
- [ ] Cloud-backed persistence and real-time multi-device synchronization.
- [ ] Automatic migration/backups for existing browser-local events.
- [ ] Apple Calendar import.
- [ ] Recurring events, reminders and notifications.
- [ ] Complete standalone `/events` and `/settings` workflows.
- [ ] Hour-by-hour weekly timetable or aggregated full-week event list.

## 5. Non-Functional Requirements

| Area | Requirement | Current approach / boundary |
| --- | --- | --- |
| Responsiveness | Usable on narrow phones and larger browser windows | Adaptive shell; manual narrow/desktop Chrome checks |
| Maintainability | Clear responsibilities and reusable components | Feature-based Flutter structure; `EventRepository` abstraction |
| Testability | Automated coverage of domain, storage, state and UI | In-memory repositories/storage and widget tests |
| Reliability | Validate input; handle failed loading/writes | Event validation, loading/error/retry states, confirmation dialogs |
| Accessibility | Clear actions, labels, empty states and feedback | Material components, tooltips and Finnish UI strings |
| Data integrity | Preserve IDs and exclusive end boundaries | Model and codec validation, repository checks |
| Security | Enforce user permissions when cloud sharing is introduced | **Not yet implemented**; browser-local storage is not a secure shared backend |
| Release quality | Repeatable format, analyze, test and production build checks | v0.4.0 passed release checks; repeat for v0.5.0 on its own release branch |
| Documentation | Maintain README, architecture, plan and changelog | Updated for the v0.5.0 architecture proposal; implementation progress to follow |

### Local-persistence limitations

`shared_preferences` stores events in a browser-specific local storage context. Data can disappear if the browser data is cleared. Events are **not synchronized between devices**, and the local read/modify/write approach is **not transactional** for concurrent writers. Authentication, cloud backup, conflict resolution and remote access control are future development work.

## 6. Technical Plan and Key Decisions

### Implemented architecture

```text
CalendarScreen
  ├─ MonthView / WeekView / DailyEventList
  ├─ CalendarEventsController (loading, data, error, refresh)
  ├─ EventCreateScreen → EventForm → addEvent()
  ├─ EventEditScreen   → EventForm → updateEvent()
  └─ EventDeletionDialog          → deleteEvent()
                       |
                       v
             EventRepository (async)
                       |
                       v
             LocalEventRepository
                ├─ CalendarEventCodec
                └─ EventStorage
                       |
                       v
          SharedPreferencesEventStorage
                       |
                       v
                Browser-local data
```

The `SampleEventRepository` is retained for isolated tests and historical sample data; the active calendar uses `EventRepository` with a browser-local default implementation.

`CalendarEvent` uses a half-open interval `[start, end)` so that all-day and multi-day events have unambiguous end boundaries. Category filtering remains display-only. `CalendarEventsController` manages asynchronous visible-range loading and refreshes the UI after CRUD operations.

### v0.5.0 design decisions before enabling cloud features

- Identity: Firebase Authentication email/password, a provider-agnostic `AuthRepository` and an `AppUser` keyed by Firebase UID.
- Navigation (Issue #46): only login and password recovery are public; all calendar/application paths require sign-in, `/register` redirects without account creation, and there is no guest/demo calendar in the private release.
- Membership: exactly two named administrator-provisioned Firebase users for one private calendar; no invitations, self-service registration or in-app admin console. Server-controlled exact-UID authorization is required before cloud data is enabled.
- Authorization: Firestore Security Rules default deny, plus emulator tests for users, outsiders, roles and membership tampering.
- Privacy: event category is a display label, not a user ID, visibility flag or authorization grant.
- Local continuity: preserve `taival.events.v1` across sign-in and sign-out, with no silent migration.
- Open choices: exact shared-event privacy policy, email verification, timezone conventions, concurrent edits and offline semantics. Invitations are out of scope by product decision.
- Deployment: production hosting, SPA rewrites, service configuration and cloud storage belong to separately scoped future work.

## 7. Development Process

Taival uses small GitHub Issues, feature branches, local verification and reviewed Pull Requests. A typical work item proceeds as follows:

1. Record scope and acceptance criteria in an Issue.
2. Implement changes in a feature branch, keeping UI and data responsibilities separate.
3. Add unit/widget/integration coverage and verify the feature in Chrome.
4. Run formatting, static analysis and the full test suite.
5. Update documentation and check the production web build.
6. Review a Pull Request into `main`, resolve feedback and close the related Issue.
7. Complete versioning, tagging and release notes only when release gates pass.

## 8. Milestone History and Progress

### v0.1.0 – Initial Setup

**Status:** Historical initial project milestone (2026-11-23).

- [x] Initialize Flutter Web, repository and Git workflow.
- [x] Create initial README, architecture and planning documents.

### v0.2.0 – Application Foundation

**Status:** [Published pre-release](https://github.com/Kirjakauppias/taival/releases/tag/v0.2.0) on 2026-11-25.

- [x] Feature-based structure, Material 3 themes and category colors.
- [x] Responsive navigation with `NavigationBar` and `NavigationRail`.
- [x] `go_router` paths, redirects and unknown-route handling.
- [x] Automated application-shell, theme and routing tests.

### v0.3.0 – Calendar Core

**Status:** [Published pre-release](https://github.com/Kirjakauppias/taival/releases/tag/v0.3.0) on 2026-11-30.

- [x] Event model, categories and sample repository.
- [x] Monthly and weekly calendar views and navigation.
- [x] Selected-day summaries and category indicators/filtering.
- [x] Date utilities, all-day and multi-day handling.
- [x] Automated Calendar Core testing and development documentation.

### v0.4.0 – Event Management

**Status:** [Published pre-release](https://github.com/Kirjakauppias/taival/releases/tag/v0.4.0) on 2026-12-06, version `0.4.0+3`. The user reported the milestone 100% complete.

| Issue | Delivered feature |
| --- | --- |
| [#23](https://github.com/Kirjakauppias/taival/issues/23) | Async event-repository abstraction |
| [#25](https://github.com/Kirjakauppias/taival/issues/25) | Browser-local event persistence |
| [#27](https://github.com/Kirjakauppias/taival/issues/27) | Reusable event creation form |
| [#29](https://github.com/Kirjakauppias/taival/issues/29) | Event editing workflow |
| [#31](https://github.com/Kirjakauppias/taival/issues/31) | Event deletion workflow |
| [#33](https://github.com/Kirjakauppias/taival/issues/33) | Main-calendar CRUD integration (closed through PR #34) |

- [x] Create, edit and delete events from the active calendar.
- [x] Asynchronous loading, errors, retries and calendar refresh.
- [x] Preserve browser-local events across page reloads.
- [x] Automated tests, static analysis and release web build passed.
- [x] Release preparation PR #35 merged into `main`.
- [x] Tag `v0.4.0` and publish GitHub Release.

**Boundary:** this release is not an authenticated or synchronized calendar. The `/events` and `/settings` routes remain partial placeholders.

### v0.5.0 – Authentication & Shared Calendar Foundation

**Status:** Architecture #36, Firebase setup #38, auth repository #40, standalone UI #42 and auth routing/session #44 are merged; Issue #44 closed via PR #45. [Issue #46](https://github.com/Kirjakauppias/taival/issues/46) is active on `feat/private-calendar-access` and will replace guest access with a private login-only policy. Cloud sharing is not integrated.

**Outcome:** the two intended users will sign in and out using Firebase Console-provisioned accounts. Password reset remains accessible; public account creation and guest calendar access are removed. A testable user model and a future exact-UID backend authorization strategy prepare for sharing. Browser-local event records are preserved but cannot be viewed through the app UI while signed out.

**In scope:**

- [x] Configure a Firebase project for Flutter Web, add FlutterFire initialization and document development setup (Issue #38).
- [x] Implement the `AppUser` model and asynchronous `AuthRepository` with a Firebase-backed adapter (Issue #40 merged, PR #41).
- [x] Implement and unit-test repository operations for registration, email/password sign-in, password reset and sign-out (Issue #40); wire UI to Firebase on Issue #44 branch.
- [x] Introduce app-wide signed-out, signed-in, initializing, unavailable and error states through `AuthController` (Issue #44 branch).
- [x] Integrate auth state with `go_router` (Issue #44 merged); Issue #46 is updating all private calendar routes to require sign-in and removing guest access.
- [ ] Define `SharedCalendar`, `CalendarMembership` and owner/member roles, separate from `EventCategory`.
- [ ] Specify default-deny Firestore Security Rules and test unauthorized/membership access using the Firebase Emulator Suite.
- [x] Preserve the current `taival.events.v1` browser store through auth transitions; document that migration/export and cloud sync are deferred (Issue #44 branch).
- [ ] Add automated tests, browser smoke checks and release documentation.

**Out of scope:**

- Cloud-backed event CRUD, shared calendars with real-time updates and synchronization across devices.
- Automatic uploading or migration of existing local events.
- Public self-service registration, invitations and a general-purpose admin interface (not part of Taival's two-person product).
- Apple Calendar import, recurring events, reminders and notifications.
- Production hosting, unless explicitly scoped in its own issue.

## 9. v0.5.0 Work Breakdown and GitHub Workflow

The work is divided into small, independently verifiable issues and PRs. **Issues #36, #38, #40, #42, #44, #46 and #48 are completed.** The private two-user authentication boundary and initial Firestore Security Rules have been implemented and locally tested. Cloud event persistence and synchronization remain future work under v0.6.0, beginning with Issue #51.

| Order | GitHub Issue / proposed work item | Scope | Deliverable |
| --- | --- | --- | --- |
| 1 | [#36 – Plan authentication and shared calendar architecture](https://github.com/Kirjakauppias/taival/issues/36) | Auth states, `AuthRepository`, user identity, membership, access, migration and security policy | Updated architecture and plan; design decisions recorded |
| 2 | [#38 – Configure Firebase and FlutterFire for Flutter Web](https://github.com/Kirjakauppias/taival/issues/38) | Development Firebase Web project, generated config, `firebase_core`, startup/fallback and setup docs | Testable Firebase bootstrap without changing local event storage |
| 3 | [#40 – Implement AppUser and Firebase AuthRepository](https://github.com/Kirjakauppias/taival/issues/40) | `AppUser`, `AuthRepository`, Firebase adapter, fakes, errors | Implemented and merged in PR #41 |
| 4 | [#42 – Build authentication screens](https://github.com/Kirjakauppias/taival/issues/42) | Registration, sign-in, password reset, sign-out UX | Standalone widgets and 35 tests merged via PR #43 |
| 5 | [#44 – Integrate authentication routing and session management](https://github.com/Kirjakauppias/taival/issues/44) | `AuthController`, `AuthSessionScope`, app composition, settings/account UI, Firebase smoke test | PR #45 merged; 210 tests passed and Web build succeeded |
| 6 | [#46 – Restrict Taival to two managed users and require sign-in](https://github.com/Kirjakauppias/taival/issues/46) | Close registration/guest routes, fail closed, update tests/docs and configure Firebase Console | Feature branch active; local analysis, 219 tests and Web build passed; Firebase admin/browser/security gates pending |
| 7 | [#48 – Build two-UID Firestore Security Rules and emulator authorization tests](https://github.com/Kirjakauppias/taival/issues/48) | Single admin-managed approval document, deny-first rules, positive/negative emulator tests | Completed; PR #49 merged, 15/15 local emulator tests passed. No cloud event CRUD or production rules deployment. |
| 8 | Final integration, documentation and release checks | UX, regression tests, Flutter web build, PR review and versioning | v0.5.0 release candidate, then independently approved pre-release |


### v0.6.0 – Cloud Event Foundation

The next development phase is planned around cloud-based
event storage and eventual cross-device synchronization.

#### Issue #51 – Firestore Event Schema and Authorization

Status: In progress

Development branch:
`docs/firestore-event-schema`

Deliverables:

- [ ] Define Firestore event document fields and types.
- [ ] Document equal permissions for the two approved users.
- [ ] Define timed and all-day event representations.
- [ ] Define Firestore range queries and index requirements.
- [ ] Plan revision-based concurrency control.
- [ ] Document repository compatibility requirements.
- [ ] Define security and emulator testing expectations.
- [ ] Review and merge documentation through a PR.

Detailed design:
[Firestore Event Schema](FIRESTORE_EVENT_SCHEMA.md)

#### Future implementation stages

1. Implement event-specific Firestore Security Rules.
2. Extend emulator tests for event CRUD and validation.
3. Implement a Firestore event repository adapter.
4. Integrate cloud event persistence into the calendar.
5. Implement real-time synchronization and conflict handling.
6. Plan an explicit migration path for browser-local events.

Each implementation stage requires its own reviewed issue
and pull request.

No production Firestore deployment or automatic migration
is authorized by Issue #51.


### Proposed sequence and branches

1. **Issue #36:** `docs/auth-architecture` → `main` via merged documentation PR #37 (complete).
2. **Issue #38:** `feat/firebase-setup` → `main` via merged PR #39 (complete).
3. **Issue #40:** `feat/auth-repository` → `main` via merged PR #41 (complete).
4. **Issue #42:** `feat/auth-screens` → `main` via merged PR #43 (complete).
5. **Issue #44:** `feat/auth-routing` → `main` via merged PR #45 (complete).
6. **Issue #46:** `feat/private-calendar-access` → `main` via reviewed feature PR (completed).
7. **Issue #48:** `feat/firestore-two-user-rules` → `main` via merged PR #49 (completed). The two-UID authorization boundary was verified with 15 passing local emulator tests. Production deployment remains out of scope.
8. **Release preparation:** `release/v0.5.0` from updated `main` after all security and account-administration acceptance checks.

Leave `pubspec.yaml` at `0.4.0+3` until v0.5.0 release preparation.

## 10. v0.5.0 Acceptance and Quality Gates

### Issue #36 – architecture acceptance (completed)

- [x] Auth abstraction, `AppUser` and lifecycle/state responsibilities are described.
- [x] The original routing policy was documented for Issue #36; Issue #46 explicitly supersedes it with private, signed-in-only calendar routes.
- [x] Two-person membership/roles model and privacy questions are recorded.
- [x] Default-deny Firestore rules and emulator test strategy are described.
- [x] Existing local-data preservation policy and migration boundaries are documented.
- [x] `docs/ARCHITECTURE.md` and `docs/PROJECT_PLAN.md` were reviewed and merged in PR #37.
- [x] GitHub Issue #36 closed.

### Issue #38 – Firebase Web bootstrap (completed; PR #39 merged)

- [x] Created the `taival-dev` Firebase development project and registered its Web app.
- [x] Configured Firebase CLI 15.38.1 and FlutterFire CLI 1.5.0 locally.
- [x] Generated `lib/firebase_options.dart` and `firebase.json`; added `firebase_core` locally.
- [x] Added `Firebase.initializeApp` and a proposed warning/fallback path to the local startup code.
- [x] Latest reported local checks (2026-12-08): `flutter analyze` no issues; `flutter test` **117/117 passed**; `flutter build web` succeeded.
- [x] Chrome confirmed successful Firebase initialization for `taival-dev`, normal calendar CRUD and persistence after refresh.
- [x] Added `test/firebase_fallback_test.dart`: widget test verifies warning and calendar rendering for `firebaseAvailable: false`.
- [x] Verify the Firebase-unavailable widget state without initializing Firebase in tests. A direct `Firebase.initializeApp` exception-path test remains optional.
- [x] Commit/push the Firebase Web application and test changes, review generated client configuration.
- [x] Review and merge Issue #38 PR #39; close Issue #38.

**Boundary:** Firebase initialization does not provide sign-in or cloud event persistence. Existing `taival.events.v1` browser events remain local; they must never be silently migrated.

### Issue #40 – Authentication repository layer (completed; PR #41 merged)

- [x] Implement `AppUser` model and Firebase-independent `AuthRepository` interface.
- [x] Implement `FirebaseAuthRepository` adapter for auth-state stream, email/password registration and sign-in, password reset and sign-out.
- [x] Map common SDK operation failures to application-level `AuthFailure` codes.
- [x] Add test-only `FakeAuthRepository` and Mocktail-based tests (148/148 passing, reported 2026-12-09).
- [x] Keep `LocalEventRepository` / browser storage untouched; auth repository not wired into app routes.
- [x] Developer reported a successful `flutter build web` before PR #41 merged.
- [x] Developer reports successful live Email/Password account flows in `taival-dev` Chrome testing (Issue #44). Firebase Console configuration was not independently inspected.
- [x] Review and merge PR #41, close Issue #40.

### Issue #42 – Standalone authentication screens (completed; PR #43 merged)

- [x] Add `SignInScreen`, `RegisterScreen`, `PasswordResetScreen` and `SignOutButton` using an injected `AuthRepository`.
- [x] Add safe Finnish error messaging and form-specific validation, async loading states and duplicate submission prevention.
- [x] Provide password visibility, confirmation UI and optional callbacks without adding global router redirects.
- [x] Add 35 isolated widget tests for four auth components, raising the suite to **183/183** passing (developer reported 2026-12-16).
- [x] `flutter analyze` reported no issues (developer reported 2026-12-16).
- [x] Developer reported successful `flutter build web` before PR #43 merged.
- [ ] Optional future refactor: consolidate shared email validation/form fields; current three screens validate email separately.
- [x] Review and merge Issue #42 PR #43; close Issue #42.

**Historical boundary:** Issue #42 merged the auth widgets but not their routes. Issue #44 now adds router and Firebase UI integration. Events remain browser-local and unchanged.

### Issue #44 – Authentication routing and session management (merged PR #45)

- [x] Implement and test `AuthController` for initializing, signed-out, signed-in, unavailable and error states; stream subscriptions, retry and disposal.
- [x] Add `AuthSessionScope` for widget-tree access; inject `FirebaseAuthRepository` after successful Firebase initialization and preserve unavailable fallback.
- [x] Integrate public `/login`, `/register`, `/forgot-password` routes and session-aware redirection; keep `/calendar`, `/events` and `/settings` available without signing in.
- [x] Implement account management in `SettingsScreen`, including guest entry points, account email, sign-out, loading and retry states.
- [x] Add 23 tests (9 controller, 3 app/session, 7 auth-routing, 4 settings) and update an existing routing assertion; **206/206 Flutter tests passed**, developer reported 2026-12-17.
- [x] `flutter analyze` returned no issues (developer reported 2026-12-17).
- [x] Developer reports successful Chrome smoke tests with `taival-dev` for registration, sign-in, sign-out, session recovery and password reset; not independently verified against Console settings.
- [x] Preserve the existing browser-local event storage, without adding cloud event persistence or migration.
- [x] Final developer-reported checks (2026-12-18): `flutter analyze` no issues, **206/206 tests passed** and `flutter build web` succeeded; working tree clean. The strict `dart format --output=none --set-exit-if-changed lib test` command was not separately reported.
- [ ] Review direct URL navigation, browser history and refresh for hosted deployment; ensure SPA route fallback when hosting is configured.
- [x] Review PR, merge into `main` and close Issue #44 (PR #45 squash-merged).

**Boundary:** Firebase authentication provides identity only. Shared calendar membership, Firestore security rules, cross-device synchronization and hosted deployment are separate tasks.

### Issue #46 – Private two-person access (in progress)

- [x] Create `feat/private-calendar-access` and implement signed-in-only calendar/application routes, safe initial auth loading, public login/reset and unavailable/error restrictions.
- [x] Make `/register` redirect-only; remove register actions from the assembled login/settings experience.
- [x] Update affected routing, app, session, layout and unavailable-state widget tests. Three old responsive tests initially failed because they expected guest calendar access; these tests were corrected to use an authenticated fake session.
- [x] Preserve browser-local `taival.events.v1` events and avoid silent migration/deletion.
- [x] Local automated verification reported 2026-12-30 after responsive test fixes: `flutter analyze` **no issues**, **219/219 tests passed**, `flutter build web` succeeded (Wasm dry run), and feature-branch working tree clean.
- [x] Developer-reported Chrome browser checks (2026-12-30): both intended accounts sign in, retain session after F5 and sign out; all six anonymous routes behave as expected; signed-out `/calendar` F5 never shows protected UI; browser Back after sign-out does not reopen the calendar.
- [ ] Complete any remaining physical-device/mobile browser and Firebase-outage/auth-error manual smoke checks before private production deployment; automated widget tests already cover layout and unavailable/error states.
- [x] Developer reports two intended **`taival-dev` development** Firebase accounts were provisioned, **Enable create** disabled and a direct `accounts:signUp` client request denied with `ADMIN_ONLY_OPERATION` (2026-12-30).
- [ ] Verify the actual production project/account inventory separately before any private production deployment; remove/disable unwanted accounts.
- [x] Verify both intended accounts' login, F5 session restore and sign-out, plus anonymous deep links and password-reset route availability in Chrome. Do not copy real account credentials/UIDs into GitHub.
- [ ] Verify actual reset-email sending, Firebase-outage/auth-error manual recovery, and preservation of pre-existing local event records on the intended browser profile before release.
- [ ] Review a feature PR and merge only after the above checks.
- [ ] Before enabling *remote shared calendar data*, enforce exact two-UID server-controlled membership in Firestore Security Rules; verify default-deny outsider/revocation/role-tampering tests using Firebase Emulator Suite. This is separate from route-only restrictions.

**Safety boundary:** Issue #46's current `AuthController.isSignedIn` guard proves only that a session exists; it cannot independently verify whether the token belongs to one of the two approved users. There is no remote Firestore event repository yet; do not claim end-to-end data authorization or cross-device synchronization.

### Issue #48 – Firestore two-UID security rules (feature branch)

- [x] Decide an administrator-only approval source: `_internal/approvedUsers`, holding distinct `userAUid` and `userBUid` string values. No real user UID is in public source.
- [x] Implement `firestore.rules`: only the two approved users may get `calendars/shared`; all client writes, listing, events, approval data and unknown paths are denied.
- [x] Configure Firestore rules and Emulator in `firebase.json` without modifying the existing FlutterFire Web project mapping.
- [x] Add separate Node.js `@firebase/rules-unit-testing` tests for approved, outsider, anonymous, missing/invalid approval, revocation and forbidden writes/list queries.
- [x] Write [Security Rules setup](SECURITY_RULES.md); preserve the local `taival.events.v1` browser store and leave Flutter dependencies unchanged.
- [ ] Developer runs `npm install` and `npm run test:rules`, reviews and commits `package-lock.json`, confirms rules tests pass.
- [ ] Re-run `flutter analyze`, `flutter test`, `flutter build web`, `git status` after Node toolchain changes.
- [ ] Review PR and merge separately. Do **not** deploy remote rules or enable remote event reads/writes before reviewing the correct Firebase project, two administrator-controlled UID slots and production safety.
- [ ] Future issue: define event privacy/schema/query rules, grant minimum necessary cloud event permissions and add negative emulator tests before connecting Flutter to Firestore.

**Limitation:** this stage proves backend authorization only for one remote metadata get. It is not remote calendar synchronization and does not change how Flutter currently uses local browser data.

### v0.5.0 functional/regression acceptance

- [x] Authentication UI works for sign-in and sign-out in the Issue #46 Chrome tests; password-reset screen is accessible. Historical open-signup UI had been smoke-tested in Issue #44 but is now removed from routes; invalid input/error paths have widget test coverage.
- [x] Session restoration and auth stream state changes covered by Issue #44 unit/widget tests; browser restoration also developer-reported.
- [x] Local event data is preserved across auth transitions; Issue #46 removes guest access to the event UI, without adding cloud event upload or synchronization.
- [ ] App routing has tests for private authenticated navigation and redirects; complete final Issue #46 regression checks plus hosted deep-link, browser back/forward and refresh verification before release.
- [x] Authentication classes are testable without Firebase network access using the fake repository and Mocktail.
- [ ] Issue #48 Firestore Emulator Suite tests must prove the two approved UIDs can get only the fixed shared-calendar metadata; strangers, writes, nested events, approval tampering and malformed config remain denied. These are Node/npm tests, separate from Flutter tests.
- [ ] Data model distinguishes UID, membership role and event display category.
- [ ] No user-facing UI falsely claims cross-device event synchronization.

### Release verification

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web
git status
```

Also verify auth in Chrome at narrow and desktop widths; test account creation, signed-out navigation, login state restoration, error messaging, password reset and local event persistence. Review secrets/config, emulator rules coverage, documentation, merge readiness and version before creating a tag or GitHub Release.

## 11. Risks and Open Decisions

| Risk or question | Planned mitigation / next decision |
| --- | --- |
| Local event data disappears or appears to sync | Preserve `taival.events.v1` unchanged; show records only with authorized UI session, never imply browser-local data sync |
| User A/B categories mistaken for identities | UID-based `AppUser` and separate membership records; no category-based authorization |
| Cloud data becomes readable by a stranger | Default-deny rules; emulated negative tests; never deploy open rules |
| An unauthorized UID accesses shared cloud data | Exact-two-UID server-controlled membership and default-deny Firestore rules; test outsider, tampering and revocation attempts |
| Sign-in redirects break existing calendar links | Redirect protected links to `/login`, allowlist return destinations, and cover deep links with router/widget tests |
| Personal event privacy unclear | Decide visibility/edit/delete policies **before** remote event storage is enabled |
| Multiple devices conflict on edits | Leave sync to v0.6.0; design concurrency and migration first |
| Legacy local events have no owner/calendar fields | No automatic schema changes or migration; explicit opt-in, duplicate and timezone policy in v0.6.0 |
| Firebase errors reveal sensitive details | Safe Finnish UI messages and domain error mapping; never log passwords or tokens |

**Open policy decisions:** whether email verification is required; whether personal events can be read by both approved users; who may edit another person's events; administrator-managed account revocation; UTC/timezone conversion; and consent-based migration/export. **Invitations and in-app account administration are excluded by Issue #46.**

## 12. Roadmap Beyond v0.5.0

- **v0.6.0 – Shared Calendar & Synchronization:** Cloud Firestore event storage, shared calendar membership enforcement, two-user realtime synchronization, explicit import/export of existing local events and conflict handling.
- **Later – Deployment and Operations:** web hosting, SPA rewrites, backups, operational checks and release hardening.
- **Later – Integrations:** optional Apple Calendar import, subject to API/platform constraints and user permissions.
- **Later – UX improvements:** recurring events, reminders, notifications, additional calendar views and PWA/offline enhancements.

No cloud backend is considered complete merely because Firebase Authentication or the shared-calendar domain models exist.

## 13. Documentation and References

- [README](../README.md) – overview, features, setup and limitations.
- [Software Architecture](ARCHITECTURE.md) – implemented v0.4.0 architecture and proposed v0.5.0 design.
- [Changelog](../CHANGELOG.md) – version-by-version history.
- [GitHub Issue #36](https://github.com/Kirjakauppias/taival/issues/36) – completed v0.5.0 architecture design.
- [GitHub Issue #38](https://github.com/Kirjakauppias/taival/issues/38) – merged Firebase Web bootstrap (PR #39).
- [GitHub Issue #40](https://github.com/Kirjakauppias/taival/issues/40) – merged authentication domain, adapter and repository tests (PR #41).
- [GitHub Issue #42](https://github.com/Kirjakauppias/taival/issues/42) – standalone sign-in, registration, password reset and sign-out widgets/tests (PR #43 merged).
- [GitHub Issue #44](https://github.com/Kirjakauppias/taival/issues/44) – merged session controller, app routing and settings account integration (PR #45).
- [GitHub Issue #46](https://github.com/Kirjakauppias/taival/issues/46) – private two-user routing and server-enforced signup disable (PR #47 merged).
- [GitHub Issue #48](https://github.com/Kirjakauppias/taival/issues/48) – first restrictive Firestore metadata rules and emulator negative tests.
- [Security Rules setup](SECURITY_RULES.md) – developer instructions, access model and deployment restrictions.
- [Firebase Flutter setup](https://firebase.google.com/docs/flutter/setup) – official framework integration.
- [Firebase Authentication for Flutter](https://firebase.google.com/docs/auth/flutter/start) – official authentication concepts.
- [Cloud Firestore Security Rules](https://firebase.google.com/docs/firestore/security/get-started) – server-enforced authorization.
- [Firestore emulator security tests](https://firebase.google.com/docs/firestore/security/test-rules-emulator) – automated rules verification.

**Project type:** independent Flutter Web software development portfolio project.
