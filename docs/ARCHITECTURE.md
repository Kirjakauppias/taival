# Taival – Software Architecture

**Project:** Taival  
**Document scope:** v0.3.0 – Calendar Core  
**Status:** Implemented features documented; v0.3.0 release preparation in progress  
**Last reviewed:** 2026-11-30

## 1. Overview

Taival is a shared calendar application built with Flutter Web and Dart. Its intended users are two people who want to see work shifts, personal activities and shared plans in one calendar, regardless of whether they use Android or iOS devices.

In v0.3.0, Taival provides a functioning **calendar interface backed by predefined local sample data**. Monthly and weekly views, day selection, event details and category filtering are implemented. The application does **not** yet support creating or editing events, user accounts, persistent storage or synchronization between devices.

The architecture emphasizes separation of concerns, reusable presentation components, testability and incremental development toward a shared online calendar.

## 2. Technology Stack

| Technology | Purpose | Status in v0.3.0 |
| --- | --- | --- |
| Flutter Web | Responsive application UI | Implemented |
| Dart | Application language and models | Implemented |
| Material 3 | UI components and theming | Implemented |
| `go_router` | URL-based navigation | Implemented |
| Git and GitHub | Version control and pull-request workflow | In use |
| Visual Studio Code | Development environment | In use |
| Firebase Authentication | User authentication | Planned |
| Cloud Firestore | Persistent events and real-time synchronization | Planned |
| Firebase Hosting | Production web hosting | Planned |

## 3. Project Structure

The following tree highlights the main files relevant to the implemented application foundation and Calendar Core. It is an **architectural overview**, not an exhaustive listing of every generated Flutter file or test. Planned features are listed separately in Section 10.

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
│       │   │   └── widgets/
│       │   │       ├── month_view.dart
│       │   │       ├── week_view.dart
│       │   │       ├── daily_event_list.dart
│       │   │       ├── event_list_item.dart
│       │   │       └── event_category_filter.dart
│       │   └── utils/
│       │       └── calendar_date_utils.dart
│       └── events/
│           ├── data/
│           │   └── sample_event_repository.dart
│           └── models/
│               ├── calendar_event.dart
│               └── event_category.dart
├── test/
│   └── ...
├── web/
├── docs/
│   ├── ARCHITECTURE.md
│   └── PROJECT_PLAN.md
├── README.md
├── CHANGELOG.md
└── pubspec.yaml
```

### Directory responsibilities

- **`lib/main.dart`** initializes and starts the Flutter application, including the web path URL strategy.
- **`lib/app/`** contains application-level setup, routing, navigation shell and theme configuration.
- **`lib/features/calendar/`** contains calendar state, monthly and weekly presentation, day event lists, category filtering and date utilities.
- **`lib/features/events/`** contains the event model, categories and local sample data source. Event editing is **not yet implemented**.
- **`test/`** contains unit and widget tests.
- **`web/`** contains Flutter Web platform files.
- **`docs/`** contains architecture and project-planning documentation.

Shared cross-feature utilities (`lib/core/`, `lib/shared/`) and an authentication feature may be added or expanded as implementation requires; their future responsibilities should not be confused with completed v0.3.0 functionality.

## 4. Application Foundation

### Theme and colors

Taival uses Material 3 with centralized configuration:

- `lib/app/theme/app_theme.dart` – light and dark application themes.
- `lib/app/theme/app_colors.dart` – application and event-category colors.

The application supports light and dark themes according to the system appearance preference. The event categories have distinct identification colors:

| `EventCategory` | Meaning | Color |
| --- | --- | --- |
| `workShift` | User A's work shifts | Blue (`#4285C5`) |
| `personalA` | User A's personal events | Terracotta (`#C27C5C`) |
| `personalB` | User B's personal events | Lilac (`#A98AD8`) |
| `shared` | Shared events | Green (`#47A879`) |

### Responsive shell

The application shell uses a responsive layout, implemented with `LayoutBuilder`:

- **Below 800 logical pixels:** Material 3 `NavigationBar`.
- **At or above 800 logical pixels:** Material 3 `NavigationRail`.

`ResponsiveScaffold` provides the adaptive layout. `TaivalShell` connects the active route to the selected navigation destination. The calendar content and filter chips also adapt to available width; category controls can wrap onto additional lines.

### Routing

Routing is implemented using `go_router` and centralized in `lib/app/router/app_router.dart`. `MaterialApp.router` integrates the routing configuration with the application.

| Path | Behavior |
| --- | --- |
| `/` | Redirects to `/calendar` |
| `/calendar` | Calendar view |
| `/events` | Events route; full event management is not implemented |
| `/settings` | Settings route; full settings functionality is not implemented |

The shell determines its active destination from the current URL. The router supports navigation between views, browser history and an error page for unknown routes.

The web path strategy is configured in `lib/main.dart` using `usePathUrlStrategy()`, yielding URLs such as `/calendar` instead of `/#/calendar`. **Production hosting must provide a single-page application (SPA) fallback rewrite** so that refreshing or directly opening application routes works correctly.

## 5. Calendar Core Architecture (v0.3.0)

### Responsibilities and state

`CalendarScreen` is a `StatefulWidget` that coordinates the calendar UI. It is responsible for:

- The selected date (`_selectedDate`).
- The displayed month (`_visibleMonth`).
- The active calendar view (`CalendarViewType.month` or `CalendarViewType.week`).
- Selected event categories (`Set<EventCategory>`).
- Retrieving events from `SampleEventRepository` and filtering them for presentation.

`MonthView`, `WeekView`, `DailyEventList`, `EventListItem` and `EventCategoryFilter` are reusable presentation widgets. They receive data and callbacks instead of directly accessing the repository. State changes in `CalendarScreen` cause the relevant views to rebuild.

### Event model

`lib/features/events/models/calendar_event.dart` defines the immutable `CalendarEvent` model. Its fields comprise:

- `id` – unique event identifier.
- `title` – required event title.
- `description` – optional text.
- `start` and `end` – `DateTime` boundaries.
- `category` – one of the four `EventCategory` values.
- `isAllDay` – whether the event is an all-day event.

The constructor rejects blank IDs or titles and invalid time ranges. All-day events use midnight boundaries. The event model is independent of Flutter UI classes.

**Time interval convention:** events occupy the half-open interval **`[start, end)`**. The start is included; the end is excluded. Thus an all-day event on December 6, 2026 is stored from `2026-12-06 00:00` to `2026-12-07 00:00`. Overnight and multi-day events may overlap more than one calendar day.

The current model does not yet include persisted calendar membership, event ownership or creator identity. Those fields, and the associated authorization rules, are future design work rather than existing implementation.

### Local sample repository

`lib/features/events/data/sample_event_repository.dart` defines `SampleEventRepository`, which provides fixed test events for calendar development. It offers:

| Operation | Behavior |
| --- | --- |
| `getAllEvents()` | Returns events in chronological order |
| `getEventsForDay(date)` | Returns all events overlapping the selected local calendar day |
| `getEventsInRange(start, end)` | Returns events overlapping the specified half-open date/time range |

Returned event lists are unmodifiable. The repository is a local, nonpersistent source: changes do not survive as stored user data, and there is no remote synchronization. A repository abstraction and Firestore-backed implementation are planned for later development.

### Date calculations

`lib/features/calendar/utils/calendar_date_utils.dart` supplies calendar-specific date operations:

- `dateOnly()` and `isSameDay()` for calendar-day comparisons.
- `dateKey()` for stable date-based widget identifiers.
- `monthGrid()` for Monday-first monthly grids of 28, 35 or 42 cells, including adjacent-month dates when required.
- `moveByMonths()` for month navigation, clamping the day to the last valid date of the destination month.
- `weekDates()` for a seven-day Monday–Sunday week, including month and year boundaries.
- `eventOccursOnDay()` for checking overlap with a calendar day.

Calendar-day navigation uses local `DateTime` construction rather than assuming every calendar day is exactly 24 hours, helping avoid daylight-saving boundary errors. Timezone-aware cloud storage conventions are not yet part of v0.3.0.

### Monthly and weekly views

**`MonthView`** displays a seven-column, Monday-first grid. It marks the current day, the selected day and the categories of events overlapping each date. It supports month navigation via `CalendarScreen`.

**`WeekView`** displays Monday through Sunday for the selected week. Users can move to the previous or next week, retaining the selected weekday. Both views use the same event model and date calculation helpers. Switching between views preserves the selected date.

A colored indicator represents the presence of a category, not the number of events in that category. Multiple same-category events on one day therefore result in a single category dot.

The v0.3.0 weekly view is **a simple seven-day selector**, not an hour-by-hour timetable and not an aggregated list of every event in the week. The list below the calendar shows **only the selected day's events**.

### Daily event list

`DailyEventList` receives the selected date and its events, displays the event count, sorts the supplied data without modifying the source list and shows an empty state when appropriate.

Each `EventListItem` shows an event title, category label and color, time information and optional description. All-day events are labelled accordingly. Overnight timed events include both start and end dates; an all-day multi-day event displays the final included date rather than the exclusive end boundary.

These components are shared by the monthly and weekly calendar views.

### Event category filtering

`EventCategoryFilter` renders four category `FilterChip` controls together with **Select all** and **Clear all** actions. All categories are enabled by default.

`CalendarScreen` maintains the selected `Set<EventCategory>` and filters the repository results before passing events to the monthly or weekly indicators and the daily event list. Filtering:

- Is presentation-only; underlying repository data is not altered.
- Applies to both calendar views and the selected day's list.
- Retains selections while switching views within the current calendar session.
- Can result in no visible events when all categories are disabled.
- Is not persisted across application sessions.

Filters are deliberately positioned **below the daily event list** to prioritize calendar content. The controls wrap on narrower viewports.

### Data flow

```text
User selects a date, changes the view or updates filters
                         |
                         v
                 CalendarScreen
          (selected date, view, filters)
                         |
                         v
               SampleEventRepository
         (visible range + selected day)
                         |
                         v
        Filter by selected EventCategory values
                         |
             +-----------+-----------+
             |                       |
             v                       v
       MonthView / WeekView      DailyEventList
       (day indicators)          (event summaries)
                                     |
                                     v
                                EventListItem
```

The filter controls notify `CalendarScreen` through callbacks; presentation widgets do not query or mutate the repository themselves.

## 6. Testing and Quality Assurance

The project uses automated unit tests and Flutter widget tests. Coverage developed through v0.3.0 includes:

- Event-model validation, category values and exclusive end times.
- Repository ordering, date-range overlaps, all-day and overnight events.
- Month-grid calculations, leap years and month navigation.
- Weekly calculations, weekday preservation and year boundaries.
- Calendar navigation, date selection and switching views.
- Category indicators, daily event list contents, empty states and time formatting.
- Filter selection, select-all/clear-all, preservation across views and off-screen interaction.
- Application theme, responsive layout and routing behavior.

During Issue #20 development, **58 automated tests passed** and `flutter analyze` reported no issues. These results describe that development check, **not yet the final v0.3.0 release verification**.

Recommended release checks:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web
```

Manual browser verification should cover mobile and desktop widths, month/week navigation, date selection, event visibility, filtering, and direct application URLs on the intended hosting environment.

## 7. Authentication, Security and Data Privacy

Authentication and online access control are **not implemented in v0.3.0**. Since the current release uses local sample data, it does not yet provide private shared calendars or synchronized user-specific events.

Planned backend security considerations include:

- Firebase Authentication for user identity.
- Calendar membership and event ownership/creator metadata.
- Firestore Security Rules enforcing access to calendar data for authorized members; UI checks alone are insufficient.
- Secure handling of configuration, credentials and personal information.

These requirements must be designed and tested when persistent shared data is introduced.

## 8. Architectural Principles

- **Separation of concerns:** models, data access, state coordination and presentation have distinct responsibilities.
- **Reuse:** the monthly and weekly views share event models, date helpers and daily event components.
- **Testability:** date rules, repository behavior and widgets are validated independently.
- **Incremental development:** each feature is implemented and reviewed through a GitHub issue and pull request.
- **Maintainability:** consistent naming, readable code and updated project documentation.
- **Security by design:** authorization belongs to the backend once shared private data is added.

## 9. Current Scope and Limitations

As of the v0.3.0 Calendar Core implementation:

**Available:** responsive application shell, URL routing, light/dark theme, local sample events, monthly and weekly calendar views, date selection, daily event listing and temporary category filtering.

**Not yet available:** event creation/editing/deletion, user login, persisted events, synchronization between devices, authorization of shared calendars, recurring events, notifications, Apple Calendar import or an hour-by-hour weekly timetable.

The `/events` and `/settings` routes exist, but their full feature workflows remain future work.

## 10. Planned Evolution

The following items are planned or under consideration; no release version is committed here unless separately recorded in `docs/PROJECT_PLAN.md`:

1. Event creation, editing and deletion.
2. A persistent event repository and cloud synchronization.
3. User authentication, calendar membership and authorization rules.
4. Firebase Hosting with correct SPA rewrites, deployment and operational configuration.
5. Optional Apple Calendar import.
6. Later enhancements such as recurring events, notifications, offline/PWA capabilities, an aggregated full-week event list, and potentially native Android/iOS applications.

The repository interfaces, data model and event ownership rules should be revisited before implementing the backend, particularly for timezone handling, calendar membership and permissions.


## Event Repository Abstraction – v0.4.0

### Overview

The EventRepository interface defines a common contract
for calendar event data access and management.

Location:
`lib/features/events/data/event_repository.dart`

### Responsibilities

The interface defines asynchronous operations for:

- Retrieving events within a date range
- Retrieving events for a calendar day
- Retrieving an event by its ID
- Creating calendar events
- Updating existing events
- Deleting events

### Design Decisions

- All operations return Future-based results.
- EventRepository is independent of Flutter widgets.
- Storage implementation details are not part of the interface.
- Event time intervals use exclusive end boundaries.
- Date-range queries return events in chronological order.
- Missing event IDs return null for lookup operations.
- Duplicate IDs and invalid update/delete operations produce errors.

### Current Implementation

The existing SampleEventRepository continues to provide
predefined events using synchronous operations.

CalendarScreen still uses SampleEventRepository directly.

The new interface does not change application behavior.

### Future Implementation

LocalEventRepository implement EventRepository
and provide persistent browser-based event storage.

A future FirestoreEventRepository may implement the
same interface for cloud synchronization.


## Local Event Persistence – v0.4.0

### Overview

Taival uses a local event repository to provide persistent
calendar event storage during the Event Management phase.

The implementation follows the asynchronous EventRepository
interface introduced in v0.4.0.

### Components

- `event_repository.dart` – asynchronous repository contract
- `local_event_repository.dart` – event CRUD operations
- `calendar_event_codec.dart` – JSON serialization and deserialization
- `event_storage.dart` – storage abstraction
- `shared_preferences_event_storage.dart` – browser storage adapter

### Data Flow

1. LocalEventRepository receives an event operation.
2. EventStorage reads the stored JSON string.
3. CalendarEventCodec converts JSON into CalendarEvent objects.
4. LocalEventRepository performs the requested operation.
5. Modified events are serialized into JSON.
6. EventStorage writes the updated JSON string.

### Event Storage

The implementation uses SharedPreferencesAsync from the
shared_preferences package.

On Flutter Web, the data is stored using browser localStorage.

The storage key is `taival.events.v1`.

Events are stored as a JSON array containing their identifiers,
titles, descriptions, start and end times, categories and
all-day flags.

### Repository Behavior

- Supports asynchronous create, read, update and delete operations.
- Rejects duplicate event IDs.
- Reports errors when updating or deleting missing events.
- Returns events in chronological order.
- Supports timed, overnight and multi-day events.
- Preserves exclusive event end boundaries.
- Rejects invalid stored JSON structures.
- Does not overwrite corrupted stored data automatically.

### Testing

Automated tests cover:

- JSON serialization and deserialization
- CRUD operations
- Event retrieval and chronological ordering
- Duplicate and missing event handling
- Multi-day and overnight events
- Invalid stored data
- Persistence between repository instances
- SharedPreferences storage adapter integration

Browser smoke testing has also verified that events remain
available after refreshing the page in Chrome and that
deleted events remain deleted after refreshing.

### Current Limitations

Local browser storage is specific to the browser and origin.

It is not synchronized between users or devices and may be
deleted by the browser or user.

The repository does not provide transactional protection
against concurrent writes.

CalendarScreen still uses SampleEventRepository directly.
Integration with LocalEventRepository will be implemented
in a subsequent development issue.

Future versions will introduce cloud-backed storage
and multi-user synchronization.


## Event Creation Form – v0.4.0

### Overview

Taival provides a reusable EventForm widget for creating
calendar events and supporting future event editing.

Location:
`lib/features/events/presentation/widgets/event_form.dart`

### Responsibilities

- Collect event titles and optional descriptions.
- Allow selection of all four event categories.
- Provide start and end date/time selection.
- Support timed and all-day events.
- Validate required fields and event time ranges.
- Generate unique IDs for new events.
- Preserve existing event IDs in editing mode.
- Return validated CalendarEvent objects through a callback.

### Architecture

EventForm is a presentation component.

It does not directly access EventRepository or any storage
implementation.

The parent component is responsible for handling
the onSaved and onCancel callbacks.

### Date and Time Handling

CalendarEvent uses exclusive end boundaries.

For all-day events, EventForm converts the user-selected
inclusive end date into the following day's midnight.

The application uses Finnish localization for Material
date and time picker components.

Calendar weeks start on Monday and end on Sunday.

### Reusability

EventForm supports an optional initialEvent parameter.

When provided, existing event data populates the form,
and the original event ID is preserved.

### Testing

Widget tests cover:

- Required title validation
- Timed event creation
- All-day event creation
- Invalid time ranges
- Category selection
- Editing mode
- Cancellation

Manual Chrome testing verified the form interactions,
date/time pickers and localized calendar layout.

### Current Limitations

The form is not yet integrated with CalendarScreen
or LocalEventRepository.

Event persistence and calendar updates will be connected
in a subsequent development issue.


## Event Editing – v0.4.0

### Overview

Taival provides an EventEditScreen for editing existing
calendar events through the asynchronous EventRepository
interface.

Location:
`lib/features/events/presentation/event_edit_screen.dart`

### Responsibilities

EventEditScreen is responsible for:

- Loading an existing event by its unique ID.
- Handling asynchronous loading states.
- Displaying the reusable EventForm with prefilled data.
- Saving changes through EventRepository.updateEvent().
- Preserving the original event ID.
- Handling missing events and repository errors.
- Preventing duplicate save operations.
- Providing success and error feedback.
- Supporting cancellation without saving changes.

### Component Architecture

EventEditScreen
    |
    +-- EventRepository.getEventById()
    |
    +-- EventForm(initialEvent)
    |       |
    |       +-- Field validation
    |       +-- Event data editing
    |       +-- onSaved callback
    |
    +-- EventRepository.updateEvent()
    |
    +-- Success / error feedback

### Asynchronous State Management

EventEditScreen uses FutureBuilder to handle asynchronous
event loading.

The view distinguishes between:

- Loading
- Event loaded successfully
- Event not found
- Repository loading error
- Saving in progress
- Save successful
- Save failed

During saving, form interactions are temporarily blocked
to prevent duplicate submissions.

If saving fails, the user's edits remain available in
the form for correction or retrying.

### Reusable EventForm

EventForm receives the existing CalendarEvent through
the initialEvent parameter.

The form preserves the existing event ID and allows
editing all supported event fields.

EventForm is independent of the persistence layer.

### Testing

Automated widget and integration tests verify:

- Event loading and form prepopulation
- Successful event updates
- Preservation of event IDs
- Cancellation without persistence
- Invalid form data
- Missing event handling
- Loading error recovery
- Save failure and retry
- Prevention of interactions during saving

Manual browser testing verified that updated event data
remains available after refreshing the page in Chrome.

### Current Limitations

EventEditScreen is not yet connected to CalendarScreen
or the application's main navigation.

The current CalendarScreen continues to display events
from SampleEventRepository.

Calendar integration and event deletion workflows
will be completed in subsequent development issues.


## Event Deletion – v0.4.0

### Overview

Taival provides a reusable EventDeletionDialog for safely
deleting existing calendar events.

Location:
`lib/features/events/presentation/widgets/event_deletion_dialog.dart`

### Responsibilities

EventDeletionDialog is responsible for:

- Displaying the event selected for deletion.
- Requiring explicit confirmation before deletion.
- Allowing cancellation without modifying stored data.
- Deleting events through EventRepository.deleteEvent().
- Preventing duplicate deletion requests.
- Displaying progress and error feedback.
- Handling missing or previously deleted events.
- Returning the deletion result to the calling component.

### Component Architecture

The deletion workflow uses the existing EventRepository
abstraction.

EventDeletionDialog receives a CalendarEvent and an
EventRepository instance.

The dialog does not depend on a specific storage
implementation.

### Deletion Flow

1. The user requests event deletion.
2. A confirmation dialog displays the event title.
3. The user chooses Cancel or Delete event.
4. Cancellation closes the dialog without changing data.
5. Confirmation calls EventRepository.deleteEvent().
6. Successful deletion closes the dialog with a true result.
7. Failed deletion keeps the dialog open and displays an error.

### Asynchronous State Management

The dialog maintains an isDeleting state.

During deletion:

- Delete and Cancel buttons are disabled.
- A progress indicator is displayed.
- Duplicate deletion requests are prevented.
- Back navigation is blocked.

The dialog uses PopScope to prevent dismissal while
deletion is in progress.

### Error Handling

A missing event produces a specific error message.

Other repository failures produce a general deletion
error message.

An unsuccessful deletion never returns a successful
result to the calling component.

### Testing

Automated tests cover:

- Confirmation dialog content
- Cancellation without data modification
- Successful event deletion
- Persistence of deletion across repository instances
- Missing event handling
- Storage failure and retry
- Duplicate deletion prevention

Manual Chrome testing verified that:

- Confirmation and cancellation work correctly.
- Events can be deleted from browser-local storage.
- Deleted events remain absent after a page refresh.

### Current Limitations

EventDeletionDialog is not yet integrated with CalendarScreen.

The main calendar interface still uses SampleEventRepository.

Deletion, creation and editing will be connected to the
main calendar interface in a subsequent development issue.

Browser-local storage does not synchronize between devices.
