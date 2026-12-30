# Taival – Software Architecture

**Project:** Taival  
**Document scope:** v0.4.0 released baseline; v0.5.0 Firebase bootstrap, auth repository, UI, session/routing integration and planned shared-calendar security architecture  
**Status:** v0.4.0 pre-release published; Issues #36, #38, #40, #42 and #44 (PR #45) merged. Issue #46 / PR #47 merged the private, login-only two-person UI policy. Issue #48 on `feat/firestore-two-user-rules` prepares restricted Firestore metadata access and Emulator tests (not yet verified or deployed). Cloud event persistence and synchronization remain **not implemented**.  
**Last updated:** 2026-12-30

> **Version context:** [v0.4.0 – Event Management](https://github.com/Kirjakauppias/taival/releases/tag/v0.4.0) was published on 2026-12-06 (`pubspec.yaml`: `0.4.0+3`). This document preserves the implemented v0.4.0 architecture and separately proposes v0.5.0 identity, membership and security foundations. Cloud event persistence and synchronization are deferred to v0.6.0.

## 1. Overview

Taival is a Flutter Web calendar application intended to help two people coordinate work shifts, individual activities and shared plans in a browser on Android, iPhone and desktop devices. It is also an incrementally developed software portfolio project.

The v0.3.0 Calendar Core introduced responsive month/week views, category indicators, selected-day event lists and category filtering using predefined sample events. In v0.4.0, the active calendar is connected to an asynchronous event repository with **persistent browser-local storage**, and users can **create, edit and delete events** from the calendar interface.

The application is **not yet a synchronized shared calendar**. Local events are available only in the relevant browser storage context; there is no remote calendar authorization or cross-device synchronization. Issues #44 and #46 are merged; the private calendar UI requires sign-in. Issue #48 adds future backend security rules only, without turning on remote event access.

### Architectural goals

- Separate UI components, presentation state, business models and persistence.
- Keep event data access behind asynchronous interfaces that can be replaced later.
- Reuse the same event model and form for creation and editing.
- Handle loading, empty, error, cancellation and retry states explicitly.
- Support deterministic unit, widget and integration tests without browser storage dependencies.
- Add online collaboration only after identity, membership and security rules are designed.


### Planned Cloud Event Architecture (Issue #51)

Taival v0.6.0 will introduce a Firestore-backed shared
calendar for exactly two administrator-approved users.

The detailed design is documented in
[Firestore Event Schema](FIRESTORE_EVENT_SCHEMA.md).

#### Shared event storage

Proposed Firestore path:

`calendars/shared/events/{eventId}`

Both approved users will have equal permissions to create,
read, update and delete all shared-calendar events.

Event categories are used for classification, not
authorization or privacy restrictions.

#### Event persistence

The existing asynchronous `EventRepository` abstraction
will remain the basis of event data access.

A future Firestore adapter will provide cloud persistence.
Real-time updates may require an additional observation API.

Existing browser-local events will remain unchanged until
an explicit migration strategy is designed and approved.

#### Event integrity

The proposed event schema includes:

- Document ID as the event identifier
- Creator and last-editor UIDs
- Server-managed creation and update timestamps
- Schema versioning
- Revision-based optimistic concurrency control
- Separate representations for timed and all-day events

#### Security

Firestore Security Rules will enforce the two-user
authorization model using the administrator-managed
`_internal/approvedUsers` document.

Unknown paths, unauthorized identities and invalid event
documents must be denied.

Issue #51 is documentation and design only.
It does not enable cloud CRUD or deploy security rules.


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
| `firebase_core` | Initialize Firebase Web | Implemented and merged in Issue #38 / PR #39 |
| `firebase_auth` | Email/password auth SDK adapter | Merged in Issue #40 / PR #41; app startup/routing integration on Issue #44 branch |
| `mocktail` | Mock SDK/repository behavior in automated tests | Dev dependency for Issues #40/#42 |
| Firebase Authentication | Identity provider | Developer reports successful account flows on `taival-dev` in Chrome (Issue #44); backend settings not independently inspected |
| Cloud Firestore | Future calendar membership and synchronized events | Schema and security design in v0.5.0; actual event synchronization in v0.6.0 |
| Firebase Local Emulator Suite | Authentication/security-rules test environments | Planned for v0.5.0 |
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

The v0.4.0 development and release checks passed (`flutter analyze`, the complete `flutter test` suite and `flutter build web`), and the release Pull Request was merged before the [v0.4.0 pre-release](https://github.com/Kirjakauppias/taival/releases/tag/v0.4.0) was published. Chrome smoke checks confirmed create/edit/delete workflows, cancellation and browser persistence across page refreshes. A public deployment and hosting-specific path-reload behavior have not been verified here.

**Repeatable checks for subsequent milestones:**

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web
```

Manual checks should cover narrow and desktop browser widths, all CRUD flows, error/cancel handling, filtered event lists, category indicators and persistence after refresh. Direct path reloads must be verified on the eventual hosting service.

## 10. Privacy, Security and Operational Boundaries (v0.4.0 baseline)

- **No accounts or authorization in v0.4.0:** categories such as `personalA` and `personalB` do not restrict access to data.
- **No cross-device sharing:** data is local to the browser storage context rather than a common shared calendar.
- **No guaranteed backup:** clearing browser data or switching browsers/devices may remove access to events.
- **No transactional concurrency:** simultaneous edits from multiple tabs or future clients require additional design.
- **No implemented cloud security:** future shared storage needs authenticated identity, calendar membership and server-side authorization (for example Firestore Security Rules).
- **Time and date design pending:** timezone conversion, daylight-saving rules for synchronized events and recurrence need explicit cloud-era decisions.

Do not treat locally persisted events as private, backed-up or synchronized shared records.

## 11. Architectural Principles and Evolution

**Principles:** clear layer ownership; asynchronous repository abstraction; reusable widgets; deterministic tests; transparent error handling; small GitHub Issues/PRs; and explicit security boundaries before adding remote data.

The v0.4.0 calendar, event model, local repository and browser persistence remain the baseline. Authentication is added as a separate feature. No cloud repository is substituted for `LocalEventRepository` during v0.5.0.

Next planned stages:

1. **v0.5.0 – Authentication & Shared Calendar Foundation:** add user identity and authentication UI; design membership, permissions and security tests; keep the local calendar operational.
2. **v0.6.0 – Shared Calendar & Synchronization:** introduce remote event storage, rules-backed membership enforcement, cross-device updates and explicit local-data migration.
3. **Later:** deployment, optional Apple Calendar import, recurrence, reminders, offline/PWA features and richer calendar views.

## 12. Proposed v0.5.0 Authentication Architecture (Issue #36; private access superseded by Issue #46)

> **Implementation note:** Sections 12–13 describe both implemented authentication foundations and the original architecture decisions. Membership, rules and future sharing in Sections 14–16 remain design-only unless explicitly stated.

### Scope and authentication provider

Initial sign-in method: **email and password** with Firebase Authentication. The original Issue #36 proposal included end-user registration, but **Issue #46 replaces it**: accounts are now created exclusively by an administrator in Firebase Console; the client supports sign-in, password reset and sign-out. Google Sign-In, Sign in with Apple, anonymous accounts, MFA and a client account-administration UI are out of scope.

Use FlutterFire for Firebase initialization and the `firebase_auth` adapter. The application must never store plaintext passwords or copy Firebase tokens into the event preferences key. Firebase SDK session handling is owned by Firebase, not by the event repository.

### Separation of responsibilities

```text
TaivalApp / AppRouter (existing)
          |
          +--> AuthController (implemented; session stream + state)
          |         |
          |         v
          |     AuthRepository (implemented; app-defined contract)
          |         |
          |         +--> FirebaseAuthRepository (FlutterFire adapter)
          |         +--> FakeAuthRepository (automated tests)
          |
          +--> CalendarScreen (existing)
                    |
                    v
              EventRepository (existing)
                    |
                    v
              LocalEventRepository (unchanged in v0.5.0)
                    |
                    v
              taival.events.v1 (browser-local storage)
```

The implemented `AuthRepository` interface exposes:

- `Stream<AppUser?> authStateChanges()` or an equivalent stream property, with `null` representing signed-out state.
- `AppUser? currentUser` (when available after initialization).
- `Future<AppUser> registerWithEmailAndPassword(email, password)`.
- `Future<AppUser> signInWithEmailAndPassword(email, password)`.
- `Future<void> sendPasswordResetEmail(email)`.
- `Future<void> signOut()`.

These signatures are merged into `main` (Issue #40, PR #41), with named parameters for email/password operations. The adapter converts Firebase `User` into an app-level `AppUser` and maps `FirebaseAuthException` thrown by repository account operations into `AuthFailure` codes. The auth-state stream maps `User?` to `AppUser?`; stream failures are handled generically by `AuthController`, without exposing internal details. Presentation widgets remain independent of Firebase SDK classes. Auth form progress lives in each widget, while session-wide state and stream subscription lifecycle live in `AuthController` (Issue #44).

### User identity model

Implemented immutable-field `AppUser` model:

| Field | Type | Purpose |
| --- | --- | --- |
| `uid` | `String` | Stable, non-empty Firebase Authentication user ID; never an event category |
| `email` | `String?` | Contact/sign-in address when the provider supplies one |
| `displayName` | `String?` | Optional UI label; not used for authorization |
| `isEmailVerified` | `bool` | Provider status; verification policy to be finalized before sharing access |

No plaintext password or client-assigned "owner" or "admin" flag belongs in `AppUser`. A calendar member's role is a separate, server-authorized relationship.

### Implemented and planned directories

```text
lib/features/
  auth/
    models/app_user.dart
    data/auth_repository.dart
    data/auth_failure.dart
    data/firebase_auth_repository.dart
    presentation/auth_error_message.dart
    presentation/screens/sign_in_screen.dart
    presentation/screens/register_screen.dart
    presentation/screens/password_reset_screen.dart
    presentation/widgets/sign_out_button.dart
    presentation/auth_session_scope.dart
    presentation/screens/settings_screen.dart
    presentation/controllers/auth_controller.dart
  sharing/                                      # planned
    models/shared_calendar.dart
    models/calendar_membership.dart
```

The `auth/` domain, data, standalone presentation, session controller and settings UI are implemented on the Issue #44 branch, with routes integrated through `app/router/app_router.dart`. `sharing/` models remain future work. Shared-calendar domain models can be designed and unit-tested without enabling a live Firestore event database.

## 13. Authentication States, UI and Navigation

Implemented session states (`AuthSessionStatus`) and related form-local progress:

| State | Behavior |
| --- | --- |
| Initializing | Wait for first authentication-state result; avoid redirect flicker |
| Signed out | Show the sign-in page only; protected calendar/application routes are inaccessible |
| Signed in | Show the same local calendar, account status and sign-out action; **do not imply events are synced** |
| Unavailable | Firebase initialization is unavailable; show an explanatory unavailable state, never the protected calendar |
| Busy (form-local) | Form widgets show progress and prevent duplicate submissions while signing in, registering, resetting passwords or signing out |
| Error | Show a recoverable, localized message; never display raw credentials or expose provider internals |

**Current routing under Issue #46:** `/login` and `/forgot-password` are the only public account pages; `/register` redirects without presenting a registration form. `/`, `/calendar`, `/events` and `/settings` require an authenticated Firebase session, with signed-out users redirected to login. During initialization, the app displays a loading state instead of the calendar. Session errors expose a safe retry action; Firebase-unavailable state fails closed. Login can return to an explicitly allowlisted private path via `from`, preventing an open redirect. `SettingsScreen` no longer presents self-service registration. **These are frontend route guards, not server-side authorization**; the future backend requires separate security rules and exact-UID membership enforcement.

`AuthController` extends `ChangeNotifier` and is passed as `GoRouter.refreshListenable`, so route redirects are re-evaluated after auth-state changes. The controller and router are created once in `TaivalApp.initState()` and disposed together; `AuthSessionScope` exposes the controller via `InheritedNotifier` to descendants. Routing checks control navigation convenience, **not backend data authorization**.

## 14. Shared Calendar and Membership Model (Design Only)

The existing `EventCategory` values (`workShift`, `personalA`, `personalB`, `shared`) are display/filter labels, **not** identities, membership records or access-control decisions. `CalendarEvent` currently contains no `calendarId`, `ownerUid` or `creatorUid` fields. These must not be added to persisted v0.4.0 records silently.

Proposed future models:

| Model | Proposed fields | Purpose |
| --- | --- | --- |
| `SharedCalendar` | `id`, `name`, `ownerUid`, `createdAt` | Defines one collaborative calendar |
| `CalendarMembership` | `calendarId`, `userUid`, `role`, `status`, `joinedAt` | Grants a specific user membership |
| `CalendarRole` | `owner`, `member` | Distinguishes owner administration from ordinary participation |
| Future remote event metadata | `calendarId`, `creatorUid`, `visibility` / permission-relevant attributes | Separates event ownership/sharing from UI category; schema to finalize in v0.6.0 |

**Decided product constraint (Issue #46):** one fixed private calendar for **exactly two named, administrator-approved Firebase users**. No public sign-up, invites, join tokens, invitation acceptance, or in-app admin UI. The future database must identify and authorize only these two exact Firebase UIDs using a trusted/server-controlled membership source; UI routes and a user count alone are insufficient. Roles may distinguish administrative responsibility in the future, but neither user has general-purpose invitation rights in this product.

### Proposed permission matrix (subject to approval before v0.6.0)

| Action | Signed-out visitor | Authenticated non-member | Calendar member | Calendar owner |
| --- | --- | --- | --- | --- |
| Read shared remote calendar/events | Deny | Deny | Allow | Allow |
| Create a shared remote event | Deny | Deny | Allow | Allow |
| Edit/delete own shared event | Deny | Deny | Allow | Allow |
| Edit/delete another user's shared event | Deny | Deny | Decide policy before implementation | Allow |
| Create/invite/remove users or change membership | Deny | Deny | Deny | Firebase Console/trusted administrator only (not app UI) |
| Access local event UI while signed in | Deny | Deny | Allow | Allow |

The table describes the desired policy and **is not proof of deployed backend authorization**. The current Issue #46 route guard checks authenticated session, not two-UID membership: another valid Firebase account could still pass that frontend check. The future Firestore implementation must enforce the two approved UIDs and deny all other tokens with emulator tests. "Personal" event category is a display/filter label, not a confidentiality boundary; any future per-event privacy model needs an explicit decision.

### Candidate future Firestore layout

```text
users/{uid}                         # minimal profile data (future)
calendars/{calendarId}             # ownerUid, name, createdAt
calendars/{calendarId}/members/{uid}
calendars/{calendarId}/events/{eventId}
```

This is a conceptual schema, not a deployed database. Use Firebase Authentication UIDs as identity keys. Calendar membership and role changes must be validated by trusted security rules/backend logic, never by client-selected event categories or arbitrary role fields. Design collection queries alongside rules; Firestore rules do not work as a general post-query filter.

## 15. Security Rules, Emulator Tests and Threat Model

**Default deny** must be the starting point for any Firestore database. A rules file that allows access based on membership requires an emulator test suite before enabling remote private data; checking route access or hiding buttons does not protect Firestore documents.

Minimal *deny-only* starting point (illustrative, not deployed):

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

Required emulator test cases before permitting remote calendar events:

- Unauthenticated read/write requests are denied.
- Signed-in non-members cannot enumerate, read or modify another calendar's documents.
- Accepted members can access only the calendars/events explicitly granted to them.
- Only a validated owner flow can add/remove members or change roles; members cannot promote themselves or bypass the two-person limit.
- Tampering with `ownerUid`, `creatorUid`, `calendarId` or membership status does not elevate privileges.
- Unauthorized event updates/deletions and malformed documents are denied.
- Revoked memberships lose access; queries must satisfy the same restrictions as document reads.

Use Firebase Local Emulator Suite and Security Rules unit tests, with isolated test data and both permitted/denied assertions. Rules should be reviewed again when cloud storage is implemented in v0.6.0. Firebase credentials, service-account keys and private data must not be committed to the repository. No production Firestore collection is needed to complete the v0.5.0 architecture design.

## 16. Local Data Continuity and Deferred Migration

The existing local store uses `SharedPreferencesEventStorage.storageKey = 'taival.events.v1'` and serializes a JSON array. Issue #46 **gates access to its UI behind Firebase sign-in** but leaves the stored records and `LocalEventRepository` unchanged. The local browser storage is not encrypted by the route guard and remains physically stored even when signed out; it must not be mistaken for multi-user or backend data isolation.

Preservation rules:

1. Do not clear, rename, reset or overwrite `taival.events.v1` during Firebase initialization, registration, login, logout or auth-state changes.
2. No implicit uploading, cross-account merging, migration or deletion of local records.
3. Keep the existing browser-local CRUD and category filters working **when signed in**; never expose them as guest/demo functionality in the private release.
4. Inform users clearly that signing in **does not** make locally saved events visible on another device.
5. Tests must cover signed-out → sign-in → sign-out transitions with unchanged local records; all protected UI is denied when signed out, initializing or unavailable, including error transitions and reload where feasible.

Before v0.6.0 synchronization, explicitly design user-consented export/import or migration, duplicate-ID treatment, timezone conversions, import progress, rollback/backups and conflict behavior when two users edit the same event. Cloud event documents must not accidentally inherit the present browser-only trust model.

## 17. Verification, Decisions and References

### Acceptance criteria for Issue #36

- Auth domain boundary, stream/commands, app states and route policy documented.
- `AppUser`, `SharedCalendar` and `CalendarMembership` model fields and authorization boundary defined.
- Default-deny rules strategy and positive/negative emulator tests specified.
- Existing browser-local data preservation and later migration policy documented.
- v0.5.0 versus v0.6.0 responsibilities separated.
- `docs/ARCHITECTURE.md` and `docs/PROJECT_PLAN.md` updated in a documentation-only PR; `flutter analyze` and `flutter test` remain green.

### Decisions requiring explicit approval during implementation

- Whether email verification is required to participate in a shared calendar.
- Whether "personal" events are visible to both members, and who can edit/delete another member's personal events.
- **Superseded by Issue #46:** invites, acceptance and invitation revocation are not offered. The administrator manages the fixed two accounts through Firebase Console.
- Remote event timezone representation, edits across timezones and daylight-saving transitions.
- Which backend-controlled operation enforces member limits and role changes.
- How to migrate/export local events without unintended disclosures or overwrites.

### Official references

- [Firebase for Flutter setup](https://firebase.google.com/docs/flutter/setup)
- [Firebase Authentication on Flutter](https://firebase.google.com/docs/auth/flutter/start)
- [Flutter email/password authentication](https://firebase.google.com/docs/auth/flutter/password-auth)
- [Cloud Firestore Security Rules](https://firebase.google.com/docs/firestore/security/get-started)
- [Testing Firestore rules in the emulator](https://firebase.google.com/docs/firestore/security/test-rules-emulator)

See [Project Plan](PROJECT_PLAN.md), [README](../README.md), [Changelog](../CHANGELOG.md) and [Issue #36](https://github.com/Kirjakauppias/taival/issues/36) for scope and progress.


## 18. Firebase Web Bootstrap (v0.5.0, Issue #38 — Merged in PR #39)

This section documents the first implementation step after the architecture-only PR #37. The Firebase Web bootstrap was reviewed and merged into `main` via PR #39. It is not a released v0.5.0 feature yet.

### Development project and generated configuration

- Firebase project: `taival-dev` (development environment).
- Target platform: **Web only**. Native iOS and Android registrations/builds have not been added.
- FlutterFire CLI registered the Web application and generated `lib/firebase_options.dart`.
- FlutterFire also generated `firebase.json` with the Web app registration mapping.
- `firebase_core` was added as a dependency to the project.
- Firebase CLI 15.38.1 and FlutterFire CLI 1.5.0 were verified on the developer's Windows machine.

To regenerate configuration for this development project, install Firebase CLI / FlutterFire CLI, authenticate with Firebase CLI and execute:

```powershell
flutterfire configure --project=taival-dev --platforms=web
```

Generated Web Firebase options and app identifiers are public client configuration, **not an authorization boundary**. Do not commit Firebase Admin service accounts, privileged API keys, passwords, private tokens or production secrets. Use separate, documented configuration for any future production Firebase environment.

### Local application startup sequence

The developer updated `lib/main.dart` to call `WidgetsFlutterBinding.ensureInitialized()`, preserve `usePathUrlStrategy()`, then attempt:

```dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

Initialization is wrapped in `try`/`catch`. The app tracks whether Firebase initialized successfully and still calls `runApp(TaivalApp(firebaseAvailable: ...))` on failure. **Historical behavior in PR #39 (2026-12-08)** was a non-blocking Finnish warning while keeping guest calendar access. **Issue #46 supersedes this:** Firebase-unavailable now displays a closed, explanatory authentication page without opening the calendar. The default `firebaseAvailable = true` constructor value maintains source compatibility for tests that provide an authentication repository.

**Current boundary (Issue #46):** when Firebase initialization fails, authentication and private calendar views stay unavailable; no guest fallback is permitted. Browser-local `taival.events.v1` records are preserved on disk, but cannot be accessed through the unauthenticated app UI. Do not clear or overwrite the store during startup, errors or sign-in/sign-out transitions.

### Verification status and follow-up checks

- **Locally reported on 2026-12-08:** `dart format` completed; `flutter analyze` returned *No issues found*; `flutter test` passed **117 tests**, including `firebase_fallback_test.dart`; `flutter build web` succeeded.
- **Manual Chrome checks reported:** Firebase SDK initialized with project ID `taival-dev`; local event create/edit/delete and persistence across a page refresh continued working. The widget test with `firebaseAvailable: false` verified the unavailable-warning UI and calendar availability.
- **Remaining boundary:** the widget test simulates the state after failed initialization, **not an exception raised by `Firebase.initializeApp`**, and successful SDK initialization alone does not demonstrate backend network access.

Issue #38's feature PR #39 was merged and the issue closed. Further security and behavior testing belongs to later auth/hosting issues. Keep event storage independent from Firebase initialization, and do not claim remote authentication or synchronization.

## 19. Authentication Repository Layer (v0.5.0, Issue #40 — Merged in PR #41)

Issue #40 introduced the data/domain authentication foundation without changing application routes, events, or the startup UI. Source, tests and documentation were merged into `main` via PR #41.

### Implemented types and dependencies

- `lib/features/auth/models/app_user.dart`: value-based `AppUser` fields `uid`, `email`, `displayName`, `isEmailVerified`; rejects blank UIDs; no password, roles or Firebase SDK dependency.
- `lib/features/auth/data/auth_repository.dart`: app-defined `AuthRepository` interface for current identity, auth-state changes, email/password registration and sign-in, password reset and sign-out.
- `lib/features/auth/data/firebase_auth_repository.dart`: adapter using `firebase_auth`, mapping Firebase `User` objects to `AppUser`. Constructor accepts an injected `FirebaseAuth` for isolated tests; otherwise uses `FirebaseAuth.instance`.
- `lib/features/auth/data/auth_failure.dart`: typed `AuthFailureCode`/`AuthFailure` mapping common Firebase Authentication error codes into application-level categories. Firebase exceptions from the asynchronous account operations are caught and mapped; errors emitted by `authStateChanges()` are not yet transformed into `AuthFailure`.
- `test/features/auth/data/fake_auth_repository.dart`: in-memory `FakeAuthRepository` for future UI/controller tests; no Firebase service calls.
- `firebase_auth` runtime dependency and `mocktail` development dependency.

### Testing and integration boundary

- **Developer-reported on 2026-12-09:** `flutter analyze` returned no issues and `flutter test` passed **148/148** tests, including `AppUser`, fake repository, error mapping and 10 adapter tests using Mocktail.
- The developer reported a successful production web build before PR #41's merge. Live account requests were not exercised in the mocked unit tests.
- **Historical boundary (Issue #40):** the repository originally shipped without app routing. Issue #44 now wires it into `main.dart`, `TaivalApp` and `go_router` on a later development branch; it remains injected for tests.
- The existing local `taival.events.v1` store remains unchanged, with no silent remote upload or synchronization. The developer reports successful Email/Password account flow tests in the `taival-dev` Chrome environment (Issue #44); provider settings are not independently inspected in this review.
- `main.dart` now constructs `FirebaseAuthRepository` only after successful Firebase initialization. If initialization fails, `TaivalApp` uses `AuthController.unavailable()` and leaves local calendar access intact.

## 20. Standalone Authentication UI (v0.5.0, Issue #42 — Merged in PR #43)

Issue #42 added testable, Finnish-language presentation components and merged them into `main` via PR #43. Issue #44 integrates these components with the application router and account settings.

### Presentational components

- `presentation/auth_error_message.dart`: maps `AuthFailureCode` into user-safe Finnish messages; no raw Firebase exceptions or secrets in UI.
- `presentation/screens/sign_in_screen.dart`: email/password validation, password visibility toggle, loading and duplicate-submit protection, success/error feedback; optional `onSignedIn`, `onRegister` and `onForgotPassword` callbacks.
- `presentation/screens/register_screen.dart`: email, password and password-confirmation validation (local minimum of six characters), progress and safe errors; optional `onRegistered` and `onSignIn` callbacks. Firebase may enforce stronger server-side password rules.
- `presentation/screens/password_reset_screen.dart`: email validation and password reset request; neutral completion message for both successful submission and mapped `invalidCredentials` responses so the UI does not disclose whether an account exists. This alone does not guarantee complete account enumeration protection across network responses.
- `presentation/widgets/sign_out_button.dart`: confirmation dialog, loading/failed states and `onSignedOut` callback. No event deletion or migration.

Each component requires an injected `AuthRepository`. The UI contains **no direct `firebase_auth` imports** or `FirebaseAuth.instance` calls. The Issue #44 branch now mounts these widgets through `AppRouter` and `SettingsScreen`; the developer reports successful Chrome account-flow checks. Shared email validation/form layout remains a potential refactor; validation is currently implemented separately by the three screens.

### Testing, lifecycle and follow-up

- Widget tests in `test/features/auth/presentation/` cover sign-in (8), registration (10), reset (9) and sign-out (8): **35 new widget tests** using the fake repository or Mocktail.
- **Issue #42 final reported verification (2026-12-16):** `flutter analyze` returned no issues, `flutter test` passed **183/183** and `flutter build web` succeeded before PR #43 was merged.
- Tests cover validation, successful commands, common errors, pending operations, callback behavior and widget disposal. `mounted` checks prevent UI state updates/callbacks after widget removal; they do **not** cancel already-started Firebase network requests.
- These routing/session integration tasks are implemented on the Issue #44 branch. Cloud event persistence and cross-device synchronization remain outside v0.5.0.


## 21. Authentication Session and Routing Integration (v0.5.0, Issue #44 — Merged PR #45)

Issue #44, merged into `main` via PR #45, connected the previously standalone auth UI to Flutter Web. Firebase Authentication manages credentials and session persistence; the app's `AuthController` observes user changes. The initial guest-accessible design in Issue #44 was subsequently superseded by the private-access Issue #46. Local calendar events do not become cloud data by signing in.

### Composition and lifecycle

- `lib/main.dart`: initializes Firebase using `firebase_options.dart`, constructs `FirebaseAuthRepository` **only** after successful Firebase initialization, and passes `firebaseAvailable` / `authRepository` into `TaivalApp`.
- `lib/app/app.dart`: creates one `AuthController` and one `GoRouter` in `initState()`, disposes both in `dispose()`, and uses `AuthController.unavailable()` when Firebase is not available. Issue #46 removes the guest-calendar Firebase warning/fallback so private views remain blocked.
- `lib/features/auth/presentation/controllers/auth_controller.dart`: `ChangeNotifier` subscription to `AuthRepository.authStateChanges()`, with `initializing`, `signedOut`, `signedIn`, `unavailable` and `error` statuses, `AppUser?`, safe error text, retry, duplicate-notification suppression and stream cancellation. Listener generations and disposed checks guard against late notifications; cancellation does not cancel already completed remote account operations.
- `lib/features/auth/presentation/auth_session_scope.dart`: an `InheritedNotifier<AuthController>` for descendants needing session state.
- `lib/app/router/app_router.dart`: accepts injected `AuthRepository?` and `AuthController?` and refreshes on session changes. Under Issue #46, protected paths require sign-in, `/register` redirects to login, public login/reset routes remain, and initialized/signed-in/errors/unavailable states are handled without exposing guest content.
- `lib/features/auth/presentation/screens/settings_screen.dart`: reactive account view; Issue #46 removes its registration entry point. The settings route itself requires authentication; it displays account email and `SignOutButton` to signed-in users.

### User behavior and access boundaries

- `/` routes to login for signed-out users and calendar for signed-in users. The protected shell is inaccessible without a session; all paths, including unknown URLs, fail closed when signed out.
- Login can restore an allowlisted `from` target (`/calendar`, `/events`, `/settings`); password recovery remains public. Browser deep links, refresh and history must be smoke-tested when hosting is configured (SPA rewrite rules are required).
- Hiding UI does not protect direct backend API calls, and a valid Firebase session is not an authoritative two-user membership check. Future sharing requires trusted two-UID Firestore Security Rules and negative emulator tests.
- `SharedPreferencesEventStorage.storageKey = 'taival.events.v1'` remains browser-local across sign-in, sign-out and reload in the same browser profile. No Firestore event repository, background migration or cross-device sharing is introduced here.

### Verification and remaining checks

- **Developer-reported 2026-12-17:** `flutter analyze` returned no issues; `flutter test` passed **206/206** (9 controller, 3 app/session, 7 auth-routing, 4 settings tests added, plus updated existing routing assertions).
- The developer reports successful Chrome tests for registration, sign-in, sign-out, session restoration and password reset with the `taival-dev` Firebase project. These reports do not replace dedicated production, security-rules or hosted-browser tests.
- **Final developer-reported Issue #44 verification (2026-12-18):** `flutter analyze` no issues, **210/210 tests passed after review**, and `flutter build web` succeeded; PR #45 merged and Issue #44 closed. Hosted deep-link/browser history behavior remains a deployment-stage check.
- **Issue #46 final verification (2026-12-30):** the developer confirmed `flutter analyze` clean, **219/219 Flutter tests**, Web build, both legitimate accounts' login/refresh/logout smoke tests, six anonymous route checks, signed-out refresh/Back checks and Firebase REST client signup rejection (`ADMIN_ONLY_OPERATION`). PR #47 squash-merged and Issue #46 closed. Exact-UID rules and event synchronization were still out of scope.

## 22. Private Two-Person Access (Issue #46 — Feature Branch, Not Released)

**Policy:** Only two named Firebase Authentication users will have legitimate access. Accounts and account disablement/deletion are managed outside the Flutter app, in the Firebase Console. Self-service sign-up, invitations, and guest/demo calendar access are removed from the released private product. The previously implemented `RegisterScreen` and `AuthRepository.registerWithEmailAndPassword` may remain as unused/tested abstractions for now, but no public route can invoke them.

**Implementation in `feat/private-calendar-access`:** `AppRouter` guards private application paths by a confirmed signed-in session; login and password recovery remain public. The reactive login gate handles initializing/error states, and Firebase-unavailable no longer falls back to local calendar access. `SettingsScreen` omits account creation. The browser-local event store remains unchanged, with no silent migration, export or upload.

**Administrator deployment checklist (not yet completed):**

1. In the correct Firebase project, enable only the intended Email/Password sign-in provider(s).
2. In Authentication → Users, create or verify the two intended accounts; review and remove/disable unintended development users before private production use.
3. In Authentication → Settings → User actions, disable end-user account creation and verify an attempted direct client sign-up fails with the administrator-restricted error. Account management by Firebase Console/Admin SDK is still possible.
4. Verify login, sign-out, reset, session refresh, protected deep links, and failure/offline behavior in an actual Web browser on desktop and phone.
5. Before any remote shared event data, deploy default-deny then verified exact-UID membership Firestore Security Rules. Use the Firebase Emulator Suite for signed-out, outsider, revoked, role-escalation and tampering denials; do not put real user emails, UID identifiers or secrets into the public source.

**Security boundary:** The current frontend route policy is *not* a trustworthy way to limit Firebase Authentication to two users; backend authorization remains unimplemented. Current local `taival.events.v1` data is separate from authentication and not synchronized or server-protected by Firestore Rules. Issue #46 must not be treated as permission to expose remote private data.

Official references: [Firebase Users / user actions](https://firebase.google.com/docs/auth/users) and [Firestore Security Rules](https://firebase.google.com/docs/firestore/security/get-started).

## 23. Fixed Two-UID Firestore Security Foundation (Issue #48 — Feature Branch)

The initial rules implementation is in [`firestore.rules`](../firestore.rules) and is loaded by the configured Firestore Emulator in `firebase.json`. The Node.js tests are in `test/security/firestore.rules.test.mjs`; see [Security Rules setup](SECURITY_RULES.md).

### Trust and administration

- `_internal/approvedUsers` is a **single administrator-owned** Firestore document with exactly two slots: `userAUid` and `userBUid`. Values are distinct, nonempty Firebase Authentication UID strings. No real UID is committed or included in test fixtures.
- Client SDKs must not be able to get, list, create, update or delete this approval document. Only the Firebase Console / appropriately privileged Admin SDK can provision it; privileged server SDKs bypass Firestore Security Rules, so administrator IAM and service-account credentials must be protected separately.
- A signed-in client whose UID matches one of those two slot values may only **get** `calendars/shared`. It cannot list calendar documents, mutate this metadata, or touch nested events.
- All other requests fail closed; an absent, malformed, duplicated or empty approval configuration cannot grant access. Changing an approved UID in the trusted document revokes its prior access on the next server-side rules evaluation.
- This is a conservative authorization proof, **not an authorization policy for event CRUD**. Cloud event schema, category privacy, collection queries, write validations, authentication revocation and migration still require design and tests.

### Security tests and no-deployment boundary

The `@firebase/rules-unit-testing` suite runs against a **local** `demo-taival-rules` project, seeds fake identities with `withSecurityRulesDisabled` only inside the emulator, and checks positive and negative get/list/write and approval change cases. Node.js and Java test tooling are independent of `flutter test`.

**Verification pending:** a developer must run `npm install` and `npm run test:rules`, commit the resulting reviewed `package-lock.json`, and rerun `flutter analyze`, `flutter test` and `flutter build web` to confirm no regressions. None of these Firestore rules have been deployed to `taival-dev` or any production environment.

**Critical distinction:** the existing Flutter app's login guard only checks that a Firebase user is signed in; it does not yet query this approval document. The Firestore rules authorize only one remote metadata get, so they cannot make the browser-local calendar private per UID or synchronized between devices. The first cloud event repository and appropriate rules must be developed and tested in a separate issue before deployment.

Official reference: [Firestore rule conditions](https://firebase.google.com/docs/firestore/security/rules-conditions), [emulator security testing](https://firebase.google.com/docs/firestore/security/test-rules-emulator).
