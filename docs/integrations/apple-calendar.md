# Apple Calendar integration (project-specific, iOS only)

No secrets in this file. Apple Calendar needs no account, token, OAuth client or entitlement: the only grant is the iOS calendar permission.

**Status: data layer built (calendar-integration slice D, 2026-11-15); not wired to the UI yet (slice E).** Code: `lib/data/calendars/apple/` (`AppleCalendarProvider`, `EventKitApi`, `AppleEventId`), native side `ios/Runner/EventKitChannel.swift`, fake `lib/data/fakes/fake_eventkit_api.dart`.

## Permission
- Scope equivalent: **full calendar access** (read and write events). Requested at the point of use, when the user connects Apple Calendar (`AppleCalendarProvider.signIn`), never at launch. `restore()` only reads the status and never prompts.
- iOS 17+: `EKEventStore.requestFullAccessToEvents`. iOS 16 (our deployment target): `requestAccess(to: .event)`. Status names on the channel: `notDetermined`, `denied`, `restricted`, `writeOnly`, `fullAccess`. On iOS 16 `authorized` is reported as `fullAccess`.
- `writeOnly` (iOS 17 "add events only") cannot read, so it is treated like a refusal (`forbidden`). We never ask for write-only access.
- After a refusal iOS does not prompt again: the user must change it in Settings > NavigateMyDay > Calendars. A second `requestFullAccess` call returns the stored answer at once.
- `ios/Runner/Info.plist` keys (already present, unchanged by slice D):

| Key | Used on | Value |
|---|---|---|
| `NSCalendarsFullAccessUsageDescription` | iOS 17+ | NavigateMyDay reads and updates your calendar events so it can plan when you need to leave. |
| `NSCalendarsUsageDescription` | iOS 16 | same text |

- No entitlement and no capability is needed for EventKit. Android has no Apple provider: `isConfigured` is false off iOS and every call returns `notConfigured`.

## Method channel `nmd/eventkit`
Registered in `AppDelegate.didInitializeImplicitFlutterEngine` (`EventKitChannel.register`). All calls are async and run on one serial queue on the native side. Arguments and results are plain maps.

| Method | Arguments | Result |
|---|---|---|
| `authorizationStatus` | none | status name (string). Never prompts |
| `requestFullAccess` | none | the resulting status name (a refusal is `denied`, not an error) |
| `calendars` | none | list of `{id, title, accountLabel, allowsContentModifications, colorValue}`; `id` = `calendarIdentifier`, `accountLabel` = `source.title`, `colorValue` = ARGB int from `cgColor` (fallback `0xFF6A6F63`) |
| `events` | `calendarIds`, `startMs`, `endMs` (UTC epoch ms) | list of occurrences (below). Empty or unknown ids give `[]`, never "all calendars" |
| `save` | event map (below) | the saved occurrence. No `eventIdentifier` = create; with one = update that occurrence |
| `delete` | `eventIdentifier`, optional `occurrenceStartMs` | null |
| `defaultCalendarId` | none | `defaultCalendarForNewEvents` id or null |

Errors are `FlutterError` codes: `denied` (access not granted), `notFound`, `readOnly` (calendar does not allow changes), `badRequest` (invalid arguments, or the event would move to another calendar), `failed` (EventKit error). `MissingPluginException` on the Dart side is reported as `unavailable`, and a wrongly shaped answer as `malformed`. Neither `PlatformException` nor any message text leaves `MethodChannelEventKitApi`.

Event map (both directions): `eventIdentifier`, `calendarId`, `title`, `location?`, `latitude?`/`longitude?` (read only, see Structured locations), `isAllDay`, `isRecurring`, `occurrenceStartMs`, and either `startMs`/`endMs` (timed) or `startY/M/D` and `endY/M/D` (all-day). `save` additionally takes the same keys minus `isRecurring`. **Notes are neither read nor written.**

## Mapping
| Topic | Behavior |
|---|---|
| Timed events | UTC instants from epoch milliseconds |
| All-day events | EventKit stores the end as the **last day, inclusive** (end 23:59:59 of that day, or midnight of it for some sources). The Swift reference (`AppleCalendarProvider.swift:55`) passed `endDate` through unchanged, so it never converted. We send the last day's components, and Dart builds local `DateTime(y,m,d)` for the start and `DateTime(y,m,d+1)` for the exclusive end (never on or before the start). Saving does the reverse: last day = exclusive end - 1 day, stored as 23:59:59 of that day. The day is read in the event's `timeZone`, else the device zone |
| Recurring events | `events` returns every occurrence in the window. Edits and deletes use `span: .thisEvent`, always, so a series is never changed |
| Event id | `apple:<eventIdentifier>` for a single event; `apple:<eventIdentifier>@<occurrenceStartUtc ISO 8601>` for an occurrence of a recurring or detached event (every occurrence shares one `eventIdentifier`). The start is only added for recurring events so a single event keeps its id when its time changes. `eventIdentifier` may contain `:`; the id is split at the last `@` only when what follows is a UTC timestamp. Parse with `AppleEventId.tryParse` |
| Occurrence lookup | `store.event(withIdentifier:)` only returns the first occurrence, so an occurrence is found by a predicate of +-60 s around its start, matched on identifier and start (< 1 s) |
| Location | `structuredLocation.title`, else `location`. On save the location is only rewritten when its text changed; then the structured location (coordinates) is dropped for the plain text |
| Title | an empty title stays `''` (the UI shows its own localized placeholder) |
| Calendars | `store.calendars(for: .event)`, sorted by name; `allowsContentModifications` = writable (subscribed and birthday calendars are read-only) |
| Calendar move | never. `save` with a `calendarId` different from the stored event's fails with `badRequest` |
| Sync | none. Every `events` call is a full snapshot (`fullResync: true`, `nextSyncToken: null`, no `removedIds`) |

## Structured locations (B14)
- A place picked from Maps is an `EKStructuredLocation` (title plus coordinates). `location` in the event map is the structured title, else the plain text. `latitude`/`longitude` are sent only when `geoLocation` is valid and not (0, 0); both or neither.
- `CalendarEvent` keeps both (Apple only; Google and Microsoft leave them null). `etaDestination` is `"lat, lng"` when both are set, else the trimmed `location` (null when blank).
- The ETA for Events, Home and leave-by reminders uses `etaDestination`, so no geocoding is needed. Row text, detail, notification body and directions keep `location`. Siri/CarPlay stops and directions still use the text (open item).
- Cache: `cached_events.latitude`/`longitude` (nullable REAL), schema v11 → v12 (`addColumn`). Older rows read null.
- Editing the location text drops both coordinates; the channel also drops the structured location on a text change.

## Account model
`restore()`: `fullAccess` -> account `{source: apple, accountId: 'eventkit', label: 'iCloud'}` (label is data; the UI localizes); `notDetermined` -> no account; `denied`/`restricted`/`writeOnly` -> `forbidden`. `signIn()` = `requestFullAccess` with the same mapping (an unanswered prompt -> `cancelled`). `signOut()` always succeeds and changes nothing: access cannot be revoked from the app, so the caller clears the cache and the user turns access off in iOS Settings. Other calls without access: `signedOut` (never asked) or `forbidden`.

## Deviations from the Swift reference
- Not copied: the Swift event id `apple:<id>:<unix seconds>` (second precision, always suffixed); notes (`e.notes`) are not read or sent; `save` there overwrote `notes` and the location with the model's values.
- Not ported (follow-up): `EKEventStoreChanged` push notifications (no event channel yet). Slice E refreshes on app resume instead.

## Verify on a device (integration-verifier)
1. Fresh install: `restore()` -> no account and no prompt; `signIn()` shows the iOS 17 "Full Calendar Access" prompt with the text above. On iOS 16 the single calendar prompt.
2. Deny, then `signIn()` again: `forbidden` with no new prompt. Re-enable in Settings, `restore()` -> account.
3. Choose "Add Events Only" (iOS 17): `forbidden`.
4. A one-day all-day event, a 3-day all-day event, and an all-day event created on another device in a different time zone: the day and the exclusive end are right.
5. A weekly recurring event: each occurrence has its own id; editing one changes only it (Calendar.app shows "This event" detached); deleting one leaves the series.
6. Edit an event with notes and a map location: notes are untouched, the location is kept when its text is not edited.
7. A read-only calendar (Holidays, Birthdays, a subscription): `isWritable` false, and a forced save returns `forbidden`.
8. Events created in Calendar.app appear after the next fetch; time zone change on the device keeps timed events at the same instant.
