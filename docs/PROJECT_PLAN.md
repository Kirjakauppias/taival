# Taival – Project Plan

## 1. Overview

Taival is a responsive shared calendar application designed for two users. Its purpose is to simplify the coordination of work schedules, personal activities, and shared plans across mobile and desktop browsers.

The project is developed incrementally using Flutter Web and Dart. It also serves as a documented software development portfolio project.

**Current milestone:** v0.3.0 – Calendar Core  
**Status:** Implementation complete; release preparation in progress  
**Current data source:** Local sample events (no persistent storage or synchronization)

## 2. Goals

- Develop a functional Flutter Web application.
- Provide a simple, intuitive monthly and weekly calendar interface.
- Allow two users to coordinate work shifts, personal activities, and shared events.
- Enable secure event management and synchronization in later development phases.
- Build a maintainable, testable, and responsive codebase.
- Document architecture, decisions, implementation progress, and releases for portfolio purposes.

## 3. Event Categories

| Category | Description |
| --- | --- |
| Work shifts | Work schedules of User A |
| Personal events A | Personal activities of User A |
| Personal events B | Personal activities of User B |
| Shared events | Activities and plans involving both users |

Each category has a distinct color. All categories are visible by default; users can filter their visibility in the monthly and weekly views.

## 4. Functional Requirements

### Implemented in Calendar Core (v0.3.0)

- Display a responsive monthly calendar beginning on Monday.
- Display a simple weekly calendar covering Monday through Sunday.
- Navigate between months and weeks and select a calendar date.
- Preserve the selected date when switching between calendar views.
- Display category-specific event indicators in the calendar.
- Display a selected day's events, including titles, times, categories, and optional descriptions.
- Support timed, all-day, overnight, and multi-day events.
- Filter visible events by category without changing the underlying data.
- Provide local sample events for development and testing.

### Planned for Later Versions

- Sign in securely and manage authorized calendar membership.
- Create, edit, and delete calendar events.
- Persist calendar data and synchronize updates between users.
- Associate events with users and shared calendars as needed.
- Provide reliable validation, error handling, and access control for backend operations.

The v0.3.0 interface uses predefined sample data. It does **not** yet support real user accounts, event editing, or shared cloud synchronization.

## 5. Non-Functional Requirements

- **Responsive design:** usable on narrow mobile screens and larger desktop browsers.
- **Maintainability:** feature-based organization and clear separation of data, state, and presentation.
- **Testability:** unit and widget tests for date calculations, event handling, navigation, and filtering.
- **Accessibility and usability:** readable event labels, distinguishable category indicators, and understandable empty states.
- **Security (future backend):** authentication, authorization, and Firestore Security Rules before shared user data is introduced.
- **Documentation:** up-to-date README, project plan, architecture, and changelog.
- **Release quality:** static analysis, automated tests, browser verification, and a production web build before publishing.

## 6. Development Strategy

Development proceeds in small GitHub Issues, feature branches, tested Pull Requests, and versioned milestones.

1. Establish the Flutter Web application foundation, themes, responsive layout, and routing.
2. Implement the calendar core with local sample data.
3. Add event management and persistent shared data in later milestones, with scope defined before implementation.
4. Extend integrations and quality-of-life features after the core user workflows are stable.

Calendar presentation components receive event data rather than accessing the repository directly. This supports reuse across monthly and weekly views and makes future data-source changes easier.

## 7. Future Scope

Potential later improvements include:

- Apple Calendar event import
- Recurring events
- Notifications and reminders
- Additional calendar preferences and views
- Offline behavior and Progressive Web App enhancements
- Native mobile application builds, if needed

These are possibilities, not commitments for v0.3.0.

## 8. Development Progress

### v0.1.0 – Initial Setup

**Status:** Historical milestone

Initial Flutter Web project, Git/GitHub repository, and project documentation were established.

### v0.2.0 – Application Foundation

**Status:** Foundation implemented; Git tag `v0.2.0` exists

**Completed**

- [x] Feature-based project structure
- [x] Material 3 light and dark themes
- [x] Centralized application and event category colors
- [x] Responsive application layout
- [x] Mobile `NavigationBar` and desktop `NavigationRail`
- [x] URL-based routing with `go_router`
- [x] Calendar, Events, and Settings routes
- [x] Custom unknown-route error handling
- [x] Automated theme, layout, and routing tests

The foundation is no longer an active development milestone. The v0.3.0 work builds on it.

### v0.3.0 – Calendar Core

**Status:** Implementation complete – release preparation in progress

**Completed**

- [x] Immutable `CalendarEvent` data model
- [x] Four `EventCategory` values
- [x] Local `SampleEventRepository`
- [x] Monthly calendar view and month navigation
- [x] Weekly calendar view and week navigation
- [x] Selected date handling and preservation across views
- [x] Daily event listing and individual event cards
- [x] Category-specific event indicators
- [x] Event category filtering (all categories enabled by default)
- [x] Filters positioned below the daily event list
- [x] Timed, all-day, overnight, and multi-day event handling
- [x] Responsive calendar presentation
- [x] Automated unit and widget tests for Calendar Core
- [x] Feature documentation added during development

**Last confirmed development checks**

- `flutter analyze`: no issues found
- `flutter test`: 58 tests passed

These results were confirmed during feature development; release-specific verification is still required.

**Release Checklist**

- [ ] Review and finalize README, architecture, project plan, and changelog
- [ ] Update `pubspec.yaml` to version `0.3.0` with an incremented build number
- [ ] Confirm all changes are in the release branch and review the diff
- [ ] Run final formatting verification and `flutter analyze`
- [ ] Run the complete `flutter test` suite
- [ ] Build production web output with `flutter build web`
- [ ] Verify month/week navigation, event details, and filtering in a browser
- [ ] Review and merge the release Pull Request into `main`
- [ ] Create and push annotated Git tag `v0.3.0`
- [ ] Publish GitHub Release `v0.3.0 – Calendar Core`
- [ ] Close the v0.3.0 GitHub milestone

**Out of Scope for v0.3.0**

- Event creation, editing, and deletion
- Persistent storage and real-time synchronization
- User authentication and access control
- Apple Calendar integration
- Full-week event listing and hour-by-hour timetable

### Next Development Phase – To Be Planned

The next milestone's scope and version number have not yet been finalized. Candidate priorities are event creation/editing, persistent data storage, authentication, and sharing/synchronization between the two users. These will be broken into separate Issues after the v0.3.0 release.
