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
| `CalendarCache` | `calendar_cache.dart` | On-device events, sync state and the account each source's cache belongs to (drift, schema v3: tables `cached_events`, `calendar_sync_states`, `calendar_cache_owners`). Holds no credentials |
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
| `needsReauth` | The session expired or was revoked, a scope is missing, or a silent restore did not finish within the restore deadline (15 s, `calendarRestoreTimeoutProvider`). Cached events stay |
| `denied` | The OS refused calendar access (Apple) |

- `restoreAll()` (startup, and again on resume): silent, no UI. A restore never overrides an interactive sign-in: if a `connect` is running when the restore's answer arrives, or has succeeded since the restore began, or a `disconnect` has started since, the answer is dropped (see "Races"). The first run asks every `connecting` source (a cancelled restore leaves it `signedOut`). Demo fakes follow the same rule. `Ok(account)` is `connected`, `Ok(null)` `signedOut`, `needsReauth`/`unauthorized` is `needsReauth`, Apple `forbidden` is `denied` (a `forbidden` from Google or Microsoft is `needsReauth`). A transient failure (offline, timeout, 5xx) with cached events on the device keeps the source `connected`, so offline launches keep working; without cached events it is `signedOut` with `lastFailure` set. A provider timeout or offline failure that the provider returns quickly keeps that mapping. A silent restore that has not finished within the restore deadline (15 s) becomes `needsReauth` with a `TimeoutFailure` and keeps the known account, even when events are cached. Only `signedOut`, `denied`, account-less `connected` and deadline `needsReauth` (`TimeoutFailure`) sources are asked again. Overlapping calls share one run.
- `connect(source)` (user gesture): `connecting`, then `connected` on success. A different account than the one the cache belongs to clears the cached events of that source (see "Account identity"). `cancelled` returns `Err(cancelled)` and restores the previous state exactly. Apple `forbidden` is `denied`. Any other failure keeps the previous state and records `lastFailure`. Overlapping calls share one sign-in.
- `disconnect(source)` always forgets the source on this device. It runs the provider `signOut` under a 15 s deadline (`calendarDisconnectTimeoutProvider`) and ignores its result: a remote failure or a timeout does not stop the disconnect, and the remote revoke is best effort (the grant may survive at the provider, see `google.md` and `microsoft.md`). Then `CalendarSyncRepository.forgetSource` (cache cleared and in-flight work invalidated, see "Races"), the disconnect marker is written (see "Disconnect marker and late answers"), and the source reads `signedOut`. It returns `Err(storage)` only when the cache could not be cleared; the source is `signedOut` in that case too. Apple access cannot be revoked from the app: `restoreAll` connects it again while iOS access stays granted.
- `markNeedsReauth(source, failure)`: called by the sync repository; a `connected` source becomes `needsReauth` (other states are left alone).

### Account identity (which account the cache belongs to)

The cache records the opaque provider account id it belongs to, one row per source (`calendar_cache_owners`: `source` primary key, `accountId`; `CalendarCache.ownerAccountId` / `setOwnerAccountId`; `clearSource` removes it). The marker is stored with the cache, not in the accounts state, so it survives a restart and an offline start where the state has no account. It sits in schema v3 (v3 had not shipped, so the v3 migration creates it; no v4).

On every restore or sign-in that yields an account (`CalendarAccounts._reconcileAccount`):
- marker equals the account id: nothing changes. This is also the case when the same account comes back after an offline start (the status had no `account`, the marker still names it), so the cache is kept;
- marker names another account: `forgetSource`, then the marker is set to the new id;
- no marker, but the source has synced events: treated as another account (`forgetSource`, then marker). Showing a stranger's events is worse than fetching again. This only happens if the marker could not be written earlier;
- no marker and no events: the marker is set.
If the cache cannot be read, nothing is compared and the state still follows; the next restore or connect tries again. If clearing fails the old marker stays, so the clear is retried. A restore that finds nobody (`Ok(null)`) changes neither cache nor marker.

### Disconnect marker and late answers

- **Disconnect marker.** After a user disconnect the source's owner row (`calendar_cache_owners`) holds `nmd:disconnected-by-user`. It is not an account id. While it is there `restoreAll` skips the source and does not ask the provider, even when the plugin still holds a session (for example because its sign-out failed): the source reads `signedOut`. Only an interactive `connect` ends it. The marker is written best effort and never for Apple.
- **Connect after a disconnect.** The marker counts as "no owner" in `_reconcileAccount`, so the new account id replaces it (the cache is forgotten first only if it holds events). If the marker is still there after the connect (the write failed), it is replaced with `nmd:unknown-owner`. That is not an account id either, so the next reconcile forgets the cache instead of trusting it, and the source is not skipped at the next launch.
- **Per-source disconnect guard.** A `connect` that starts while a disconnect runs waits for it to finish, then signs in on a clean slate. A `connect` still pending when a disconnect starts completes with `Err(cancelled)` at once (the SDK call cannot be aborted). Overlapping disconnects of one source share one run. A `restoreAll` answer that arrives after a disconnect started is dropped.
- **Late sign-in.** If the sign-in answers after a disconnect started, `connect` returns `Err(cancelled)` and sets no state. An `Ok` from that late sign-in is signed out again, unless a newer connect is pending or the source already reads `connected`, so the plugin does not keep a session the user disconnected.
- **Late sign-out.** If the sign-out misses its 15 s deadline, its late answer is checked only when the source reads `connected` again (the user signed in meanwhile). A silent restore then runs; if the provider reports no account, `signedOut` or `needsReauth`, the source becomes `needsReauth` (cached events stay). Otherwise nothing changes.

### Races (`CalendarAccounts` and the sync repository)

- **Disconnect or account switch vs a refresh in flight.** `CalendarSyncRepository.forgetSource(source)` clears events, sync state and the owner row (`calendar_cache_owners`: the account id or the disconnect marker), and bumps a per-source generation counter in the repository (synchronously, before the cache is touched). A refresh remembers the generation when `refresh` is called; before it applies a fetched page (and before it starts each calendar) it checks that the generation is unchanged, and if not it drops the page and reports `signedOut` for its calendars (`anySucceeded` false), so a signed-out account's events never come back. A reauth failure of such a stale run is not reported. A write's write-through is skipped the same way. `forgetSource` also forgets the running refresh, so the next refresh starts its own run instead of joining the dropped one. `CalendarAccounts` always goes through `forgetSource` (never `CalendarCache.clearSource` directly). It returns `Err(storage)` when the cache could not be cleared (the generation is bumped regardless).
- **Connect vs restore.** A restore is dropped if an interactive `connect` of that source is running, if one has succeeded since the restore began, or if a `disconnect` started since (an epoch counter per source), on the success and every failure path. A `connect` that is cancelled or fails while the source still reads `connecting` (startup) leaves it `signedOut` (the next `restoreAll` asks again) rather than loading forever.
- **Refresh vs write.** A write-through (the cache put/remove after the provider confirms a create, update or delete) waits for the source's in-flight refresh, and the runs queued behind it, to finish (errors ignored), then writes. A page fetched before the write confirmed would otherwise be applied after the write and revert it (or bring a deleted event back). With the wait, the final cache reflects the write. (The alternative, a generation per event, was not chosen: one wait is simpler and the cost is only that a write's cache update lags a running refresh.)

## Sync (`CalendarSyncRepository`)

Reads never wait for the network: `watchEvents(source, calendarIds)` streams the cache (drift query stream) and emits again after every refresh, write and sign-out. It is not filtered by window or by connection. Titles are `''` when a provider has none (Apple used to answer `Untitled`; the UI shows its own placeholder).

`refresh(source, calendarIds, nowUtc:)` fills the cache.

- **Window**: local today 00:00 to local today + 31 days 00:00, as UTC (`calendarSyncWindow`). The end is exclusive. An event is kept when it starts inside the window or overlaps its start; an upsert outside the window is dropped, and on an incremental page it removes the cached copy (an event that moved out of the window).
- **Daily reset**: a stored sync token is sent only when the calendar's stored window equals today's window. A new local day (or a changed time zone or daylight-saving offset) gives a different window, so the token is dropped and the calendar is fetched in full; the cache then replaces that calendar's rows. Within a day every refresh is incremental.
- **Token expiry**: the provider refetches once when a token expires (Google 410; Graph 410, or 400 with a token). If it still answers `gone` for a stored token the repository starts that calendar over without the token once.
- **Per calendar**: calendars are fetched one after another, each applied to the cache in its own transaction. A failing calendar does not affect the others (partial failure): `SyncOutcome.failures` maps calendar id to failure, `anySucceeded` says whether any synced, and the cached events of a failing calendar stay as they were. A failure that would hit every calendar the same way (`needsReauth`, `unauthorized`, a missing scope, `signedOut`, `notConfigured`, `offline`) is assigned to the remaining calendars without calling the provider again.
- **Offline**: nothing is written to the cache, so what was synced last stays visible; the outcome carries `offline` and `lastSuccessAt` of the last good sync.
- **Single flight per source**: a refresh for calendars already being fetched joins the running one only if it covers the same fetch window (the same local day); a caller whose `nowUtc` is on another local day (midnight passed while the run was in flight) queues its own run, as does a refresh for other calendars of the same source. A queued run starts after the previous one finishes, whether that succeeded or threw (an earlier run's error goes to its own callers only). Different sources run independently.
- **Re-authentication**: the first failure that is `needsReauth`, `unauthorized` (a 401 that survived the provider's one refresh: `failureNeedsReauth`), Google `forbidden` with `serverCode: insufficientPermissions`, or Microsoft `forbidden` with `serverCode: declined_scope` is passed to `CalendarAccounts.markNeedsReauth` (also when it comes from a write). `admin_consent_required` is not (connecting again cannot fix it); the UI shows it from `SyncOutcome.failures`.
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
- A silent restore hung past ~15 s (the provider never answers): the source reads Needs sign-in; Sign in again restores it.
- Change the device date by a day (or time zone): the next refresh sends no sync token and replaces the calendar's events.
- Revoke access at the provider, then refresh: the source becomes `needsReauth`, cached events stay, connecting again restores it.
- Write to a recurring Apple event: the cached row is replaced under the new occurrence id and keeps its travel mode.
- Switch to another Google or Microsoft account: the previous account's cached events are gone (also when a refresh was running during the switch or a disconnect).
- Offline launch, then online: the same account keeps its cached events (no refetch from scratch); signing in as a different account does not.
- Airplane mode or a poor connection during a silent Google token call reads `offline`, not `needsReauth` (see `google.md`, "Error classification").
