# Changelog

All notable changes to the Taival project will be documented in this file.

The project follows Semantic Versioning.

## [Unreleased]

## [0.2.0] - 2026-11-25

### Added
- Feature-based application architecture
- Material 3 light and dark themes
- Centralized application color palette
- Responsive mobile and desktop layouts
- Adaptive NavigationBar and NavigationRail
- URL-based routing using go_router
- Calendar, Events and Settings routes
- Custom error page for unknown routes
- Automated widget tests
- Immutable CalendarEvent data model
- EventCategory enum with four categories
- Support for timed and all-day events
- Event validation and automated unit tests
- Local sample event repository
- Sample events for all four calendar categories
- Chronological event sorting
- Event retrieval by day and date range
- Support for multi-day and overnight sample events
- Automated repository unit tests
- Monthly calendar view with Monday-first layout
- Previous and next month navigation
- Calendar day selection
- Current date highlighting
- Event category indicators
- Selected day event count
- Calendar date calculation utilities
- Automated calendar unit and widget tests

- Added reusable `DailyEventList` and `EventListItem` widgets.
- Added daily event details below the monthly calendar.
- Displayed event titles, times, categories and optional descriptions.
- Added category-specific color indicators to event list items.
- Added support for all-day, overnight and multi-day event display.
- Added an empty-state message for dates without events.
- Added automatic event list updates when selecting a calendar date.
- Added automated widget tests for daily event listing.


### Changed
- Separated application initialization and UI components
- Replaced index-based navigation with URL-based routing
- Updated application initialization to use MaterialApp.router


### Planned
- Responsive calendar interface
- Event categories
- Event management
- Firebase authentication
- Shared calendar synchronization

## [0.1.0] - 2026-11-23

### Added
- Initial Flutter Web project structure
- Git version control
- GitHub repository setup
- Project README
- Initial changelog
- Project planning documentation