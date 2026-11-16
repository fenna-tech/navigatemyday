# Google integration (project-specific)

No secrets in this file. Client IDs are public identifiers and are fine to record here.

**Status: `GoogleCalendarProvider` implemented (calendar-integration slice B, 2026-11-15) and wired into the data layer (slice E1: `CalendarAccounts`, `CalendarSyncRepository`, `ProviderCalendarCatalog`; see `calendar-sync.md`); not yet wired into the UI (slice E2) and not yet verified on a device.** Sign-in (`google_sign_in` 7.x), the calendar list, event read with incremental sync, and create / edit / delete are in `lib/data/calendars/google/`. Unit tests use a scripted HTTP adapter and a fake `GoogleAuth`; the `google_sign_in` plugin itself is only exercised on a device (see "Verify on device"). Besides Calendar, the only Google call is Places address autocomplete with an API key (M6, `docs/integrations/google-places.md`). The compile-time "is a client ID configured" check and sample data labeled Google remain until slice E2 (`lib/core/config/app_env.dart`; `lib/data/fakes/sample_calendars.dart`).

## Package choices
- Sign-in and authorization: `google_sign_in` ^7.2.0 (`pubspec.yaml`; v7 API: `GoogleSignIn.instance.initialize(clientId:, serverClientId:)`, `authenticate()`, `attemptLightweightAuthentication()`, `authorizationClient`). Chosen 2026-11-15 (Marcus). iOS resolves `google_sign_in_ios` 6.4.0, Android `google_sign_in_android` 7.2.19 (Credential Manager; its minSdk is 24, equal to Flutter's default, so no bump).
- API access: REST over dio through `createProviderDio` (`lib/data/http/provider_dio.dart`), a client separate from the NMD one (bearer token only, no NMD headers, one refresh on 401, retries for idempotent methods on 429/5xx and on 403 `rateLimitExceeded` / `userRateLimitExceeded`). No `googleapis` package. Errors map through `mapProviderError` (`lib/data/http/provider_error_mapper.dart`).
- Tokens: never stored by the app. The plugin keeps the session (Keychain on iOS, Credential Manager / Play services on Android). Nothing token-related is logged.
- Google Calendar v3 (`GoogleCalendarProvider`, `lib/data/calendars/google/`): one account; read and write. `CalendarInfo.id`, `CalendarEvent.calendarId` and `events(calendarId:)` use the raw Google calendar id; only `CalendarEvent.id` is prefixed, `google:<calendarId>:<eventId>` (`GoogleEventId`). The plugin sits behind the `GoogleAuth` interface (`PluginGoogleAuth`; fake in `lib/data/fakes/fake_google_auth.dart`).

## Clients
All builds share one app identity; dev/prod/demo differ only in `env/<name>.json` values. Android needs one OAuth client / SHA-1 per signing key (debug, upload, Play app signing). The client IDs below are recorded here and are supplied at build time via `env/<name>.json` (read through `--dart-define`; `.env.example:1-3` lists the keys with no values, and nothing loads that file).

Cloud project number: `218065211822`. Project ID: not recorded.

| Build | Bundle ID / package | iOS client ID | Android client (SHA-1s registered: debug / upload / Play) | Web (server) client ID |
|---|---|---|---|---|
| All builds (one identity) | iOS `tech.fenna.navigatemyday` (`ios/Runner.xcodeproj/project.pbxproj`; lowercased from `tech.fenna.NavigateMyDay` in commit fa903cf); Android `tech.fenna.navigatemyday` (`android/app/build.gradle.kts`) | `218065211822-cf4mbrmbp8af4on9r3ut63i5nndi2oeh.apps.googleusercontent.com`; registered by Marcus for the new bundle ID `tech.fenna.navigatemyday` (2026-11-15; it was bound to `tech.fenna.NavigateMyDay` before). In `Info.plist` as `GIDClientID`, and via `--dart-define=GOOGLE_IOS_CLIENT_ID` (`app_env.dart`) | Android-type client for package `tech.fenna.navigatemyday`: registered by Marcus (2026-11-15). Debug SHA-1 `1A:B9:D7:8C:DD:C2:11:B2:58:1D:B7:F3:F7:6C:A1:F5:42:44:B4:E7` registered (the keystore at `~/.android/debug.keystore` matches). Release builds are signed with this same debug key until `android/key.properties` exists. Upload and Play app signing SHA-1s: not created yet. The Android client ID is not needed in code (matched by package + SHA-1) | `218065211822-q4spo34bmo39vs63235gg8d3iq76tubh.apps.googleusercontent.com`. Used as `serverClientId` on Android (`google_sign_in_android` requires it) and set as `GIDServerClientID` on iOS (`--dart-define=GOOGLE_WEB_CLIENT_ID`) |

SHA-1 rows still to add when the keys exist: upload key and Play App Signing key (Play Console -> App integrity). A missing Play signing SHA-1 is the classic "works locally, fails from Play" bug, so add it before the first Play internal-testing build signed by Play. Signing is out of scope for agents (CLAUDE.md hard rules).

Platform config done in slice A:
- iOS `ios/Runner/Info.plist`: `GIDClientID`, `GIDServerClientID`, and a `CFBundleURLTypes` entry with the reversed client ID `com.googleusercontent.apps.218065211822-cf4mbrmbp8af4on9r3ut63i5nndi2oeh`. `google_sign_in_ios` registers its own URL handler (app and scene delegate); `AppDelegate.swift` / `SceneDelegate.swift` need no change.
- Android: no manifest entry needed. `serverClientId` is passed in Dart.
- The three Google values are public identifiers, committed on purpose; the `env/*.json` files keep supplying the same values at build time for the Dart side.

Orchestration: which calendars are fetched, when tokens reset, partial failure and write-through live in the sync repository, not in the provider: `docs/integrations/calendar-sync.md`.

## Consent screen
- Status: verified and published (Marcus, 2026-11-15). Refresh tokens therefore do not expire after 7 days (that limit applies only to Testing status).
- Verification: done for the two sensitive Calendar scopes below. The logo and the privacy / terms links on the consent screen are to be refreshed at production launch (to do, Marcus). Any new scope needs re-verification: record it here and flag it to the PM first.

## Scopes in use
Requested by `GoogleCalendarProvider.signIn` (`PluginGoogleAuth.signIn`) when the user connects Google Calendar, which is the point of use. Both are requested together because the calendar list and the event read/write are one feature; `openid`, `email` and `profile` are added by the SDK (the e-mail is the account label). Flow: `authenticate(scopeHint: both)`, then `authorizationClient.authorizeScopes(both)`; the granted scopes are then checked with the silent `authorizationForScopes(both)`, and if one is missing (the user unticked it) `authorizeScopes` is asked once more. If it is still missing, sign-in fails with `needsReauth` (not connected). Later API calls get their token from the silent `authorizationForScopes(both)`; a null result is `needsReauth`. No scope is requested anywhere else, and no `authorizeServer` / server auth code is used.

| Scope | Classification | Requested where (feature / file) | Why |
|---|---|---|---|
| `https://www.googleapis.com/auth/calendar.events` | Sensitive (verified) | Calendar integration, Google provider (`lib/data/calendars/google/google_auth.dart`, `kGoogleCalendarScopes`) | Read events, create / edit / delete events (write-back, decided 2026-11-15) |
| `https://www.googleapis.com/auth/calendar.calendarlist.readonly` | Sensitive (verified) | same | Read the list of calendars (names, colors, access role) |

Least privilege: no `calendar` or `calendar.readonly` (broader); event notes (`description`) are never read into the model nor sent on update.

## APIs called
Two groups: Places API (New) for address autocomplete (M6), no OAuth and no scope (details, field masks, key restriction steps and privacy: `docs/integrations/google-places.md`), and Google Calendar v3 with the two OAuth scopes above (table further down). No other request to a Google host is made by the app.

| API | Endpoints | Auth (OAuth / API key) | Key restrictions |
|---|---|---|---|
| Places API (New) | `POST https://places.googleapis.com/v1/places:autocomplete`, `GET https://places.googleapis.com/v1/places/{id}` | API keys `GOOGLE_PLACES_API_KEY_IOS` / `GOOGLE_PLACES_API_KEY_ANDROID` (one per platform), header `X-Goog-Api-Key` | To be created by Marcus: iOS key restricted to the bundle ID, Android key to package + SHA-1s, both restricted to Places API (New) with a daily quota cap. Android `X-Android-Cert` is not sent yet. See `google-places.md` |

Related config that exists but is unused: `GOOGLE_MAPS_API_KEY` (`app_env.dart:35-38`) has no reader anywhere in `lib/` (address autocomplete is a static list, `lib/features/places/models/place.dart:152-165,322-347`). A key is set in the local env files (value intentionally not recorded here); nothing in `lib/` reads it yet. Restrict it in Cloud Console to the APIs it will use and to bundle `tech.fenna.navigatemyday` / package `tech.fenna.navigatemyday` + SHA-1s. Any key put in it would be shipped in the app binary, so it must be restricted by platform (bundle ID / package + SHA-1) and API; the specific restrictions are Unknown — PRODUCT DECISION.

Google Calendar v3 (`lib/data/calendars/google/google_calendar_provider.dart`; base `https://www.googleapis.com/calendar/v3/`, bearer token from `google_sign_in`, through `createProviderDio`):

| API | Endpoint | Notes |
|---|---|---|
| Calendar list | `GET users/me/calendarList?maxResults=250&fields=nextPageToken,items(id,summary,summaryOverride,backgroundColor,accessRole,primary,deleted,hidden)` | Follows `nextPageToken`. Name = `summaryOverride ?? summary ?? id`; color = `backgroundColor` as opaque ARGB (fallback `0xFF6A6F63`); writable = `accessRole` owner or writer; `deleted`, `hidden` and entries without `id` are skipped; sorted by name, case-insensitive |
| Events, full | `GET calendars/{calendarId}/events?singleEvents=true&maxResults=250&showDeleted=true&timeMin=<UTC>&timeMax=<UTC>&fields=nextPageToken,nextSyncToken,items(id,status,summary,location,start,end)` | No `orderBy`, so Google returns `nextSyncToken` on the last page. Result has `fullResync: true`. `description` is never requested |
| Events, incremental | same without `timeMin`/`timeMax`, with `syncToken=<token>` | `status: cancelled` goes to `removedIds`. A 410 (also on a later page) refetches in full once; a second 410 is `gone`. Result `fullResync: false` |
| Create | `POST calendars/{calendarId}/events?fields=id,status,summary,location,start,end` | Body: `summary`, `location` (only when set), `start`, `end`. No `description`, no `timeZone` |
| Edit | `PATCH calendars/{calendarId}/events/{eventId}?fields=...` | Body: only `summary`, `location` (`""` clears it), `start`, `end`; the unused one of `date` / `dateTime` is sent as `null`. Edits one occurrence (expanded instance id). Moving to another calendar is refused client-side (`badRequest`) |
| Delete | `DELETE calendars/{calendarId}/events/{eventId}` | 404 and 410 count as success |

Time mapping: timed events are UTC instants (`dateTime` must carry an offset, else the item is skipped; the device zone is never assumed). All-day events use `date` / `date`: local midnight, end exclusive as Google sends it; all-day writes send `{date: yyyy-MM-dd}` and timed writes `{dateTime: <UTC>}`. An item with a missing or unparseable start or end is skipped, not fatal. A missing `summary` becomes an empty title (the UI shows its own placeholder).

Resilience: ids are percent-encoded per path segment (calendar ids can contain `#` and `@`). A write is refused with `forbidden` before any request when the event or its calendar (from the list) is read-only. GET / DELETE are retried with exponential backoff and jitter on connection errors, 429, 502-504 and 403 `rateLimitExceeded` / `userRateLimitExceeded`, honoring `Retry-After`; POST / PATCH never. 401 means one silent token refresh and one replay (`clearAuthorizationToken` + `authorizationForScopes`), then `needsReauth`. 403 `insufficientPermissions` is `forbidden` (`serverCode: insufficientPermissions`, chosen over the `status: PERMISSION_DENIED` Google sends in the same body), not retried: the caller should offer a new `signIn()` (the scopes can only be requested from a user gesture). The sync repository passes it to `CalendarAccounts.markNeedsReauth`, so the account reads `needsReauth` (see `calendar-sync.md`). A refresh that fails only because the device is offline is `offline`, never `needsReauth`. Fetch window: local today 00:00 to local today + 31 days 00:00, sent as UTC (passed in by the caller). Synced events are cached on device (`CachedEvents`, `CalendarSyncStates`, `lib/data/calendars/calendar_cache.dart`); tokens are reset daily and on 410 (caller side).

Sign-out: `GoogleSignIn.instance.disconnect()` (revokes the grant; errors such as offline are ignored) then `signOut()`.

Verify on device (the plugin and network-error text cannot be unit tested):
- iOS and Android: sign-in shows one consent for both scopes; unticking one scope and continuing yields `needsReauth`, not a half-connected account.
- `attemptLightweightAuthentication` restores the account after an app restart, and offline it returns `offline` (not signed out).
- Airplane mode during a silent token call returns `offline`. The plugin has no offline error code; `mapGoogleAuthError` recognises the platform text (`network`, `NSURLErrorDomain`, `unable to resolve host`, ...), which must be confirmed on both platforms.
- Revoke access at myaccount.google.com, then call the API: `needsReauth`.
- After `signOut`, the grant is gone at Google (permissions page) and signing in again asks for consent.
- A holiday calendar (id with `#` / `@`) lists events, and a write to it is refused.

## Known quirks
- Google is the default active calendar source (`app_settings.dart:179`), but its calendars, events and the account `alex@fenna.tech` are sample data (`app_settings.dart:463-485`, `calendar_event.dart:201-257`), not read from Google. Sample events have ids `sample-dentist`, `sample-care-team`, `sample-us-holidays`, `sample-pt` (`calendar_event.dart:205,218,232,244`); `google_primary` and `google_holidays` are their fake `calendarId`s (`calendar_event.dart:211,238,250`), alongside `group_family_care` (`:224`).
- `AppEnv.hasGoogleCredentials` is true if **either** the iOS or the web client ID is non-empty (`app_env.dart:55-56`). When false, the picker shows "OAuth client ID not configured in env — using preview calendars" (`lib/features/settings/calendar_picker_page.dart:54-58,120-152`). When true, nothing else changes: there is no sign-in button.
- Apple is hard-coded as "has credentials" (`calendar_picker_page.dart:55`), so Apple never shows that banner.
- All-day semantics are not mapped. Google's all-day end date is exclusive; the code has an `isAllDay` flag and a sample all-day event ending at 23:59:59 on its day (`calendar_event.dart:18,236`). CLAUDE.md requires explicit mapping when the Google read is built.
- Read-only calendars (holidays) are modeled via `isWritable` (`app_settings.dart:478-484`, `calendar_event.dart:37`): editing and deleting are hidden for them (`event_detail_sheet.dart:122-135,446`).
- Per-source primary/extra calendar choice exists in memory (`app_settings.dart:130-161,511-524`) but the Events screen ignores it (`calendar_event.dart:259-275`).
- Decided 2026-11-15 (were open): Android client = package + debug SHA-1; scopes are read/write (`calendar.events`) plus `calendar.calendarlist.readonly`; the plugin owns the session, so the app stores no Google token; the Google ID token is NOT sent to the NMD backend. Still open: the upload and Play app signing SHA-1s (above).
