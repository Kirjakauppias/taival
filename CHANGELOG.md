# Changelog

All notable changes to the Taival project are documented in this file.

The project follows [Semantic Versioning](https://semver.org/).


## [Unreleased]

### v0.5.0 – Authentication & Shared Calendar Foundation (in progress)

- **Issue #48 (in development, `feat/firestore-two-user-rules`):** added default-deny `firestore.rules`, a fixed admin-owned `_internal/approvedUsers` record with two distinct UIDs, and a read-only authorization proof for `calendars/shared`. All collection queries, event reads/writes, client approval edits and other remote operations remain denied.
- Configured the local Firestore Emulator in `firebase.json` while keeping the FlutterFire setup intact. Added `test/security/firestore.rules.test.mjs`, `package.json` and documented Windows PowerShell instructions. **Firebase Emulator tests are not yet confirmed passing; run `npm install` and `npm run test:rules` locally.**
- No live Firestore deployment, Flutter event repository, browser data migration, UID literals or cloud synchronization. Exact-two-UID remote-event authorization and event schema are still future work.
- **Issue #46 / PR #47 merged 2026-12-30:** the private login-only UI and administrator-disabled client signup were developer-verified with **219/219 Flutter tests**, Web build and browser smoke checks.

- **Private two-person access (Issue #46, `feat/private-calendar-access`, not merged):** limit the released app to two Firebase Console-managed accounts, require a signed-in session for all calendar/application paths, and remove public account creation and the guest-calendar mode.
- `/login` and `/forgot-password` remain public; `/register` redirects to login. Restore only allowlisted private deep-link destinations after sign-in. Firebase-unavailable and auth-error states fail closed and never unlock the calendar.
- Updated route, app/session, layout, settings and Firebase-fallback tests for the private-access policy. The first local run reported `flutter analyze` clean with **216 passed / 3 failed** (outdated responsive-layout tests); those tests were updated to inject a fake signed-in session. **Final developer-reported checks (2026-12-30):** `flutter analyze` found no issues, **219/219 tests passed**, and `flutter build web` succeeded after the responsive-layout fixes (nonblocking Wasm dry run). The feature branch was up to date and its working tree clean. Browser smoke tests and Firebase administrative verification remain pending.
- **Deployment gate:** administrator must provision/verify the intended two Firebase accounts and disable end-user sign-up in Firebase Console under Authentication → Settings → User actions. Direct client sign-up must be denied server-side. The current route guard checks authentication, **not two-UID membership**; authoritative Firestore Security Rules and negative emulator tests remain required before any private shared cloud data is enabled.
- `taival.events.v1` remains browser-local and unchanged, with no silent migration, data deletion or cross-device synchronization.
- **Issue #44 merged in PR #45** after review improvements: `flutter analyze` clean, **210/210 tests passed**, and `flutter build web` succeeded (developer-reported); Issue #44 closed. Earlier entries below preserve the history of the initially guest-accessible design that Issue #46 supersedes.

- Completed the authentication, calendar membership and security architecture design (Issue #36, PR #37).
- Completed Firebase Web bootstrap (Issue #38, merged PR #39): registered `taival-dev` Web app; generated `lib/firebase_options.dart` and `firebase.json`; added `firebase_core`.
- Added startup initialization using `Firebase.initializeApp` with a warning/guest fallback in PR #39 (historic behavior; Issue #46 removes that guest access).
- Latest local verification (reported 2026-12-08): `dart format` completed, `flutter analyze` reported no issues, **117/117 tests** passed including a Firebase-unavailable UI widget test, and `flutter build web` succeeded.
- Chrome smoke checks confirmed successful Firebase SDK initialization with project `taival-dev`, normal calendar CRUD, and persistence across refreshes. The fallback UI test confirms warning/calendar rendering; it does not simulate a failed `Firebase.initializeApp` operation or prove Firebase backend connectivity.
- **Authentication repository layer (Issue #40, merged PR #41):** added `AppUser` value model, `AuthRepository` contract, `FirebaseAuthRepository` adapter, `AuthFailure` code mapping and a test-only `FakeAuthRepository`.
- Added `firebase_auth` and test-only `mocktail` dependencies and unit tests covering auth-state mapping, registration, sign-in, password reset, sign-out and common error handling.
- Issue #40 passed Flutter analysis, all 148 tests and a developer-reported web production build before PR #41 was merged.
- **Standalone authentication UI (Issue #42, merged PR #43):** implemented `SignInScreen`, `RegisterScreen`, `PasswordResetScreen` and `SignOutButton`, wired through injected app-level `AuthRepository` interfaces rather than the Firebase SDK.
- Added localized safe auth error messages, form validation, password visibility controls, async progress/duplicate-submit protections, completion messaging, sign-out confirmation and opt-in navigation callbacks.
- Added **35 widget tests** for the four auth UI components, using `FakeAuthRepository` and Mocktail without live Firebase requests.
- **Issue #42 final verification (2026-12-16):** `flutter analyze` — no issues; **183/183 Flutter tests passed**; `flutter build web` succeeded. PR #43 was merged and Issue #42 closed.
- **Authentication routing and session management (Issue #44, `feat/auth-routing`):** added `AuthController` with reactive session state (`initializing`, `signedOut`, `signedIn`, `unavailable`, `error`), stream subscriptions, safe errors, retry and lifecycle cleanup; added `AuthSessionScope` for widget-tree access.
- Updated `main.dart` / `TaivalApp` to compose `FirebaseAuthRepository` after successful Firebase initialization and inject it into a single app-owned controller and router. Keep local calendar operational when Firebase initialization fails.
- Issue #44 originally added `/login`, `/register` and `/forgot-password` routes with guest-accessible calendar/settings; Issue #46 supersedes that public-registration/guest mode.
- Added **23 Issue #44 tests**: 9 controller tests, 3 app/session integration tests, 7 auth-routing tests and 4 settings widget tests; updated the existing app routing regression test. The developer reported `flutter analyze` with no issues and **206/206 Flutter tests passing** on 2026-12-17.
- **Developer-reported Chrome smoke test (2026-12-17):** registration, login, sign-out, session restoration and password reset worked using the `taival-dev` development project. This is not independently verified backend configuration or production testing.
- **Final Issue #44 checks reported before review (2026-12-18):** `flutter analyze` no issues, **206/206 Flutter tests passed**, and `flutter build web` succeeded. After PR review fixes, **210/210** tests passed and PR #45 merged. **Still out of scope:** cloud event storage, shared-calendar membership enforcement and cross-device synchronization; events remain browser-local.

## [0.4.0] - 2026-12-06

### Added

- Introduced asynchronous `EventRepository` abstraction and `LocalEventRepository` with create, read, update, and delete operations.
- Added `EventStorage` abstraction, `SharedPreferencesEventStorage` for browser-local persistence, and `CalendarEventCodec` for JSON serialization.
- Added a reusable `EventForm` with validation, UUID generation, and Finnish date/time picker localization.
- Added `EventCreateScreen`, `EventEditScreen`, and an event deletion confirmation dialog with loading, cancellation, and retry handling.
- Integrated event creation, editing, and deletion into the main calendar and daily event list.
- Added `CalendarEventsController` for asynchronous visible-range loading, empty/error states, retries, and stale-request protection.
- Added automated unit, widget, and integration tests for persistence, calendar loading, and CRUD workflows.

### Changed

- Replaced the main calendar's synchronous sample-event data with browser-local persisted events, while retaining sample data for isolated tests.
- Updated calendar indicators and daily event summaries after successful event changes.
- Updated project documentation to distinguish local persistence from future multi-device synchronization.

### Verified

- Automated tests for event creation, editing, deletion, asynchronous loading, and error handling passed during feature development.
- Chrome checks confirmed browser-local persistence across page refreshes and successful editing and deletion.
- Release checks, including `flutter build web`, passed before publishing the [v0.4.0 pre-release](https://github.com/Kirjakauppias/taival/releases/tag/v0.4.0).


## [0.3.0] - 2026-11-30

### Added

- Immutable `CalendarEvent` model with validation and an `EventCategory` enum for four categories
- Support for timed, all-day, overnight, and multi-day calendar events
- Local `SampleEventRepository` with chronological sorting and day/date-range queries
- Monday-first monthly calendar with month navigation, date selection, and current-day highlighting
- Seven-day weekly calendar with week navigation and cross-month/year support
- Month/week view selector that preserves the selected date
- Category-colored event indicators in both calendar views
- Reusable `DailyEventList` and `EventListItem` widgets showing event details and empty states
- Event category filtering for calendar indicators and daily event lists
- Independent category selections with **Select all** and **Clear all** actions
- Reusable calendar date utilities
- Unit and widget tests for data models, the repository, calendar views, event lists, and filters


### Changed

- Extended `CalendarScreen` to manage monthly/weekly views, date selection, event retrieval, and filter state
- Positioned category filters below the daily event list to prioritize calendar content
- Adapted widget tests to scroll to off-screen filter controls
- Updated project and architecture documentation

## [0.2.0] - 2026-11-25

### Added

- Feature-based application structure
- Material 3 light and dark themes
- Centralized application color palette
- Responsive mobile and desktop application layout
- Adaptive `NavigationBar` and `NavigationRail`
- URL-based routing using `go_router`
- `/calendar`, `/events`, and `/settings` routes
- Custom error page for unknown routes
- Automated widget tests for application foundation, layout, and routing

### Changed

- Separated application initialization from UI components
- Replaced index-based navigation with URL-based routing
- Updated application initialization to use `MaterialApp.router`

## [0.1.0] - 2026-11-23

### Added

- Initial Flutter Web project structure
- Git version control and GitHub repository setup
- Project README and changelog
- Initial project planning documentation
