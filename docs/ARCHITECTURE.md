# Taival – Software Architecture

## 1. Overview

Taival is a shared calendar application developed using Flutter Web and Dart.

The application allows two users to manage their personal schedules, work shifts, and shared events through a common calendar interface.

The architecture aims to support maintainability, scalability, testability, and future development.

## 2. Technology Stack

| Technology | Purpose |
|---|---|
| Flutter Web | User interface framework |
| Dart | Programming language |
| Firebase Authentication | Planned user authentication |
| Cloud Firestore | Planned database and real-time synchronization |
| Firebase Hosting | Planned web application hosting |
| Git | Version control |
| GitHub | Source code repository |
| Visual Studio Code | Development environment |

## 3. Project Structure

The following directory structure represents the planned architecture. Some directories will be created during later development phases.

```text
taival/
lib/
└── features/
    ├── calendar/
    │   ├── presentation/
    │   │   ├── calendar_screen.dart
    │   │   └── widgets/
    │   │       ├── month_view.dart
    │   │       ├── week_view.dart
    │   │       ├── daily_event_list.dart
    │   │       └── event_list_item.dart
    │   └── utils/
    │       └── calendar_date_utils.dart
    └── events/
        ├── data/
        │   └── sample_event_repository.dart
        └── models/
            ├── calendar_event.dart
            └── event_category.dart
```

## 4. Directory Responsibilities

### lib/main.dart

The application's entry point.

Responsible for initializing the Flutter application and starting the main application widget.

### lib/app/

Contains application-level configuration, including:

- Main application widget
- Application theme
- Navigation and routing
- Global application settings

### lib/core/

Contains shared technical functionality, such as:

- Constants
- Error handling
- Utilities
- Common services

### lib/features/

Contains application features organized into independent modules.

**calendar/**

- Monthly calendar view
- Daily calendar view
- Calendar navigation
- Event visualization

**events/**

- Event data models
- Event creation
- Event editing
- Event deletion
- Event categories

**auth/**

- User authentication
- Login and logout
- User session management

### lib/shared/

Contains reusable user interface components and functionality shared between features.

### test/

Contains automated tests, including unit tests and widget tests.

### web/

Contains Flutter Web platform files, including the application entry HTML and web-specific assets.

### assets/

Contains application-specific assets, such as icons and images.

### docs/

Contains technical documentation, project plans, and architectural decisions.

## 5. Architectural Approach

Taival follows a feature-based project organization.

Each feature is responsible for a specific part of the application. Shared functionality is extracted into reusable components when necessary.

The initial implementation will use local sample data. Backend integration will be introduced in a later development phase.

The architecture will evolve as the application's requirements become clearer.

## 6. Data Management

The initial version uses local sample data.

Future versions will use Cloud Firestore to store and synchronize calendar events between users.

Planned event information includes:

- Event ID
- Calendar ID
- Title
- Description
- Start date and time
- End date and time
- Event category
- Event owner
- Event creator

Four event categories are planned:

1. Work shifts
2. First user's personal events
3. Second user's personal events
4. Shared events

## 7. Authentication and Security

Firebase Authentication is planned for user authentication.

Only authorized calendar members should be able to access calendar data.

Authorization will be enforced using Firestore Security Rules rather than relying solely on client-side checks.

## 8. Testing Strategy

The planned testing strategy includes:

- Unit tests for application logic
- Widget tests for user interface components
- Integration tests for calendar workflows
- Manual testing on Android and iOS browsers

## 9. Future Development

Potential future improvements include:

- Apple Calendar event import
- Recurring events
- Event notifications
- Offline support
- Progressive Web App enhancements
- Native Android and iOS applications

## 10. Architectural Principles

The following principles guide the development of Taival:

- Separation of concerns
- Reusable components
- Readable and maintainable code
- Incremental development
- Testability
- Clear documentation
- Secure data handling

### Application Theme

The application uses Material 3 with centralized theme configuration.

**Files:**
- `lib/app/theme/app_theme.dart` – light and dark themes
- `lib/app/theme/app_colors.dart` – application colors and event category colors

The application supports light and dark themes based on the system's appearance preference.

Calendar event categories use distinct colors to improve visual identification.

Theme configuration is tested using automated unit and widget tests.

### Responsive Application Layout

Taival uses a responsive application shell based on Flutter's `LayoutBuilder`.

The layout adapts according to the available screen width:

- Below 800 logical pixels: Material 3 `NavigationBar`
- At or above 800 logical pixels: Material 3 `NavigationRail`

**Components:**

- `responsive_scaffold.dart` – responsive layout and navigation controls
- `taival_shell.dart` – selected view state and application shell
- `calendar_screen.dart` – calendar-specific user interface

Navigation currently uses placeholder views. Full routing and additional screens will be implemented in future development phases.

Responsive layout behavior is verified with widget tests at different viewport sizes.


## Application Routing

### Overview

Taival uses the go_router package for declarative,
URL-based navigation in Flutter Web.

The routing system supports:

- Direct navigation to application routes
- Browser Back and Forward navigation
- Synchronization between the URL and navigation controls
- Shared layouts across application views
- Custom error handling for unknown routes

### Route Configuration

The routing configuration is centralized in:

`lib/app/router/app_router.dart`

Available routes:

| Path | View |
|---|---|
| `/` | Redirects to `/calendar` |
| `/calendar` | Calendar view |
| `/events` | Events view |
| `/settings` | Settings view |

### Architectural Components

**AppRouter**

Defines the application's routes, redirects,
shared shell and error handling.

**TaivalShell**

Connects the current route to the selected
navigation destination.

The active destination is derived from the
current URL instead of local widget state.

**ResponsiveScaffold**

Provides adaptive navigation components:

- NavigationBar for narrow screens
- NavigationRail for wider screens

**MaterialApp.router**

Integrates the GoRouter configuration with
the Flutter application.

### Navigation Flow

1. The user selects a navigation destination.
2. TaivalShell calls context.go() with the target path.
3. GoRouter resolves the requested route.
4. The corresponding view is displayed.
5. The selected navigation destination is updated.

### URL Strategy

Taival uses Flutter's path URL strategy.

Example:

`/calendar`

instead of:

`/#/calendar`

The URL strategy is configured in `lib/main.dart`
using `usePathUrlStrategy()`.

Production hosting must support SPA fallback
rewrites so that direct navigation to application
routes works correctly.

### Error Handling

Unknown routes display a custom error page.

The error page provides a navigation action
that returns the user to the calendar view.

### Testing

Routing is covered by automated widget tests
in `test/app_routing_test.dart`.

Tests verify:

- Calendar route rendering
- Events route rendering
- Selected navigation destination
- Navigation between routes
- Unknown route handling
- Navigation from the error page

Browser navigation behavior is also verified
through manual testing.

### Future Development

Potential improvements include:

- Authentication-protected routes
- Event detail routes
- Route parameters
- Deep linking to individual events


### Calendar Event Data Model

Calendar events are represented using an immutable
CalendarEvent class.

The model is located in:

`lib/features/events/models/calendar_event.dart`

Event categories are defined separately in:

`lib/features/events/models/event_category.dart`

The model supports:

- Unique event IDs
- Titles and optional descriptions
- Start and end timestamps
- Four event categories
- All-day events
- Time range validation

Event time intervals use an exclusive end boundary.

The model is independent of Flutter UI components.

Monthly and weekly calendar views will share
the same CalendarEvent model.

Model validation is covered by automated unit tests.


### Sample Event Repository

The application uses a local sample event repository
during the Calendar Core development phase.

Location:

`lib/features/events/data/sample_event_repository.dart`

Responsibilities:

- Provide predefined sample calendar events
- Return events in chronological order
- Retrieve events by calendar day
- Retrieve events overlapping a date range
- Handle all-day and multi-day events

Event intervals use an exclusive end boundary.

The current implementation uses fixed local DateTime
values and does not persist data.

Future development will introduce a repository
abstraction and a Firebase-backed implementation.

Automated tests cover data retrieval, chronological
ordering, overlapping time ranges and immutability.


### Monthly Calendar View

The monthly calendar is implemented using three main components:

- `calendar_screen.dart` – manages calendar state and event retrieval
- `month_view.dart` – renders the monthly grid
- `calendar_date_utils.dart` – provides date calculations

The calendar uses the existing SampleEventRepository
as its data source.

The monthly grid starts on Monday and supports
28, 35 or 42 calendar cells depending on the month.

Events are retrieved for the visible date range and
displayed using category-specific color indicators.

CalendarScreen manages the selected date and
visible month using StatefulWidget and setState.

The date calculation utilities are independent of
the UI, allowing future reuse in the weekly view.

Automated tests cover date calculations, navigation,
day selection and event category indicators.



### Daily Event List

The daily event list displays calendar events for the date selected
in the monthly calendar.

The implementation consists of two reusable presentation widgets:

- `DailyEventList` – displays the selected date and its events.
- `EventListItem` – displays the details of an individual event.

#### File Structure

```text
lib/features/calendar/presentation/
├── calendar_screen.dart
└── widgets/
    ├── month_view.dart
    ├── daily_event_list.dart
    └── event_list_item.dart
```

#### Responsibilities

**CalendarScreen**
- Manages the currently selected calendar date.
- Retrieves events through `SampleEventRepository`.
- Passes the selected date and corresponding events to `DailyEventList`.

**DailyEventList**
- Receives a `DateTime` and a list of `CalendarEvent` objects.
- Displays the selected date and event count.
- Sorts events chronologically without modifying the original list.
- Displays an empty-state message when no events exist.
- Renders events using reusable `EventListItem` widgets.

**EventListItem**
- Displays the event title and optional description.
- Displays the event category using its label and color.
- Formats start and end times.
- Supports timed, all-day, overnight and multi-day events.
- Uses the existing application theme and `AppColors`.

#### Event Time Handling

Calendar events use an exclusive end boundary.

For all-day events, the displayed final date is the calendar day
immediately before the exclusive end date.

Timed events that cross midnight display both their start and end
dates and times.

Multi-day events appear on every calendar day they overlap.

#### Data Flow

1. The user selects a date in `MonthView`.
2. `CalendarScreen` updates its selected date.
3. `SampleEventRepository.getEventsForDay()` retrieves the events.
4. `CalendarScreen` passes the data to `DailyEventList`.
5. `DailyEventList` renders each event using `EventListItem`.

#### Design Principles

The presentation widgets do not directly access the repository.

This separation allows the same components to be reused in the
upcoming weekly calendar view (Issue #10).

The implementation does not depend on Firebase or persistent storage.

#### Testing

Automated widget tests verify:

- Event titles, times and descriptions
- All-day and overnight event formatting
- Multi-day event display
- Empty-state behavior
- Event category colors
- Calendar selection updates

The implementation passed `flutter analyze` and all 47 automated
tests during Issue #17 development.


### Weekly Calendar View

The weekly calendar view provides a simple seven-day
calendar layout, starting on Monday and ending on Sunday.

Users can switch between monthly and weekly calendar views
without losing the currently selected date.

The weekly view reuses the existing event data model,
sample event repository and daily event list.

#### Implementation

The main components are:

- `calendar_screen.dart` – manages calendar state and view selection.
- `month_view.dart` – renders the monthly calendar.
- `week_view.dart` – renders the weekly calendar.
- `calendar_date_utils.dart` – provides reusable date calculations.
- `daily_event_list.dart` – displays events for the selected date.
- `event_list_item.dart` – renders individual calendar events.

#### Calendar View State

The `CalendarScreen` widget manages calendar state using
`StatefulWidget` and `setState()`.

The `CalendarViewType` enum defines two supported views:

- `month` – monthly calendar view
- `week` – weekly calendar view

The selected view is stored in `_viewType`.

The selected calendar date is stored in `_selectedDate`.

The monthly calendar also uses `_visibleMonth` to track
the currently displayed month.

Switching between calendar views preserves `_selectedDate`.

#### Weekly Date Calculations

The `CalendarDateUtils.weekDates()` method calculates
the seven calendar dates belonging to a selected week.

The method:

- Uses Monday as the first day of the week.
- Uses Sunday as the last day of the week.
- Returns exactly seven dates.
- Handles month and year boundaries.
- Uses local calendar date construction to avoid
  fixed-duration calculations across daylight saving changes.

The existing `CalendarDateUtils` methods are also reused
for date comparison and event overlap detection.

#### Weekly Navigation

Users can navigate to the previous or next week.

Navigation moves the selected date by seven calendar days,
preserving the selected weekday.

For example, navigating from Friday, December 11, 2026,
to the next week selects Friday, December 18, 2026.

#### Event Data Flow

1. The user selects the weekly calendar view.
2. `CalendarScreen` calculates the visible week.
3. `SampleEventRepository` retrieves overlapping events.
4. `CalendarScreen` passes the events to `WeekView`.
5. `WeekView` displays dates and event category indicators.
6. Selecting a date updates `_selectedDate`.
7. `DailyEventList` displays events for the selected date.

The weekly view does not access the event repository directly.

#### Event Indicators

Events are represented by category-specific color indicators.

The four categories are:

- Work shifts – blue
- Personal events A – terracotta
- Personal events B – lilac
- Shared events – green

Multiple events belonging to the same category are
represented by a single category indicator per day.

Event indicators also support overnight and multi-day events.

#### Reusable Components

Both monthly and weekly views share:

- `CalendarEvent`
- `EventCategory`
- `SampleEventRepository`
- `CalendarDateUtils`
- `DailyEventList`
- `EventListItem`

This reduces duplicated logic and ensures consistent
event presentation across calendar views.

#### Testing

Automated tests cover:

- Monday-first weekly date calculations
- Weeks crossing month and year boundaries
- Switching between calendar views
- Previous and next week navigation
- Date selection
- Selected date preservation
- Event category indicators
- Integration with the daily event list

#### Future Development

Planned improvements include:

- Event category filtering
- Firebase-backed event storage
- User authentication
- Event creation, editing and deletion

An hour-by-hour weekly timetable is not part of the
current Calendar Core milestone.


### Event Category Filtering

The calendar supports filtering events by category in both
monthly and weekly views.

#### Implementation

The main components are:

- `event_category_filter.dart` – reusable filter controls.
- `calendar_screen.dart` – manages filter state and applies filtering.
- `month_view.dart` – displays filtered event indicators.
- `week_view.dart` – displays filtered event indicators.
- `daily_event_list.dart` – displays filtered daily events.

#### Filter State

`CalendarScreen` maintains selected categories using
`Set<EventCategory>`.

All four event categories are enabled by default:

- `workShift`
- `personalA`
- `personalB`
- `shared`

Users can enable or disable categories independently.

Select-all and clear-all actions are also supported.

Filter selections are preserved when switching between
monthly and weekly views during the current calendar session.

Filter preferences are not persisted between application sessions.

#### Data Flow

1. `SampleEventRepository` provides the calendar events.
2. `CalendarScreen` manages the selected categories.
3. Events are filtered by their `EventCategory`.
4. Filtered events are passed to `MonthView` or `WeekView`.
5. Filtered daily events are passed to `DailyEventList`.

Filtering affects presentation only.

The underlying repository data remains unchanged.

#### User Interface

The filter controls are positioned below the daily event list.

This prioritizes calendar content because all event categories
are visible by default and filtering is an optional action.

Filter controls use Flutter `FilterChip` widgets and support
responsive wrapping on smaller screens.

#### Testing

Automated widget tests verify:

- Default category selections
- Enabling and disabling individual categories
- Select-all and clear-all actions
- Event list and calendar indicator filtering
- Filter preservation when switching calendar views
- Interaction with controls located below the visible viewport

All 58 automated project tests passed during Issue #20 development.
