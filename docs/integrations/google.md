# Google integration (project-specific)

No secrets in this file. Client IDs are public identifiers and are fine to record here.

**Status: not implemented.** As of the baseline import there is no Google sign-in and no Google API call anywhere in `lib/`. The only Google-related code is a compile-time "is a client ID configured" check and sample data that is labeled Google (`lib/core/config/app_env.dart:3-16,33-34`; `lib/features/settings/models/app_settings.dart:463-485`). Everything below is what the code confirms; the "Planned" notes come from `docs/technical-architecture.md` and are not implemented.

## Package choices
- Sign-in: Not implemented yet. `pubspec.yaml:30-47` has no `google_sign_in` (or any third-party package).
- API access: Not implemented yet. No `googleapis`, no REST client for Google. The only HTTP client in the app is `dart:io` `HttpClient` inside `lib/features/groups/data/nmd_api_client.dart:10`, and it talks only to the NMD backend.
- Planned per legacy doc (not implemented): Google Calendar v3 (`docs/technical-architecture.md` §3).

## Clients per flavor
There are no flavors (no `productFlavors` in `android/app/build.gradle.kts`; iOS has only the default scheme). Client IDs are read from compile-time defines and are empty in the repo (`.env.example:1-3` lists the keys with no values; nothing loads that file).

| Flavor | Bundle ID / package | iOS client ID | Android client (SHA-1s registered: debug / upload / Play) | Web (server) client ID |
|---|---|---|---|---|
| (single build, no flavors) | iOS `tech.fenna.NavigateMyDay` (`ios/Runner.xcodeproj/project.pbxproj:387,569,592`); Android `tech.fenna.navigatemyday` (`android/app/build.gradle.kts:8,19`) | `--dart-define=GOOGLE_IOS_CLIENT_ID` (`app_env.dart:3-6`); value not recorded in the repo | Unknown. No Android client or SHA-1 appears in the repo; no `GOOGLE_ANDROID_CLIENT_ID` key exists in `app_env.dart`. PRODUCT DECISION whether one is needed (Android client IDs are normally matched by package + SHA-1) | `--dart-define=GOOGLE_WEB_CLIENT_ID` (`app_env.dart:8-11`); value not recorded in the repo |
| dev | Not implemented yet | Not implemented yet | Not implemented yet | Not implemented yet |
| beta | Not implemented yet | Not implemented yet | Not implemented yet | Not implemented yet |
| prod | Not implemented yet | Not implemented yet | Not implemented yet | Not implemented yet |

Android release builds are signed with the debug key (`android/app/build.gradle.kts:34-36`). Any Android SHA-1 registered for Google today would be the debug key's; upload/Play keys do not exist in the repo. Signing is out of scope for agents (CLAUDE.md hard rules).

## Consent screen
- Status: Unknown — PRODUCT DECISION. Nothing in the repo records the OAuth consent screen state.
- Verification: Unknown — PRODUCT DECISION. Not needed until a sensitive or restricted scope is requested; none is requested today.

## Scopes in use
None requested in code. No OAuth flow exists, so no scope string appears in `lib/`.

| Scope | Classification | Requested where (feature / file) | Why |
|---|---|---|---|
| (none) | | | |

Planned per legacy doc (not implemented), `docs/technical-architecture.md` §3: `calendar.calendarlist.readonly`, `calendar.events` plus an ID token used for group identity. Classification (sensitive / restricted) and the read/write split are not decided: the planned `calendar.events` is read/write, while the current Events screen only displays events and edits them in memory. PRODUCT DECISION before any build.

## APIs called
None. No request to a Google host is made by the app.

| API | Endpoints | Auth (OAuth / API key) | Key restrictions |
|---|---|---|---|
| (none) | | | |

Related config that exists but is unused: `GOOGLE_MAPS_API_KEY` (`app_env.dart:13-16`) has no reader anywhere in `lib/` (address autocomplete is a static list, `lib/features/places/models/place.dart:152-165,322-347`). Any key put in it would be shipped in the app binary, so it must be restricted by platform (bundle ID / package + SHA-1) and API; restrictions are Unknown — PRODUCT DECISION.

Planned per legacy doc (not implemented): Google Calendar v3 with a `nextSyncToken` reset daily and a full resync on HTTP 410; event id format `google:<calendarId>:<eventId>`; Google Maps deep links for navigation (URL builder only, no API key). Sync window today 00:00 through +30 days is implemented for sample data only (`lib/features/events/models/calendar_event.dart:259-275`).

## Known quirks
- Google is the default active calendar source (`app_settings.dart:179`), but its calendars, events and the account `alex@fenna.tech` are sample data (`app_settings.dart:463-485`, `calendar_event.dart:201-257`), not read from Google. Sample events have ids `sample-dentist`, `sample-care-team`, `sample-us-holidays`, `sample-pt` (`calendar_event.dart:205,218,232,244`); `google_primary` and `google_holidays` are their fake `calendarId`s (`calendar_event.dart:211,238,250`), alongside `group_family_care` (`:224`).
- `AppEnv.hasGoogleCredentials` is true if **either** the iOS or the web client ID is non-empty (`app_env.dart:33-34`). When false, the picker shows "OAuth client ID not configured in env — using preview calendars" (`lib/features/settings/calendar_picker_page.dart:54-58,120-152`). When true, nothing else changes: there is no sign-in button.
- Apple is hard-coded as "has credentials" (`calendar_picker_page.dart:55`), so Apple never shows that banner.
- All-day semantics are not mapped. Google's all-day end date is exclusive; the code has an `isAllDay` flag and a sample all-day event ending at 23:59:59 on its day (`calendar_event.dart:18,236`). CLAUDE.md requires explicit mapping when the Google read is built.
- Read-only calendars (holidays) are modeled via `isWritable` (`app_settings.dart:478-484`, `calendar_event.dart:37`): editing and deleting are hidden for them (`event_detail_sheet.dart:122-135,446`).
- Per-source primary/extra calendar choice exists in memory (`app_settings.dart:130-161,511-524`) but the Events screen ignores it (`calendar_event.dart:259-275`).
- Open decisions that block a real Google build: Android client/SHA-1 strategy; read-only vs read/write scope; where Google tokens are stored (no secure-storage package; `docs/technical-architecture.md` plans Keychain); whether the Google ID token is sent to the NMD backend as `provider` + `idToken` (the client already accepts these fields, `nmd_api_client.dart:126-155`, but no caller passes them).
