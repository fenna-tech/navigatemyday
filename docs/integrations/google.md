# Google integration (project-specific)

No secrets in this file. Client IDs are public identifiers and are fine to record here.

**Status: `GoogleCalendarProvider` implemented (calendar-integration slice B, 2026-11-15) and wired into the data layer (slice E1: `CalendarAccounts`, `CalendarSyncRepository`, `ProviderCalendarCatalog`; see `calendar-sync.md`) and into the UI (Events and Home read the synced cache and are gated on `calendarAccountsProvider`; the Settings calendar picker has the connect / disconnect controls; `main.dart` calls `restoreAll`); not yet verified on a device.** Sign-in (`google_sign_in` 7.x), the calendar list, event read with incremental sync, and create / edit / delete are in `lib/data/calendars/google/`. Unit tests use a scripted HTTP adapter and a fake `GoogleAuth`; the `google_sign_in` plugin itself is only exercised on a device (see "Verify on device"). Besides Calendar, the only Google call is Places address autocomplete with an API key (M6, `docs/integrations/google-places.md`). Whether a client ID is configured is `GoogleAuth.isConfigured` (iOS client ID on iOS, web client ID on Android), shown as `notConfigured` in `CalendarAccounts`; the old compile-time getter `AppEnv.hasGoogleCredentials` had no readers left and was removed. Sample data labeled Google exists only in the demo flavor (`lib/data/fakes/sample_calendars.dart`, `FakeCalendarProvider.demo`).

## Package choices
- Sign-in and authorization: `google_sign_in` ^7.2.0 (`pubspec.yaml`; v7 API: `GoogleSignIn.instance.initialize(clientId:, serverClientId:)`, `authenticate()`, `attemptLightweightAuthentication()`, `authorizationClient`). Chosen 2026-11-15 (Marcus). iOS resolves `google_sign_in_ios` 6.4.0, Android `google_sign_in_android` 7.2.19 (Credential Manager; its minSdk is 24, equal to Flutter's default, so no bump).
- API access: REST over dio through `createProviderDio` (`lib/data/http/provider_dio.dart`), a client separate from the NMD one (bearer token only, no NMD headers, one refresh on 401, retries for idempotent methods on 429/5xx and on 403 `rateLimitExceeded` / `userRateLimitExceeded`). No `googleapis` package. Errors map through `mapProviderError` (`lib/data/http/provider_error_mapper.dart`).
- Tokens: never stored by the app. The plugin keeps the session (Keychain on iOS, Credential Manager / Play services on Android). Nothing token-related is logged.
- Google Calendar v3 (`GoogleCalendarProvider`, `lib/data/calendars/google/`): one account; read and write. `CalendarInfo.id`, `CalendarEvent.calendarId` and `events(calendarId:)` use the raw Google calendar id; only `CalendarEvent.id` is prefixed, `google:<calendarId>:<eventId>` (`GoogleEventId`). The plugin sits behind the `GoogleAuth` interface (`PluginGoogleAuth`; fake in `lib/data/fakes/fake_google_auth.dart`).

## Clients
All builds share one app identity; dev/prod/demo differ only in `env/<name>.json` values. Android needs one OAuth client / SHA-1 per signing key (debug, upload, Play app signing). The client IDs below are recorded here and are supplied at build time via `env/<name>.json` (read through `--dart-define`; `env/<name>.example.json` lists the keys (`GOOGLE_IOS_CLIENT_ID`, `GOOGLE_WEB_CLIENT_ID`, ...) with no values).

Cloud project number: `218065211822`. Project ID: not recorded.

| Build | Bundle ID / package | iOS client ID | Android client (SHA-1s registered: debug / upload / Play) | Web (server) client ID |
|---|---|---|---|---|
| All builds (one identity) | iOS `tech.fenna.navigatemyday` (`ios/Runner.xcodeproj/project.pbxproj`; lowercased from `tech.fenna.NavigateMyDay` in commit fa903cf); Android `tech.fenna.navigatemyday` (`android/app/build.gradle.kts`) | `218065211822-cf4mbrmbp8af4on9r3ut63i5nndi2oeh.apps.googleusercontent.com`; registered by Marcus for the new bundle ID `tech.fenna.navigatemyday` (2026-11-15; it was bound to `tech.fenna.NavigateMyDay` before). In `Info.plist` as `GIDClientID`, and via `--dart-define=GOOGLE_IOS_CLIENT_ID` (`app_env.dart`) | Android-type client for package `tech.fenna.navigatemyday`: registered by Marcus (2026-11-15). Debug SHA-1 `1A:B9:D7:8C:DD:C2:11:B2:58:1D:B7:F3:F7:6C:A1:F5:42:44:B4:E7` registered (the keystore at `~/.android/debug.keystore` matches). Upload key SHA-1 `28:73:64:1D:B0:A1:2A:B4:56:00:99:32:5D:5B:5D:FC:A3:63:43:61` registered (Marcus, 2026-11-17); release builds sign with the upload key via `android/key.properties`. Play App Signing SHA-1 `04:FA:E4:02:30:CB:A9:4F:96:3B:6C:D9:80:72:8D:66:2F:BA:A8:A1` registered (Marcus, 2026-11-17; Google-managed key, enrolled with the first Internal testing upload, 0.2.0 / 735), also on the Android Places API key. One Android OAuth client per SHA-1 (debug, upload, Play App Signing). The Android client ID is not needed in code (matched by package + SHA-1) | `218065211822-q4spo34bmo39vs63235gg8d3iq76tubh.apps.googleusercontent.com`. Used as `serverClientId` on Android (`google_sign_in_android` requires it) and set as `GIDServerClientID` on iOS (`--dart-define=GOOGLE_WEB_CLIENT_ID`) |

All three Android SHA-1s are registered. Builds installed from Play are re-signed with the Play App Signing key, so its client is the one testers use. Signing is out of scope for agents (CLAUDE.md hard rules).

Platform config done in slice A:
- iOS `ios/Runner/Info.plist`: `GIDClientID` (the iOS client ID above), `GIDServerClientID` (`218065211822-q4spo34bmo39vs63235gg8d3iq76tubh.apps.googleusercontent.com`, the web client ID above; a public client ID, not a secret, committed on purpose like `GIDClientID`), and a `CFBundleURLTypes` entry with the reversed client ID `com.googleusercontent.apps.218065211822-cf4mbrmbp8af4on9r3ut63i5nndi2oeh`. `google_sign_in_ios` registers its own URL handler (app and scene delegate); `AppDelegate.swift` / `SceneDelegate.swift` need no change.
- Android: no manifest entry needed. `serverClientId` is passed in Dart.
- The three Google values are public identifiers, committed on purpose; the `env/*.json` files keep supplying the same values at build time for the Dart side.

Orchestration: which calendars are fetched, when tokens reset, partial failure and write-through live in the sync repository, not in the provider: `docs/integrations/calendar-sync.md`.

## Consent screen
- Status: verified and published (Marcus, 2026-11-15). Refresh tokens therefore do not expire after 7 days (that limit applies only to Testing status).
- Verification: done for the two sensitive Calendar scopes below. The logo and the privacy / terms links on the consent screen are to be refreshed at production launch (to do, Marcus). Any new scope needs re-verification: record it here and flag it to the PM first.

## Scopes in use
Requested by `GoogleCalendarProvider.signIn` (`PluginGoogleAuth.signIn`) when the user connects Google Calendar, which is the point of use. Both are requested together because the calendar list and the event read/write are one feature; `openid`, `email` and `profile` are added by the SDK (the e-mail is the account label). Flow: `authenticate(scopeHint: both)`, then the silent `authorizationForScopes(both)`; only if a scope is missing, `authorizeScopes(both)` (at most twice, each followed by the silent check), then `needsReauth` (not connected) (B1, 2026-11-17: skipping the prompting call when sign-in already granted the scopes removes 2–3 round trips on iOS). Later API calls get their token from the silent `authorizationForScopes(both)`; a null result is `needsReauth`. No scope is requested anywhere else, and no `authorizeServer` / server auth code is used.

| Scope | Classification | Requested where (feature / file) | Why |
|---|---|---|---|
| `https://www.googleapis.com/auth/calendar.events` | Sensitive (verified) | Calendar integration, Google provider (`lib/data/calendars/google/google_auth.dart`, `kGoogleCalendarScopes`) | Read events, create / edit / delete events (write-back, decided 2026-11-15) |
| `https://www.googleapis.com/auth/calendar.calendarlist.readonly` | Sensitive (verified) | same | Read the list of calendars (names, colors, access role) |

Least privilege: no `calendar` or `calendar.readonly` (broader); event notes (`description`) are never read into the model nor sent on update.

## APIs called
Two groups: Places API (New) for address autocomplete (M6), no OAuth and no scope (details, field masks, key restriction steps and privacy: `docs/integrations/google-places.md`), and Google Calendar v3 with the two OAuth scopes above (table further down). No other request to a Google host is made by the app.

| API | Endpoints | Auth (OAuth / API key) | Key restrictions |
|---|---|---|---|
| Places API (New) | `POST https://places.googleapis.com/v1/places:autocomplete`, `GET https://places.googleapis.com/v1/places/{id}` | API keys `GOOGLE_PLACES_API_KEY_IOS` / `GOOGLE_PLACES_API_KEY_ANDROID` (one per platform), header `X-Goog-Api-Key` | To be created by Marcus: iOS key restricted to the bundle ID, Android key to package + SHA-1s, both restricted to Places API (New) with a daily quota cap. Android `X-Android-Package` is always sent and `X-Android-Cert` (the signing SHA-1) when it can be read (`googleAppRestrictionHeaders`, `lib/data/places/google_app_identity.dart`; the value has not been compared on a device). See `google-places.md` |

`GOOGLE_MAPS_API_KEY` was removed in M15: nothing in `lib/` read it (address autocomplete is a static list, `lib/features/places/models/place.dart:152-165,322-347`), and the key is no longer in `AppEnv` or the env templates. Google Places uses its own per-platform keys (see `google-places.md`).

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

Sign-out (`PluginGoogleAuth.signOut`): `GoogleSignIn.instance.disconnect()` asks Google to revoke the grant, then `signOut()` clears the plugin session. Both are best effort. The grant is not guaranteed to be gone at Google: offline, a timeout or a plugin error leaves it in place, and such errors are ignored. `CalendarAccounts.disconnect` ignores a failure or timeout of this (15 s deadline) and still forgets the cache locally (see `calendar-sync.md`).

Error classification (`mapGoogleAuthError`, `lib/data/calendars/google/google_auth.dart`). The plugin has no "offline" code: a network failure arrives as `unknownError` (or `interrupted`) with the platform's text. Order, for the silent token paths (`accessToken`, `refreshAccessToken`):
1. Plugin `canceled` is `cancelled`; `clientConfigurationError` and `providerConfigurationError` are `notConfigured`; `userMismatch` is `needsReauth` (the only auth code the plugin has).
2. Text (description or details) that looks like the network is `offline`: `network`, `nsurlerrordomain`, `offline`, `internet`, `unknownhost`, `unable to resolve host`, `timed out`, `timeout`, `unreachable`, `failed to connect`, `ioexception`, `ssl`, `connection` (also `connection reset` / `connection abort`).
3. Otherwise, only on the silent paths, text that says the grant or credential is gone is `needsReauth`: `no credential available` (the plugin's own Android message), `reauth` (Play services reauthentication), `sign_in_required`, `invalid_grant`.
4. Anything else is `unknown`, never `needsReauth`: a flaky connection or a plugin quirk must not send the user to reconnect. `SocketException` is `offline`, `TimeoutException` is `timeout`.
The interactive sign-in path does not use rule 3 (an unexplained failure there is `unknown`). `debugMessage` holds only the exception code, never the plugin text (it can contain the e-mail). The text markers are heuristics to confirm on device (below).

Verify on device (the plugin and network-error text cannot be unit tested):
- iOS and Android: sign-in shows one consent for both scopes; unticking one scope and continuing yields `needsReauth`, not a half-connected account.
- `attemptLightweightAuthentication` restores the account after an app restart, and offline it returns `offline` (not signed out).
- Airplane mode during a silent token call returns `offline`, and a slow or broken connection (timeout, SSL, reset) does too, never `needsReauth`. The plugin has no offline error code; `mapGoogleAuthError` recognises the platform text (list above), which must be confirmed on both platforms. Note the `debugMessage` code each case produced.
- A silent restore that hangs past 15 s reads `needsReauth`; this comes from the restore deadline in `CalendarAccounts`, not from `mapGoogleAuthError`.
- Revoke access at myaccount.google.com, then call the API: `needsReauth` (a null authorization or one of the reauth markers). If the platform reports revocation with other text, it shows up as `unknown`; add that text to the markers.
- After a disconnect online, the grant should be gone on the permissions page. Record it when it is not: the revoke is best effort, so a grant left there is possible and is not an app error.
- A holiday calendar (id with `#` / `@`) lists events, and a write to it is refused.

## Known quirks
- `CalendarAccounts` reads `notConfigured` for Google when the client ID for the platform is empty (`PluginGoogleAuth.isConfigured`); the Settings account section then shows the "not set up" message. There are no sample Google calendars or events outside the demo flavor (`lib/data/fakes/sample_calendars.dart`, `sample_events.dart`, wired in only by `APP_FLAVOR=demo`); dev and prod show what the signed-in account has.
- Google is selectable as the active source in Settings -> calendar picker. Connect (interactive sign-in with both scopes) is in the calendar picker (`calendar_picker_page.dart`). Disconnect lives in `lib/features/settings/pages/calendars_settings_page.dart` and `lib/features/settings/widgets/disconnect_account_button.dart`, and goes through `CalendarAccounts.disconnect` (`calendar-sync.md`).
- All-day semantics are mapped explicitly: Google's all-day end date is exclusive and is kept as the model's exclusive end (see "Time mapping" above).
- Read-only calendars (holidays) are modeled via `isWritable` (`accessRole`); the event sheets hide edit and delete for them and the sync repository refuses the write before any request.
- Silent token errors are classified conservatively (see "Error classification" above): only positive evidence is `needsReauth`; everything unrecognised is `unknown`.
- Decided 2026-11-15 (were open): Android client = package + debug SHA-1; scopes are read/write (`calendar.events`) plus `calendar.calendarlist.readonly`; the plugin owns the session, so the app stores no Google token (only the opaque account id is recorded with the event cache, `calendar-sync.md`); the Google ID token is NOT sent to the NMD backend. Still open: the upload and Play app signing SHA-1s (above).
