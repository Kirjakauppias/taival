# Taival – Project Plan

**Project:** Taival  
**Current development milestone:** v0.4.0 – Event Management  
**Status:** Core CRUD and calendar integration implemented and locally verified; final documentation, release checks and Pull Request review pending  
**Last updated:** 2026-12-06

> **Release note:** v0.4.0 is a development milestone, not a confirmed published release. The GitHub `main` branch's last inspected `pubspec.yaml` still specifies `0.3.0+2`. Version numbers, tags and GitHub Releases must be checked as part of release preparation.

## 1. Overview

Taival is a responsive Flutter Web application intended to let two people coordinate work shifts, personal activities and joint plans in a browser. Its long-term vision is a shared calendar accessible from Android and iPhone browsers, as well as desktops. Taival is developed incrementally and documented as a software development portfolio project.

The project currently has two distinct data stages:

- **v0.3.0 – Calendar Core:** responsive month/week calendar, selected-day event list and category filtering, originally based on predefined `SampleEventRepository` data.
- **v0.4.0 – Event Management:** asynchronous repository abstraction, browser-local persistent events and create/edit/delete workflows integrated into the calendar.

**Important boundary:** v0.4.0 stores events locally in the user's browser; it does **not** yet provide a shared cloud calendar, authenticated users or synchronization between devices.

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

### Event Management – implemented in v0.4.0 development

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

**Current primary workflow:** open `/calendar` → select a date → create an event or edit/delete an existing event from its daily card. Data persists in the current browser's local storage context.

### Outside v0.4.0 scope – not implemented

- [ ] User registration, authentication and authorization.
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
| Release quality | Repeatable format, analyze, test and production build checks | Local tests verified; final production build and PR review remain gates |
| Documentation | Maintain README, architecture, plan and changelog | v0.4.0 documentation update underway |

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

### Future technical decisions to resolve before cloud features

- Choose and document the authenticated user model and calendar membership rules.
- Define how personal and shared events map to users and calendars.
- Design backend authorization and security rules independent of UI categories.
- Decide timezone, daylight-saving and timestamp conventions.
- Plan migration/export of already saved browser-local events.
- Define simultaneous-edit behavior, synchronization conflicts and offline semantics.
- Evaluate production hosting, deployment configuration and SPA route rewrites.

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

**Status:** Historical milestone.

- [x] Initialize Flutter Web, repository and Git workflow.
- [x] Create initial README, architecture and planning documents.

### v0.2.0 – Application Foundation

**Status:** Implemented; the prior project plan records Git tag `v0.2.0`.

- [x] Feature-based structure, Material 3 themes and category colors.
- [x] Responsive navigation with `NavigationBar` and `NavigationRail`.
- [x] `go_router` paths, redirects and unknown-route handling.
- [x] Automated application-shell, theme and routing tests.

### v0.3.0 – Calendar Core

**Status:** Implementation complete; the original plan recorded release preparation in progress. Do not assume a GitHub Release/tag exists without checking.

- [x] Event model, categories and sample repository.
- [x] Monthly and weekly calendar views and navigation.
- [x] Selected-day summaries and category indicators/filtering.
- [x] Date utilities, all-day and multi-day handling.
- [x] Automated Calendar Core testing and development documentation.

**Historical verification:** during Calendar Core development, the prior plan recorded `flutter analyze` with no issues and 58 passing tests. That was a development checkpoint, not a confirmed final release report.

### v0.4.0 – Event Management

**Status:** Active development milestone; implementation and local CRUD verification completed, with release integration and documentation finalization pending.

**Related GitHub Issues:**

| Issue | Scope | Status in development work |
| --- | --- | --- |
| [#23](https://github.com/Kirjakauppias/taival/issues/23) | Async event-repository abstraction | Implemented |
| [#25](https://github.com/Kirjakauppias/taival/issues/25) | Browser-local event persistence | Implemented |
| [#27](https://github.com/Kirjakauppias/taival/issues/27) | Reusable event creation form | Implemented |
| [#29](https://github.com/Kirjakauppias/taival/issues/29) | Event editing workflow | Implemented |
| [#31](https://github.com/Kirjakauppias/taival/issues/31) | Event deletion workflow | Implemented |
| [#33](https://github.com/Kirjakauppias/taival/issues/33) | Integrate repository and CRUD into calendar | Locally implemented; PR/closure pending |

**Issue #33 acceptance coverage:**

- [x] Replace sample-data reads in the active calendar with an asynchronous repository.
- [x] Inject a testable repository and support browser-local persistence.
- [x] Load visible month/week ranges and handle error/retry states.
- [x] Create events from the calendar with the selected date prefilled.
- [x] Edit events using the existing form and edit screen.
- [x] Delete events after explicit confirmation.
- [x] Refresh calendar and daily summaries following successful CRUD actions.
- [x] Retain date/view/category navigation and filtering behavior.
- [x] Run automated tests and manual Chrome CRUD/persistence checks.
- [ ] Complete documentation review across README, architecture, project plan and changelog.
- [ ] Confirm final `flutter build web` passes.
- [ ] Open, review and merge the Issue #33 Pull Request into `main`.
- [ ] Close Issue #33 after merging (for example via `Closes #33`).

**Latest reported local verification:** `flutter analyze` reported no issues; the full `flutter test` suite passed after event creation and editing work, and the final deletion checks were also reported successful. Chrome smoke testing confirmed the integrated CRUD workflows and persistence across refreshes. The exact final test count should be copied from the latest CI/local run rather than assumed in release notes.

## 9. v0.4.0 Release Checklist

Release tasks intentionally remain separate from implementation completion:

- [ ] Review and reconcile `README.md`, `docs/ARCHITECTURE.md`, `docs/PROJECT_PLAN.md` and `CHANGELOG.md`.
- [ ] Confirm all v0.4.0 changes and documentation are committed and pushed.
- [ ] Verify `pubspec.yaml` version and build number; decide and apply the v0.4.0 release version.
- [ ] Confirm the release history/status of v0.3.0 before tagging v0.4.0.
- [ ] Run `dart format --output=none --set-exit-if-changed lib test`.
- [ ] Run `flutter analyze` and the full `flutter test` suite on the final release candidate.
- [ ] Run `flutter build web` and confirm successful production output.
- [ ] Repeat desktop and narrow-browser smoke checks on the final build as applicable.
- [ ] Review and merge the integration Pull Request into `main`; close Issue #33.
- [ ] Create/push the v0.4.0 tag and publish a GitHub Release when appropriate.
- [ ] Close the v0.4.0 milestone only after its remaining Issues and release tasks are complete.

Suggested verification commands:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web
git status
```

## 10. Roadmap Beyond v0.4.0

The next milestones should be scoped as separate Issues rather than assumed to be part of Event Management:

1. **Identity and authorization:** authentication, calendar membership, roles and security rules.
2. **Shared data and synchronization:** remote repository, user/calendar ownership, sync/conflict resolution and migration from local data.
3. **Deployment and operations:** hosting, route rewrites, release configuration, telemetry and backup strategy.
4. **Integrations:** optional Apple Calendar import, subject to API/platform constraints and user permissions.
5. **User-experience enhancements:** recurring events, reminders, notifications, additional calendar views and offline/PWA improvements.

The ordering and release numbers for these future items remain to be decided. A cloud backend must not be presented as complete merely because the interface already distinguishes User A, User B and shared-event categories.

## 11. Project Documentation

- [README](../README.md) – overview, features, setup and limitations.
- [Software Architecture](ARCHITECTURE.md) – technical components, data flows and boundaries.
- [Changelog](../CHANGELOG.md) – version-by-version change history.
- [GitHub Issue #33](https://github.com/Kirjakauppias/taival/issues/33) – calendar event-management integration and acceptance criteria.

**Project type:** independent Flutter Web software development portfolio project.
