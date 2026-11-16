# Google integration (project-specific)

No secrets in this file. Client IDs are public identifiers and are fine to record here.

**Status: sign-in and Calendar not implemented.** As of the baseline import there is no Google sign-in and no Google API call anywhere in `lib/`; the only call since is Places address autocomplete with an API key (M6, `docs/integrations/google-places.md`). The only Google-related code is a compile-time "is a client ID configured" check and sample data that is labeled Google (`lib/core/config/app_env.dart:16-38,55-56`; `lib/data/fakes/sample_calendars.dart` (M7 data layer: demo profile and tests; the legacy `SettingsController` still seeds its own copy until the feature is rewired)). Everything below is what the code confirms; the "Planned" notes come from `docs/technical-architecture.md` and are not implemented.

## Package choices
- Sign-in: Not implemented yet. `pubspec.yaml:30-47` has no `google_sign_in` (or any third-party package).
- API access: Not implemented yet. No `googleapis`, no REST client for Google. The only HTTP client in the app is `dart:io` `HttpClient` inside `lib/features/groups/data/nmd_api_client.dart:10`, and it talks only to the NMD backend.
- Planned per legacy doc (not implemented): Google Calendar v3 (`docs/technical-architecture.md` §3).

## Clients
All builds share one app identity; dev/prod/demo differ only in `env/<name>.json` values. Android needs one OAuth client / SHA-1 per signing key (debug, upload, Play app signing). The client IDs below are recorded here and are supplied at build time via `env/<name>.json` (read through `--dart-define`; `.env.example:1-3` lists the keys with no values, and nothing loads that file).

Cloud project number: `218065211822`. Project ID: not recorded.

| Build | Bundle ID / package | iOS client ID | Android client (SHA-1s registered: debug / upload / Play) | Web (server) client ID |
|---|---|---|---|---|
| All builds (one identity) | iOS `tech.fenna.NavigateMyDay` (`ios/Runner.xcodeproj/project.pbxproj:387,569,592`); Android `tech.fenna.navigatemyday` (`android/app/build.gradle.kts:19,29`) | `218065211822-cf4mbrmbp8af4on9r3ut63i5nndi2oeh.apps.googleusercontent.com` (`--dart-define=GOOGLE_IOS_CLIENT_ID`, `app_env.dart:25-28`) | Not recorded yet: add one row per signing key (debug / upload / Play app signing) with SHA-1 and client ID when created. No `GOOGLE_ANDROID_CLIENT_ID` key exists in `app_env.dart`. PRODUCT DECISION whether one is needed (Android client IDs are normally matched by package + SHA-1) | `218065211822-q4spo34bmo39vs63235gg8d3iq76tubh.apps.googleusercontent.com` (`--dart-define=GOOGLE_WEB_CLIENT_ID`, `app_env.dart:30-33`) |

Android release builds are signed with the debug key (`android/app/build.gradle.kts:56-59`). Any Android SHA-1 registered for Google today would be the debug key's; upload/Play keys do not exist in the repo. Signing is out of scope for agents (CLAUDE.md hard rules).

## Consent screen
- Status: Unknown — PRODUCT DECISION. Nothing in the repo records the OAuth consent screen state.
- Verification: Unknown — PRODUCT DECISION. Not needed until a sensitive or restricted scope is requested; none is requested today.

## Scopes in use
None requested in code (Places API (New) uses an API key, not a scope). No OAuth flow exists, so no scope string appears in `lib/`.

| Scope | Classification | Requested where (feature / file) | Why |
|---|---|---|---|
| (none) | | | |

Planned per legacy doc (not implemented), `docs/technical-architecture.md` §3: `calendar.calendarlist.readonly`, `calendar.events` plus an ID token used for group identity. Classification (sensitive / restricted) and the read/write split are not decided: the planned `calendar.events` is read/write, while the current Events screen only displays events and edits them in memory. PRODUCT DECISION before any build.

## APIs called
Places API (New) for address autocomplete (M6), no OAuth and no scope. Details, field masks, key restriction steps and privacy: `docs/integrations/google-places.md`. No other request to a Google host is made by the app.

| API | Endpoints | Auth (OAuth / API key) | Key restrictions |
|---|---|---|---|
| Places API (New) | `POST https://places.googleapis.com/v1/places:autocomplete`, `GET https://places.googleapis.com/v1/places/{id}` | API keys `GOOGLE_PLACES_API_KEY_IOS` / `GOOGLE_PLACES_API_KEY_ANDROID` (one per platform), header `X-Goog-Api-Key` | To be created by Marcus: iOS key restricted to the bundle ID, Android key to package + SHA-1s, both restricted to Places API (New) with a daily quota cap. Android `X-Android-Cert` is not sent yet. See `google-places.md` |

Related config that exists but is unused: `GOOGLE_MAPS_API_KEY` (`app_env.dart:35-38`) has no reader anywhere in `lib/` (address autocomplete is a static list, `lib/features/places/models/place.dart:152-165,322-347`). A key is set in the local env files (value intentionally not recorded here); nothing in `lib/` reads it yet. Restrict it in Cloud Console to the APIs it will use and to bundle `tech.fenna.NavigateMyDay` / package `tech.fenna.navigatemyday` + SHA-1s. Any key put in it would be shipped in the app binary, so it must be restricted by platform (bundle ID / package + SHA-1) and API; the specific restrictions are Unknown — PRODUCT DECISION.

Planned per legacy doc (not implemented): Google Calendar v3 with a `nextSyncToken` reset daily and a full resync on HTTP 410; event id format `google:<calendarId>:<eventId>`; Google Maps deep links for navigation (URL builder only, no API key). Sync window today 00:00 through +30 days is implemented for sample data only (`lib/features/events/models/calendar_event.dart:259-275`).

## Known quirks
- Google is the default active calendar source (`app_settings.dart:179`), but its calendars, events and the account `alex@fenna.tech` are sample data (`app_settings.dart:463-485`, `calendar_event.dart:201-257`), not read from Google. Sample events have ids `sample-dentist`, `sample-care-team`, `sample-us-holidays`, `sample-pt` (`calendar_event.dart:205,218,232,244`); `google_primary` and `google_holidays` are their fake `calendarId`s (`calendar_event.dart:211,238,250`), alongside `group_family_care` (`:224`).
- `AppEnv.hasGoogleCredentials` is true if **either** the iOS or the web client ID is non-empty (`app_env.dart:55-56`). When false, the picker shows "OAuth client ID not configured in env — using preview calendars" (`lib/features/settings/calendar_picker_page.dart:54-58,120-152`). When true, nothing else changes: there is no sign-in button.
- Apple is hard-coded as "has credentials" (`calendar_picker_page.dart:55`), so Apple never shows that banner.
- All-day semantics are not mapped. Google's all-day end date is exclusive; the code has an `isAllDay` flag and a sample all-day event ending at 23:59:59 on its day (`calendar_event.dart:18,236`). CLAUDE.md requires explicit mapping when the Google read is built.
- Read-only calendars (holidays) are modeled via `isWritable` (`app_settings.dart:478-484`, `calendar_event.dart:37`): editing and deleting are hidden for them (`event_detail_sheet.dart:122-135,446`).
- Per-source primary/extra calendar choice exists in memory (`app_settings.dart:130-161,511-524`) but the Events screen ignores it (`calendar_event.dart:259-275`).
- Open decisions that block a real Google build: Android client/SHA-1 strategy; read-only vs read/write scope; where Google tokens are stored (no secure-storage package; `docs/technical-architecture.md` plans Keychain); whether the Google ID token is sent to the NMD backend as `provider` + `idToken` (the client already accepts these fields, `nmd_api_client.dart:126-155`, but no caller passes them).
