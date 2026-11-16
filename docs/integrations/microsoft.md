# Microsoft integration (project-specific)

No secrets in this file. Client IDs and tenant IDs are fine to record here.

**Status: implemented (calendar-integration slice C, 2026-11-15) and wired into the data layer (slice E1: `CalendarAccounts`, `CalendarSyncRepository`, `ProviderCalendarCatalog`; see `calendar-sync.md`); not yet wired into the UI (slice E2) and not yet run against a live account.** `MicrosoftCalendarProvider` (`lib/data/calendars/microsoft/`) does sign-in, the calendar list, delta sync and write-back through MSAL and Graph v1.0, with unit tests over a scripted HTTP adapter and a fake MSAL client. Nothing here has run on a device: `integration-verifier` must check the items under "To verify on a device" below. All-day writes use the device's IANA time zone from `flutter_timezone` (`lib/data/calendars/device_time_zone.dart`), falling back to `UTC`. The compile-time "is a client ID configured" check and sample data labeled Microsoft remain until slice E2 (`lib/core/config/app_env.dart`; `lib/data/fakes/sample_calendars.dart`).

## Package choices
- Auth: `msal_auth` ^3.5.3 (`pubspec.yaml`; native MSAL, `SingleAccountPca`). Chosen 2026-11-15 (Marcus). Requires iOS 16.0 (the app's deployment target was raised from 15.0 to 16.0 in the three project-level build configs of `ios/Runner.xcodeproj/project.pbxproj`) and Android SDK 21 (the app's minSdk is Flutter's default 24, so no bump). Since 3.4.0 the plugin handles the iOS redirect callback itself, so `AppDelegate.swift` / `SceneDelegate.swift` need no change.
- Graph: REST over dio through `createProviderDio` (`lib/data/http/provider_dio.dart`), separate from the NMD client (bearer token only, one refresh on 401, retries for idempotent methods on 429/502/503/504 honoring `Retry-After`). Errors map through `mapProviderError`.
- Tokens: MSAL keeps them (Keychain on iOS via group `com.microsoft.adalcache`, encrypted storage on Android). The app persists nothing for Microsoft: `SingleAccountPca` owns the one account, so the Swift app's `nmd.msal.accountID` item is not needed and is not written (changed from the earlier plan in slice C). Access tokens are requested per call with `acquireTokenSilent` and held only in memory for the request; nothing token-related is logged.
- Code: `msal_client.dart` (`MsalClient` interface, `PluginMsalClient` over `SingleAccountPca`, error mapping), `microsoft_calendar_provider.dart`, `graph_event_mapper.dart`, `ms_event_id.dart`; fake: `lib/data/fakes/fake_msal_client.dart`.
- `msal_auth` 3.5.3 limits: `acquireTokenSilent` has no force-refresh option on either platform, so after a Graph 401 the one "refresh" is another silent call. If MSAL returns the same token Graph just rejected, the provider reports `needsReauth` (sign in again). iOS reports non-MSAL network errors only as a bare `MsalException` (code dropped), so offline there is recognised by message text.
- Broker: off, as in the Swift app. iOS: `AppleConfig(broker: Broker.safariBrowser)`; Android: `broker_redirect_uri_registered: false`, `authorization_user_agent: BROWSER` in `assets/msal/android_options.json`.
- Microsoft Graph v1.0: event id format `ms:<eventId>` (calendar ids are the raw Graph ids); one account; read and write.

## Registration
All builds share one app identity; dev/prod/demo differ only in `env/<name>.json` values. Android needs one redirect URI per signing key (debug, upload, Play app signing). IDs are recorded below and are supplied at build time via `env/<name>.json` (read through `--dart-define`; `.env.example` lists `MSAL_CLIENT_ID=` and `MSAL_TENANT_ID=` with no values).

| Build | Bundle ID / package | Client ID | Authority (common / organizations / consumers / tenant) | iOS redirect | Android redirects (debug / upload / Play hash) |
|---|---|---|---|---|---|
| All builds (one identity) | iOS `tech.fenna.navigatemyday` (`ios/Runner.xcodeproj/project.pbxproj`; lowercased from `tech.fenna.NavigateMyDay` in commit fa903cf); Android `tech.fenna.navigatemyday` (`android/app/build.gradle.kts`) | `6c73dc65-375a-455a-9236-3bfd72391a66` (`--dart-define=MSAL_CLIENT_ID`, `app_env.dart`) | `common` (any work/school account + personal Microsoft accounts). `AppEnv.msalTenant` returns `MSAL_TENANT_ID`, or `common` when it is empty. Entra app registered in home tenant `8d4ed423-3d1e-446e-a936-9ba184ae1693`; Supported account types must be "Accounts in any organizational directory and personal Microsoft accounts" (not yet confirmed). Android's `assets/msal/android_options.json` fixes the audience to `AzureADandPersonalMicrosoftAccount` (= `common`); a non-`common` tenant needs that file changed too | `msauth.tech.fenna.navigatemyday://auth` (what MSAL derives from the bundle ID; set as the `msauth.$(PRODUCT_BUNDLE_IDENTIFIER)` URL type in `ios/Runner/Info.plist`). Registered in Entra by Marcus (2026-11-15); the old `msauth.tech.fenna.NavigateMyDay://auth` is no longer used | debug: `msauth://tech.fenna.navigatemyday/GrnXjN3CEbJYHbfz92yh9UJEtOc%3D` (signature hash `GrnXjN3CEbJYHbfz92yh9UJEtOc=`, matches `~/.android/debug.keystore`; release builds are also signed with the debug key today). Registered in Entra by Marcus (2026-11-15). Upload and Play app signing hashes: not created yet |

Platform config done in slice A:
- iOS `ios/Runner/Info.plist`: URL type `msauth.$(PRODUCT_BUNDLE_IDENTIFIER)`; `LSApplicationQueriesSchemes` `msauthv2`, `msauthv3`. `ios/Runner/Runner.entitlements` (new, referenced by the three Runner build configs): keychain group `$(AppIdentifierPrefix)com.microsoft.adalcache`; this needs the Keychain Sharing capability on the App ID, which Xcode automatic signing adds.
- Android `AndroidManifest.xml`: `ACCESS_NETWORK_STATE`; `com.microsoft.identity.client.BrowserTabActivity` (exported) with scheme `msauth`, host `tech.fenna.navigatemyday`, path `/GrnXjN3CEbJYHbfz92yh9UJEtOc=`. Each additional signing key needs its own `data` element and Entra redirect URI.
- Android MSAL options file `assets/msal/android_options.json` (registered in `pubspec.yaml`): account mode `SINGLE`, authority AAD / `AzureADandPersonalMicrosoftAccount`, broker off, browser sign-in, PII logging off. It holds no client ID or redirect URI (`SingleAccountPca.create` adds them from Dart). It is deliberately not named `msal_config*.json`, which `.gitignore` excludes.

Note for registration: the Android package and the iOS bundle ID are now the same string, `tech.fenna.navigatemyday` (the iOS one was lowercased in commit fa903cf). Registration changes need Marcus's approval (CLAUDE.md hard rules).

Orchestration: which calendars are fetched, when delta links reset, partial failure and write-through live in the sync repository, not in the provider: `docs/integrations/calendar-sync.md`. A `forbidden` with `serverCode: declined_scope` (fewer scopes granted than requested) reaches `CalendarAccounts.markNeedsReauth` like an expired session; `admin_consent_required` does not (the user cannot fix it by connecting again).

## Account types supported
DECIDED (2026-11-15): any account. Authority `common`; supports work/school accounts from any tenant and personal Microsoft accounts. Note: some organizations require admin consent for third-party apps; their users may see an approval-required screen.

Evidence (the code does not request a sign-in): the onboarding copy describes the source as "Exchange & Office 365 work accounts" (`lib/features/onboarding/onboarding_flow.dart:295`; this string appears only in onboarding, not in the picker) while the sample calendar account is a personal address `alex@outlook.com` (`app_settings.dart:490`) (context for the decision above).

## Scopes in use
Requested by `MicrosoftCalendarProvider` (slice C) on the interactive sign-in the user starts when connecting Microsoft (the point of use), and re-used silently for every Graph call. No scope was added or changed in slice C. MSAL adds `openid`, `profile` and `offline_access` itself (the refresh token).

| Scope | Admin consent? | Personal accounts supported? | Requested where | Why |
|---|---|---|---|---|
| `User.Read` | No (user-consentable) | Yes | Calendar integration, Microsoft provider (`kMicrosoftCalendarScopes` in `lib/data/calendars/microsoft/microsoft_calendar_provider.dart`) | Account label (UPN) |
| `Calendars.ReadWrite` | No by default (user-consentable); a tenant policy can require admin approval | Yes | same | Read calendars and events, create / edit / delete events (write-back, decided 2026-11-15) |

A user in a tenant that blocks user consent gets an admin-approval screen they cannot resolve. MSAL errors containing `AADSTS65001`, `AADSTS90094` or `AADSTS90095` map to `AppFailure.forbidden(serverCode: 'admin_consent_required')`; a sign-in that granted fewer scopes than requested maps to `forbidden(serverCode: 'declined_scope')`. The UI can tell them apart by `serverCode`. (`AppFailure` has no dedicated kind; a distinct one is a PM decision.) `Calendars.ReadWrite.Shared` and `Calendars.Read` are not requested.

## Graph endpoints called
Base `https://graph.microsoft.com/v1.0/` (`kGraphBaseUrl`), through `createProviderDio` (bearer token, one replay after a 401, retries of GET/DELETE on 429/502/503/504 honoring `Retry-After`, otherwise exponential backoff with jitter; POST and PATCH are never retried). Paging and delta links are followed only when they are `https://graph.microsoft.com/...` (the bearer token is never sent to another host), at most 100 pages per call.

| Endpoint | Query / headers | Paging / delta | Notes |
|---|---|---|---|
| `GET me/calendars` | `$select=id,name,hexColor,canEdit&$top=100` | follow `@odata.nextLink` | Writable = `canEdit` (default true). Sorted by name, case-insensitive. `hexColor` empty or not `#rrggbb` becomes neutral grey `0xFF8E8E93` |
| `GET me/calendars/{id}/calendarView/delta` | `startDateTime`, `endDateTime` (UTC, first request only); header `Prefer: outlook.timezone="UTC", odata.maxpagesize=200` on every request | follow `@odata.nextLink`; the final `@odata.deltaLink` URL is the sync token and is requested as stored on the next sync | No `$select`: Microsoft's `event: delta` page states a calendarView delta cannot be narrowed with `$select` (checked 2026-11-15). `body` and `bodyPreview` are never read. `@removed` or `isCancelled` removes (`ms:<id>`). 410, or 400 while holding a token: one full refetch (`fullResync: true`), a second expiry is `gone`. `@removed` can also name events outside the window; the cache ignores unknown ids |
| `POST me/calendars/{id}/events` | `Prefer: outlook.timezone="UTC"` | | Body: `subject`, `isAllDay`, `start`, `end`, `location.displayName` (only when set). Never `body` |
| `PATCH me/events/{id}` | same | | Same fields; `location` is always sent, so an emptied location is cleared (this replaces the whole `location` object at Graph, dropping its address and coordinates, as the Swift app did). Never `body`. An event is never moved: the provider refuses (`badRequest`) an edit whose `calendarId` differs from the one it read the event under this session |
| `DELETE me/events/{id}` | | | 404 and 410 are success. Calendar ids and event ids are percent-encoded per path segment (`/`, `+`, `=` are escaped) |

Writes check `isWritable` first and fail with `forbidden` before any request. `GET me/calendars/{id}/calendarView/delta` is the form the Swift app used; the `event: delta` page documents only `me/calendarView/delta` (primary calendar) and `users/{id}/calendarView/delta`, so the per-calendar path needs the live check below.

### Time handling
- Event times arrive as UTC without an offset (`2026-10-24T16:00:00.0000000`) and are read as UTC instants.
- All-day (`isAllDay`): only the DATE part of `start.dateTime` / `end.dateTime` is used, as written, and becomes a local `DateTime(y, m, d)`; the end is Graph's exclusive next midnight. The zone is never converted. **Needs live-account check:** this assumes Graph returns an all-day event as midnight (`T00:00:00`) when asked for `outlook.timezone="UTC"`. If an all-day event created in a zone east of UTC comes back as e.g. `T15:00:00` on the previous date, the date part is wrong for that event.
- All-day writes: `{dateTime: 'yyyy-MM-ddT00:00:00', timeZone: <device IANA zone>}` with `isAllDay: true` (Graph requires midnight in one zone). `MicrosoftCalendarProvider` takes the zone from an optional `deviceTimeZone` callback; no timezone plugin is in `pubspec.yaml`, so until one is wired it writes `UTC`. Timed writes are UTC wall time with `timeZone: 'UTC'`.
- Fetch window: local today 00:00 to local today + 31 days 00:00, sent as UTC by the caller. Synced events are cached on device (`lib/data/calendars/calendar_cache.dart`); delta links are reset daily.

### To verify on a device (`integration-verifier`)
1. Sign-in with a personal account and with a work/school account (iOS and Android); the Android redirect `msauth://tech.fenna.navigatemyday/GrnXjN3CEbJYHbfz92yh9UJEtOc%3D` is the debug-key one (`kMsalAndroidDebugRedirectUri`); Play/upload builds need their own hash, manifest entry and Entra redirect.
2. `me/calendars/{id}/calendarView/delta` accepts the per-calendar path, returns a `@odata.deltaLink`, and the stored link works on the next sync.
3. All-day events created in several zones come back as midnight in UTC (see above); create and edit an all-day event from the app and check it in Outlook.
4. Edit a recurring occurrence (only that occurrence changes) and an event with a long or HTML body (body untouched).
5. Offline on iOS maps to `offline` (message-text match), a revoked session maps to `needsReauth`, a tenant that blocks consent maps to `forbidden` with `serverCode: admin_consent_required`.

## Known quirks
- Microsoft is selectable as the active source (`app_settings.dart:16-20`, `onboarding_flow.dart:293-301`, `calendar_picker_page.dart:98-108`), but its calendars (`ms_calendar`, `ms_projects`, `ms_holidays`) and the account `alex@outlook.com` are sample data (`app_settings.dart:486-508`). Switching source changes the badge and the calendar picker list, and also the editor's writable destinations via `activeCalendars` (`calendar_event.dart:391-402`); the Events list keeps the same sample events (`calendar_event.dart:190-192,259-275`).
- `AppEnv.hasMicrosoftCredentials` is true if `MSAL_CLIENT_ID` is non-empty (`app_env.dart:58`). When false, the picker shows "OAuth client ID not configured in env — using preview calendars" (`calendar_picker_page.dart:54-58,120-152`). When true, nothing else changes: there is no sign-in button.
- `MSAL_TENANT_ID` is read through `AppEnv.msalTenant` (empty -> `common`); `PluginMsalClient` uses it for the iOS authority (Android's authority is fixed in `android_options.json`).
- All-day and time zone handling are mapped in `graph_event_mapper.dart` (see "Time handling" above); the Swift app parsed all-day events as UTC instants, which put them on the previous local day west of UTC. That is not copied.
- Read-only calendars (holidays) are modeled via `isWritable` (`app_settings.dart:501-507`), and editing/deleting is hidden for them (`event_detail_sheet.dart:122-135,446`).
- Decided 2026-11-15 (were open): authority `common`; scopes `User.Read` + `Calendars.ReadWrite`; library `msal_auth`; the account id is the only value the app stores; the Microsoft ID token is NOT sent to the NMD backend.
