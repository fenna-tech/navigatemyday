# Calendar sync orchestration (project-specific)

No secrets in this file. How the data layer combines the three providers (`google.md`, `microsoft.md`, `apple-calendar.md`) into the events the app shows. Written for calendar-integration slice E1 (2026-11-15); not yet verified on a device.

Nothing here changes scopes or provider endpoints. The providers stay pure data sources; everything below lives in `lib/data/calendars/`.

## Pieces

| Piece | File | Job |
|---|---|---|
| `CalendarProvider` (x3) | `providers/calendar_provider.dart` | One provider's account, calendars and events. No cache, no Riverpod |
| `calendarProvidersProvider` | `calendar_providers_provider.dart` | The providers of this flavor and platform, by source |
| `CalendarAccounts` | `accounts/calendar_accounts.dart` | Connection state per source: restore, connect, disconnect |
| `CalendarSyncRepository` | `sync/calendar_sync_repository.dart` (+ `drift_calendar_sync_repository.dart`) | What the UI reads and writes: cached events, refresh, write-back |
| `CalendarCache` | `calendar_cache.dart` | On-device events and sync state (drift, schema v3). Holds no credentials |
| `ProviderCalendarCatalog` | `provider_calendar_catalog.dart` | Calendar lists of the connected providers |
| `EventKitPermissionService` | `../permissions/eventkit_permission_service.dart` | Calendar permission on iOS from EventKit |

## Flavors and wiring

- `demo`: `FakeCalendarProvider.demo` for the sources of the platform (signed in, sample calendars), `FakeCalendarCache`, `FakeCalendarSyncRepository` seeded from `buildSampleEvents` (the same "now" as the Events screen), `FakeCalendarCatalog`, `FakePermissionService`. The database is never opened.
- `dev` / `prod`: the real providers, `DriftCalendarCache`, `DriftCalendarSyncRepository`, `ProviderCalendarCatalog`.
- The real providers and the iOS EventKit permission service import plugins that a Riverpod generator input must not reach (`build.yaml`). They are therefore built by `calendarLiveOverrides()` (`calendar_live_overrides.dart`), which `main()` must put in the root `ProviderContainer` overrides (like `secureStoreProvider`). Without it dev and prod have no provider (every source `unavailable`), an empty catalog and the conservative "unknown" permissions.
- `calendarProvidersProvider`, `calendarCatalogProvider` and `permissionServiceProvider` are generated and pure (no plugin imports), so generated feature providers may import them. `calendarCacheProvider`, `calendarAccountsProvider` and `calendarSyncRepositoryProvider` are hand-written (the database provider reaches `drift_flutter`); a generator input must not import them either (see the comment in `build.yaml`).
- Apple Calendar exists on iOS only: off iOS its provider is absent and the source reads `unavailable`.

## Accounts (`CalendarAccounts`)

State: `Map<CalendarSource, AccountStatus>` with an entry for every source. `AccountStatus` is `source`, `connection`, `account` (label, no credentials), `lastFailure`.

| `CalendarConnection` | When |
|---|---|
| `unavailable` | No provider on this platform (Apple off iOS) |
| `notConfigured` | The provider has no client id in this build |
| `signedOut` | No account: signed out, or restore found none |
| `connecting` | Initial state of every configured, available source until its first `restoreAll()` completes (no "Connect" flash at startup; stays `connecting` if `restoreAll()` is never called, so `main.dart` must call it), and while an interactive sign-in runs |
| `connected` | An account is signed in. After an offline restore it may have no `account` yet |
| `needsReauth` | The session expired or was revoked, or a scope is missing. Cached events stay |
| `denied` | The OS refused calendar access (Apple) |

- `restoreAll()` (startup, and again on resume): silent, no UI. The first run asks every `connecting` source (a cancelled restore leaves it `signedOut`). Demo fakes follow the same rule. `Ok(account)` is `connected`, `Ok(null)` `signedOut`, `needsReauth`/`unauthorized` is `needsReauth`, Apple `forbidden` is `denied` (a `forbidden` from Google or Microsoft is `needsReauth`). A transient failure (offline, timeout, 5xx) with cached events on the device keeps the source `connected`, so offline launches keep working; without cached events it is `signedOut` with `lastFailure` set. Only `signedOut`, `denied` and account-less `connected` sources are asked again. Overlapping calls share one run.
- `connect(source)` (user gesture): `connecting`, then `connected` on success. A different account than before clears the cached events of that source. `cancelled` returns `Err(cancelled)` and restores the previous state exactly. Apple `forbidden` is `denied`. Any other failure keeps the previous state and records `lastFailure`. Overlapping calls share one sign-in.
- `disconnect(source)`: provider `signOut` (which revokes where possible), then `CalendarCache.clearSource`, then `signedOut`. If the provider cannot sign out nothing changes. If only the cache cannot be cleared the source is `signedOut` and `Err(storage)` is returned. Apple access cannot be revoked from the app: `restoreAll` connects it again while iOS access stays granted.
- `markNeedsReauth(source, failure)`: called by the sync repository; a `connected` source becomes `needsReauth` (other states are left alone).

## Sync (`CalendarSyncRepository`)

Reads never wait for the network: `watchEvents(source, calendarIds)` streams the cache (drift query stream) and emits again after every refresh, write and sign-out. It is not filtered by window or by connection. Titles are `''` when a provider has none (Apple used to answer `Untitled`; the UI shows its own placeholder).

`refresh(source, calendarIds, nowUtc:)` fills the cache.

- **Window**: local today 00:00 to local today + 31 days 00:00, as UTC (`calendarSyncWindow`). The end is exclusive. An event is kept when it starts inside the window or overlaps its start; an upsert outside the window is dropped, and on an incremental page it removes the cached copy (an event that moved out of the window).
- **Daily reset**: a stored sync token is sent only when the calendar's stored window equals today's window. A new local day (or a changed time zone or daylight-saving offset) gives a different window, so the token is dropped and the calendar is fetched in full; the cache then replaces that calendar's rows. Within a day every refresh is incremental.
- **Token expiry**: the provider refetches once when a token expires (Google 410; Graph 410, or 400 with a token). If it still answers `gone` for a stored token the repository starts that calendar over without the token once.
- **Per calendar**: calendars are fetched one after another, each applied to the cache in its own transaction. A failing calendar does not affect the others (partial failure): `SyncOutcome.failures` maps calendar id to failure, `anySucceeded` says whether any synced, and the cached events of a failing calendar stay as they were. A failure that would hit every calendar the same way (`needsReauth`, a missing scope, `signedOut`, `notConfigured`, `unauthorized`, `offline`) is assigned to the remaining calendars without calling the provider again.
- **Offline**: nothing is written to the cache, so what was synced last stays visible; the outcome carries `offline` and `lastSuccessAt` of the last good sync.
- **Single flight per source**: a refresh for calendars already being fetched joins the running one; a refresh for other calendars of the same source runs after it. Different sources run independently.
- **Re-authentication**: the first failure that is `needsReauth`, Google `forbidden` with `serverCode: insufficientPermissions`, or Microsoft `forbidden` with `serverCode: declined_scope` is passed to `CalendarAccounts.markNeedsReauth` (also when it comes from a write). `admin_consent_required` is not (connecting again cannot fix it); the UI shows it from `SyncOutcome.failures`.
- Retries and throttling (429/5xx with backoff, `Retry-After`) are the providers' job (`createProviderDio`); the repository does not retry.

### Writes

`createEvent(source, event)`, `updateEvent(event)`, `deleteEvent(event)`. The provider of an update or delete is the one the event id names (`google:`, `ms:`, `apple:`, `calendarSourceOfEventId`); a create names its source. Writes need the network (no queue); a failure leaves the cache untouched.

- Read-only: `Err(forbidden)` before any request (the event, or its cached copy, is not writable).
- Calendar move guard: if the cached copy's `calendarId` differs from the event's, `Err(badRequest)`. Events are never moved between calendars.
- Recurring events: only the single (expanded) occurrence is changed; series are never edited. Notes are never read or sent.
- Write-through: after the provider confirms, the saved event (with the provider's id and the calendar's name, color and writability) is put into the cache in one transaction; on an update whose returned id differs from the sent one (Apple recurring occurrences) the old row is removed in the same transaction and its travel mode override moves to the new row. A delete removes the row. A cache that cannot follow does not turn a confirmed write into a failure; the next refresh converges.
- `setTravelModeOverride(eventId, mode)` is local only: it never reaches a provider and survives refreshes and updates. `null` clears it.

## Catalog (`ProviderCalendarCatalog`)

`load()` asks every configured provider for its calendars; a source that fails or is not signed in maps to an empty list and does not fail the others. The result is always `Ok`, with an entry per provider of the platform. An empty list leaves a stored calendar choice untouched (`pruneCalendarChoice`). The catalog does not watch the accounts: the provider that shows calendars should `ref.watch(calendarAccountsProvider)` next to the catalog (or invalidate itself when the accounts change) so the lists are read again after a connect or disconnect.

## Permissions

On iOS (dev and prod) `EventKitPermissionService` answers the calendar status and request from EventKit: `fullAccess`, `writeOnly` (iOS 17 "add only", not enough to read), `denied` (refused or restricted), `notDetermined`. A failing channel is `notDetermined` (status) or `denied` (request), never granted. `onAppResumed` re-reads it and emits on `changes` when it differs. `openAppSettings` opens `app-settings:`. Location and notifications stay on the "unknown" service until their features ship. Other platforms keep the "unknown" service for everything.

## Verify on device

- Startup offline after a good sync: sources with cached events read `connected`; events show from the cache; a later `restoreAll` fills in the account.
- Change the device date by a day (or time zone): the next refresh sends no sync token and replaces the calendar's events.
- Revoke access at the provider, then refresh: the source becomes `needsReauth`, cached events stay, connecting again restores it.
- Write to a recurring Apple event: the cached row is replaced under the new occurrence id and keeps its travel mode.
- Switch to another Google or Microsoft account: the previous account's cached events are gone.
