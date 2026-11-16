# Microsoft integration (project-specific)

No secrets in this file. Client IDs and tenant IDs are fine to record here.

**Status: foundation in place (calendar-integration slice A, 2026-11-15); sign-in and Graph calls not implemented yet.** The package, platform config, `CalendarProvider` contract, third-party Dio factory and drift cache exist; `MicrosoftCalendarProvider` (sign-in, calendar list, delta sync, write-back) is slice C. As of this slice no MSAL sign-in or Graph call runs in `lib/`. The compile-time "is a client ID configured" check and sample data labeled Microsoft remain (`lib/core/config/app_env.dart`; `lib/data/fakes/sample_calendars.dart`).

## Package choices
- Auth: `msal_auth` ^3.5.3 (`pubspec.yaml`; native MSAL, `SingleAccountPca`). Chosen 2026-11-15 (Marcus). Requires iOS 16.0 (the app's deployment target was raised from 15.0 to 16.0 in the three project-level build configs of `ios/Runner.xcodeproj/project.pbxproj`) and Android SDK 21 (the app's minSdk is Flutter's default 24, so no bump). Since 3.4.0 the plugin handles the iOS redirect callback itself, so `AppDelegate.swift` / `SceneDelegate.swift` need no change.
- Graph: REST over dio through `createProviderDio` (`lib/data/http/provider_dio.dart`), separate from the NMD client (bearer token only, one refresh on 401, retries for idempotent methods on 429/502/503/504 honoring `Retry-After`). Errors map through `mapProviderError`.
- Tokens: MSAL keeps them (Keychain on iOS via group `com.microsoft.adalcache`, encrypted storage on Android). The app persists only the MSAL account identifier (`nmd.msal.accountID` in `SecureStore`, slice C). Nothing token-related is logged.
- Broker: off, as in the Swift app. iOS: `AppleConfig(broker: Broker.safariBrowser)`; Android: `broker_redirect_uri_registered: false`, `authorization_user_agent: BROWSER` in `assets/msal/android_options.json`.
- Microsoft Graph v1.0 (slice C, not implemented): event id format `ms:<eventId>`; one account; read and write.

## Registration
All builds share one app identity; dev/prod/demo differ only in `env/<name>.json` values. Android needs one redirect URI per signing key (debug, upload, Play app signing). IDs are recorded below and are supplied at build time via `env/<name>.json` (read through `--dart-define`; `.env.example` lists `MSAL_CLIENT_ID=` and `MSAL_TENANT_ID=` with no values).

| Build | Bundle ID / package | Client ID | Authority (common / organizations / consumers / tenant) | iOS redirect | Android redirects (debug / upload / Play hash) |
|---|---|---|---|---|---|
| All builds (one identity) | iOS `tech.fenna.NavigateMyDay` (`ios/Runner.xcodeproj/project.pbxproj`); Android `tech.fenna.navigatemyday` (`android/app/build.gradle.kts`) | `6c73dc65-375a-455a-9236-3bfd72391a66` (`--dart-define=MSAL_CLIENT_ID`, `app_env.dart`) | `common` (any work/school account + personal Microsoft accounts). `AppEnv.msalTenant` returns `MSAL_TENANT_ID`, or `common` when it is empty. Entra app registered in home tenant `8d4ed423-3d1e-446e-a936-9ba184ae1693`; Supported account types must be "Accounts in any organizational directory and personal Microsoft accounts" (not yet confirmed). Android's `assets/msal/android_options.json` fixes the audience to `AzureADandPersonalMicrosoftAccount` (= `common`); a non-`common` tenant needs that file changed too | `msauth.tech.fenna.NavigateMyDay://auth` (what MSAL derives from the bundle ID; set as the `msauth.$(PRODUCT_BUNDLE_IDENTIFIER)` URL type in `ios/Runner/Info.plist`). Marcus is registering it in Entra; not yet confirmed | debug: `msauth://tech.fenna.navigatemyday/GrnXjN3CEbJYHbfz92yh9UJEtOc%3D` (signature hash `GrnXjN3CEbJYHbfz92yh9UJEtOc=`, matches `~/.android/debug.keystore`; release builds are also signed with the debug key today). Marcus is registering it; not yet confirmed. Upload and Play app signing hashes: not created yet |

Platform config done in slice A:
- iOS `ios/Runner/Info.plist`: URL type `msauth.$(PRODUCT_BUNDLE_IDENTIFIER)`; `LSApplicationQueriesSchemes` `msauthv2`, `msauthv3`. `ios/Runner/Runner.entitlements` (new, referenced by the three Runner build configs): keychain group `$(AppIdentifierPrefix)com.microsoft.adalcache`; this needs the Keychain Sharing capability on the App ID, which Xcode automatic signing adds.
- Android `AndroidManifest.xml`: `ACCESS_NETWORK_STATE`; `com.microsoft.identity.client.BrowserTabActivity` (exported) with scheme `msauth`, host `tech.fenna.navigatemyday`, path `/GrnXjN3CEbJYHbfz92yh9UJEtOc=`. Each additional signing key needs its own `data` element and Entra redirect URI.
- Android MSAL options file `assets/msal/android_options.json` (registered in `pubspec.yaml`): account mode `SINGLE`, authority AAD / `AzureADandPersonalMicrosoftAccount`, broker off, browser sign-in, PII logging off. It holds no client ID or redirect URI (`SingleAccountPca.create` adds them from Dart). It is deliberately not named `msal_config*.json`, which `.gitignore` excludes.

Note for registration: the Android package and iOS bundle ID differ in case (`tech.fenna.navigatemyday` vs `tech.fenna.NavigateMyDay`). An Entra registration must use the right value per platform. Registration changes need Marcus's approval (CLAUDE.md hard rules).

## Account types supported
DECIDED (2026-11-15): any account. Authority `common`; supports work/school accounts from any tenant and personal Microsoft accounts. Note: some organizations require admin consent for third-party apps; their users may see an approval-required screen.

Evidence (the code does not request a sign-in): the onboarding copy describes the source as "Exchange & Office 365 work accounts" (`lib/features/onboarding/onboarding_flow.dart:295`; this string appears only in onboarding, not in the picker) while the sample calendar account is a personal address `alex@outlook.com` (`app_settings.dart:490`) (context for the decision above).

## Scopes in use
Requested by `MicrosoftCalendarProvider` (slice C) when the user connects Microsoft, the point of use. MSAL adds `openid`, `profile` and `offline_access` itself (the refresh token).

| Scope | Admin consent? | Personal accounts supported? | Requested where | Why |
|---|---|---|---|---|
| `User.Read` | No (user-consentable) | Yes | Calendar integration, Microsoft provider (slice C, `lib/data/calendars/`) | Account label (UPN) |
| `Calendars.ReadWrite` | No by default (user-consentable); a tenant policy can require admin approval | Yes | same | Read calendars and events, create / edit / delete events (write-back, decided 2026-11-15) |

A user in a tenant that blocks user consent gets an admin-approval screen they cannot resolve; the provider maps it to a distinct failure (slice C), not a generic error. `Calendars.ReadWrite.Shared` and `Calendars.Read` are not requested.

## Graph endpoints called
Not called yet (slice C). Planned, base `https://graph.microsoft.com/v1.0`, every request with `Prefer: outlook.timezone="UTC"` (events also `odata.maxpagesize=200`):

| Endpoint | $select | Paging / delta | Notes |
|---|---|---|---|
| `GET /me/calendars` | `id,name,hexColor,canEdit` | `$top=100`, follow `@odata.nextLink` | Writable = `canEdit` (default true). Sorted by name |
| `GET /me/calendars/{id}/calendarView/delta?startDateTime=&endDateTime=` | None, as in the Swift app (no `$select`). Whether `calendarView/delta` accepts `$select` is not verified: slice C must check before adding one. `body` and `bodyPreview` are never read into the model | Follow `@odata.nextLink`; store `@odata.deltaLink` as the sync token | `@removed` or `isCancelled` removes. 410, or 400 while holding a token: one full resync, then `gone` |
| `POST /me/calendars/{id}/events`, `PATCH /me/events/{id}`, `DELETE /me/events/{id}` | | | Never sends `body`. DELETE 404/410 = success. POST/PATCH are never auto-retried. Ids are percent-encoded per path segment |

Event times are UTC without an offset (`2026-10-24T16:00:00.0000000`); the data layer reads them as UTC. All-day events are mapped to local dates from the date part (verify on a live account that Graph returns midnight). Fetch window: local today 00:00 to local today + 31 days 00:00, sent as UTC. Synced events are cached on device (`lib/data/calendars/calendar_cache.dart`); delta links are reset daily.

## Known quirks
- Microsoft is selectable as the active source (`app_settings.dart:16-20`, `onboarding_flow.dart:293-301`, `calendar_picker_page.dart:98-108`), but its calendars (`ms_calendar`, `ms_projects`, `ms_holidays`) and the account `alex@outlook.com` are sample data (`app_settings.dart:486-508`). Switching source changes the badge and the calendar picker list, and also the editor's writable destinations via `activeCalendars` (`calendar_event.dart:391-402`); the Events list keeps the same sample events (`calendar_event.dart:190-192,259-275`).
- `AppEnv.hasMicrosoftCredentials` is true if `MSAL_CLIENT_ID` is non-empty (`app_env.dart:58`). When false, the picker shows "OAuth client ID not configured in env — using preview calendars" (`calendar_picker_page.dart:54-58,120-152`). When true, nothing else changes: there is no sign-in button.
- `MSAL_TENANT_ID` is read through `AppEnv.msalTenant` (empty -> `common`); nothing calls it until slice C.
- All-day and time zone handling are not mapped. The legacy plan asks Graph for UTC times (`Prefer: outlook.timezone="UTC"`), but all `DateTime`s in the app are local and there is no UTC handling (`calendar_event.dart:176,259-264`). Graph's all-day events (date-time with `isAllDay`) need an explicit mapping when built (CLAUDE.md dates rule).
- Read-only calendars (holidays) are modeled via `isWritable` (`app_settings.dart:501-507`), and editing/deleting is hidden for them (`event_detail_sheet.dart:122-135,446`).
- Decided 2026-11-15 (were open): authority `common`; scopes `User.Read` + `Calendars.ReadWrite`; library `msal_auth`; the account id is the only value the app stores; the Microsoft ID token is NOT sent to the NMD backend.
