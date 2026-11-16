# Calendar middleware: Swift reference (Google, Microsoft)

Purpose: a citation-backed description of how the legacy Swift NavigateMyDay app implements its calendar data layer, so `api-integrator` can reproduce the behavior in Flutter's `lib/data/`. No UI is described or recommended here; where Swift triggers something from UI, the trigger is written as a neutral event ("user requests sign-in").

Written 2026-11-15 by `app-bridge` (context mode). Code wins over docs. Nothing in this file is a secret; client IDs are public identifiers.

## Decisions this document is framed around (Marcus, 2026-11-15)

| # | Decision |
|---|---|
| D-a | Read AND write: create / edit / delete sync back to Google and Microsoft. |
| D-b | Libraries: `google_sign_in` (Google) and `msal_auth` (Microsoft); REST via the existing dio setup in `lib/data/http/`. |
| D-c | iOS and Android in the same PR. |
| D-d | ID tokens are NOT sent to the NMD backend in this PR. |
| D-e | Microsoft authority `common`. |

## Citation key

Swift paths are relative to `/Users/mfan/nmd/.swift-ref/navigatemyday/` (read-only clone). Only the files below were read.

| Tag | File |
|---|---|
| CP | `NavigateMyDay/Data/Calendar/CalendarProvider.swift` |
| GP | `NavigateMyDay/Data/Calendar/GoogleCalendarProvider.swift` |
| MP | `NavigateMyDay/Data/Calendar/MicrosoftCalendarProvider.swift` |
| AP | `NavigateMyDay/Data/Calendar/AppleCalendarProvider.swift` |
| KC | `NavigateMyDay/Data/Storage/Keychain.swift` |
| LS | `NavigateMyDay/Data/Storage/LocalStore.swift` |
| SS | `NavigateMyDay/Data/Storage/SettingsStore.swift` |
| AM | `NavigateMyDay/Model/AppModel.swift` |
| MD | `NavigateMyDay/Model/Models.swift` (calendar types only) |
| APP | `NavigateMyDay/App/NavigateMyDayApp.swift` (URL handling and background task registration only) |
| IP | `NavigateMyDay/Info.plist` |
| ENT | `NavigateMyDay/NavigateMyDay.entitlements` |
| PBX | `NavigateMyDay.xcodeproj/project.pbxproj` (bundle ID only) |
| NSI | `NavigateMyDay/Intents/NextStopIntent.swift:17` (one line: a refresh trigger) |
| T-CAL | `NavigateMyDayTests/CalendarProviderTests.swift` |
| T-BG | `NavigateMyDayTests/BackgroundRefreshTests.swift` |
| T-SET | `NavigateMyDayTests/SettingsPersistenceTests.swift` (calendar-choice tests only) |

Flutter paths are relative to `/Users/mfan/nmd/`.

---

## 1. Provider abstraction

One protocol, three implementations (Apple, Google, Microsoft). The app uses exactly one "active source" at a time (`AM:25`, `AM:252-258`).

```swift
// CP:5-14
@MainActor protocol CalendarProvider: AnyObject {
    var source: CalendarSource { get }                       // .apple | .google | .microsoft  (MD:25-29)
    func calendars() async throws -> [CalendarTag]
    func events(in calendars: [CalendarTag]) async throws -> [Event]   // start of today ... +30 days
    @discardableResult func save(_ event: Event) async throws -> String // returns saved event id (create or update)
    func delete(_ event: Event) async throws
}
```

What is NOT in the protocol (it lives on the concrete Google/Microsoft classes and `AppModel` switches on `source` to reach it):

| Capability | Google | Microsoft |
|---|---|---|
| `email` (account label) | `GP:19` | `MP:55` (`account?.username`) |
| `restore() async -> String?` (silent, returns email or nil) | `GP:22-26` | `MP:57` |
| `signIn() async throws -> String` (interactive, returns email) | `GP:28-37` | `MP:59-71` |
| `signOut() async` | `GP:45-50` | `MP:82-87` |
| `idToken() async -> String?` (for the NMD backend) | `GP:40-43` | `MP:74-80` |

**Per decision D-d, `idToken()` is not ported.** In Swift it feeds group identity (`AM:609-612`); without it the group flow falls back to the typed device name (`AM:613-619`). That fallback already exists in Swift, so nothing else changes.

### Domain types (`MD`)

- `CalendarTag { id, name, color, isWritable = true }` (`MD:31-37`). `id` is provider-prefixed (see section 3).
- `Event { id, title, start, end, isAllDay, address?, notes = "", calendar: CalendarTag, travelOverride?, travelMinutes? }` (`MD:63-82`). `address` is the provider "location". `travelOverride` and `travelMinutes` are app-local, not provider fields.
- `AccountState { disconnected | connected(email) | expired(email) }` (`MD:84-88`). Held per provider by `AppModel` (`AM:23-24`).
- `CalendarChoice { primary: String?, extras: [String] }` per source (`SS:105-108`).

### Errors

| Type | Cases | Source |
|---|---|---|
| `CalendarAuthError` | `signedOut`, `needsReauth` (expired or revoked session), `notConfigured(String)`, `request(String)` | `CP:16-30` |
| `BearerHTTP.Status` | `{ code: Int, body: Data }`, thrown for any non-2xx | `CP:102`, `CP:115` |
| `URLError` | transport failures | passes through untouched |
| Apple only: `CalendarError.noCalendar` | | `AP:91-94` |

There is no typed error for 403, 404, 409, 429 or 5xx: they all surface as `BearerHTTP.Status` and are treated alike (section 7).

### Shared HTTP helper `BearerHTTP` (`CP:99-123`)

- `URLRequest` timeout 20 s (`CP:105`). No retry, no backoff, no `Retry-After`, no 429 handling (section 7).
- Adds `Authorization: Bearer <token>` (`CP:107`). If a body is given: `Content-Type: application/json` and a `JSONSerialization` body (`CP:109-112`).
- Any status outside 200-299 throws `Status(code, body)` (`CP:115`). A non-JSON or empty body decodes to `[:]` (`CP:121`), so `DELETE` (204) is fine.

### Shared constants and cache (`CP:32-71`)

- `CalendarWindow`: `start = startOfDay(now)` in the device calendar, `end = start + 30 days` (`CP:33-36`). `dayKey` = local `yyyy-MM-dd` (`CP:37`, `AM:232-236`).
- `RemoteCalendarCache`: one JSON file per provider in the **Caches** directory, `nmd-<name>-calendar.json` with name `google` or `microsoft` (`CP:59-61`). Structure: `calendars[rawCalendarId] = Entry { token?, day, items[rawEventId] = Item }`; `Item { id, title, start, end, isAllDay, address?, notes }` (`CP:42-56`). Read failure returns an empty cache (`CP:62-66`); write is atomic and best effort (`CP:67-69`). Cleared on sign-out.
- `colorFromHex`: trims whitespace, strips a leading `#`, needs exactly 6 hex digits, else falls back to `#6A6F63` (`CP:91-96`).

---

## 2. Auth per provider

### 2.1 Google (Google Sign-In iOS SDK)

| Topic | Swift behavior | Cite |
|---|---|---|
| SDK | `GoogleSignIn` (`GIDSignIn.sharedInstance`) | `GP:2`, `GP:19` |
| Client ID | Read by the SDK from Info.plist key `GIDClientID` = `218065211822-cf4mbrmbp8af4on9r3ut63i5nndi2oeh.apps.googleusercontent.com`. No `GIDServerClientID` is set | `IP:46-47` |
| URL scheme | Reversed client ID `com.googleusercontent.apps.218065211822-cf4mbrmbp8af4on9r3ut63i5nndi2oeh` registered as a URL type (also stored under `REVERSED_CLIENT_ID`) | `IP:21-30`, `IP:65-66` |
| Scopes (exact) | `https://www.googleapis.com/auth/calendar.events` and `https://www.googleapis.com/auth/calendar.calendarlist.readonly`. Comment: "Least-privilege: read the calendar list, read/write events." `openid email profile` are not listed; the SDK adds them and `profile.email` is the account label | `GP:13-15`, `GP:19` |
| Interactive sign-in | `signIn(withPresenting:hint:additionalScopes:)` with `hint` = current email if any (`GP:30`). Then compares `grantedScopes` to the two scopes; if any is missing it calls `user.addScopes(...)` (`GP:31-35`), which covers a user unticking a scope on the consent screen. After `addScopes` it does **not** re-check. Returns the email | `GP:28-37` |
| Silent restore | `currentUser` if present, else `hasPreviousSignIn()` then `restorePreviousSignIn()`; any error is swallowed and returns nil (signed out) | `GP:22-26` |
| Restore trigger | On every app refresh while Google is not yet `connected` (`AM:260-263`, called from `AM:127-140`). The init-time check (`AM:110`) is effectively always nil because `currentUser` is nil before a restore | `AM:110-111`, `AM:260-263` |
| Access token | `user.refreshTokensIfNeeded().accessToken` before each call. If there is no `currentUser`, restore first, else `signedOut` | `GP:52-60` |
| Refresh failure | **Any** error from `refreshTokensIfNeeded` (including being offline) is mapped to `needsReauth` | `GP:57-59` |
| 401 on an API call | `needsReauth`; no force-refresh-and-retry | `GP:63-67`, `GP:130-132` |
| Sign-out | `disconnect()` (revokes the grant at Google, errors ignored), then `signOut()`, then clears the in-memory cache and deletes the cache file | `GP:45-50` |
| Multi-account | None. One `currentUser`. Signing in again replaces it. The cache is NOT cleared on a re-sign-in as a different account (only on explicit sign-out) | `GP:19`, `GP:45-50` |
| Persisted by the app | Nothing token-related. The SDK keeps its own Keychain items. The cache file holds events and sync tokens, not credentials | `CP:59-61` |
| Redirect handling | App forwards incoming URLs to `GIDSignIn.sharedInstance.handle(url)` | `APP:22` |

### 2.2 Microsoft (MSAL iOS + Graph v1.0)

| Topic | Swift behavior | Cite |
|---|---|---|
| SDK | `MSAL` (`MSALPublicClientApplication`), created lazily; throws `notConfigured` if the client ID is empty | `MP:29-43`, `MP:31` |
| Client ID | Info.plist `EntraClientID` = `6c73dc65-375a-455a-9236-3bfd72391a66` | `IP:42-43`, `MP:23` |
| Authority | `https://login.microsoftonline.com/<tenant>` as `MSALAADAuthority`; tenant from Info.plist `EntraTenantID` = `common`, and **empty falls back to `common`** | `MP:24-27`, `MP:34`, `IP:44-45` |
| Redirect URI | `msauth.<bundleId>://auth`, i.e. `msauth.com.fenna.NavigateMyDay://auth` for the Swift bundle ID | `MP:36`, `PBX:522` |
| URL scheme | `msauth.com.fenna.NavigateMyDay` as a URL type; `LSApplicationQueriesSchemes` has `msauthv2`, `msauthv3` | `IP:31-40`, `IP:57-62` |
| Broker | Disabled: `MSALGlobalConfig.brokerAvailability = .none` ("isn't available on Simulator and isn't needed for calendar access") | `MP:32-33` |
| Keychain group | MSAL cache `keychainSharingGroup` = the bundle ID, "so no extra entitlement is needed". The entitlements file has no `keychain-access-groups` | `MP:38-39`, `ENT:5-11` |
| Scopes (exact) | `User.Read`, `Calendars.ReadWrite`. `openid profile offline_access` are added by MSAL | `MP:14` |
| Interactive sign-in | `acquireToken` with `promptType = .selectAccount` (user can pick or switch account). On success stores `result.account.identifier` and returns `account.username` (the UPN) | `MP:59-71` |
| Persisted app-side | One Keychain item: key `nmd.msal.accountID` (the MSAL account identifier) | `MP:21`, `MP:69` |
| Account lookup | `app.account(forIdentifier:)` using that stored id | `MP:50-53` |
| Silent restore | Only checks the account still exists in the MSAL cache; it does not validate or refresh a token. "Connected" holds until a call fails | `MP:57`, `MP:50-53` |
| Access token | `acquireTokenSilent` with the two scopes on each `call` / once per `events()` run. `interactionRequired` becomes `needsReauth`; any other error becomes `request(localizedDescription)` (so offline is NOT `needsReauth` here, unlike Google) | `MP:89-104` |
| 401 on an API call | `needsReauth` | `MP:106-112`, `MP:168-170` |
| Sign-out | `app.remove(account)`, delete `nmd.msal.accountID`, clear cache memory and file | `MP:82-87` |
| Multi-account | None: one stored account id. A second sign-in overwrites the id; the cache is not cleared | `MP:69` |
| Redirect handling | URLs whose scheme starts with `msauth.` go to `MSALPublicClientApplication.handleMSALResponse` | `MP:45-48`, `APP:23` |

### 2.3 Keychain wrapper and what else is persisted (`KC`, `SS`)

| Item | Where | Exact name | Notes |
|---|---|---|---|
| MS account id | Keychain generic password, service `com.fenna.NavigateMyDay`, accessible `AfterFirstUnlock` | `nmd.msal.accountID` | `KC:6`, `KC:16-26`, `MP:21` |
| Device id, group tokens | same Keychain wrapper | `nmd.deviceID`, `nmd.token.<groupId>` | NMD backend only, not calendar (`KC:34-43`) |
| Active source | UserDefaults JSON blob `nmd.settings.v1`, field `calendarSource` (`apple`/`google`/`microsoft`) | | `SS:36`, `SS:29` |
| Calendar choices | same blob, field `calendarChoices[source] = {primary, extras}`; ids carry the provider prefix | | `SS:33`, `SS:105-108` |
| Travel mode override per event | UserDefaults dictionary `nmd.travelOverrides`, keyed by **event id** | | `SS:111-120` |
| Event + sync-token cache | Caches directory, `nmd-google-calendar.json`, `nmd-microsoft-calendar.json` | | `CP:59-61` |

Rules around `calendarChoices`:

- Settings are written on every change; the current source's choice is only written once its calendar list has loaded (`calendarsResolved`), so launching never overwrites a saved choice with "none" (`SS:87-93`, `AM:72-75`, `AM:281-286`; regression test `T-SET:16-26`).
- A pre-1.1 single choice is migrated into the saved source's entry (`SS:69-73`; test `T-SET:32-36`).
- On load, the saved ids are re-resolved against the fresh list; **a missing primary becomes nil (no fallback)** and missing extras are dropped (`AM:281-285`). Flutter's decided rule differs and wins (see section 10).

### 2.4 Sign-in / sign-out flow at the model level (`AM:325-357`)

Neutral events and what happens:

1. "User requests sign-in for source X" (`connect`): provider `signIn()`; on success the `AccountState` becomes `connected(email)`. If the active source is Apple without access, the active source switches to X. Then `reloadCalendars()` (`AM:325-340`).
2. Sign-in error handling: cancellation is silent. Swift detects it by NSError code `-5` (Google SDK cancel), `-50005` (MSAL user cancelled), or a message containing "cancel" (`AM:335-337`). Anything else raises a warn-level notice with `localizedDescription` (`AM:338`). Flutter plugins use different error types, so the port must map plugin cancel exceptions explicitly.
3. "User requests sign-out for source X" (`disconnect`): provider `signOut()`, state to `disconnected`; if X is the active source, `reloadCalendars()` (which clears events when no provider is ready) (`AM:350-357`). Saved calendar choices are kept, so reconnecting restores them (the choice is keyed by source, `AM:72`).
4. Expiry: `needsReauth` from any call turns a `connected(email)` state into `expired(email)` (`AM:311-316`). `expired` is NOT `disconnected`, so the provider is still called on every refresh (`AM:254-257`) and keeps failing until the user signs in again. Last loaded events stay available in memory.
5. App launch / foreground refresh restores both accounts silently first (`AM:137`, `AM:260-263`).

---

## 3. Calendar list

### 3.1 Google

- `GET https://www.googleapis.com/calendar/v3/users/me/calendarList?fields=items(id,summary,summaryOverride,backgroundColor,accessRole,primary)` (`GP:11`, `GP:72-73`).
- **No paging**: neither `maxResults` nor `pageToken`, and `nextPageToken` is not in `fields` (`GP:73`). Google's default page is 100 entries, so a user with more would silently lose some.
- Not requested: `selected`, `hidden`, `deleted`, `timeZone`. Google's default excludes hidden and deleted entries (API default behavior, not Swift logic); `selected` is ignored.
- Mapping (`GP:75-81`): skip entries without `id`; `id` becomes `google:<calendarId>`; `name = summaryOverride ?? summary ?? id`; `color = backgroundColor` through `colorFromHex`; `isWritable = accessRole in {owner, writer}`. Readers and free/busy readers are read-only.
- `primary` is fetched but unused. "Primary calendar" in Swift means the user's **chosen** primary (`CalendarChoice.primary`), not Google's flag (`AM:281-283`). A fresh choice is empty.
- Sorted by `name`, case-insensitive (`GP:82`).
- No account label on the tag; the account email is `GIDSignIn...profile.email` (`GP:19`).

### 3.2 Microsoft

- `GET https://graph.microsoft.com/v1.0/me/calendars?$select=id,name,hexColor,canEdit&$top=100` with header `Prefer: outlook.timezone="UTC"` (`MP:12`, `MP:117-118`, `MP:108`).
- **No paging** (`@odata.nextLink` ignored) and **no sorting** (Graph order) (`MP:116-125`). Inconsistent with Google, which sorts.
- Mapping (`MP:120-124`): skip without `id`; `id` becomes `ms:<calendarId>`; `name = name ?? "Calendar"`; `color = hexColor` via `colorFromHex` (an empty or non-6-digit value gets the `#6A6F63` fallback); `isWritable = canEdit ?? true`.
- Account label is `account.username` (`MP:55`).

### 3.3 Selection and resolution

- Tracked calendars = `[primary] + extras` (`AM:176`). Only tracked calendars are fetched; the full list is fetched only to resolve names, colors and writability.
- Every refresh fetches the calendar list first, then events (`AM:277-287`). A list failure means no events refresh (`AM:288-290`).
- Changing the active source resets `calendarsResolved` and reloads (`AM:25-27`). Changing primary or extras reloads events only (`AM:16-17`), and is suppressed during programmatic resolution (`loading` flag, `AM:281-286`).

---

## 4. Event read / sync

### 4.1 Window and overlap filter

- Fetch window: `[startOfDay(today), startOfDay(today) + 30 days)` in the device calendar (`CP:33-36`).
- After sync, items are kept when `item.end > windowStart && item.start < windowEnd` (Google `GP:100`, Microsoft `MP:142`). With exclusive all-day ends this keeps multi-day events that started earlier.
- The window is recomputed per call. The cache is keyed to a local day string, not to the window itself (section 4.4).

### 4.2 Google: `events.list` with sync token

Endpoint per tracked calendar: `GET /calendar/v3/calendars/{calendarId}/events` (`GP:115`).

| Param / header | Value | Cite |
|---|---|---|
| `singleEvents` | `true` (server expands recurrences into instances; no `recurrence` handling client-side) | `GP:117` |
| `maxResults` | `250` | `GP:117` |
| `fields` | `nextPageToken,nextSyncToken,items(id,status,summary,location,description,start,end)` | `GP:118` |
| `timeMin` / `timeMax` | ISO-8601 UTC strings (`ISO8601DateFormatter`, `...Z`, no fractions) of window start and end. **Sent only on a full sync** | `GP:120-123` |
| `syncToken` | the stored `nextSyncToken`. **Sent only on an incremental sync, never with `timeMin`/`timeMax`** (test asserts this) | `GP:119`, `T-CAL:80` |
| `pageToken` | from `nextPageToken`, on every page after the first | `GP:124` |
| Not sent | `orderBy`, `showDeleted`, `timeZone`, `updatedMin`, `q`, `maxAttendees`, any `If-None-Match` | |

Algorithm (`GP:108-142`):

1. `entry` is reused only if `entry.day == today && entry.token != nil`; otherwise a fresh `Entry(day: today)` is used. This drops every cached item, so the window is fully re-downloaded once per local day (`GP:111`). Comment at `CP:36`: "Incremental sync tokens are tied to the window they started with, so they're reset daily."
2. Loop `repeat ... while pageToken != nil`. For each item: skip if no `id`; if `status == "cancelled"` remove it from the cache (`GP:135`); else `parse` and upsert by raw event id (`GP:136`). An item whose `parse` returns nil (missing `start` or `end`, or an unparseable date) is skipped and any older cached copy is left in place (`GP:136`, `GP:145`).
3. `nextSyncToken` (only present on the last page) is stored (`GP:139`).
4. **410 Gone**: restart as a full sync, `sync(entry: nil)`, via recursion with no depth cap (`GP:127-129`; test `T-CAL:83-94`). In practice only an incremental request can return 410.
5. **401**: throw `needsReauth` (`GP:130-132`; test `T-CAL:96-102`).
6. Any other error propagates; because `entry` is a local copy, a failure mid-paging leaves the persisted cache untouched for that calendar.

Concurrency: one task per tracked calendar (`withThrowingTaskGroup`), all in parallel; a token is fetched inside the loop before each task starts (`GP:87-93`). When all finish the cache is saved (`GP:94-96`). If one calendar throws, the group throws: **the whole `events()` call fails (all-or-nothing)** and the cache save at `GP:96` is skipped (`MP:138` likewise).

Event id: `google:<calendarId>:<eventId>` (`GP:101`). With `singleEvents=true`, instance ids are distinct per occurrence (Google builds `<seriesId>_<timestamp>`), so there is no extra de-duplication step. The composite is split on the last `:` in `delete` (`GP:178-180`) and on the last `:` component in `save` (`GP:169`), which relies on neither id containing `:`.

Path-building note: `calendarID` is appended with `URL.appending(path:)` (`GP:115`). Real Google calendar ids can contain `#` and `@` (e.g. holiday calendars). In Dart, build the path with `Uri(pathSegments: [...])` or `Uri.encodeComponent`; do not interpolate.

### 4.3 Microsoft: `calendarView/delta`

Endpoint per tracked calendar: `GET https://graph.microsoft.com/v1.0/me/calendars/{calendarId}/calendarView/delta?startDateTime=<ISO8601 UTC>&endDateTime=<ISO8601 UTC>` (`MP:157-160`). Every request, including nextLink and deltaLink follow-ups, carries `Prefer: outlook.timezone="UTC", odata.maxpagesize=200` (`MP:165`). No `$select` is sent.

Algorithm (`MP:148-180`):

1. Reuse the entry only if `entry.day == today && entry.token != nil` (`MP:151`); otherwise start a fresh entry with the window URL. The stored `token` is the full `@odata.deltaLink` URL (`MP:153`, `MP:177`).
2. Request loop. Per item: skip if no `id`; if `@removed` is present **or** `isCancelled == true` remove it (`MP:173`); else `parse` and upsert (`MP:174`).
3. If the response has `@odata.nextLink`, follow it. Otherwise store `@odata.deltaLink` as the token and return (`MP:176-178`; test `T-CAL:118-144` shows an item added on page 1 and `@removed` on page 2 ends up absent).
4. **410, or 400 while holding a stored token** (an invalid delta token): discard everything and run a fresh full sync (`MP:166-167`, recursion without a depth cap).
5. **401**: `needsReauth` (`MP:168-170`).
6. One access token is fetched once before the task group (`MP:128`) and shared by all calendars. Same all-or-nothing failure behavior as Google.

Event id: `ms:<eventId>`, **no calendar id** (`MP:143`). Cache items are keyed by raw event id inside each calendar entry.

Path-building notes:

- Event ids are percent-escaped as one path segment with allowed set `alphanumerics + "-_.=~"` before use in `/me/events/{id}` (`MP:17-20`; comment: Graph ids can contain `/` and `+`).
- Calendar ids in `/me/calendars/{id}/...` are **not** escaped (`MP:157-158`, `MP:216`); the test passes `"cal/1+"` but never checks the URL path (`T-CAL:136`). Escape every id segment in Dart.

### 4.4 Cache semantics shared by both providers

- One day-bounded cache: first sync of each local day is a full window download; later syncs the same day are incremental.
- The cache is the base for incremental sync only. **No code path serves cached events when the network call fails**: `events()` always syncs first and throws on failure (`GP:85-105`, `MP:127-145`), and `AppModel` then keeps whatever was last in memory (`AM:288-290`, `AM:303-308`). A cold start while offline therefore shows no remote events even though a file cache exists.
- Date rollover and time-zone changes are only handled by the local-day-string comparison (`CP:37`). A device time-zone change in mid-day does not invalidate the cache until the local date string changes.
- Staleness guard: after an async load, results are dropped if the active source changed meanwhile (`AM:305`). A new reload cancels the previous reload task (`AM:268`), but cancellation is only checked once, after the calendar-list call (`AM:278`).

### 4.5 Recurrence, cancelled, deleted

| Case | Google | Microsoft |
|---|---|---|
| Recurring series | Server expands (`singleEvents=true`); each instance is a normal event with its own id | `calendarView` expands to occurrences; each has its own id |
| Cancelled / deleted | `status == "cancelled"` removes it (`GP:135`) | `@removed` or `isCancelled == true` removes it (`MP:173`) |
| Declined, tentative, free/busy, transparency | Not read (fields not requested) | Not read |
| Events without start or end | Skipped (`GP:145`) | Skipped (`MP:191`) |

---

## 5. Mapping provider payloads to `Event`

### 5.1 Google (`GP:144-154`)

| Field | Rule |
|---|---|
| `id` | composite, see 4.2 |
| `title` | `summary`, else the literal `Untitled` |
| Timed | `start.dateTime` / `end.dateTime`, ISO-8601 with offset, parsed by `ISO8601DateFormatter()` (default options: **no fractional seconds**, so such a value would fail and the event be dropped). Stored as an absolute instant. `start.timeZone` is ignored |
| All-day | `isAllDay = (start.date != nil)`. `start.date` / `end.date` parsed with `yyyy-MM-dd`, `en_US_POSIX` locale and **the device time zone** (no zone set on the formatter), so each becomes **local midnight** of that date. The end date stays Google's exclusive end (e.g. `2026-10-24` to `2026-10-25` for a one-day event) |
| Location | `location`; empty string means none (`GP:151`; test `T-CAL:53`) |
| Notes | `description` or `""` (raw, may contain HTML; not stripped) |
| Dropped | `attendees`, `organizer`, `creator`, `recurrence`, `recurringEventId`, `colorId`, `conferenceData`, `htmlLink`, `etag`, `reminders`, `transparency`, `visibility`, `summary` of free/busy-only calendars (these arrive without `summary`, so they show `Untitled`) |

### 5.2 Microsoft (`MP:182-197`)

| Field | Rule |
|---|---|
| `id` | `ms:<eventId>` |
| `title` | `subject`, else `Untitled` |
| Date-times | `start.dateTime` / `end.dateTime`. Graph returns e.g. `2026-10-24T17:00:00.0000000` with no offset, in the zone named by the `Prefer` header (UTC). Swift cuts at the first `.`, parses `yyyy-MM-dd'T'HH:mm:ss` with a **GMT** formatter (`MP:183-190`), so the result is a UTC instant. Test: `16:00:00.0000000` equals `2026-10-24T16:00:00Z` (`T-CAL:113`) |
| All-day | `isAllDay = raw.isAllDay ?? false`, but **the start and end are still parsed as UTC instants** (`MP:192`). Unlike Google, Swift does not re-anchor them to local midnight, so an all-day Graph event is `00:00Z` of its date, which falls on the previous local day for users west of UTC. Whether Graph shifts all-day times when asked for UTC is not verified in the repo. Treat as a Swift gap, not a rule. Graph's end for all-day events is the next midnight (exclusive) |
| Location | `location.displayName`; empty means none |
| Notes | `bodyPreview` (**plain text, truncated by Graph to 255 chars**), else `""` (`MP:194`) |
| Dropped | `body` (full), `attendees`, `organizer`, `recurrence`, `seriesMasterId`, `showAs`, `responseStatus`, `onlineMeeting`, `categories`, `sensitivity`, `locations`, `location.address` / coordinates, `webLink`, `changeKey`/`@odata.etag` |

### 5.3 Time-zone and UTC summary

- Timed events: Swift keeps an absolute instant; display zone is applied outside the data layer.
- All-day (Google): local-midnight start, exclusive local-midnight end.
- All-day (Microsoft): UTC-midnight instants (inconsistent with Google).
- Window boundaries are computed in the device calendar, then sent to providers as UTC instants.
- Swift never reads the user's provider-side time-zone setting and never sends a `timeZone` for Google writes.

---

## 6. Write-back

All writes happen on the active provider; the model does not check `isWritable` before calling (`AM:557-583`), so a write to a read-only calendar is rejected by the provider and arrives as a `BearerHTTP.Status` error.

### 6.1 Google (`GP:156-185`)

Create and update share one body:

```json
{ "summary": "<title>", "location": "<address or empty string>", "description": "<notes>",
  "start": { "dateTime": "<ISO8601 UTC>" } | { "date": "yyyy-MM-dd" },
  "end":   { "dateTime": "<ISO8601 UTC>" } | { "date": "yyyy-MM-dd" } }
```

| Aspect | Behavior | Cite |
|---|---|---|
| Create | `POST /calendars/{calId}/events` when the event id lacks the `google:` prefix | `GP:169-171` |
| Update | `PATCH /calendars/{calId}/events/{eventId}` when the id has the `google:` prefix. `calId` is taken from `event.calendar.id`, so **moving an event to another calendar is not supported**: the PATCH goes to the new calendar with the old event id | `GP:157`, `GP:169-170` |
| Timed payload | `dateTime` from `ISO8601DateFormatter` in UTC (`...Z`). **No `timeZone` field** | `GP:165-166` |
| All-day payload | `date` = `yyyy-MM-dd` from `event.start` and `event.end` using the device zone. The end is written as given, so the model must already hold the exclusive end | `GP:161-163` |
| Switching all-day and timed on update | The body sends only one of `date` / `dateTime`. Swift does not null the other key | `GP:160-167` |
| Recurring | An instance id patches that single occurrence (an exception). No series-level edit exists | |
| Response | Parsed with `parse` and written into the cache (only if the calendar already has a cache entry); returns `google:<calId>:<id>` | `GP:172-174` |
| Conflicts | No `etag`, no `If-Match`, no `sendUpdates`, no 412/409 handling. Last write wins | |
| Delete | `DELETE /calendars/{calId}/events/{eventId}`; **410 and 404 are treated as success**; the cache item is removed | `GP:177-185` |
| Errors | 401 becomes `needsReauth`; everything else propagates as `Status` | `GP:62-67` |

### 6.2 Microsoft (`MP:199-229`)

```json
{ "subject": "<title>", "isAllDay": <bool>,
  "start": { "dateTime": "yyyy-MM-ddTHH:mm:ss (UTC)", "timeZone": "UTC" },
  "end":   { "dateTime": "yyyy-MM-ddTHH:mm:ss (UTC)", "timeZone": "UTC" },
  "location": { "displayName": "<address or empty string>" },
  "body": { "contentType": "text", "content": "<notes>" } }
```

| Aspect | Behavior | Cite |
|---|---|---|
| Create | `POST /me/calendars/{calId}/events` | `MP:216` |
| Update | `PATCH /me/events/{eventId}` (id escaped as a path segment) when the id has the `ms:` prefix. As in Google, no calendar move | `MP:211-214`, `MP:17-20` |
| Headers | `Prefer: outlook.timezone="UTC"` on create/update so the response comes back in UTC (not on delete) | `MP:108` |
| Date-times | Formatted as UTC with a GMT formatter regardless of `isAllDay` (`MP:201-207`). **For all-day events this sends the event's start instant, not a date at midnight in the stated zone.** Graph documents that an all-day event's start and end must be midnight in the given time zone, so a non-UTC user's all-day write is suspect. Unverified against a live tenant; treat as a Swift bug to avoid, not a rule |
| Notes on update | Sends `body.content = event.notes`, and `event.notes` was read from `bodyPreview` (truncated plain text). **Editing an event can overwrite a long or HTML body with its 255-char preview.** Swift data-loss bug; do not copy | `MP:194`, `MP:209` |
| Location on update | Replaces the whole `location` with `{displayName}`, dropping address and coordinates | `MP:208` |
| Response | Parsed and cached under the calendar id if that entry exists; returns `ms:<id>` | `MP:218-220` |
| Conflicts | No ETag, no `If-Match`. Last write wins | |
| Delete | `DELETE /me/events/{eventId}`; **404 is success** (410 is not special-cased); the id is removed from every cached calendar | `MP:223-229` |
| Errors | 401 becomes `needsReauth` for create/update; delete uses the raw helper and a 401 would propagate as `Status` (no `needsReauth` mapping on delete) | `MP:106-112`, `MP:225` |

### 6.3 Model-level write flow (`AM:557-600`)

- **Save**: not optimistic. After the provider returns the new id, the per-event travel override (app-local) is set or cleared under that id (`AM:576`), then an event reload runs (`AM:577`; incremental, so the saved item is already patched into the cache). Failure: `needsReauth` handling plus a warn-level notice (`AM:578-581`). If no provider is ready, nothing is saved and a warn notice asks for a calendar choice (`AM:569-572`).
- **Delete**: optimistic. The event is removed from memory first (`AM:592`), then the provider call, then a reload. On failure: re-auth handling, a notice, and a reload that restores the event (`AM:593-598`).
- There is no write queue, outbox or offline retry for provider calendars. (The outbox in `LS:23` is for NMD group events only.) A write while offline fails immediately.
- The app-local travel override survives edits only because Google and Microsoft PATCH keep the same event id. It would orphan on a calendar move or a delete-and-recreate.

---

## 7. Error handling, retries, rate limits, offline

### 7.1 Classification (`AM:310-321`)

| Error | Result |
|---|---|
| `needsReauth` | `connected(email)` becomes `expired(email)` for that provider. Nothing is cleared |
| `URLError`, `BearerHTTP.Status` (any non-2xx other than the 401 mapping), or any `CalendarAuthError` | Info-level notice, "last loaded events are still shown". No state change |
| Anything else | Ignored silently |

Notes:

- Google maps **every** token-refresh failure to `needsReauth` (`GP:57-59`), so being offline during refresh looks like an expired session. Microsoft only does that for `interactionRequired` (`MP:97-99`). **Do not copy the Google quirk**; distinguish network errors from `invalid_grant`-type errors.
- 403 (insufficient scope, quota, read-only calendar), 404 and 409 are not distinguished from 5xx.
- `BearerHTTP.Status` is not a `LocalizedError`, so save/delete failure notices that show `error.localizedDescription` (`AM:580`, `AM:596`) display a generic system string, not the provider's message. The body is available in `Status.body` but is not parsed.

### 7.2 Retries and rate limits

- **None.** No retry, no exponential backoff, no `Retry-After`, no 429 or 5xx handling, no per-host throttling, no `Idempotency-Key` for provider calls (`CP:99-123`).
- Request timeout 20 s (`CP:105`).
- Request volume per refresh: 1 calendar-list call plus at least 1 events call per tracked calendar (`AM:277`, `AM:303-304`); the first refresh of each day downloads the whole window (section 4.4).
- The only de-duplication of concurrent loads is cancelling the previous reload task (`AM:268`) and ignoring stale source results (`AM:305`).

### 7.3 Offline

- No reachability check. Offline simply produces `URLError` and the info notice; in-memory events are kept (`AM:288-290`).
- No offline cold-start read from the disk cache (section 4.4).
- No offline write queue for provider calendars (section 6.3).

---

## 8. Refresh triggers and background cadence

### 8.1 Triggers that run a calendar refresh

`AppModel.refresh()` = silent account restore for both providers, then `reloadCalendars()` (list, then events), in parallel with a group sync (`AM:127-140`). Callers, expressed as neutral events:

| Event | Effect | Cite |
|---|---|---|
| App launch / returns to foreground / user pulls to refresh | `refresh()` (documented in the comment; the call sites are in UI code that was not read) | `AM:126` |
| A voice-assistant "next stop" shortcut runs | `refresh()` before answering | `NSI:17` |
| OS background wake | `backgroundRefresh()` (below) | `AM:455-461` |
| User grants Apple calendar access | `refresh()` | `AM:246` |
| Successful provider sign-in | `reloadCalendars()` | `AM:333` |
| Provider sign-out of the active source | `reloadCalendars()` | `AM:356` |
| Active source changes | `reloadCalendars()` | `AM:25-27` |
| Primary or extra calendar selection changes | events reload only | `AM:16-17`, `AM:296-301` |
| After a successful save or delete (and after a failed delete) | events reload only | `AM:577`, `AM:594`, `AM:597` |

There is no timer-based polling in the foreground.

### 8.2 Background refresh (iOS `BGAppRefreshTask`)

- Task identifier `com.fenna.NavigateMyDay.refresh`, whitelisted in `BGTaskSchedulerPermittedIdentifiers` and `UIBackgroundModes = fetch` (`AM:451`, `IP:5-8`, `IP:93-96`).
- Registered with `.backgroundTask(.appRefresh(id))` calling `AppModel.shared.backgroundRefresh()` (`APP:27-29`).
- `backgroundRefresh()`: `refresh()`, travel-time estimates, leave reminders, widget snapshot, then `scheduleBackgroundRefresh()` (`AM:455-461`). Only the first step is calendar sync; the rest are travel and notification features outside this PR.
- Cadence `nextWake(leaveTimes, now)` (`AM:472-476`): with no future leave time, `now + 60 min`. Otherwise `max(now + 15 min, min(nextLeave - 20 min, now + 60 min))`. iOS decides the real time; 15 min is the floor Swift asks for.
- Tests: `T-BG:8-24` (section 9).
- The initial `scheduleBackgroundRefresh()` call site is not in the files read (the only callers found are inside `backgroundRefresh`, `AM:460`); it presumably runs from app-lifecycle code in UI. Unverified.
- Apple EventKit has push-style change notifications (`EKEventStoreChanged`, `AP:28-33`), so no polling there. Google and Microsoft have no push in Swift.

### 8.3 Flutter state

Nothing exists: no background plugin (`pubspec.yaml:44-46`, listing only `intl`, `dio`, `flutter_secure_storage` among relevant deps), no `UIBackgroundModes`, no WorkManager, and `docs/app-map.md:118` records "Background / notifications / location: none implemented on either platform". Whether background sync is in this PR is a PRODUCT DECISION (section 10).

---

## 9. Swift tests worth porting

`T-CAL` uses a `URLProtocol` fake that serves canned JSON for `googleapis.com` and `graph.microsoft.com` and records the requested URLs (`T-CAL:6-25`). The Flutter equivalent is a fake dio `HttpClientAdapter` (the existing `createNmdDio` already accepts one, `lib/data/http/nmd_dio.dart:123`).

| Swift test | Asserts | Cite |
|---|---|---|
| `googleParsesTimedAndAllDayEvents` | Timed event with `-07:00` offset: title, location, `isAllDay == false`, duration 3600 s. All-day event with `date` start `2026-10-24` and end `2026-10-25`: `isAllDay == true`, empty `location` becomes nil | `T-CAL:39-54` |
| `googlePagesThenUsesSyncTokenAndHandlesDeletes` | Full sync follows `nextPageToken` (2 pages), stores `nextSyncToken` from the last page, keys `{a,b}`; the first URL contains the calendar id (`me@gmail.com`) and `timeMin`. Incremental call sends `syncToken=sync-1`, gets `a` as `cancelled` plus `nextSyncToken=sync-2`, so keys become `{b}`; the incremental URL has **no** `timeMin` | `T-CAL:56-81` |
| `googleExpiredSyncTokenStartsOver` | A 410 on a request carrying `syncToken` triggers a fresh request without it; result token is `fresh` | `T-CAL:83-94` |
| `googleUnauthorizedAsksForReauth` | 401 throws `CalendarAuthError` (re-auth) | `T-CAL:96-102` |
| `microsoftParsesUTCTimesAndLocation` | `16:00:00.0000000` with `Prefer` UTC equals `2026-10-24T16:00:00Z`; `location.displayName` becomes address; `bodyPreview` becomes notes | `T-CAL:106-116` |
| `microsoftFollowsNextLinksThenDeltaLink` | Delta follows `@odata.nextLink`; an item added on page 1 and `@removed` on page 2 is absent; the first token is the `deltaLink` (`d1`); the first URL has `startDateTime`; a second call with the stored token returns only `@removed` for `x`, so the cache becomes empty and the token is `d2`. Calendar id `cal/1+` is used (note: the path is never asserted) | `T-CAL:118-144` |
| `noLeaveTimeWakesInAnHour` | `nextWake([])` is `now + 3600 s` | `T-BG:8-10` |
| `wakesTwentyMinutesBeforeLeaving` | leave at `+50 min` gives `leave - 20 min` | `T-BG:12-15` |
| `neverSoonerThanFifteenMinutes` | leave at `+10 min` gives `now + 15 min` | `T-BG:17-19` |
| `capsAtAnHourAndIgnoresPastTimes` | past leave ignored; leave at `+5 h` gives `now + 60 min` | `T-BG:21-24` |
| `launchDoesNotWipeTheChosenCalendar` | A saved Google choice survives launch before the calendar list loads | `T-SET:14-26` |
| `oldSingleChoiceIsMigratedToItsSource` | Legacy single choice becomes `choices[source]` | `T-SET:32-36` |

The last two overlap with Flutter's existing `pruneCalendarChoice` rules (`lib/data/calendars/calendar_catalog.dart:20-55`); port only the "do not wipe on empty catalog" idea, which Flutter already has (`calendar_catalog.dart:34`). `T-BG` is only relevant if background sync is in scope.

### Cases Swift never tests (add them)

- Microsoft: 410 and 400 with a stored token resync, `isCancelled == true` removal, 401 mapping, daily token reset, write payloads, all-day date handling, id escaping.
- Google: write payloads (timed, all-day), delete treating 404/410 as success, daily reset dropping cached items, calendar id with `#` or `@` in the path, offline refresh not being classified as `needsReauth`.
- All-day events on both providers for a non-UTC device zone (the Swift Microsoft path would fail this).
- A failing calendar among several (all-or-nothing vs partial).

---

## 10. Gap table: Swift vs Flutter today vs needed

Tags: `CONFLICT` (contradicts a decision, existing behavior or a platform rule), `PRODUCT DECISION` (Swift leaves it undecided or Marcus must choose), `OK` (nothing to do), `NEW` (missing in Flutter, no conflict). Flutter citations are the current state on this branch.

### 10.1 Items that conflict

| # | Swift behavior | Flutter current state | Needed in Flutter | Tag |
|---|---|---|---|---|
| C1 | Shared helper `BearerHTTP`: only `Authorization: Bearer` (+`Prefer` for Graph) (`CP:99-123`) | `createNmdDio` always adds `X-Device-Id` (`lib/data/http/nmd_dio.dart:170-190`) and an `Idempotency-Key` on writes (`:225-244`), and its auth/restore interceptors are keyed to NMD group tokens (`:193-223`, `:246-327`). Using it for Google or Graph would send the install's device id and NMD-specific headers to third parties | D-b says "existing dio setup". Reuse the **pieces** (`RetryPolicy` `:36-103`, `SingleFlight` `lib/data/http/single_flight.dart`, timeouts `:124-125`, `adapter` injection `:123`) in a **separate** `Dio` per provider with a bearer interceptor fed by the plugin token. Never reuse `createNmdDio` instances for these hosts | CONFLICT |
| C2 | Provider writes use PATCH and POST; failures are one-shot | `RetryPolicy.isRetryable` excludes POST and PATCH (`nmd_dio.dart:57-62`) | Fine for creates (avoids duplicate events). PATCH is safe to retry in practice for these two APIs but the policy would refuse it; decide per call via `extra` flag | PRODUCT DECISION |
| C3 | `events(in:)`, `save`, `delete` are `async throws` (`CP:10-13`) | `EventsRepository` is synchronous, in-memory, returns `List`/`bool` (`lib/data/events/events_repository.dart:7-19`; its comment says "provider-backed implementations come later", `:4-5`). The notifier calls it synchronously (`lib/features/events/providers/events_provider.dart:253-271`) | New async, `Result<T, AppFailure>`-returning provider API (project rule: `lib/data/result.dart`, `lib/data/groups/app_failure.dart`). The existing interface cannot host a network implementation without changing its callers | CONFLICT |
| C4 | Window `[today 00:00, today + 30 days)`, i.e. the last included instant is the end of day +29 (`CP:35`) | Events screen shows `[today 00:00, today + 31 days 00:00)`, through the end of day +30 (`events_provider.dart:87-105`) | Fetch with end = local `today + 31 days 00:00`, so day +30 is not empty. Keep the overlap filter | CONFLICT |
| C5 | Swift identity: bundle `com.fenna.NavigateMyDay` (`PBX:522`); Google URL scheme and `GIDClientID` for that app (`IP:28`, `IP:46-47`); MS redirect `msauth.com.fenna.NavigateMyDay://auth` (`MP:36`, `IP:35-38`) | Flutter iOS bundle is `tech.fenna.NavigateMyDay`, Android `tech.fenna.navigatemyday` (`docs/app-map.md:112`). `docs/integrations/google.md:19` records the **same** Google iOS client ID for the Flutter app; `microsoft.md:17` records the Flutter MS redirects as "to register (not confirmed)". `ios/Runner/Info.plist` has no URL types and `AndroidManifest.xml:26-29` has only MAIN/LAUNCHER | The Google iOS OAuth client is bound to a bundle ID in Cloud Console, so it must be confirmed it lists `tech.fenna.NavigateMyDay`, and an Android client (package + SHA-1) must exist. Entra needs `msauth.tech.fenna.NavigateMyDay://auth` (iOS) and the Android redirect with the signature hash. Release builds currently sign with the debug key (`docs/app-map.md:114`), which fixes which hash and SHA-1 are valid. Registration and signing changes need Marcus's approval (AGENTS.md hard rules) | CONFLICT (blocker) |
| C6 | Swift decides Apple vs Google vs Microsoft per source; Apple uses EventKit (`AP`) | `CalendarSource.platformDefault(iOS)` is `apple` (`lib/data/calendars/models/calendar_source.dart:15-17`, `app_settings.dart:71`) and no Apple provider exists in Flutter | With only Google and Microsoft built, a fresh iOS install defaults to a source with no data. Either Apple is in scope for this PR, or the default / empty state needs a decision | PRODUCT DECISION |

### 10.2 Everything else

| # | Swift behavior | Flutter current | Needed | Tag |
|---|---|---|---|---|
| 1 | Protocol with `calendars / events / save / delete` (`CP:5-14`) | `CalendarCatalog.load()` returns calendars for all sources, never throws (`calendar_catalog.dart:14-18`); `EmptyCalendarCatalog` outside demo (`empty_calendar_catalog.dart:9-15`, `calendar_catalog_provider.dart:12-26`) | Per-source calendar repository plus event repository; catalog adapter calls the list endpoints. `Result` for every call | NEW |
| 2 | Account operations `restore / signIn / signOut / email` outside the protocol (`GP:19-50`, `MP:55-87`) | No account state or auth code; `AppEnv.hasGoogleCredentials` / `hasMicrosoftCredentials` only test for non-empty IDs (`lib/core/config/app_env.dart:70-73`) | Account service per provider returning a typed state (`disconnected / connected(label) / expired(label)`) and exposing `restore`, `signIn`, `signOut` as `Result`. State must survive restarts | NEW |
| 3 | Google scopes `calendar.events`, `calendar.calendarlist.readonly` (`GP:14-15`) | None requested (`docs/integrations/google.md:27-34`); consent screen status unknown (`google.md:23-25`) | Request the same two scopes (D-a needs write). Both are sensitive scopes, so production use needs consent-screen verification (state unknown). Record the scopes in `docs/integrations/google.md` | PRODUCT DECISION |
| 4 | Google scopes granted separately by the user; Swift re-requests missing ones (`GP:31-35`) | `google_sign_in` not a dependency (`pubspec.yaml:44-46`) | After sign-in, verify the granted scopes include both; if not, request the missing ones; if still missing, treat as `needsReauth`/not connected (Swift does not re-check after `addScopes`) | NEW |
| 5 | MS scopes `User.Read`, `Calendars.ReadWrite` (`MP:14`) | None (`microsoft.md:26-33`); admin-consent and `offline_access` open | Same two scopes. Some tenants require admin consent (`microsoft.md:22`); surface as a distinct failure | NEW |
| 6 | Authority `common`, empty tenant falls back to `common` (`MP:24-27`) | `MSAL_TENANT_ID` declared, never read, default `''` (`app_env.dart:60-63`) | Treat empty as `common` (D-e). Note `msal_auth` needs the authority string explicitly | OK once wired |
| 7 | MS broker off (`MP:33`); MSAL keychain group = bundle ID so no extra entitlement (`MP:38-39`) | n/a | Confirm `msal_auth`'s iOS options allow the same; otherwise Keychain Sharing is needed, which is an entitlements/signing change needing approval | PRODUCT DECISION |
| 8 | Persist MS account id at Keychain key `nmd.msal.accountID` (`MP:21`) | `SecureStore` interface (`lib/data/storage/secure_store.dart:20-29`), key naming follows `nmd.deviceID` (`lib/data/storage/device_id_store.dart:14`) | Store whatever account identifier `msal_auth` returns under `nmd.msal.accountID` via `SecureStore`. Google: the plugin owns the session; persist nothing but a display label if needed | NEW |
| 9 | Silent restore on every refresh while not connected (`AM:260-263`) | none | `restore()` at startup and on foreground; errors mean signed out, not a crash | NEW |
| 10 | Any Google refresh failure is `needsReauth` (`GP:57-59`) | n/a | Separate network failure (`AppFailure.offline`/`timeout`) from auth failure (`AppFailure.unauthorized`). Do not copy the quirk | NEW |
| 11 | 401 means `needsReauth` immediately (`GP:63-67`, `MP:109-111`) | NMD dio restores once on 401 (`nmd_dio.dart:279-326`) | Better: on 401, force-refresh the token once and retry once, then `Unauthorized`. The plugin call is the "restore" | NEW |
| 12 | Sign-out revokes at Google (`GP:46`), removes the MSAL account (`MP:83`), clears cache | n/a | Same, plus clear the event cache and sync tokens | NEW |
| 13 | Single account per provider, one active source (`AM:25`, `AM:252-258`) | One `activeSource`, per-source `choicesBySource` (`app_settings.dart:39-44`) | Keep single account per provider. Multi-account is not decided in D-a to D-e | PRODUCT DECISION |
| 14 | Calendar list: Google fields and mapping (`GP:72-82`), MS fields and mapping (`MP:117-124`) | `CalendarInfo { id, name, accountLabel, colorValue (ARGB int), isWritable }` (`lib/data/calendars/models/calendar_info.dart:10-24`) | Map as in Swift: Google `name = summaryOverride ?? summary ?? id`, writable = `owner`/`writer`; MS writable = `canEdit ?? true`. Color hex to ARGB `0xFF......`, fallback `0xFF6A6F63`. `accountLabel` = email / UPN. **Add paging**: Google `pageToken`, Graph `@odata.nextLink`. Sort both by name (Swift sorts Google only) | NEW |
| 15 | Calendar ids prefixed `google:` / `ms:` (`GP:79`, `MP:122`); event ids `google:<cal>:<event>`, `ms:<event>` (`GP:101`, `MP:143`) | `CalendarInfo.id` is "Provider calendar id; stable across launches" (`calendar_info.dart:12-13`); `CalendarEvent.id` is a `String` (`lib/data/events/models/calendar_event.dart:32`). `docs/integrations/google.md:45` and `microsoft.md:42` already plan these formats | Adopt the same formats. Percent-encode every id as a path segment. For MS, also keep the calendar id in the app's event model (Swift derives it only from `event.calendar`) | PRODUCT DECISION (low risk, recommend Swift formats) |
| 16 | Only tracked calendars (`primary + extras`) are fetched (`AM:176`) | `CalendarChoice { primaryId, extraIds }`, empty `primaryId` = none (`calendar_choice.dart:15-24`) | Same. No tracked calendars means no event requests | OK |
| 17 | Missing primary becomes nil, extras dropped (`AM:281-285`) | `pruneCalendarChoice`: missing primary falls back to first writable, never wipes on empty catalog (`calendar_catalog.dart:30-55`) | Flutter's rule is a decided rule (S-R29); keep it. Not a gap | OK |
| 18 | Google events fetch parameters (section 4.2) | none | Implement exactly: `singleEvents=true`, `maxResults=250`, the `fields` mask, `timeMin/timeMax` on full sync only, `syncToken` on incremental only, paging, store last-page `nextSyncToken` | NEW |
| 19 | MS delta fetch (section 4.3) | none | Implement exactly, including `Prefer: outlook.timezone="UTC", odata.maxpagesize=200` on every request, follow `nextLink`, store `deltaLink`, 410 or 400-with-token resync, `@removed` / `isCancelled` removal | NEW |
| 20 | Daily reset of tokens and items (`GP:111`, `MP:151`) | none; no event cache. The drift database holds only settings and saved places (`lib/data/db/app_settings_table.dart`, `lib/data/db/saved_places_table.dart`) | Cache store (new drift table or file) keyed `(source, calendarId)` with `token`, `day`, items. Cleared on sign-out | NEW |
| 21 | Cache is never read when the network fails (`GP:85-105`) | n/a | Whether the Flutter app shows cached events offline, especially on cold start, is undecided | PRODUCT DECISION |
| 22 | All-or-nothing across tracked calendars (`GP:87-96`, `MP:130-138`) | n/a | Whether one failing calendar blocks the others is undecided. Partial results are an option; they need per-calendar failure reporting | PRODUCT DECISION |
| 23 | 410 and 400 resync recursion with no cap (`GP:127-129`, `MP:166-167`) | n/a | Allow at most one full resync per calendar per refresh, then fail with `AppFailure.gone` | NEW |
| 24 | Timed times as absolute instants (`GP:149`, `MP:183-190`) | `CalendarEvent` requires UTC for timed events (asserts at `calendar_event.dart:23-26`) | Convert with `DateTime.parse(...).toUtc()`. Graph strings have 7 fractional digits and **no offset**: Dart would read them as local time, so append `Z` (or cut the fraction and use `DateTime.utc`) as Swift does | NEW |
| 25 | Google all-day: local-midnight start and exclusive end (`GP:147-150`) | `CalendarEvent` all-day = local 00:00 start and exclusive end, non-UTC (`calendar_event.dart:12-15`, asserts `:27-30`); AGENTS.md rule on Google's exclusive end | Build `DateTime(y, m, d)` from the date strings (not `DateTime.parse(...).toLocal()` of a UTC value) | OK |
| 26 | Microsoft all-day parsed as UTC instants, not local midnight (`MP:192`) | model requires local dates for all-day | Use the **date part** of the Graph `dateTime` as a local calendar date (and the end date, exclusive), per the AGENTS.md rule. Verify against a live account that Graph returns midnight for all-day in the requested zone | PRODUCT DECISION to confirm (verify on device) |
| 27 | Notes: Google `description`, MS `bodyPreview` read; both written back (`GP:153,159`, `MP:194,209`) | `CalendarEvent` has no notes field (`calendar_event.dart:31-44`) | Either add `notes` to the model, or **omit** `description` / `body` from update payloads so a Flutter edit cannot wipe existing notes. Do not copy the MS `bodyPreview`-written-as-body bug | PRODUCT DECISION |
| 28 | `location` read and written as plain text (`GP:151,159`, `MP:193,208`) | `CalendarEvent.location` (`calendar_event.dart:34`) | Map directly. Empty means none | OK |
| 29 | `Untitled` fallback title (`GP:152`, `MP:195`) | none | A user-facing string, so l10n rather than a hard-coded literal | NEW |
| 30 | Write payloads (Google section 6.1, MS section 6.2) | none | Implement per D-a. Timed: Google `dateTime` UTC `Z`, MS `dateTime` UTC `yyyy-MM-ddTHH:mm:ss` with `timeZone: "UTC"`. All-day: Google `date`; **MS `dateTime` = `<date>T00:00:00` with `timeZone: "UTC"`, `isAllDay: true`, end exclusive** (differs from Swift) | NEW |
| 31 | Update never changes calendar (`GP:157`, `MP:211-216`) | `CalendarEvent.calendarId` mutable by editor destinations (`events_provider.dart:286-300`) | Block or implement a move (delete + create, or Graph/Google move endpoints); Swift does neither | PRODUCT DECISION |
| 32 | Edits on recurring instances patch that single occurrence only (no series scope) | none | Decide: occurrence-only (Swift) vs offering series edit | PRODUCT DECISION |
| 33 | Switching all-day and timed on PATCH sends only one of `date` / `dateTime` (`GP:160-167`) | The editor derives all-day only from the existing event (`lib/features/events/widgets/event_editor_sheet.dart:106`) | If all-day is ever toggled on an existing event, the Google body must null the other key (`dateTime: null` / `date: null`); not in Swift | NEW |
| 34 | No `isWritable` check in the model before writing (`AM:557-583`) | Delete is blocked for non-writable events (`events_provider.dart:255-259`) | Keep Flutter's guard; additionally map 403 to `AppFailure.forbidden` | OK |
| 35 | Delete treats Google 404/410 and MS 404 as success (`GP:182`, `MP:226`) | none | Same. Also treat MS 410 as success for symmetry (Swift does not) | NEW |
| 36 | Optimistic delete, non-optimistic save, reload after each (`AM:557-600`) | Repository is sync; the notifier mutates and reloads (`events_provider.dart:253-271`) | Same pattern is possible; rollback on failure needs an `Err` path the current notifier lacks | PRODUCT DECISION (UI behavior; data layer must return `Result`) |
| 37 | Per-event travel override stored locally keyed by event id (`SS:111-120`, `AM:576`) | `CalendarEvent.travelModeOverride` field exists (`calendar_event.dart:43`); no persistence for provider events | A small table keyed by composite event id. If ids change (calendar move) the override orphans | NEW |
| 38 | Error classes: `needsReauth`, `signedOut`, `notConfigured`, `request` (`CP:16-30`) | `AppFailure` sealed class (`lib/data/groups/app_failure.dart:6-100`): `unauthorized`, `forbidden`, `notFound`, `conflict`, `gone`, `badRequest`, `server`, `offline`, `timeout`, `invalidResponse`, `storage`, `unknown` | Map: `needsReauth` to `unauthorized`; `signedOut` and `notConfigured` have no equivalent (no `AppFailure.notSignedIn`/`notConfigured`), so a new failure kind or a state outside `AppFailure` is required | NEW |
| 39 | 429/5xx not retried (`CP:99-123`) | `RetryPolicy` retries GET/HEAD/PUT/DELETE on 429/502/503/504 and connection errors with jittered backoff and `Retry-After` (`nmd_dio.dart:36-103`) | Better than Swift; reuse for reads. Google also signals quotas with HTTP 403 (`rateLimitExceeded`), which `RetryPolicy` does not retry. Not in Swift | PRODUCT DECISION |
| 40 | Cancellation of sign-in detected by NSError codes (`AM:335-337`) | plugin-specific | Map `google_sign_in` and `msal_auth` cancel exceptions to a non-error result | NEW |
| 41 | Foreground refresh triggers (section 8.1) | No refresh trigger beyond the notifier reload | Define: launch/foreground, pull to refresh, after sign-in/out, source change, selection change, after writes | NEW |
| 42 | iOS `BGAppRefreshTask`, 15 to 60 min cadence tied to travel and reminders (`AM:451-476`, `IP:5-8`) | None on either platform (`docs/app-map.md:118`) | Whether background sync (iOS BGTask, Android WorkManager 15 min minimum) is in this PR is undecided. The Swift cadence depends on travel and reminders, which are separate features | PRODUCT DECISION |
| 43 | D-d: ID tokens not sent to backend | n/a | Do not port `idToken()` (`GP:40-43`, `MP:74-80`) or `GroupIdentity` use (`AM:609-612`). Groups stay on typed device name | OK |
| 44 | URL / redirect handling in app delegate (`APP:14-24`) | None (`docs/app-map.md:33`, `:115`) | Platform config the plugins need: iOS URL types for the reversed Google client ID and `msauth.<bundle>`, `LSApplicationQueriesSchemes` (`msauthv2`, `msauthv3`) (`IP:57-62`), Android redirect activity / `msal_config`. These are native config files, so the changes are owned by the integrator and gated by approval of registrations | NEW |
| 45 | Hex color fallback `#6A6F63` (`CP:91-96`) | `colorValue` is data, not a token (`calendar_info.dart:19-20`) | Keep the fallback as a data constant in the data layer | OK |

### 10.3 Platform notes (Swift evidence vs Flutter target)

- iOS Google: Swift needs `GIDClientID` + reversed-ID URL type (`IP:21-30`, `IP:46-47`). Flutter has `GOOGLE_IOS_CLIENT_ID` and `GOOGLE_WEB_CLIENT_ID` defines (`app_env.dart:25-33`). Swift never set a server client ID; the Android path will likely need the web client ID. Confirm with the `google_sign_in` version chosen. No ID token is required (D-d).
- iOS Microsoft: URL scheme `msauth.<bundle>` and `msauthv2`/`msauthv3` query schemes (`IP:31-40`, `IP:57-62`); broker off (`MP:33`).
- Android Microsoft: redirect is `msauth://<package>/<url-encoded base64 signature hash>` per signing key (`docs/integrations/microsoft.md:17`). Release is signed with the debug key today (`docs/app-map.md:114`), so debug and release share one hash until `android/key.properties` exists.
- Android Google: one OAuth client per signing SHA-1 (`docs/integrations/google.md:19-21`).
- Android manifest has `INTERNET` and a launcher activity only (`android/app/src/main/AndroidManifest.xml:2`, `:26-29`).

---

## Blockers before build (for the PM)

1. **C5** App identity and OAuth registrations: confirm the Google iOS client lists the `tech.fenna.NavigateMyDay` bundle; create the Google Android client (package + SHA-1) and the Entra iOS and Android redirects. All need Marcus's approval and interact with the debug-key release signing.
2. **C1** Decide the dio approach for third-party hosts (recommended: a separate `Dio` per provider that reuses `RetryPolicy` and `SingleFlight`, never `createNmdDio`).
3. **C3** New async `Result`-based events/calendars repository API; the current sync `EventsRepository` cannot be extended in place.
4. **C4** Fetch window end should be `today + 31 days 00:00`.
5. **C6** What the default source does on iOS when Apple EventKit is not built in this PR.
6. Product decisions the code leaves open: offline cold-start cache (#21), partial failure (#22), notes field (#27), calendar move on edit (#31), recurring-edit scope (#32), background sync in this PR (#42), multi-account (#13), consent-screen verification for the two Google scopes (#3), MS all-day mapping verification (#26).
