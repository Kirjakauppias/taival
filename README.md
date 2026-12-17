# Taival

**Taival** is a Flutter Web calendar application for coordinating work shifts, personal schedules, and shared activities between two people.

It is developed incrementally as a software development portfolio project. The long-term goal is a shared calendar that works in both Android and iPhone browsers.

## Project status

**Latest published release:** [`v0.4.0` — Event Management](https://github.com/Kirjakauppias/taival/releases/tag/v0.4.0) (pre-release, 2026-12-06).

**Current development milestone:** `v0.5.0` — Authentication & Shared Calendar Foundation. Issues [#36](https://github.com/Kirjakauppias/taival/issues/36), [#38](https://github.com/Kirjakauppias/taival/issues/38), [#40](https://github.com/Kirjakauppias/taival/issues/40) and [#42](https://github.com/Kirjakauppias/taival/issues/42) are complete. [Issue #44](https://github.com/Kirjakauppias/taival/issues/44) integrates authentication routing and session management on `feat/auth-routing` (PR/merge pending).

The application now supports creating, viewing, editing, and deleting calendar events. Events are stored **locally in the browser** and remain available after a page refresh in the same browser profile, provided the site's stored data is retained.

**Taival is not yet a synchronized shared-calendar service.** The development branch exposes working registration, sign-in, password reset and sign-out through application routes and Firebase Authentication. Calendar events still remain in browser-local storage; signing in does **not** upload or synchronize them across devices.

## Features

### Firebase Web foundation (v0.5.0 — merged via PR #39)

- FlutterFire-generated Firebase Web configuration for the `taival-dev` development project (Issue #38)
- `firebase_core` integration at application startup, with a local-calendar fallback if Firebase initialization fails
- Existing browser-local event storage remains independent of Firebase initialization
- **Not integrated yet:** Firestore event storage, shared-calendar membership enforcement or cross-device synchronization

### Authentication repository layer (v0.5.0 — Issue #40, merged via PR #41)

- Immutable `AppUser` domain model, independent of Firebase SDK classes
- `AuthRepository` abstraction for current user, auth-state stream, email/password registration and sign-in, password reset and sign-out
- `FirebaseAuthRepository` adapter powered by `firebase_auth`, mapping Firebase users to `AppUser`
- `AuthFailure` / `AuthFailureCode` mapping for common Firebase Authentication errors
- `FakeAuthRepository` and Mocktail-based tests covering identity, auth-state mapping, account operations and error handling
- The repository is composed in `main.dart` after successful Firebase initialization, injected into `TaivalApp` and observed by `AuthController` on `feat/auth-routing` (Issue #44)
- Firebase Authentication's **Email/Password** sign-in method is required in `taival-dev`; the developer reports successful live browser account-flow checks. The provider configuration was not independently inspected in this repository review.

### Authentication UI components (v0.5.0 — Issue #42, merged via PR #43)

- `SignInScreen`: email/password validation, visibility control, busy state, success/error feedback and navigation callbacks
- `RegisterScreen`: email, password confirmation and minimum-length validation, safe errors and busy state
- `PasswordResetScreen`: email validation and a neutral completion message that does not confirm whether an account exists
- `SignOutButton`: confirmation dialog, retryable errors, progress indication and success callback; **does not delete local events**
- Centralized Finnish error-message mapping in `presentation/auth_error_message.dart`; all widgets receive an app-level `AuthRepository`, not Firebase SDK objects
- **35 new widget tests** for validation, repository calls, loading/duplicate-submit protections, errors, callbacks and disposal; developer-reported project verification: `flutter analyze` no issues and **183/183 Flutter tests passing** (2026-12-16)
- These components are reused in Issue #44's app routes and settings/account UI. Login and registration remain optional for existing local-calendar functionality.

### Authentication routing and session management (v0.5.0 — Issue #44, in development)

- `main.dart` initializes Firebase Web and creates `FirebaseAuthRepository` only when initialization succeeds; `TaivalApp` receives it via dependency injection.
- `AuthController` extends `ChangeNotifier`, observes `authStateChanges()` and exposes `initializing`, `signedOut`, `signedIn`, `unavailable` and `error` states, including safe error messaging and a retry path.
- `AuthSessionScope` exposes the app-owned session controller through an `InheritedNotifier`; the controller and router are created once per `TaivalApp` lifecycle and disposed with it.
- Public routes: `/login`, `/register`, `/forgot-password`, and `/` redirecting to `/calendar`. Existing `/calendar`, `/events` and `/settings` remain available without signing in.
- Signed-in users visiting `/login` or `/register` are redirected to `/calendar`; sign-in/registration completion also navigates to the calendar. No login requirement is imposed on the local calendar.
- `/settings` displays a guest sign-in/register entry point, current account email and sign-out control, session progress/error/retry states, or a Firebase-unavailable message.
- The developer reports successful browser testing of registration, sign-in, sign-out, session restoration and password reset with the `taival-dev` project. This is not a production deployment or independent verification of Firebase backend configuration.
- **Verification reported 2026-12-17:** `flutter analyze` no issues and **206/206 Flutter tests passing**, including unit and widget coverage for session state, route navigation and settings UI. A new Issue #44 production web build should be recorded before the PR is merged.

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

- User registration, authentication, and access control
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
| Firebase Authentication UI | Account screens, settings entry point and session-aware routing | Issue #42 merged; Issue #44 integration on `feat/auth-routing` |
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

When Firebase initialization fails, the bootstrap path displays a warning and keeps the browser-local calendar available. Existing local events are **not uploaded** when Firebase initializes or a user logs in. Earlier Chrome checks confirmed Firebase initialization, local calendar CRUD and persistence after a refresh; additional developer-reported Issue #44 Chrome checks confirmed account operations. Latest reported static and automated checks (2026-12-17): `flutter analyze` no issues and **206 Flutter tests passing**. A direct test that forces `Firebase.initializeApp` itself to throw is not included; a post-Issue-#44 production `flutter build web` result has not yet been reported.

### Try authentication in Chrome (development project)

1. In Firebase Console, select `taival-dev` → **Authentication → Sign-in method** and ensure **Email/Password** is enabled; review authorized domains if an authentication-domain error occurs.
2. Run `flutter run -d chrome` and open **Asetukset**. Guests can select **Kirjaudu sisään** or **Luo käyttäjätili**.
3. Test `/register`, `/login` and `/forgot-password` with a dedicated development account; verify the account status and **Kirjaudu ulos** in **Asetukset**, refresh/session recovery, and guest calendar access.
4. Check local events are preserved across auth transitions. Never put passwords, reset tokens or private account data in logs, issue comments or commits.

These routes are part of the `feat/auth-routing` development branch, not yet included in the published `v0.4.0` release.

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
- [Software Architecture](docs/ARCHITECTURE.md)
- [Changelog](CHANGELOG.md)

## Roadmap

`v0.4.0` is published. The current `v0.5.0` milestone covers Firebase Web setup, authentication and the shared-calendar membership/security foundation. The actual cloud-backed event repository and multi-device synchronization are planned for `v0.6.0`. See [Issue #44](https://github.com/Kirjakauppias/taival/issues/44) for the current auth routing and session integration work.

Potential future enhancements include recurring events, reminders, Apple Calendar import, and progressive web app improvements.

## Project information

Taival is an independent software development and portfolio project.

## License

No open-source license has been selected yet. The public availability of the repository does not, by itself, grant permission to reuse the source code.
