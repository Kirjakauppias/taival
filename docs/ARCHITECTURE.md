# Taival – Software Architecture

**Project:** Taival  
**Document scope:** v0.4.0 – Event Management (development)  
**Status:** Calendar integration implemented and locally tested; milestone review and release preparation pending  
**Last updated:** 2026-12-06

> **Version context:** The v0.3.0 Calendar Core remains the foundation. This document describes the v0.4.0 implementation completed in the working development branch, including changes not yet merged into GitHub's `main` branch. v0.4.0 is not presented as a published release.

## 1. Overview

Taival is a Flutter Web calendar application intended to help two people coordinate work shifts, individual activities and shared plans in a browser on Android, iPhone and desktop devices. It is also an incrementally developed software portfolio project.

The v0.3.0 Calendar Core introduced responsive month/week views, category indicators, selected-day event lists and category filtering using predefined sample events. In v0.4.0, the active calendar is connected to an asynchronous event repository with **persistent browser-local storage**, and users can **create, edit and delete events** from the calendar interface.

The application is **not yet a synchronized shared calendar**. Local events are available only in the relevant browser storage context; there are no accounts, remote authorization rules or cross-device synchronization.

### Architectural goals

- Separate UI components, presentation state, business models and persistence.
- Keep event data access behind asynchronous interfaces that can be replaced later.
- Reuse the same event model and form for creation and editing.
- Handle loading, empty, error, cancellation and retry states explicitly.
- Support deterministic unit, widget and integration tests without browser storage dependencies.
- Add online collaboration only after identity, membership and security rules are designed.

## 2. Technology Stack

| Technology | Responsibility | Current status |
| --- | --- | --- |
| Flutter Web / Dart | Browser UI, application state and domain model | Implemented |
| Material 3 | Responsive components and themes | Implemented |
| `go_router` | Application-shell and URL navigation | Implemented |
| `shared_preferences` / `SharedPreferencesAsync` | Browser-local event persistence adapter | Implemented |
| `uuid` | Unique IDs for new calendar events | Implemented |
| `flutter_localizations` | Finnish Material date/time picker localization | Implemented |
| Git / GitHub | Source control, Issues and Pull Requests | In use |
| Firebase Authentication | Future authenticated users | Planned; not integrated |
| Cloud Firestore | Future shared events and synchronization | Planned; not integrated |
| Firebase Hosting | Possible production deployment | Planned; not integrated |

## 3. Project Structure and Responsibilities

The following tree highlights the main files and folders involved in the current architecture. It is not a complete list of generated platform files, helper classes or tests.

```text
taival/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart
│   │   ├── theme/
│   │   │   ├── app_theme.dart
│   │   │   └── app_colors.dart
│   │   ├── layout/
│   │   │   ├── responsive_scaffold.dart
│   │   │   └── taival_shell.dart
│   │   └── router/
│   │       └── app_router.dart
│   └── features/
│       ├── calendar/
│       │   ├── presentation/
│       │   │   ├── calendar_screen.dart
│       │   │   ├── controllers/
│       │   │   │   └── calendar_events_controller.dart
│       │   │   └── widgets/
│       │   │       ├── month_view.dart
│       │   │       ├── week_view.dart
│       │   │       ├── daily_event_list.dart
│       │   │       ├── event_list_item.dart
│       │   │       └── event_category_filter.dart
│       │   └── utils/
│       │       └── calendar_date_utils.dart
│       └── events/
│           ├── models/
│           │   ├── calendar_event.dart
│           │   └── event_category.dart
│           ├── data/
│           │   ├── event_repository.dart
│           │   ├── local_event_repository.dart
│           │   ├── event_storage.dart
│           │   ├── shared_preferences_event_storage.dart
│           │   ├── calendar_event_codec.dart
│           │   └── sample_event_repository.dart
│           └── presentation/
│               ├── event_create_screen.dart
│               ├── event_edit_screen.dart
│               └── widgets/
│                   ├── event_form.dart
│                   └── event_deletion_dialog.dart
├── test/
│   ├── features/calendar/...
│   └── features/events/...
├── docs/
│   ├── ARCHITECTURE.md
│   └── PROJECT_PLAN.md
├── web/
├── README.md
├── CHANGELOG.md
└── pubspec.yaml
```

**Responsibilities:** `app/` owns application initialization, routing, themes and the adaptive shell. `calendar/` owns calendar presentation, date selection, view/filter state and coordination of visible events. `events/models/` defines the event data. `events/data/` manages persistence behind interfaces. `events/presentation/` provides reusable event creation, editing and deletion workflows. `test/` verifies each layer independently and together.

`SampleEventRepository` remains useful for legacy/demo and isolated tests. It is **not the data source of the active v0.4.0 calendar**.

## 4. Application Foundation

### Themes and category colors

Taival uses Material 3 light and dark themes, respecting the system appearance. Event-category colors are centralized in `app_colors.dart`.

| `EventCategory` | Meaning | Documented color |
| --- | --- | --- |
| `workShift` | User A's work shifts | Blue (`#4285C5`) |
| `personalA` | User A's personal activities | Terracotta (`#C27C5C`) |
| `personalB` | User B's personal activities | Lilac (`#A98AD8`) |
| `shared` | Joint activities | Green (`#47A879`) |

Categories are descriptive labels; **they are not user identities or access-control permissions**.

### Responsive application shell

`ResponsiveScaffold` and `TaivalShell` provide adaptive navigation:

- Below 800 logical pixels: `NavigationBar`.
- At or above 800 logical pixels: `NavigationRail`.

Calendar elements, event forms and category controls adapt to available space. Desktop and narrow-browser behavior are part of manual smoke testing.

### Routing

`AppRouter` uses `go_router`, and `MaterialApp.router` attaches it to the application. The main paths are:

| Route | Current purpose |
| --- | --- |
| `/` | Redirect to `/calendar` |
| `/calendar` | Month/week calendar, daily events and create/edit/delete actions |
| `/events` | Shell route; a separate full events-management page is not implemented |
| `/settings` | Shell route; full settings functionality is not implemented |

Event creation and editing are launched from the calendar as screens, while deletion uses a confirmation dialog; these interactions do not require new public application routes. The app uses clean web paths through `usePathUrlStrategy()`. Deployment must configure a single-page application (SPA) fallback for direct URLs and refreshes.

## 5. Event Domain Model and Date Rules

`CalendarEvent` is an immutable domain object with `id`, `title`, optional `description`, `start`, `end`, `category` and `isAllDay` fields. The constructor rejects empty IDs/titles, invalid time ranges and all-day events whose boundaries are not midnight.

All events use **half-open time intervals: `[start, end)`**. For example, a single all-day event on 10 December 2026 starts at `2026-12-10 00:00` and ends at `2026-12-11 00:00`. The end is not part of the event. This convention is applied consistently to overlap queries, overnight events and multi-day events.

`CalendarDateUtils` provides date-only comparison, month grids, week dates, date keys, month navigation and event-overlap helpers. Month grids start on Monday and include adjacent-month dates when needed. The weekly view covers Monday through Sunday. The selected day's event list is not an hourly weekly timetable.

The current model has no authenticated owner, shared-calendar membership, recurrence rules or full timezone model. Those require explicit design before introducing multi-user cloud storage.

## 6. Repository and Persistence Architecture (v0.4.0)

### Data-access contract

`EventRepository` defines asynchronous operations:

```dart
Future<List<CalendarEvent>> getEventsInRange(DateTime start, DateTime end);
Future<List<CalendarEvent>> getEventsForDay(DateTime date);
Future<CalendarEvent?> getEventById(String id);
Future<void> addEvent(CalendarEvent event);
Future<void> updateEvent(CalendarEvent event);
Future<void> deleteEvent(String id);
```

- Date-range and day queries return overlapping events in chronological order.
- A missing ID returns `null` for `getEventById`.
- Duplicate IDs on insert and missing IDs on update/delete produce errors.
- The interface does not expose `shared_preferences`, Flutter widgets or a cloud SDK.

### Local implementation

`LocalEventRepository` implements the repository contract. `EventStorage` abstracts string reads/writes; `SharedPreferencesEventStorage` implements that interface through `SharedPreferencesAsync`, using the storage key **`taival.events.v1`**. `CalendarEventCodec` converts between `CalendarEvent` objects and JSON data.

```text
EventRepository (async contract)
        ^
        |
LocalEventRepository
        |
        +--> CalendarEventCodec (JSON <--> CalendarEvent)
        |
        +--> EventStorage (read / write JSON string)
                     |
                     v
         SharedPreferencesEventStorage
                     |
                     v
          Browser-local persistent storage
```

For writes, the repository reads the existing JSON array, decodes and validates it, applies the requested change, then serializes and writes the updated array. Event records include their IDs, titles, optional descriptions, start/end timestamps, category and all-day flag.

**Limitations of this storage strategy:** data is browser/origin-specific, can be cleared by a user or browser, is not synchronized or server-backed, and is not protected by multi-user access controls. Reading and rewriting one array is not transactional; concurrent writers may overwrite changes. The versioned storage key makes future migration planning possible but does not itself implement migration.

### Dependency injection and tests

`CalendarScreen` uses a browser-local `LocalEventRepository` by default but accepts an `EventRepository` instance for tests. The application/router can forward that repository. Tests inject in-memory storage or controlled fake repositories, avoiding reliance on the platform's shared preferences implementation.

## 7. Calendar Presentation State and Asynchronous Loading

`CalendarScreen` coordinates the selected date, displayed month, monthly/weekly mode and enabled categories. `CalendarEventsController` (a `ChangeNotifier`) owns the asynchronous loading state for a visible calendar interval:

- `events`: the loaded event snapshot.
- `isLoading`: whether a request is in progress.
- `error`: any most recent loading error.
- `loadRange(start, end)`: fetch events for the visible date range.
- `refresh()`: reload the active range after a change.
- `eventsForDay(date)`: select overlapping events from the loaded snapshot.

The calendar requests the visible month grid or Monday–Sunday week and avoids redundant reads when the range has not changed. The controller disregards superseded asynchronous responses so rapid navigation cannot display stale data. Loading, empty, error and retry UI states are exposed to the user.

Category filtering is **presentation-only**: it changes month/week indicators and the selected day's `DailyEventList`, not data in `EventRepository`. Filters and view selection remain under `CalendarScreen` control.

```text
User selects date / changes view / filters categories
                           |
                           v
                    CalendarScreen
               (date, view, filters, actions)
                           |
                           v
                CalendarEventsController
                  (loadRange / refresh)
                           |
                           v
                     EventRepository
                           |
                           v
                   LocalEventRepository
                           |
                           v
                  Browser-local storage
                           |
                           v
                  Loaded CalendarEvent list
                           |
                           v
              Filter selected categories
                  /                  \
                 v                    v
          MonthView / WeekView     DailyEventList
                                     |
                                     v
                                  EventListItem
```

## 8. Event Management Workflows

### Create

1. The user selects a day and chooses **Add event** on `CalendarScreen`.
2. `EventCreateScreen` opens `EventForm`, prefilled with the selected day.
3. `EventForm` validates title and time range, collects category/description, handles timed or all-day events, and generates a new UUID.
4. `EventCreateScreen` awaits `EventRepository.addEvent()`; it blocks repeated submission while saving and preserves input on failure.
5. On success, the calendar returns to the created event's date and reloads the relevant visible interval.

### Edit

1. Each day's `EventListItem` exposes an optional edit callback through `DailyEventList`.
2. `EventEditScreen` loads the selected event by ID and prepopulates the reusable `EventForm`.
3. The form preserves the existing event ID and allows editing supported fields.
4. `EventEditScreen` awaits `EventRepository.updateEvent()`, handles missing events and retryable errors, and blocks interaction while saving.
5. After success, `CalendarScreen` shows the updated event's date and refreshes its visible events.

### Delete

1. An event card exposes an optional delete action through `DailyEventList`.
2. `showEventDeletionDialog()` displays the event title and requires explicit confirmation.
3. Cancel closes without changing data. Confirm invokes `EventRepository.deleteEvent(event.id)`.
4. During deletion, the dialog disables controls, blocks dismissal and shows progress. A failed operation leaves the dialog open with a relevant error and retry option.
5. A successful deletion closes the dialog; `CalendarScreen` refreshes its current interval and updates event indicators and the daily count.

The presentation widgets forward callbacks rather than performing direct storage writes. Neither cancel nor a failed save/delete is represented as a successful operation.

## 9. Testing and Verification

The project uses Flutter unit, widget and integration-style widget tests. Coverage includes:

- Model validation, half-open intervals, date-grid calculations and overnight/multi-day events.
- JSON codec, invalid/corrupt stored data, repository CRUD, ID conflicts, ordering and persistence across repository instances.
- Month/week navigation, date selection, event indicators, daily event summaries and category filters.
- Asynchronous loading, empty/error/retry states, stale-result protection and unnecessary reload avoidance.
- Creating, editing and deleting events from the calendar, including cancellation, persistence, failed writes and retry.
- Responsive shell, themes and route behavior.

Local development reported passing `flutter analyze` and the complete `flutter test` suite after the CRUD integration work. Chrome smoke checks confirmed create/edit/delete workflows, cancellation and browser persistence across page refreshes. These are development checks; they do **not** substitute for the final release build, Pull Request review or deployment verification.

**Final release checks:**

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web
```

Manual checks should cover narrow and desktop browser widths, all CRUD flows, error/cancel handling, filtered event lists, category indicators and persistence after refresh. Direct path reloads must be verified on the eventual hosting service.

## 10. Privacy, Security and Operational Boundaries

- **No accounts or authorization yet:** categories such as `personalA` and `personalB` do not restrict access to data.
- **No cross-device sharing:** data is local to the browser storage context rather than a common shared calendar.
- **No guaranteed backup:** clearing browser data or switching browsers/devices may remove access to events.
- **No transactional concurrency:** simultaneous edits from multiple tabs or future clients require additional design.
- **No implemented cloud security:** future shared storage needs authenticated identity, calendar membership and server-side authorization (for example Firestore Security Rules).
- **Time and date design pending:** timezone conversion, daylight-saving rules for synchronized events and recurrence need explicit cloud-era decisions.

Do not treat locally persisted events as private, backed-up or synchronized shared records.

## 11. Architectural Principles and Planned Evolution

**Principles:** clear layer ownership; asynchronous repository abstraction; reusable widgets; deterministic tests; transparent error handling; small GitHub Issues/PRs; and explicit security boundaries before adding remote data.

**Next design areas:**

1. Review v0.4.0 release readiness and merge Issue #33 after documentation and final checks.
2. Define authenticated users, calendar membership, ownership and authorization requirements.
3. Design a cloud repository and data migration from browser-local events, including sync/conflict handling.
4. Plan hosting and SPA routing behavior, with deployment-specific tests.
5. Evaluate optional Apple Calendar import, recurrence, reminders, offline/PWA improvements and richer week views only after the core shared-data workflow is reliable.

See [Project Plan](PROJECT_PLAN.md), [README](../README.md) and [Changelog](../CHANGELOG.md) for milestones and feature history.
