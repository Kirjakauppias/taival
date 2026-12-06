# Taival

**Taival** is a Flutter Web calendar application for coordinating work shifts, personal schedules, and shared activities between two people.

It is developed incrementally as a software development portfolio project. The long-term goal is a shared calendar that works in both Android and iPhone browsers.

## Project status

**Release candidate in preparation:** `v0.4.0` — Event Management (milestone complete; not yet published).

**Latest published release:** [`v0.3.0` — Calendar Core](https://github.com/Kirjakauppias/taival/releases/tag/v0.3.0) (2026-11-30).

The application now supports creating, viewing, editing, and deleting calendar events. Events are stored **locally in the browser** and remain available after a page refresh in the same browser profile, provided the site's stored data is retained.

**Taival is not yet a synchronized shared-calendar service.** There is no user authentication or cloud synchronization, so events created on one device are not automatically available on another.

## Features

### Event Management (v0.4.0 — release candidate)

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
| Firebase Authentication | Future user authentication | Planned |
| Cloud Firestore | Future shared data and real-time synchronization | Planned |
| Firebase Hosting | Future web application hosting | Planned |

The future hosting and cloud services are not required to run the current local version.

## Getting started

### Prerequisites

- Flutter SDK (includes Dart)
- Chrome or another supported browser
- Git
- An editor such as Visual Studio Code

### Run locally

```bash
git clone https://github.com/Kirjakauppias/taival.git
cd taival
flutter pub get
flutter run -d chrome
```

No Firebase credentials are required. The v0.4.0 release candidate stores events locally in the browser rather than loading predefined sample events into the main calendar.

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
│   └── auth/               # Planned authentication feature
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

The `v0.4.0` Event Management milestone is complete. The remaining release work is final verification, reviewing and merging the release preparation changes, and publishing the GitHub Release. Later development is planned to cover authentication, a shared cloud-backed event database, and synchronization across users and devices.

Potential future enhancements include recurring events, reminders, Apple Calendar import, and progressive web app improvements.

## Project information

Taival is an independent software development and portfolio project.

## License

No open-source license has been selected yet. The public availability of the repository does not, by itself, grant permission to reuse the source code.
