# Changelog

All notable changes to the Taival project are documented in this file.

The project follows [Semantic Versioning](https://semver.org/).

## [Unreleased]

Changes made after the v0.3.0 release will be recorded here.

- Introduced asynchronous EventRepository abstraction for
  future event management and persistent storage.
- Introduced asynchronous EventRepository abstraction.
- Implemented LocalEventRepository with asynchronous CRUD operations.
- Added unit tests for event persistence, validation and error handling.
- Added storage adapter integration tests.
- Verified browser persistence through manual Chrome testing.
- Added reusable EventForm widget for creating calendar events.
- Added event title, description, category, date and time inputs.
- Added timed and all-day event support with validation.
- Added UUID generation for new calendar events.
- Added form initialization support for future event editing.
- Added Finnish localization for date and time pickers.
- Added automated widget tests for event form functionality.

## [0.3.0] - Pending release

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
- Added CalendarEventCodec for JSON serialization and deserialization.
- Added EventStorage abstraction for persistent data access.
- Implemented SharedPreferencesEventStorage for browser-local storage.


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
