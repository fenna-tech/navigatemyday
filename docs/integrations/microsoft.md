# Microsoft integration (project-specific)

No secrets in this file. Client IDs and tenant IDs are fine to record here.

**Status: not implemented.** As of the baseline import there is no Microsoft sign-in and no Graph call anywhere in `lib/`. The only Microsoft-related code is a compile-time "is a client ID configured" check and sample data that is labeled Microsoft (`lib/core/config/app_env.dart:40-48,58`; `lib/features/settings/models/app_settings.dart:486-508`). Everything below is what the code confirms; "Planned" notes come from `docs/technical-architecture.md` and are not implemented.

## Package choices
- Auth: Not implemented yet. `pubspec.yaml:30-47` has no `msal_auth`, `flutter_appauth` or any third-party package. The compile-time keys are named for MSAL (`MSAL_CLIENT_ID`, `MSAL_TENANT_ID`, `app_env.dart:40-48`), but no MSAL library is present.
- Graph: Not implemented yet. No REST client for Graph. The only HTTP client in the app is `dart:io` `HttpClient` inside `lib/features/groups/data/nmd_api_client.dart:10`, which talks only to the NMD backend. (The template's "REST via dio" is not true: `dio` is not a dependency.)
- Planned per legacy doc (not implemented): MSAL for auth and Microsoft Graph v1.0 for calendars (`docs/technical-architecture.md` §3).

## Registration
All builds share one app identity; dev/prod/demo differ only in `env/<name>.json` values. Android needs one redirect URI per signing key (debug, upload, Play app signing). IDs are recorded below and are supplied at build time via `env/<name>.json` (read through `--dart-define`; `.env.example:4-5` lists `MSAL_CLIENT_ID=` and `MSAL_TENANT_ID=` with no values, and nothing loads that file).

| Build | Bundle ID / package | Client ID | Authority (common / organizations / consumers / tenant) | iOS redirect | Android redirects (debug / upload / Play hash) |
|---|---|---|---|---|---|
| All builds (one identity) | iOS `tech.fenna.NavigateMyDay` (`ios/Runner.xcodeproj/project.pbxproj:387,569,592`); Android `tech.fenna.navigatemyday` (`android/app/build.gradle.kts:19,29`) | `6c73dc65-375a-455a-9236-3bfd72391a66` (`--dart-define=MSAL_CLIENT_ID`, `app_env.dart:40-43`) | `common` (any work/school account + personal Microsoft accounts), from `MSAL_TENANT_ID` (`app_env.dart:45-48`). Decided 2026-11-15. Entra app registered in home tenant `8d4ed423-3d1e-446e-a936-9ba184ae1693`; registration's Supported account types must be "Accounts in any organizational directory and personal Microsoft accounts" (not yet confirmed). Note: `MSAL_TENANT_ID` is declared but never read in code | To register (not confirmed): `msauth.tech.fenna.NavigateMyDay://auth`. Not registered; `ios/Runner/Info.plist` has no URL types | To register (not confirmed): `msauth://tech.fenna.navigatemyday/<url-encoded base64 signature hash>` per signing key. `AndroidManifest.xml:23-26` has only MAIN/LAUNCHER; no redirect activity. Signature hashes unknown (release builds use the debug key, `android/app/build.gradle.kts:56-59`) |

Note for registration: the Android package and iOS bundle ID differ in case (`tech.fenna.navigatemyday` vs `tech.fenna.NavigateMyDay`); `docs/technical-architecture.md` §1 and the legacy README use the iOS form for both, which is wrong for Android. An Azure app registration must use the right value per platform. Registration changes need Marcus's approval (CLAUDE.md hard rules).

## Account types supported
DECIDED (2026-11-15): any account. Authority `common`; supports work/school accounts from any tenant and personal Microsoft accounts. Note: some organizations require admin consent for third-party apps; their users may see an approval-required screen.

Evidence (the code does not request a sign-in): the onboarding copy describes the source as "Exchange & Office 365 work accounts" (`lib/features/onboarding/onboarding_flow.dart:295`; this string appears only in onboarding, not in the picker) while the sample calendar account is a personal address `alex@outlook.com` (`app_settings.dart:490`); the intended mix of work/school and personal accounts is not settled. The authority (`common`, `organizations`, `consumers`, or a tenant) follows from this decision.

## Scopes in use
None requested in code.

| Scope | Admin consent? | Personal accounts supported? | Requested where | Why |
|---|---|---|---|---|
| (none) | | | | |

Planned per legacy doc (not implemented), `docs/technical-architecture.md` §3: `User.Read`, `Calendars.ReadWrite`, plus an ID token for group identity. Admin-consent behavior, personal-account support, and whether `offline_access` is used are not decided. `Calendars.ReadWrite` is write-capable, while the app today only displays events and edits them in memory. PRODUCT DECISION before any build.

## Graph endpoints called
None. No request to a Microsoft host is made by the app.

| Endpoint | $select | Paging / delta | Notes |
|---|---|---|---|
| (none) | | | |

Planned per legacy doc (not implemented): `/me/calendars/{id}/calendarView/delta` with headers `Prefer: outlook.timezone="UTC", odata.maxpagesize=200`; event id format `ms:<eventId>`. Not implemented: calendar list, event read/write, delta tokens, `$select` lists. Sync window today 00:00 through +30 days is implemented for sample data only (`lib/features/events/models/calendar_event.dart:259-275`).

## Known quirks
- Microsoft is selectable as the active source (`app_settings.dart:16-20`, `onboarding_flow.dart:293-301`, `calendar_picker_page.dart:98-108`), but its calendars (`ms_calendar`, `ms_projects`, `ms_holidays`) and the account `alex@outlook.com` are sample data (`app_settings.dart:486-508`). Switching source changes the badge and the calendar picker list, and also the editor's writable destinations via `activeCalendars` (`calendar_event.dart:391-402`); the Events list keeps the same sample events (`calendar_event.dart:190-192,259-275`).
- `AppEnv.hasMicrosoftCredentials` is true if `MSAL_CLIENT_ID` is non-empty (`app_env.dart:58`). When false, the picker shows "OAuth client ID not configured in env — using preview calendars" (`calendar_picker_page.dart:54-58,120-152`). When true, nothing else changes: there is no sign-in button.
- `MSAL_TENANT_ID` is declared but unused (`app_env.dart:45-48`).
- All-day and time zone handling are not mapped. The legacy plan asks Graph for UTC times (`Prefer: outlook.timezone="UTC"`), but all `DateTime`s in the app are local and there is no UTC handling (`calendar_event.dart:176,259-264`). Graph's all-day events (date-time with `isAllDay`) need an explicit mapping when built (CLAUDE.md dates rule).
- Read-only calendars (holidays) are modeled via `isWritable` (`app_settings.dart:501-507`), and editing/deleting is hidden for them (`event_detail_sheet.dart:122-135,446`).
- Open decisions that block a real Microsoft build: authority and account types; scope set and admin-consent handling; auth library choice; where tokens are stored (no secure-storage package; `docs/technical-architecture.md` plans Keychain and `nmd.msal.accountID`); whether the Microsoft ID token goes to the NMD backend as `provider` + `idToken` (the client accepts these fields, `nmd_api_client.dart:126-155`, but no caller passes them).
