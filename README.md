# Taival

**Taival** is a Flutter Web calendar application designed to help two people coordinate work shifts, personal schedules, and shared activities in one place.

The project is developed incrementally as a software development portfolio project. Its long-term goal is a shared calendar that works in both Android and iPhone browsers.

## Project status

**Current development version:** `0.3.0` — Calendar Core (release preparation).

The calendar interface is functional, but the application currently displays **predefined local sample events**. Users cannot yet create or save their own events, sign in, or synchronize calendars across devices.

## Features

### Calendar Core (v0.3.0)

- Responsive monthly calendar with Monday-first weeks
- Simple seven-day weekly calendar (Monday–Sunday)
- Previous/next month and week navigation
- Switching between month and week views while preserving the selected date
- Date selection and current-day highlighting
- Category-colored event indicators in both calendar views
- Daily event list with titles, times, category labels, and optional descriptions
- Timed, all-day, overnight, and multi-day event display
- Event category filtering, including **Select all** and **Clear all**
- All categories visible by default; filters positioned below the daily event list
- Local sample-event repository with day and date-range queries

### Application foundation

- Feature-based Flutter/Dart project structure
- Material 3 light and dark themes with system theme preference support
- Responsive layout with `NavigationBar` on narrow screens and `NavigationRail` on wider screens
- URL-based routing with `go_router`
- `/calendar`, `/events`, and `/settings` routes
- Custom error page for unknown routes
- Automated unit and widget tests

### Event categories

| Category | Purpose |
| --- | --- |
| Work shifts | User A's work schedule |
| Personal events A | User A's personal activities |
| Personal events B | User B's personal activities |
| Shared events | Activities involving both users |

Each category has a distinct color. Filters affect only the visible events; the underlying sample data remains unchanged.

## Current limitations

Version 0.3.0 is a **calendar prototype**, not yet a synchronized shared-calendar service.

The following capabilities are **not implemented**:

- Creating, editing, or deleting events through the UI
- Persistent event storage
- User registration, authentication, and access control
- Real-time synchronization between users or devices
- Apple Calendar import
- A full-week event list or hour-by-hour weekly timetable

The `/events` and `/settings` routes are part of the application shell; full event-management and settings functionality is planned for later versions.

## Technology stack

| Technology | Purpose | Status |
| --- | --- | --- |
| Flutter Web | Responsive application UI | In use |
| Dart | Programming language | In use |
| Material 3 | UI components and theming | In use |
| `go_router` | URL-based navigation | In use |
| Git & GitHub | Version control and collaboration workflow | In use |
| Firebase Authentication | User authentication | Planned |
| Cloud Firestore | Persistent data and real-time synchronization | Planned |
| Firebase Hosting | Web application hosting | Planned |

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

The initial calendar screen uses built-in sample events; no Firebase credentials are required for v0.3.0 development.

### Run checks

```bash
# Static analysis
flutter analyze

# Automated unit and widget tests
flutter test

# Production web build
flutter build web
```

## Application routes

| Route | Description |
| --- | --- |
| `/` | Redirects to `/calendar` |
| `/calendar` | Monthly and weekly calendar views |
| `/events` | Events route (future event-management features) |
| `/settings` | Settings route (future settings features) |

Taival uses path-based URLs. Production hosting must provide a single-page application (SPA) fallback so direct links to these routes work correctly.

## Project structure

```text
lib/
├── app/                    # Themes, routing, and application layout
├── core/                   # Shared technical utilities (as needed)
├── features/
│   ├── calendar/           # Calendar screens, widgets, date utilities
│   ├── events/             # Event models and local sample repository
│   └── auth/               # Planned authentication feature
└── shared/                 # Shared UI components (as needed)

test/                       # Automated tests
docs/                       # Project documentation
web/                        # Flutter Web platform files
```

Directories for future functionality may not exist yet. See the architecture document for the detailed structure.

## Documentation

- [Project Plan](docs/PROJECT_PLAN.md)
- [Software Architecture](docs/ARCHITECTURE.md)
- [Changelog](CHANGELOG.md)

## Roadmap

Future development will focus on event creation and editing, persistent shared data, authentication, and synchronization. Possible later enhancements include recurring events, reminders, Apple Calendar import, and progressive web app improvements.

## Project information

Taival is an independent software development and portfolio project.

## License

No open-source license has been selected yet. The public availability of the repository does not, by itself, grant permission to reuse the source code.