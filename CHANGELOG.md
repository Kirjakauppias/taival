# Changelog

All notable changes to the Taival project are documented in this file.

The project follows [Semantic Versioning](https://semver.org/).


## [Unreleased]

### v0.5.0 – Authentication & Shared Calendar Foundation (in progress)

- Completed the authentication, calendar membership and security architecture design (Issue #36, PR #37).
- Completed Firebase Web bootstrap (Issue #38, merged PR #39): registered `taival-dev` Web app; generated `lib/firebase_options.dart` and `firebase.json`; added `firebase_core`.
- Added startup initialization using `Firebase.initializeApp` with a warning/fallback path that keeps local event management accessible if initialization fails (merged in PR #39).
- Latest local verification (reported 2026-12-08): `dart format` completed, `flutter analyze` reported no issues, **117/117 tests** passed including a Firebase-unavailable UI widget test, and `flutter build web` succeeded.
- Chrome smoke checks confirmed successful Firebase SDK initialization with project `taival-dev`, normal calendar CRUD, and persistence across refreshes. The fallback UI test confirms warning/calendar rendering; it does not simulate a failed `Firebase.initializeApp` operation or prove Firebase backend connectivity.
- **Authentication repository layer (Issue #40, merged PR #41):** added `AppUser` value model, `AuthRepository` contract, `FirebaseAuthRepository` adapter, `AuthFailure` code mapping and a test-only `FakeAuthRepository`.
- Added `firebase_auth` and test-only `mocktail` dependencies and unit tests covering auth-state mapping, registration, sign-in, password reset, sign-out and common error handling.
- Issue #40 passed Flutter analysis, all 148 tests and a developer-reported web production build before PR #41 was merged.
- **Standalone authentication UI (Issue #42, `feat/auth-screens`):** implemented `SignInScreen`, `RegisterScreen`, `PasswordResetScreen` and `SignOutButton`, wired through injected app-level `AuthRepository` interfaces rather than the Firebase SDK.
- Added localized safe auth error messages, form validation, password visibility controls, async progress/duplicate-submit protections, completion messaging, sign-out confirmation and opt-in navigation callbacks.
- Added **35 widget tests** for the four auth UI components, using `FakeAuthRepository` and Mocktail without live Firebase requests.
- **Latest developer-reported verification (2026-12-16):** `flutter analyze` reported no issues and **183/183 Flutter tests passed**. Issue #42's latest `flutter build web` result has not yet been explicitly reported.
- **Not integrated:** auth screens are not in `go_router` / `TaivalApp`; live login, account session UI, cloud event storage and cross-device synchronization remain future issues.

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
