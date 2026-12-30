# Taival

**Taival** is a Flutter Web calendar application for coordinating work shifts, personal schedules, and shared activities between two people.

It is developed incrementally as a software development portfolio project. The long-term goal is a shared calendar that works in both Android and iPhone browsers.

## Project status

**Latest published release:** [`v0.4.0` — Event Management](https://github.com/Kirjakauppias/taival/releases/tag/v0.4.0) (pre-release, 2026-12-06).

**Current development milestone:** `v0.5.0` — Authentication & Shared Calendar Foundation. Issues #36, #38, #40, #42, #44 and [#46](https://github.com/Kirjakauppias/taival/issues/46) are merged. [Issue #48](https://github.com/Kirjakauppias/taival/issues/48) adds a minimal two-UID Firestore Security Rules foundation and emulator negative tests on `feat/firestore-two-user-rules`.

The application now supports creating, viewing, editing, and deleting calendar events. Events are stored **locally in the browser** and remain available after a page refresh in the same browser profile, provided the site's stored data is retained.

**Taival is not yet a synchronized shared-calendar service.** On the current `main` branch, sign-in is required to access the calendar and account creation is administered through Firebase Console. Calendar events still remain in browser-local storage; signing in does **not** upload or synchronize them across devices.

## Private two-person access (Issue #46 merged)

- Taival is intended for exactly **two administrator-approved people**, with account creation and management through the Firebase Console. There is no public invitation or self-service registration workflow.
- `/login` and `/forgot-password` are public; `/register` redirects to login without displaying a registration form. `/calendar`, `/events` and `/settings` are accessible only with a signed-in Firebase session; the released private calendar has **no guest/demo mode**.
- Session initialization and Firebase errors do **not** unlock the calendar. Route guards are a UI boundary: **any Firebase-authenticated account can still open the local UI**, even though Issue #48 prepares a separate, restrictive Firestore metadata read rule for the two administrator-approved UIDs. It does not yet enforce Flutter UI membership or authorize remote events.
- **Before private deployment:** verify the two intended Firebase accounts, disable end-user account creation in Firebase Authentication **Settings → User actions**, and confirm direct client sign-up fails. Do not store account details, UID allowlists, or credentials in the public repository. Firestore Security Rules and emulator negative tests are required before storing shared private data in the cloud.
- Existing `taival.events.v1` browser-local events are preserved. No automatic migration or synchronization is performed by Issue #46.

## Firestore Security Rules foundation (Issue #48 — feature branch)

- `firestore.rules` denies all Firestore client operations by default. Only a **document get** on `calendars/shared` is possible for one of the two distinct Firebase UIDs in an admin-managed `_internal/approvedUsers` document.
- Clients cannot access the approval configuration, enumerate calendars, modify remote documents or read/write events. Missing or invalid authorization fails closed.
- Node.js/Firestore Emulator tests prove allowed and rejected cases **once run locally**; no production Firestore data is created or accessed by this branch.
- Run `npm install` then `npm run test:rules` (Node.js 22+ and Java 21). See [Security Rules setup](docs/SECURITY_RULES.md). An `npm install`-generated `package-lock.json` should be committed after review.
- Browser-local events and the Flutter application remain unchanged. **This branch is not yet a Firestore deployment or cloud-synchronization feature.**

## Features

### Firebase Web foundation (v0.5.0 — merged via PR #39)

- FlutterFire-generated Firebase Web configuration for the `taival-dev` development project (Issue #38)
- `firebase_core` integration at application startup; the historic guest fallback is replaced on the Issue #46 branch with an authentication-unavailable screen that does not expose the calendar
- Existing browser-local event storage remains independent of Firebase initialization
- **Not integrated yet:** Firestore event storage, cross-device synchronization or deployed backend authorization. Issue #48 adds restricted Firestore metadata rules and emulator tests only.

### Authentication repository layer (v0.5.0 — Issue #40, merged via PR #41)

- Immutable `AppUser` domain model, independent of Firebase SDK classes
- `AuthRepository` abstraction for current user, auth-state stream, email/password registration and sign-in, password reset and sign-out
- `FirebaseAuthRepository` adapter powered by `firebase_auth`, mapping Firebase users to `AppUser`
- `AuthFailure` / `AuthFailureCode` mapping for common Firebase Authentication errors
- `FakeAuthRepository` and Mocktail-based tests covering identity, auth-state mapping, account operations and error handling
- The repository is composed in `main.dart` after successful Firebase initialization, injected into `TaivalApp` and observed by `AuthController` (Issue #44, merged in PR #45)
- Firebase Authentication's **Email/Password** sign-in method is required in `taival-dev`; the developer reports successful live browser account-flow checks. The provider configuration was not independently inspected in this repository review.

### Authentication UI components (v0.5.0 — Issue #42, merged via PR #43)

- `SignInScreen`: email/password validation, visibility control, busy state, success/error feedback and navigation callbacks
- `RegisterScreen`: email, password confirmation and minimum-length validation, safe errors and busy state
- `PasswordResetScreen`: email validation and a neutral completion message that does not confirm whether an account exists
- `SignOutButton`: confirmation dialog, retryable errors, progress indication and success callback; **does not delete local events**
- Centralized Finnish error-message mapping in `presentation/auth_error_message.dart`; all widgets receive an app-level `AuthRepository`, not Firebase SDK objects
- **35 new widget tests** for validation, repository calls, loading/duplicate-submit protections, errors, callbacks and disposal; developer-reported project verification: `flutter analyze` no issues and **183/183 Flutter tests passing** (2026-12-16)
- Issue #44 connected these components to the app. In Issue #46, the registration screen and repository registration API are retained for historical/test coverage only; the assembled app no longer exposes self-service registration.

### Authentication routing and session management (v0.5.0 — Issue #44 merged, Issue #46 superseding guest policy)

- `main.dart` initializes Firebase Web and creates `FirebaseAuthRepository` only when initialization succeeds; `TaivalApp` receives it via dependency injection.
- `AuthController` extends `ChangeNotifier`, observes `authStateChanges()` and exposes `initializing`, `signedOut`, `signedIn`, `unavailable` and `error` states, including safe error messaging and a retry path.
- `AuthSessionScope` exposes the app-owned session controller through an `InheritedNotifier`; the controller and router are created once per `TaivalApp` lifecycle and disposed with it.
- Current Issue #46 routing: only `/login` and `/forgot-password` are public; `/register` is redirect-only, and `/calendar`, `/events` and `/settings` require sign-in. `/` redirects according to session state.
- An authenticated user visiting `/login` is redirected to an allowlisted `from` destination (or `/calendar`); a signed-out user visiting a protected deep link is returned to login. No guest calendar is offered when Firebase is unavailable.
- `/settings` is private and displays the account email and sign-out controls. Registration links have been removed from the assembled application.
- The developer reports successful browser testing of registration, sign-in, sign-out, session restoration and password reset with the `taival-dev` project. This is not a production deployment or independent verification of Firebase backend configuration.
- **Final Issue #44 verification (2026-12-18):** `flutter analyze` no issues, **210/210 tests passed**, and `flutter build web` succeeded (Wasm dry run succeeded). PR #45 merged and Issue #44 closed. **Issue #46 (2026-12-30):** after the three responsive-layout regression tests were updated, the developer reported `flutter analyze` with no issues, **219/219 tests passed**, and `flutter build web` succeeded (including the nonblocking Wasm dry run). The feature branch was up to date and its working tree clean. Browser smoke testing and Firebase Console administration remain pending.

### Event Management (v0.4.0)

- Create events directly from the calendar, with the selected date prefilled
- Edit existing events, including their title, description, category, dates, and times
- Delete events using a confirmation dialog
- Cancel creation, editing, or deletion without applying the requested change
- Support timed, all-day, overnight, and multi-day events
- Validate event input, including required titles and valid start/end times
- Store events in browser-local storage using `shared_preferences`
- Access event data through an asynchronous `EventRepository` interface and `LocalEventRepository`
- Refresh calendar indicators and daily event lists after successful changes
- Show loading, empty, error, and retry states where applicable
- Automated tests for event management, persistence, asynchronous loading, and error handling

### Calendar Core (v0.3.0)

- Responsive monthly calendar with Monday-first weeks
- Seven-day weekly calendar (Monday–Sunday)
- Previous/next month and week navigation
- Switch between month and week views while preserving the selected date
- Date selection and current-day highlighting
- Category-colored event indicators in both calendar views
- Daily event list with titles, times, category labels, and optional descriptions
- Timed, all-day, overnight, and multi-day event display
- Event category filtering, including **Select all** and **Clear all**
- All categories visible by default; filters positioned below the daily event list
- Date-range and day-based event queries

The original sample-event repository is retained for isolated tests and demonstration data; the main calendar now uses the persistent local event repository.

### Application foundation

- Feature-based Flutter/Dart project structure
- Material 3 light and dark themes with system theme preference support
- Responsive layout with `NavigationBar` on narrow screens and `NavigationRail` on wider screens
- URL-based routing with `go_router`
- `/calendar`, `/events`, and `/settings` routes
- Custom error page for unknown routes
- Automated unit, widget, and integration tests

### Event categories

| Category | Purpose |
| --- | --- |
| Work shifts | User A's work schedule |
| Personal events A | User A's personal activities |
| Personal events B | User B's personal activities |
| Shared events | Activities involving both users |

Each category has a distinct color. Filters affect only which events are displayed; they do not modify or delete stored events. **Category labels are organizational only:** they do not currently provide separate user accounts or access restrictions.

## Data storage and current limitations

Taival currently stores events in the browser using `SharedPreferencesEventStorage`, accessed through `LocalEventRepository` and the `EventRepository` interface.

- Events persist across page reloads in the same browser profile while site data is retained.
- Clearing browser/site data may remove locally stored events.
- Different browsers, browser profiles, and devices do not automatically share data.
- There is no server-side backup or account-based recovery yet.

The following capabilities are **not implemented**:

- Trusted backend authorization restricted to exactly the two approved Firebase UIDs (the current app already provides login-only UI and administrator-managed accounts)
- Real-time synchronization between two users or devices
- A cloud-backed shared event database
- Apple Calendar import
- Recurring events and reminders
- A full-week event list or hour-by-hour weekly timetable

The `/events` and `/settings` routes are part of the application shell. Event creation, editing, and deletion are available directly from the calendar; dedicated route-level experiences may be expanded in future versions.

## Technology stack

| Technology | Purpose | Status |
| --- | --- | --- |
| Flutter Web | Responsive application UI | In use |
| Dart | Programming language | In use |
| Material 3 | UI components and theming | In use |
| `go_router` | URL-based navigation | In use |
| `shared_preferences` | Browser-local event persistence | In use |
| `uuid` | Unique event identifiers | In use |
| Git & GitHub | Version control and development workflow | In use |
| `firebase_core` / FlutterFire CLI | Firebase Web bootstrap | Implemented (Issue #38) |
| `firebase_auth` | Firebase Authentication repository adapter | Implemented (Issue #40) and connected to app startup in Issue #44 |
| `mocktail` | Mocked repository and Firebase Authentication tests | Dev dependency (Issues #40/#42) |
| Firebase Authentication UI | Sign-in, password reset and private settings; registration widget retained but not routed | Issue #44 merged; Issue #46 private route policy in progress |
| Cloud Firestore | Future shared data and real-time synchronization | Planned |
| Firebase Hosting | Future web application hosting | Planned |

The future hosting and cloud services are not required to run the current local version.

## Getting started

### Prerequisites

- Flutter SDK (includes Dart)
- Chrome or another supported browser
- Git
- An editor such as Visual Studio Code
- For Firebase project reconfiguration only: Node.js/npm, Firebase CLI and FlutterFire CLI; see [FlutterFire setup](https://firebase.google.com/docs/flutter/setup)

### Run locally

```bash
git clone https://github.com/Kirjakauppias/taival.git
cd taival
flutter pub get
flutter run -d chrome
```

On the v0.5.0 development branch, Firebase Web initialization uses `lib/firebase_options.dart`, generated by FlutterFire CLI for the `taival-dev` project. Run `flutterfire configure --project=taival-dev --platforms=web` if you need to regenerate the configuration (Firebase CLI login required). The project also tracks the generated FlutterFire mapping in `firebase.json`.

Firebase Web application configuration contains project/app identifiers; it is **not** a private service-account key. Never commit service-account JSON, private credentials, passwords or privileged tokens.

In the Issue #46 implementation, failed Firebase initialization shows a safe unavailable state and **does not** unlock the calendar. The earlier guest fallback belongs to the v0.4.0 / early v0.5.0 history. Existing local events are **not uploaded, deleted or reassigned** when Firebase initializes or a user signs in or out. A direct test that makes `Firebase.initializeApp` itself throw remains separate from the fallback widget test.

### Configure and verify private authentication (development project)

1. In Firebase Console, select the intended project (`taival-dev` for development) → **Authentication → Sign-in method**, and enable **Email/Password**.
2. Under **Authentication → Users**, create/verify the two intended email/password users (development test users can be separate in a dedicated non-production project). Never commit or share their credentials or UIDs.
3. Under **Authentication → Settings → User actions**, disable **end-user account creation** (and account deletion if desired). Confirm direct client sign-up is rejected with an administrator-restricted error. Disabling a Flutter button alone is not protection.
4. Run `flutter run -d chrome`. When signed out, verify that `/`, `/calendar`, `/events`, `/settings` and `/register` do not expose calendar or registration UI. Confirm `/login` and `/forgot-password`, sign-in, session restoration and sign-out behave correctly.
5. Confirm the local `taival.events.v1` data remains present but is not accessible without signing in and is not shared across browsers. Check the browser reload and deep links. **Do not deploy as a private shared-data product until trusted two-UID authorization and Firestore Security Rules have been tested.**

Official Firebase references: [user-management controls](https://firebase.google.com/docs/auth/users) and [Flutter password authentication](https://firebase.google.com/docs/auth/flutter/password-auth). The Issue #46 branch is not yet merged or released; the published v0.4.0 release retains its earlier behavior.

### Run checks

```bash
# Format Dart source and tests
dart format lib test

# Static analysis
flutter analyze

# Automated tests
flutter test

# Production web build
flutter build web
```

## Application routes

| Route | Description |
| --- | --- |
| `/` | Redirects to `/calendar` |
| `/calendar` | Monthly and weekly calendar views, including event management |
| `/events` | Events route within the application shell |
| `/settings` | Settings route within the application shell |

Taival uses path-based URLs. Production hosting must provide a single-page application (SPA) fallback so direct links to these routes work correctly.

## Project structure

```text
lib/
├── app/                    # Themes, routing, and application layout
├── core/                   # Shared technical utilities (as needed)
├── features/
│   ├── calendar/           # Calendar screens, controllers, widgets, date utilities
│   ├── events/             # Event models, repositories, storage, and event forms
│   └── auth/               # User model, auth repositories, session controller and account UI
└── shared/                 # Shared UI components (as needed)

test/                       # Automated tests
docs/                       # Project documentation
web/                        # Flutter Web platform files
```

Some directories for planned features may not exist yet. See the architecture document for more detail.

## Documentation

- [Project Plan](docs/PROJECT_PLAN.md)
- [Firestore Security Rules and emulator tests](docs/SECURITY_RULES.md)
- [Software Architecture](docs/ARCHITECTURE.md)
- [Changelog](CHANGELOG.md)

## Roadmap

`v0.4.0` is published. The current `v0.5.0` milestone covers Firebase Web setup, authentication and the shared-calendar membership/security foundation. The actual cloud-backed event repository and multi-device synchronization are planned for `v0.6.0`. Issues #44 and #46 are merged; see [Issue #48](https://github.com/Kirjakauppias/taival/issues/48) for the current Firestore two-UID security foundation.

Potential future enhancements include recurring events, reminders, Apple Calendar import, and progressive web app improvements.

## Project information

Taival is an independent software development and portfolio project.

## License

No open-source license has been selected yet. The public availability of the repository does not, by itself, grant permission to reuse the source code.
