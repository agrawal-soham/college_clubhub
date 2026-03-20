# Club Management App Implementation Report

## Overview

This document describes how the remaining club management features will be
implemented in a safe order. The goal is to finish backend hardening first,
then add permission state, then build UI flows on top of that foundation.

The plan assumes the existing service-layer write methods are only building
blocks. Real authorization will be enforced in Firestore rules, not in Flutter
client code.

## Current Baseline

Already present in code:

- `createEvent()`
- `createAnnouncement()`
- `createClub()`
- `joinClub()`
- user signup/profile writes
- read-only home, clubs, and club detail screens

Still missing:

- `leaveClub()`
- `updateEvent()`
- `updateAnnouncement()`
- `updateClub()`
- `deleteEvent()`
- `deleteAnnouncement()`
- role-aware UI
- Firestore authorization rules for content writes
- rule adversarial testing

## Implementation Strategy

### 1. Backend Hardening

The write layer must be complete before any creation/edit UI is added.

Implementation steps:

- Audit all request DTOs in `lib/models/requests`.
- Confirm they only serialize Firestore-safe primitives.
- Keep Flutter-only types like `Color` out of Firestore payloads.
- Add `leaveClub()` as the inverse of `joinClub()`.
- Add `updateEvent()`, `updateAnnouncement()`, and `updateClub()`.
- Add `deleteEvent()` and `deleteAnnouncement()`.
- Keep input validation in the service layer, not only the UI.

Validation rules:

- Trim all strings before writing.
- Reject empty or whitespace-only values.
- Enforce max lengths for titles, messages, descriptions, and venues.
- Validate event dates.
- Validate allowed membership role values.
- Validate club gradient arrays before writing.

### 2. Firestore Authorization

This is the actual security boundary for the app.

Rules will enforce:

- club creation: app admin only
- event create/update/delete: club executive or app admin only
- announcement create/update/delete: club executive or app admin only
- membership changes: only allowed actors for the specific flow
- profile updates: user can update their own profile only

Rules must derive authority from Firestore documents, not client-supplied data.

Authority sources:

- `/users/{uid}` for app-wide admin state
- `/memberships/{clubId_uid}` for club-scoped roles

#### 2.1 Document Shape Validation

Rules must validate document shape, not only who can write.

Each writable collection should use rule checks equivalent to:

- `request.resource.data.keys().hasOnly([...])`
- `request.resource.data.keys().hasAll([...])`
- field type checks where supported
- constrained role values

This applies to:

- `events`
- `announcements`
- `clubs`
- `memberships`
- `clubs/{clubId}/members`
- `users`

This prevents:

- hidden field injection
- fake privilege flags
- unsupported metadata
- malformed documents from partially trusted clients

#### 2.2 `isAdmin` Immutability

This must be enforced explicitly because it is the highest-risk privilege
escalation path.

Rules for `/users/{uid}` should ensure:

- users may read their own document
- users may update only their own document
- self-updates must preserve `isAdmin`
- self-registration must not allow `isAdmin: true`

Practical rule intent:

- on update:
  - `request.resource.data.isAdmin == resource.data.isAdmin`
- on self-create:
  - `isAdmin` must either be absent or `false`

This prevents a user from promoting themselves to admin through profile edits.

#### 2.3 Adversarial Rule Testing

Before wiring UI to write methods, test both allowed and rejected cases.

Minimum checks:

- unauthenticated user cannot write
- normal member cannot create or edit club content
- executive of club A cannot manage club B
- user cannot inject extra fields into writable documents
- user cannot self-set `isAdmin` during registration or profile update

### 3. Membership Permission Layer

The UI will use a shared membership provider instead of querying Firestore on
every screen.

Recommended approach:

- add `MembershipService`
- load the current user's memberships once after login
- expose a provider such as `UserMembershipProvider`

Provider state:

- `Map<String, String> roleByClubId`
- `roleInClub(clubId)`
- `isMember(clubId)`
- `isExecutive(clubId)`
- `refresh()`

Benefits:

- fewer Firestore reads
- consistent permission state
- simpler role-aware UI

### 4. UI Integration

Once service methods and rules are ready, build the forms and control surfaces.

Planned UI work:

- event creation form
- announcement creation form
- reusable event/announcement edit forms
- delete confirmation flows
- admin-only club creation form
- executive-only club settings screen
- join/leave buttons on club detail

The UI will use provider state to decide what to show, but Firestore rules will
still enforce the final permission checks.

### 5. Verification

Each write flow should be validated before shipping.

Verification checklist:

- Firestore document shape matches expected schema
- timestamps are stored correctly
- color values are stored as integers
- `FieldValue.increment()` changes member counts correctly
- duplicate joins are rejected
- leave flow decrements and removes related membership data
- unauthorized writes are rejected
- injected fields are rejected
- `isAdmin` escalation attempts are rejected

## Delivery Order

1. Finish service methods:
   - `leaveClub()`
   - update methods
   - delete methods
2. Implement Firestore rules
3. Add adversarial rule tests
4. Add membership provider/service
5. Build join/leave UI
6. Build event and announcement create/edit/delete UI
7. Build club creation/settings UI
8. Add dashboard/profile improvements

## Notes

- The current request DTO approach is preferred over forcing `toFirestore()` on
  the existing read models because the read models contain UI-oriented values.
- Client-side checks improve UX, but they are not security.
- Firestore rules must remain the source of truth for authorization.
