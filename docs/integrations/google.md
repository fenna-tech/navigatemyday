# Google integration (project-specific)

No secrets in this file. Client IDs are public identifiers and are fine to record here.

**Status: foundation in place (calendar-integration slice A, 2026-11-15); sign-in and Calendar calls not implemented yet.** The packages, platform config, `CalendarProvider` contract, third-party Dio factory and drift cache exist; `GoogleCalendarProvider` (sign-in, calendar list, events, write-back) is slice B. As of this slice no Google sign-in or Calendar call runs anywhere in `lib/`; the only call is Places address autocomplete with an API key (M6, `docs/integrations/google-places.md`). The compile-time "is a client ID configured" check and sample data labeled Google remain (`lib/core/config/app_env.dart`; `lib/data/fakes/sample_calendars.dart`).

## Package choices
- Sign-in and authorization: `google_sign_in` ^7.2.0 (`pubspec.yaml`; v7 API: `GoogleSignIn.instance.initialize(clientId:, serverClientId:)`, `authenticate()`, `attemptLightweightAuthentication()`, `authorizationClient`). Chosen 2026-11-15 (Marcus). iOS resolves `google_sign_in_ios` 6.4.0, Android `google_sign_in_android` 7.2.19 (Credential Manager; its minSdk is 24, equal to Flutter's default, so no bump).
- API access: REST over dio through `createProviderDio` (`lib/data/http/provider_dio.dart`), a client separate from the NMD one (bearer token only, no NMD headers, one refresh on 401, retries for idempotent methods on 429/5xx and on 403 `rateLimitExceeded` / `userRateLimitExceeded`). No `googleapis` package. Errors map through `mapProviderError` (`lib/data/http/provider_error_mapper.dart`).
- Tokens: never stored by the app. The plugin keeps the session (Keychain on iOS, Credential Manager / Play services on Android). Nothing token-related is logged.
- Google Calendar v3 (slice B, not implemented): event id format `google:<calendarId>:<eventId>`; one account; read and write.

## Clients
All builds share one app identity; dev/prod/demo differ only in `env/<name>.json` values. Android needs one OAuth client / SHA-1 per signing key (debug, upload, Play app signing). The client IDs below are recorded here and are supplied at build time via `env/<name>.json` (read through `--dart-define`; `.env.example:1-3` lists the keys with no values, and nothing loads that file).

Cloud project number: `218065211822`. Project ID: not recorded.

| Build | Bundle ID / package | iOS client ID | Android client (SHA-1s registered: debug / upload / Play) | Web (server) client ID |
|---|---|---|---|---|
| All builds (one identity) | iOS `tech.fenna.NavigateMyDay` (`ios/Runner.xcodeproj/project.pbxproj`); Android `tech.fenna.navigatemyday` (`android/app/build.gradle.kts`) | `218065211822-cf4mbrmbp8af4on9r3ut63i5nndi2oeh.apps.googleusercontent.com`; confirmed bound to `tech.fenna.NavigateMyDay` by Marcus (2026-11-15). In `Info.plist` as `GIDClientID`, and via `--dart-define=GOOGLE_IOS_CLIENT_ID` (`app_env.dart`) | Android-type client for package `tech.fenna.navigatemyday`: debug SHA-1 `1A:B9:D7:8C:DD:C2:11:B2:58:1D:B7:F3:F7:6C:A1:F5:42:44:B4:E7` registered (the keystore at `~/.android/debug.keystore` matches). Release builds are signed with this same debug key until `android/key.properties` exists. Upload and Play app signing SHA-1s: not created yet. The Android client ID is not needed in code (matched by package + SHA-1) | `218065211822-q4spo34bmo39vs63235gg8d3iq76tubh.apps.googleusercontent.com`. Used as `serverClientId` on Android (`google_sign_in_android` requires it) and set as `GIDServerClientID` on iOS (`--dart-define=GOOGLE_WEB_CLIENT_ID`) |

SHA-1 rows still to add when the keys exist: upload key and Play App Signing key (Play Console -> App integrity). A missing Play signing SHA-1 is the classic "works locally, fails from Play" bug, so add it before the first Play internal-testing build signed by Play. Signing is out of scope for agents (CLAUDE.md hard rules).

Platform config done in slice A:
- iOS `ios/Runner/Info.plist`: `GIDClientID`, `GIDServerClientID`, and a `CFBundleURLTypes` entry with the reversed client ID `com.googleusercontent.apps.218065211822-cf4mbrmbp8af4on9r3ut63i5nndi2oeh`. `google_sign_in_ios` registers its own URL handler (app and scene delegate); `AppDelegate.swift` / `SceneDelegate.swift` need no change.
- Android: no manifest entry needed. `serverClientId` is passed in Dart.
- The three Google values are public identifiers, committed on purpose; the `env/*.json` files keep supplying the same values at build time for the Dart side.

## Consent screen
- Status: verified and published (Marcus, 2026-11-15). Refresh tokens therefore do not expire after 7 days (that limit applies only to Testing status).
- Verification: done for the two sensitive Calendar scopes below. The logo and the privacy / terms links on the consent screen are to be refreshed at production launch (to do, Marcus). Any new scope needs re-verification: record it here and flag it to the PM first.

## Scopes in use
Requested by `GoogleCalendarProvider` (slice B) when the user connects Google Calendar, which is the point of use. Both are requested together because the calendar list and the event read/write are one feature; `openid`, `email` and `profile` are added by the SDK (the e-mail is the account label). After sign-in the provider checks the granted scopes and calls `authorizationClient.authorizeScopes` for any the user unticked; if one is still missing the account is treated as not connected.

| Scope | Classification | Requested where (feature / file) | Why |
|---|---|---|---|
| `https://www.googleapis.com/auth/calendar.events` | Sensitive (verified) | Calendar integration, Google provider (slice B, `lib/data/calendars/`) | Read events, create / edit / delete events (write-back, decided 2026-11-15) |
| `https://www.googleapis.com/auth/calendar.calendarlist.readonly` | Sensitive (verified) | same | Read the list of calendars (names, colors, access role) |

Least privilege: no `calendar` or `calendar.readonly` (broader); event notes (`description`) are never read into the model nor sent on update.

## APIs called
Places API (New) for address autocomplete (M6), no OAuth and no scope. Details, field masks, key restriction steps and privacy: `docs/integrations/google-places.md`. No other request to a Google host is made by the app.

| API | Endpoints | Auth (OAuth / API key) | Key restrictions |
|---|---|---|---|
| Places API (New) | `POST https://places.googleapis.com/v1/places:autocomplete`, `GET https://places.googleapis.com/v1/places/{id}` | API keys `GOOGLE_PLACES_API_KEY_IOS` / `GOOGLE_PLACES_API_KEY_ANDROID` (one per platform), header `X-Goog-Api-Key` | To be created by Marcus: iOS key restricted to the bundle ID, Android key to package + SHA-1s, both restricted to Places API (New) with a daily quota cap. Android `X-Android-Cert` is not sent yet. See `google-places.md` |

Related config that exists but is unused: `GOOGLE_MAPS_API_KEY` (`app_env.dart:35-38`) has no reader anywhere in `lib/` (address autocomplete is a static list, `lib/features/places/models/place.dart:152-165,322-347`). A key is set in the local env files (value intentionally not recorded here); nothing in `lib/` reads it yet. Restrict it in Cloud Console to the APIs it will use and to bundle `tech.fenna.NavigateMyDay` / package `tech.fenna.navigatemyday` + SHA-1s. Any key put in it would be shipped in the app binary, so it must be restricted by platform (bundle ID / package + SHA-1) and API; the specific restrictions are Unknown — PRODUCT DECISION.

Google Calendar v3 (slice B, not implemented yet; base `https://www.googleapis.com/calendar/v3`):

| API | Endpoints | Notes |
|---|---|---|
| Calendar list | `GET /users/me/calendarList?fields=items(id,summary,summaryOverride,backgroundColor,accessRole,primary),nextPageToken` | Follow `nextPageToken`. Writable = `accessRole` owner or writer |
| Events | `GET /calendars/{calendarId}/events` with `singleEvents=true`, `maxResults=250`, `fields=nextPageToken,nextSyncToken,items(id,status,summary,location,start,end)` | `timeMin`/`timeMax` (UTC) only on a full sync; `syncToken` only on an incremental one. 410 -> one full resync. `status: cancelled` removes. `description` is not requested |
| Write | `POST /calendars/{calendarId}/events`, `PATCH /calendars/{calendarId}/events/{eventId}`, `DELETE ...` | Never sends `description`. DELETE 404/410 = success. POST/PATCH are never auto-retried |

Ids are percent-encoded per path segment (calendar ids can contain `#` and `@`). Fetch window: local today 00:00 to local today + 31 days 00:00, sent as UTC. All-day events: Google's end date is exclusive; the data layer builds local dates (`CalendarEvent` invariants). Synced events are cached on device (`CachedEvents`, `CalendarSyncStates`, `lib/data/calendars/calendar_cache.dart`); tokens are reset daily and on 410.

## Known quirks
- Google is the default active calendar source (`app_settings.dart:179`), but its calendars, events and the account `alex@fenna.tech` are sample data (`app_settings.dart:463-485`, `calendar_event.dart:201-257`), not read from Google. Sample events have ids `sample-dentist`, `sample-care-team`, `sample-us-holidays`, `sample-pt` (`calendar_event.dart:205,218,232,244`); `google_primary` and `google_holidays` are their fake `calendarId`s (`calendar_event.dart:211,238,250`), alongside `group_family_care` (`:224`).
- `AppEnv.hasGoogleCredentials` is true if **either** the iOS or the web client ID is non-empty (`app_env.dart:55-56`). When false, the picker shows "OAuth client ID not configured in env — using preview calendars" (`lib/features/settings/calendar_picker_page.dart:54-58,120-152`). When true, nothing else changes: there is no sign-in button.
- Apple is hard-coded as "has credentials" (`calendar_picker_page.dart:55`), so Apple never shows that banner.
- All-day semantics are not mapped. Google's all-day end date is exclusive; the code has an `isAllDay` flag and a sample all-day event ending at 23:59:59 on its day (`calendar_event.dart:18,236`). CLAUDE.md requires explicit mapping when the Google read is built.
- Read-only calendars (holidays) are modeled via `isWritable` (`app_settings.dart:478-484`, `calendar_event.dart:37`): editing and deleting are hidden for them (`event_detail_sheet.dart:122-135,446`).
- Per-source primary/extra calendar choice exists in memory (`app_settings.dart:130-161,511-524`) but the Events screen ignores it (`calendar_event.dart:259-275`).
- Decided 2026-11-15 (were open): Android client = package + debug SHA-1; scopes are read/write (`calendar.events`) plus `calendar.calendarlist.readonly`; the plugin owns the session, so the app stores no Google token; the Google ID token is NOT sent to the NMD backend. Still open: the upload and Play app signing SHA-1s (above).
