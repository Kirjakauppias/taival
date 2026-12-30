
# Taival – Firestore Event Schema

**Status:** Draft  
**Version:** 0.1  
**GitHub Issue:** #51  
**Target release:** v0.6.0

## 1. Purpose

This document defines the proposed Cloud Firestore data model for Taival's shared calendar.

Taival is a private calendar application intended for exactly two administrator-approved Firebase Authentication users.

The future Firestore implementation will allow both approved users to create, read, update and delete all calendar events.

This document is a design proposal. It does not activate cloud persistence or modify the existing Firestore Security Rules.

## 2. Firestore Structure

The proposed Firestore structure is:

```text
_internal/
  approvedUsers
    userAUid
    userBUid

calendars/
  shared
    events/
      {eventId}
```

### 2.1 Approved users

The `_internal/approvedUsers` document contains exactly two distinct Firebase Authentication UIDs.

- `userAUid`: administrator-approved user A
- `userBUid`: administrator-approved user B

Only trusted administrative operations may manage these values.

Client applications must not be allowed to read or modify the approval document.

### 2.2 Shared calendar

The `calendars/shared` document represents the shared calendar.

The `events` subcollection will store individual calendar events.

Both approved users will have equal access to every event.

## 3. Event Document

Each calendar event is stored at:

`calendars/shared/events/{eventId}`

Proposed fields:


| Field | Firestore type | Required | Description |
|---|---|---|---|
| title | string | Yes | Event title |
| description | string or null | No | Optional details |
| start | timestamp or null | Conditional | Timed event start |
| end | timestamp or null | Conditional | Timed event end, exclusive |
| startDate | string or null | Conditional | All-day start date |
| endDate | string or null | Conditional | All-day end date, exclusive |
| category | string | Yes | Event category |
| isAllDay | boolean | Yes | All-day flag |
| createdBy | string | Yes | Creator UID |
| updatedBy | string | Yes | Last editor UID |
| createdAt | timestamp | Yes | Creation timestamp |
| updatedAt | timestamp | Yes | Last modification timestamp |
| schemaVersion | integer | Yes | Schema version, initially 1 |
| revision | integer | Yes | Event modification version |


The document ID acts as the event identifier.

### 3.1 Event categories

Supported values:

- `workShift`
- `personalA`
- `personalB`
- `shared`

Categories are used only for event classification.

They do not define authorization or visibility.


### 3.2 Event time representation

Exactly one time representation must be active.

For timed events (`isAllDay == false`):

- `start` and `end` are valid timestamps.
- `startDate` and `endDate` are null.
- `end` must be later than `start`.

For all-day events (`isAllDay == true`):

- `startDate` and `endDate` are valid date-only strings.
- `start` and `end` are null.
- `endDate` must be later than `startDate`.

The initial schema uses all four fields with explicit null
values for inactive time fields.

Firestore Security Rules must reject invalid combinations.
Date-only values must also be validated by the application
before writing.


## 4. Authorization Model

Both approved users have equal event permissions.

| Operation | User A | User B | Other users |
|---|---|---|---|
| Read events | Allow | Allow | Deny |
| Create events | Allow | Allow | Deny |
| Update events | Allow | Allow | Deny |
| Delete events | Allow | Allow | Deny |
| Modify approved users | Deny | Deny | Deny |

All authorization must be enforced by Firestore Security Rules.

Authentication alone is not sufficient.

An authenticated UID must match one of the two UIDs in the administrator-controlled approval document.

Missing or invalid approval configuration must deny access.

## 5. Data Validation

Future security rules must validate the structure and contents of event documents.

Proposed requirements:

- Event titles must not be empty.
- Event titles have a maximum length of 200 characters.
- Descriptions have a maximum length of 2000 characters.
- Categories must use one of the four supported values.
- The end timestamp must be later than the start timestamp.
- Only explicitly permitted fields are accepted.
- `createdBy` must match the authenticated creator UID.
- `createdAt` and `createdBy` must remain unchanged after creation.
- `updatedBy` must match the authenticated modifying UID.
- `createdAt` and `updatedAt` must use server timestamps.
- `schemaVersion` must equal 1.
- `revision` must be a positive integer, initially 1, and incremented by exactly one on each update.

Exact Firestore rules and edge-case handling will be finalized in a separate implementation issue.

## 6. Date and Time Handling

Timed events will use Firestore timestamps.

The calendar user interface is initially designed around the `Europe/Helsinki` time zone.

All-day event representation requires additional design to preserve calendar dates across daylight-saving changes.

The event end boundary is exclusive, matching the existing Dart `CalendarEvent` model.

No automatic conversion or migration of existing local events is included in this design phase.


### 6.1 Timed events

Timed events use Firestore Timestamp values for `start` and `end`.

Timestamps represent absolute instants and are displayed
in the Europe/Helsinki time zone.

The end timestamp is exclusive.

### 6.2 All-day events

All-day events use date-only string fields:

- `startDate`: YYYY-MM-DD
- `endDate`: YYYY-MM-DD, exclusive

These dates represent calendar days rather than UTC instants.

For all-day events, `start` and `end` are null.
For timed events, `startDate` and `endDate` are null.

Security Rules must validate the selected representation
and reject conflicting combinations.

### 6.3 Daylight saving time

An all-day event must remain on its intended calendar
dates when daylight-saving time changes occur.

Date-only values must not be interpreted as UTC
midnight timestamps.

### 6.4 Dart model compatibility

The existing CalendarEvent uses DateTime for both
timed and all-day events.

The future Firestore adapter must convert date-only
fields into the current model without changing their
calendar-day meaning.

No domain model change is included in Issue #51.


## 7. Repository Integration

The existing asynchronous `EventRepository` interface will remain the data-access abstraction.

A future `FirestoreEventRepository` implementation will support:

- `getEventsInRange`
- `getEventsForDay`
- `getEventById`
- `addEvent`
- `updateEvent`
- `deleteEvent`

Real-time synchronization may require a separate observation interface or an extension to the existing repository contract.

The local repository remains available during development.


### 7.1 Repository contract changes

The existing EventRepository interface does not currently
carry event revision information.

Optimistic concurrency therefore requires an explicit
repository and model design change before cloud CRUD
is implemented.

In particular:

- Update operations need an expected revision.
- Delete operations need an expected revision.
- Event reads must provide revision metadata.
- Local repository compatibility must be preserved.
- Existing Flutter tests must continue to pass.

The final API may extend the existing interface or
introduce a version-aware cloud repository contract.

No Dart API changes are included in Issue #51.


## 8. Security Testing

Future Firebase Emulator tests must verify:

1. Both approved users can read events.
2. Both approved users can create events.
3. Both approved users can update events.
4. Both approved users can delete events.
5. Authenticated outsiders are denied.
6. Unauthenticated users are denied.
7. Invalid event documents are denied.
8. Client modifications to the approval document are denied.
9. Revoked users lose access.
10. Unknown document paths remain inaccessible.

## 9. Development Boundaries

Issue #51 is documentation and design only.

The following operations are explicitly excluded:

- Deploying Firestore Security Rules
- Enabling remote event CRUD
- Synchronizing events between devices
- Automatically migrating browser-local events
- Replacing the existing local repository
- Adding real Firebase UIDs or credentials to source control

Existing local events under `taival.events.v1` must remain unchanged.


## 10. Remaining Design Decisions

The following decisions must be finalized before implementation:

- Verify that Firestore Security Rules can enforce the
  proposed validation requirements.
- Specify strict validation of date-only values, including
  invalid calendar dates.
- Define conversion between all-day date strings and Dart
  DateTime values across daylight-saving transitions.
- Verify composite indexes and overlap queries in the
  Firestore Emulator.
- Finalize a revision-aware repository API without breaking
  the existing local repository.
- Define real-time observation and connection-error handling.
- Decide how simultaneous edits and deletes are presented
  to users.
- Plan explicit migration of existing browser-local events.

The time representation, overlap-query approach and revision
strategy are proposed in Sections 6, 11 and 12.

These proposals require implementation tests before cloud
event storage is enabled.


## 11. Firestore Query Strategy

### 11.1 Event overlap

An event overlaps a requested interval when:

eventStart < rangeEnd AND eventEnd > rangeStart

The range end is exclusive.

This includes overnight and multi-day events.

### 11.2 Timed events

Timed events are queried using Firestore Timestamp fields:

- `start < requestedEnd`
- `end > requestedStart`
- `isAllDay == false`

The results are sorted by start time in the application
if required.

### 11.3 All-day events

All-day events use date-only string fields:

- `startDate < requestedEndDate`
- `endDate > requestedStartDate`
- `isAllDay == true`

Date strings must be valid, zero-padded ISO calendar dates
in YYYY-MM-DD format.

### 11.4 Combining results

The repository performs two separate queries:

1. Timed events
2. All-day events

The results are merged into one list, sorted by start time,
and returned through the EventRepository interface.

This approach must also account for timezone conversion
when calculating the requested calendar interval.

### 11.5 Indexes

Firestore may require composite indexes for queries that
combine equality and range filters.

Required indexes will be verified during implementation
and stored in version control.

Query efficiency and read costs must be tested before
enabling production synchronization.

### 11.6 Security

Firestore Security Rules must verify approval against
the administrator-managed two-UID document.

Both approved users may query the shared events collection.

Queries must not expose internal administration documents
or unrelated collections.

Firestore Security Rules are not query filters.

Query limits and indexes are performance concerns and
do not replace authorization.

## 12. Concurrent Event Editing

### 12.1 Revision field

Each event document includes:

- `revision`: integer

New events start with revision 1.

Each successful update increments the revision by one.

### 12.2 Optimistic concurrency

The repository uses a transaction to read the current
event revision before modifying a document.

If the stored revision differs from the revision originally
opened by the user, the modification is rejected as a
conflict.

The user must reload the event and choose how to proceed.

Transactions may retry due to concurrent changes, but
must not silently override another user's edits.

### 12.3 Delete operations

Deleting an event must also check its expected revision.

A concurrent update must not be silently discarded by
a deletion based on stale event data.

### 12.4 Offline behavior

Firestore transactions require connectivity.

Offline editing and conflict resolution are separate
future features.

The initial cloud repository must clearly report failed
writes and must not silently overwrite remote changes.

### 12.5 Security Rules

Future rules must validate that:

- New documents start with revision 1.
- Updates increment revision by exactly one.
- Revision values remain positive integers.
- Only approved users can modify or delete events.

Revision validation alone does not replace transaction
checks or guarantee conflict detection.

Security Rules can enforce revision increments for document
updates, but the client repository must still compare the
revision originally observed by the user with the latest
stored revision inside a transaction.

An increment-by-one rule alone does not prevent stale edits
from overwriting newer changes.

Client-side transactions cannot guarantee offline writes.
