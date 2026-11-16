# App map

Maintained by `app-bridge`. Terse, factual, with paths. Update it whenever something is found missing.

State as of the baseline import (2026-11-14). Everything below is confirmed in code; "none" means the code was searched and nothing exists. See `docs/legacy-inventory.md` for per-file status and risks.

Stack in one line: Flutter, no packages beyond `flutter` and `cupertino_icons` (dev: `flutter_test`, `flutter_lints`; `pubspec.yaml:30-47`), no router, hand-rolled `ChangeNotifier` controllers, all data in memory (sample data), no flavors.

## Routes

There is no router. `MaterialApp(home:)` swaps `OnboardingFlow` / `AppShell` (`lib/main.dart:58-72`); tabs are an `IndexedStack` (`lib/app/app_shell.dart:101-118`); everything else is an imperative `Navigator.push` or modal.

| Route | Screen widget | Guard (auth / provider) | Entry points |
|---|---|---|---|
| `home:` (onboarding) | `OnboardingFlow` (4 steps, `lib/features/onboarding/onboarding_flow.dart:26-30,113-118`) | `!SettingsController.hasOnboarded` (`main.dart:64`). **Default is `true`** (`lib/features/settings/models/app_settings.dart:165`) so it is not shown on cold start | Settings -> "Replay onboarding" (`lib/features/settings/settings_page.dart:290-293`); onboarding's "Join a shared group" just completes onboarding (`main.dart:67-69`) |
| `home:` (app) | `AppShell` (`main.dart:71`) | `hasOnboarded == true`. No sign-in gate | Cold start |
| Tab 0 "Next Up" | `HomePage` (`lib/features/home/home_page.dart`), or `AssistedCareHomePage` when `assistedCareEnabled` (`app_shell.dart:88-98`) | `assistedCareEnabled` | Bottom bar (`app_shell.dart:144-150`) |
| Assisted Care, no tabs | `AssistedCareHomePage` as the whole screen (`app_shell.dart:76-86`) | `assistedCareEnabled && !showPageBar` | Settings -> Assisted Care toggle (`settings_page.dart:229-235`); onboarding step 4 toggle (`onboarding_flow.dart:826-829`). Back to Settings via its gear (`lib/features/assisted_care/assisted_care_home_page.dart:143-168`, which pushes `SettingsPage` inside a new `Scaffold`) |
| Tab 1 "Events" | `EventsPage` (`lib/features/events/events_page.dart`) | none | Bottom bar (`app_shell.dart:151-157`); Next Up empty-state "View Events" (`home_page.dart:386`) |
| Tab 2 "Places" | `PlacesPage` (`lib/features/places/places_page.dart`) | none | Bottom bar; Next Up empty-state "Saved Places" (`home_page.dart:399`) |
| Tab 3 "Settings" | `SettingsPage` (`settings_page.dart`) | none | Bottom bar (`app_shell.dart:165-171`) |
| Push | `CalendarPickerPage` (`lib/features/settings/calendar_picker_page.dart`) | none | Settings -> Calendar source (`settings_page.dart:188-202`) |
| Push | `AppearancePage` (`lib/features/settings/appearance_page.dart`) | none | Settings -> Appearance & icon (`settings_page.dart:263-277`) |
| Push | `GroupsHubPage` (`lib/features/groups/groups_hub_page.dart`) | none | Settings -> Shared groups (`settings_page.dart:204-219`) |
| Push | `GroupDetailPage` (`lib/features/groups/group_detail_page.dart`) | none (no role gating) | Hub row tap (`groups_hub_page.dart:319-327`); after create (`:78-85`) or join (`:176-183`) |
| Modal sheet | `EventDetailSheet` (`lib/features/events/widgets/event_detail_sheet.dart`) | none | Event row tap (`events_page.dart:25-36`) |
| Modal sheet | `EventEditorSheet` (`lib/features/events/widgets/event_editor_sheet.dart`) | none | Events "+" (`events_page.dart:113`); detail "Edit" if writable (`event_detail_sheet.dart:122-135`) |
| Modal sheet | `PlaceEditorSheet` (`lib/features/places/widgets/place_editor_sheet.dart`) | none | Places "+" or row tap (`places_page.dart:29-35,72,114`) |
| Modal sheet | `GroupInviteMembersSheet` (`lib/features/groups/widgets/group_invite_members_sheet.dart`) | none | Group detail "Members" (`group_detail_page.dart:95-101,204`) |
| Modal sheet | `PermissionRecoverySheet` (`lib/features/settings/widgets/permission_recovery_sheet.dart:21-37`) | none | Events banner "Fix" (`events_page.dart:174`); picker "Fix access" (`calendar_picker_page.dart:193`); debug rows (`onboarding_flow.dart:310`, `settings_page.dart:301`) |
| Modal sheet | Home stop detail (private `_showStopDetailSheet`, `home_page.dart:59-150`) | none | Next Up card tap |
| Action sheets / dialogs | Travel mode, Maps app (`settings_page.dart:23-101`); destination, date-time pickers (`event_editor_sheet.dart:167-273`); create group, mock QR scanner (`groups_hub_page.dart:35,101`) | none | In-screen |
| Deep links | **none** (no URL scheme on iOS, no intent filter on Android; see Platform) | | |
| Notifications | **none** | | |

## State ownership

All state is in memory. Nothing is persisted (no storage package, no file I/O). Every controller is constructed with its **sample data** (see legacy-inventory.md, risk 1).

| State | Owner (provider/bloc) | Path | Persisted? |
|---|---|---|---|
| Settings, onboarding flag, calendar source/choices, permission state | `SettingsController` (`ChangeNotifier`), created in `_NavigateMyDayAppState` (`main.dart:34`), passed down by constructor | `lib/features/settings/models/app_settings.dart:164` | No |
| Next Up stops, banner notice | `HomeController`, created in `_AppShellState` (`app_shell.dart:40`) | `lib/features/home/models/home_stop.dart:139` | No |
| Places, search query, filter | `PlacesController` (`app_shell.dart:41`) | `lib/features/places/models/place.dart:109` | No |
| Calendar events, travel overrides, 30-day grouping | `EventsController` (`app_shell.dart:49-50`); listens to `SettingsController` (`calendar_event.dart:180`) | `lib/features/events/models/calendar_event.dart:171` | No |
| Groups, tokens (map), members/places/events/day sheets per group, sync cursor | `GroupsController` built **without an API client** (`app_shell.dart:42`) | `lib/features/groups/controllers/groups_controller.dart:8` | No |
| Selected tab | `_AppShellState._currentIndex` | `app_shell.dart:35` | No |
| Day-sheet selection, tab, onboarding step, editor form fields | widget `State`s | `group_detail_page.dart:24-26`, `onboarding_flow.dart:24`, `event_editor_sheet.dart:26-34` | No |

`AppShell` and `NavigateMyDayApp` each fall back to creating their own `SettingsController` when none is injected (`main.dart:31-36`, `app_shell.dart:43-48`); tests rely on injection.

## Screen data sources

"Repository" is none everywhere: controllers hold the data and, in `GroupsController`, call the API client directly (`groups_controller.dart:250-258`).

| Screen | Data | Source (backend / Google / Microsoft / local) | Repository |
|---|---|---|---|
| Next Up (`HomePage`) | Stops with pre-formatted time labels, ETA, leave-by | **Local sample** (`home_stop.dart:149-186`). Not linked to Events | none |
| Assisted Care home | Same stops; "care places" = shared or pinned places (first 4, else first 4). Spec: `docs/design/assisted-care/spec.md` | **Local sample** (`assisted_care_home_page.dart:87-95`) | none |
| Events | Events in [today 00:00, +30 days] by `startsAt`, sorted, grouped by local day; ETA from fixed table | **Local sample** (`calendar_event.dart:201-257,259-275,314-324`). No Google/Microsoft/Apple read. Spec: `docs/design/events/spec.md` | none |
| Event detail / editor | The event, writable destinations (active-source calendars that are writable, plus a hard-coded "Family Care" group), saved-place chips, address suggestions | **Local** (`calendar_event.dart:391-411`, `place.dart:322-347`) | none |
| Places | Places, search (name/address/Siri/group), filter, sections | **Local sample** (`place.dart:113-145,196-262`) | none |
| Settings, Appearance, Calendar picker | Preferences; calendars per source (sample accounts `alex@fenna.tech`, `alex@outlook.com`) | **Local** (`app_settings.dart:164-526`) | none |
| Groups hub / detail / invite sheet | Groups, members, places, events, day sheets | **Local sample** (`groups_controller.dart:82-157`). The NMD backend client exists (`lib/features/groups/data/nmd_api_client.dart`) but is never wired, and `syncAll` / `loadMembers` have no UI caller | none |

### NMD backend (fenna.tech) contract, as implemented in the client

Only `lib/features/groups/data/nmd_api_client.dart` talks to the network (`dart:io` `HttpClient`, line 10). It is constructed only in tests.

- Base URL default `https://fenna.tech/api/nmd` (`nmd_api_client.dart:15`, `lib/core/config/app_env.dart:28-31`; the two are independent copies). Health URL `https://fenna.tech/api/health` (`:16`).
- Headers: `Content-Type: application/json` (`:53`), `X-Device-Id: <deviceId>` (`:54`; constructor asserts 8-128 chars, `:18-21`), `Authorization: Bearer <group token>` when a token is given (`:56-58`), `Idempotency-Key` on non-GET if the caller supplies one (`:60-64`). The device id is never put in the JSON body (covered by `test/features/groups/nmd_api_client_test.dart:38`).
- Endpoints: `GET /api/health` (:31); `POST /groups` (:126); `POST /groups/join` (:157); `POST /groups/restore` (:192); `POST /sync` with `{tokens, cursor}` (:219); `PATCH /groups/:id` rename or `rotateCode` (:238); `DELETE /groups/:id` (:268); `DELETE /groups/:id/members/me` (:282); `PATCH /groups/:id/members/me` (:296); `GET /groups/:id/members` (:323); `DELETE /groups/:id/members/:memberId` (:349); `POST/PATCH/DELETE /groups/:id/places[/:placeId]` (:362, :395, :426); `POST/PATCH/DELETE /groups/:id/events[/:eventId]` (:439, :476, :511); `PUT /groups/:id/daysheet/:date` with `{eventIds}` (:524).
- Sync rules in `GroupsController.syncAll` (`groups_controller.dart:568-613`): loop while `hasMore`; on 410/`gone` reset cursor and retry (no cap); on 401/`unauthorized`, call `restoreTokens` once then retry. `_applySyncResponse` (:186-232) applies tombstones (`deleted*Ids`, `revokedGroupIds`) then upserts. Only the 410 path is tested (`nmd_api_client_test.dart:163-232`); the 401 restore path is untested.
- Errors: HTTP >= 400 throws `NmdApiException(statusCode, code, message)` (`lib/features/groups/models/group_models.dart:552-597`); code defaults map 400/401/403/404/409/410 to `bad_request`/`unauthorized`/`forbidden`/`not_found`/`conflict`/`gone`, else `server` (`:575-592`). Controller methods store `e.toString()` in `_error` and rethrow, except `syncAll`, which stores the error and swallows it (`groups_controller.dart:607-609`). The UI shows the raw text in SnackBars.
- JSON parsing accepts both camelCase and snake_case keys (`group_models.dart:51-64`, `:441-494`).
- Group roles: `owner`, `editor`, `viewer` (`group_models.dart:1-32`). `canEdit` exists but is never used by the UI.
- Not in the code (planned per `docs/technical-architecture.md`, unconfirmed): Keychain device id/tokens, outbox with attempts and permanent-error handling, skipping pending ids on sync.

## Auth and permission states

There is no user sign-in anywhere in the app. Group access is by per-group bearer token (fake values today).

| State | How detected | Where handled |
|---|---|---|
| Signed out | No concept. No auth code, no packages | n/a |
| Google not connected / scope missing | `AppEnv.hasGoogleCredentials` = either client-id compile-time define non-empty (`app_env.dart:33-34`). Presence is the only check; no token, no scopes | Info banner "OAuth client ID not configured in env — using preview calendars" on the active Google source (`calendar_picker_page.dart:54-58,120-152`). Nothing else changes when credentials are present |
| Microsoft not connected / admin consent required | `AppEnv.hasMicrosoftCredentials` = `MSAL_CLIENT_ID` non-empty (`app_env.dart:36`). Consent state is not modeled | Same banner path (`calendar_picker_page.dart:57`) |
| OS permission denied (calendar) | `SettingsController.permissionState` enum `fullAccess/writeOnly/denied/notDetermined` (`app_settings.dart:70-79`); default `fullAccess` (`:180`); **never read from the OS**, only changed by `setPermissionState` | Events banner when not `fullAccess` (`events_page.dart:59-60,126-192`); picker warning when `writeOnly`/`denied` (`calendar_picker_page.dart:50-52,155-212`); `PermissionRecoverySheet` with a "Grant Full Access (Preview)" button that sets the state (`permission_recovery_sheet.dart:194-199`) and an "Open iOS Settings" button that is only a SnackBar (`:165-171`) |
| OS permission denied (location, notifications) | Two in-memory bools `locationAlertsGranted`, `notificationsGranted`, default `true` (`app_settings.dart:181-182`) | Onboarding step 3 toggles only (`onboarding_flow.dart:497,563`). No OS request, no handling of denial |
| Camera (QR scan) | Not requested; the scanner is a mock dialog (`groups_hub_page.dart:100-155`) | n/a |
| Group token missing/expired (401) | `NmdApiException` 401 / `unauthorized` | `GroupsController.syncAll` restore-once logic (`groups_controller.dart:593-601`); untested; not reachable from UI |
| Group role (owner/editor/viewer) | `SharedGroup.role` (`group_models.dart:38`) | Only owner-vs-not in the invite/members sheet (`group_invite_members_sheet.dart:367,550`). Viewers get the same Events/Places/Day-sheet UI |

## Shared components and tokens

| Component | Path | Use for |
|---|---|---|
| `AppPalette` (`ThemeExtension`; `background`, `surface`, `foreground`, `mutedForeground`, `border`, `primary`, `primaryForeground`, `primarySoft`, `primarySoftForeground`, `success`, `warning`, `warningSoft`, `error`; light + dark) | `lib/core/theme/app_theme.dart:6-123` | All semantic color. Read via `context.palette` (`:126-128`) |
| `AppTextStyles.tabular(style)` | `lib/core/theme/app_theme.dart:131-141` | Tabular figures for times and counts. This is the whole type system: no scale, no spacing or radius tokens |
| `AppTheme.light` / `AppTheme.dark` (Material 3, Cupertino page transitions on all platforms) | `lib/core/theme/app_theme.dart:144-213` | `MaterialApp` themes (`main.dart:60-62`) |
| `NextStopHeroCard`, `LaterTodayStopCard` | `lib/features/home/widgets/` | Next Up cards (take `HomeStop`) |
| `EventRowCard` | `lib/features/events/widgets/event_row_card.dart` | Event list row (read-only lock / Group badge / ETA pill) |
| `PlaceRowCard` (+ static `iconForCategory`) | `lib/features/places/widgets/place_row_card.dart:20` | Place row with Siri pill and Go |
| `PermissionRecoverySheet.show` | `lib/features/settings/widgets/permission_recovery_sheet.dart:21` | Permission recovery modal |
| `GroupInviteMembersSheet.show` | `lib/features/groups/widgets/group_invite_members_sheet.dart:20` | Invite + members modal |
| `PlaceEditorSheet.show` | `lib/features/places/widgets/place_editor_sheet.dart:18` | Add/edit place modal |
| Private, not reusable as-is: `_NavBarItem` (`app_shell.dart:180`), `_SettingsNavRow` / `_SettingsSwitchRow` / `_SettingsBadge` (`settings_page.dart:364-526`), `_FeatureCard` / `_CalendarOptionCard` (`onboarding_flow.dart:865,939`), `_MemberRow` (`group_invite_members_sheet.dart:635`) / `_RoleBadge` (`:730`) | | Candidates to promote when design asks for them |
| Reused patterns (not components): `CupertinoSlidingSegmentedControl` for segmented choices, `CupertinoSwitch` rows, rounded bordered cards (radius 14-20, 1 px `palette.border`), 44 pt minimum tap targets | many | |

## Platform differences

- **Bundle / application IDs**: iOS `PRODUCT_BUNDLE_IDENTIFIER = tech.fenna.navigatemyday` (`ios/Runner.xcodeproj/project.pbxproj:387,569,592`; tests target `.RunnerTests`); Android `applicationId` and `namespace` `tech.fenna.navigatemyday` (`android/app/build.gradle.kts:8,19`). They differ in case; `docs/legacy/README.md` wrongly says both are the iOS form.
- **No flavors**: no `productFlavors` in `android/app/build.gradle.kts`; iOS has only the default scheme. Config comes from `--dart-define` via `String.fromEnvironment` (`lib/core/config/app_env.dart`): `GOOGLE_IOS_CLIENT_ID`, `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_MAPS_API_KEY`, `MSAL_CLIENT_ID`, `MSAL_TENANT_ID`, `NMD_API_BASE_URL`. `.env.example` lists them; nothing loads a file.
- **Android release signing** uses the debug config (`android/app/build.gradle.kts:34-36`). Not for store release.
- **Permissions and deep links**: none declared. `AndroidManifest.xml` has no `<uses-permission>` and only the MAIN/LAUNCHER intent filter (`:23-26`); `ios/Runner/Info.plist` has no calendar, location, camera usage strings and no URL types. The only Swift sources in `ios/Runner/` are `AppDelegate.swift` and `SceneDelegate.swift`; no widget, CarPlay, intents, entitlements or native channels.
- **iOS-first UI on both platforms**: Cupertino widgets and Cupertino page transitions are forced for Android and desktop (`app_theme.dart:145-154`); permission copy says "iOS Settings" regardless of platform (`permission_recovery_sheet.dart:142,168,182`).
- **Size classes / orientation**: no `LayoutBuilder`, `OrientationBuilder`, `textScaler` or adaptive layout in `lib/`; the only `MediaQuery` use is the place editor sheet's height cap and keyboard inset (`place_editor_sheet.dart:254,258`). iOS `Info.plist:56-67` allows portrait + landscape on iPhone and all four orientations on iPad, so landscape and iPad layouts are unspecified and untested (tests use fixed sizes, e.g. `events_page_test.dart:47-48`).
- **Background / notifications / location**: none implemented on either platform.
- **Tests**: `flutter test` widget tests only (`test/`); no goldens, no `integration_test/`.
