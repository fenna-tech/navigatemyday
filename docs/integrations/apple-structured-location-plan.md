# Integration plan: Apple Calendar (EventKit) structured location coordinates (B14)

Status: APPROVED (by Marcus, 2026-11-19)
Stack: flutter   Platforms: ios (Android has no EventKit; unaffected)

## Purpose
An Apple Calendar event whose place was picked from Maps carries an `EKStructuredLocation` with a title (the place name) and coordinates. Today `EventKitChannel.displayLocation` sends only the title, so the ETA geocoder gets a bare place name and some real places get no ETA and no leave-by. The channel will also send the coordinates; the app keeps showing the place name but estimates the ETA from the coordinates. Living doc: `docs/integrations/apple-calendar.md`.

## Auth
None. No new permission, entitlement or Info.plist key: the events are already read with full calendar access.

## Endpoints and contracts
| Operation | SDK call | Request | Response fields used | Our DTO / type |
| --- | --- | --- | --- | --- |
| List events (existing) | `EKEventStore.events(matching:)` → `eventMap` | unchanged | **new:** `structuredLocation?.geoLocation?.coordinate` → `latitude`, `longitude` (Double). Sent only when a structured location has a `geoLocation` and the coordinate is valid (`CLLocationCoordinate2DIsValid`, not 0,0). `location` (display text) unchanged | `EventKitEvent` gains `double? latitude`, `double? longitude` |
| Save event (existing) | `store.save(_:span:)` | unchanged; the channel still drops the structured location only when the user changed the location text | — | — |

## Model and storage
- `CalendarEvent` gains `double? latitude`, `double? longitude` (both or neither) and a getter `String? etaDestination`: `"<lat>, <lng>"` when both are set, else the trimmed `location` (null when blank). `CachingEtaEstimator` already uses a plain `"lat, lng"` text as is, without geocoding.
- Only the Apple provider sets them. Google and Microsoft leave them null (no change).
- Drift: `cached_events` gains nullable `latitude`, `longitude` (REAL). Schema v11 → v12: `addColumn` for both when `from >= 3 && from < 12` (the table is created at full shape below v3). `calendar_cache.dart` writes and reads both.
- Editing the location text in the event editor clears both coordinates on the saved copy (the channel already drops the structured location on a text change).

## Where the ETA destination changes
Every ETA lookup for an event uses `event.etaDestination` instead of `event.location`: `EventsNotifier.etaMinutes(event)` (Events list and detail), `home_stops_provider.dart` (Home hero and later today), `reminder_sync.dart` `_estimate` (leave-by notifications). What the user sees (row text, detail, notification body, directions) keeps `location`.
Out of scope (Open item in the PR): Siri/CarPlay snapshot stops and the directions hand-off still use the text.

## Errors, limits and retries
No new calls. Invalid or missing coordinates → fall back to the text, as today.

## Configuration and secrets
None.

## Data handling
Coordinates of the user's own event places, stored only in the on-device drift cache like `location` today; never logged.

## Verification checklist (integration-verifier runs every item)
- [ ] `EventKitChannel.swift` sends `latitude`/`longitude` only from a valid `structuredLocation.geoLocation`; `location` is still the display text → evidence: diff
- [ ] Channel/provider test: a map with coordinates → `CalendarEvent` with both set and `etaDestination == "lat, lng"`; without → `etaDestination` is the trimmed text
- [ ] Migration test v11 → v12 keeps cached rows; new columns null; round-trip of coordinates through the cache
- [ ] ETA call sites (Events, Home, reminders) pass `etaDestination`; displays and notification body still use `location`
- [ ] Editing the location text drops the coordinates
- [ ] No new Info.plist keys or entitlements: `git diff main -- ios/Runner/Info.plist ios/Runner/*.entitlements` is empty
- [ ] Device check (Marcus, Open item): an Apple event with a Maps-picked place shows a leave-by on iPhone

## Slices
1. Failing repro tests (test-designer plan → test-writer).
2. api-integrator: `ios/Runner/EventKitChannel.swift`, `lib/data/calendars/apple/models/eventkit_models.dart`, `lib/data/calendars/apple/apple_calendar_provider.dart`, `lib/data/events/models/calendar_event.dart` (+ generated).
3. api-integrator: `lib/data/db/calendar_cache_tables.dart`, `lib/data/db/app_database.dart`, `lib/data/calendars/calendar_cache.dart` (+ generated).
4. logic-builder: `lib/features/events/providers/events_provider.dart`, `lib/features/home/providers/home_stops_provider.dart`, `lib/data/reminders/reminder_sync.dart`.
5. docs-writer: `docs/integrations/apple-calendar.md`.

## Open decisions
None (schema change approved by Marcus, 2026-11-19).
