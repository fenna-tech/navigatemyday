# Legacy inventory (former Gemini output)

Written by `app-bridge` (inventory mode) on the baseline import (branch `misc/legacy-inventory`). Code wins over docs. Every claim cites `path:line`. Nothing was moved or deleted.

## How "Live?" was decided

There is no router. Reachability was traced by imports from `lib/main.dart`, then by runtime navigation:

- `lib/main.dart:2-5` imports `app_shell`, `app_theme`, `onboarding_flow`, `app_settings`.
- `lib/main.dart:64-71`: `home:` is `OnboardingFlow` if `!hasOnboarded`, else `AppShell`.
- `lib/app/app_shell.dart:4-13` imports the five tab pages and the controller files. `app_shell.dart:101-118` is the `IndexedStack`.
- `lib/features/settings/settings_page.dart:4-10` imports `groups_hub_page`, `appearance_page`, `calendar_picker_page`, `permission_recovery_sheet`; they are pushed at `settings_page.dart:194,211,269,301`.
- `groups_hub_page.dart:6` -> `group_detail_page.dart:6` -> `group_invite_members_sheet.dart`. `groups_controller.dart:5-6` -> `nmd_api_client.dart`, `group_models.dart`.
- `events_page.dart:5-7` -> the three event widgets. `home_page.dart:5-6` -> two home widgets. `places_page.dart:5-6` -> two place widgets.
- `calendar_picker_page.dart:3` -> `app_env.dart`.

Result: **30 of 30 Dart files are import-reachable from `main.dart`: 27 `Live`, 3 `Live*` (live with a caveat), 0 dead files.** The caveats are in the table. Dead *members* inside live files are listed after the table.

## Files under `lib/`

Status is one of `LEGACY`, `MIGRATING`, or `MIGRATED` ("Spec exists?" is `No` for the rows that have no `docs/design/<feature>/spec.md` yet).

| Path | Live? | Contains | Spec exists? | Status |
|---|---|---|---|---|
| `lib/main.dart` | Live (entry, `main()` at :7) | UI (root `MaterialApp`), controller ownership (`SettingsController()` at :34) | No | LEGACY |
| `lib/app/app_shell.dart` | Live (`main.dart:71`) | UI (tabs, custom bottom bar), controller wiring (creates Home/Places/Groups/Events controllers, :40-50) | No | LEGACY |
| `lib/core/config/app_env.dart` | Live* (imported by `calendar_picker_page.dart:3`; only `hasGoogleCredentials` / `hasMicrosoftCredentials` are read, :56-57; the individual key values are never read elsewhere) | Config (`String.fromEnvironment`) | No | LEGACY |
| `lib/theme/app_theme.dart` (moved from `lib/core/theme/` in M5) | Live (`main.dart`, `context.palette` everywhere) | Theme tokens (`AppPalette` in `app_palette.dart`, `AppTextStyles`, `AppTheme`, `AppSpacing`/`AppRadius`/`AppSizes`/`AppStroke`/`AppMotion`) | Yes (`docs/design/theme/`) | MIGRATED |
| `lib/features/onboarding/onboarding_flow.dart` | Live* (`main.dart:65`). Not shown on cold start: `SettingsController` defaults `initialHasOnboarded = true` (`app_settings.dart:165`), so it appears only after "Replay onboarding" (`settings_page.dart:290-293`) | UI; stubs (permission toggles are plain bools, :497, :563; "Preview .writeOnly recovery" debug button, :309-333) | `docs/design/settings/spec.md` (S-R1..S-R44; PRODUCT DECISIONs open) | MIGRATED (M7) |
| `lib/features/settings/models/app_settings.dart` | Live (`main.dart:5`) | Model (enums, `CalendarInfo`, `CalendarChoice`), controller (`SettingsController`), **sample data** (3 sources x 3 calendars with fake accounts, :438-525) | `docs/design/settings/spec.md` (S-R1..S-R44; PRODUCT DECISIONs open) | MIGRATED (M7) |
| `lib/features/settings/settings_page.dart` | Live (`app_shell.dart:113`; also pushed from `assisted_care_home_page.dart:161`) | UI; debug row ("Permission recovery preview", :296-306) | `docs/design/settings/spec.md` (S-R1..S-R44; PRODUCT DECISIONs open) | MIGRATED (M7) |
| `lib/features/settings/appearance_page.dart` | Live (`settings_page.dart:271`) | UI (already on M5 tokens and l10n; the reference screen) | `docs/design/settings/spec.md` (S-R1..S-R44; PRODUCT DECISIONs open) | MIGRATED (M7) |
| `lib/features/settings/calendar_picker_page.dart` | Live (`settings_page.dart:196`) | UI; stub banner "using preview calendars" (:140) | `docs/design/settings/spec.md` (S-R1..S-R44; PRODUCT DECISIONs open) | MIGRATED (M7) |
| `lib/features/settings/widgets/permission_recovery_sheet.dart` | Live (`settings_page.dart:301`, `onboarding_flow.dart:310`, `events_page.dart:174`, `calendar_picker_page.dart:193`) | UI; stubs ("Open iOS Settings" is a SnackBar, :165-171; "Grant Full Access (Preview)" mutates state, :194-199) | `docs/design/settings/spec.md` (S-R1..S-R44; PRODUCT DECISIONs open) | MIGRATED (M7) |
| `lib/features/home/models/home_stop.dart` | Live (`app_shell.dart:9`) | Model (`HomeStop`, `HomeNotice`, `TravelMode` re-export, :2-4), controller (`HomeController`), **sample data** (3 stops with pre-formatted time strings, :132-169). M4 target: deleted, replaced by a derived provider over the events data (spec section 5); the seven `TravelMode` imports via this file are repointed first | `docs/design/home/spec.md` (H-R1–H-R36; PRODUCT DECISIONs open) | MIGRATED (M4; Home derives from events via `homeStopsProvider`) |
| `lib/features/home/home_page.dart` | Live (`app_shell.dart:90`) | UI; stubs (Route all and Start directions are SnackBars, :15-53); unreachable notice banner (:211-217,258-310). M4 target: Route all removed, real Maps hand-off, permission empty state, 24-hour setting honored | `docs/design/home/spec.md` (H-R1–H-R36; PRODUCT DECISIONs open) | MIGRATED (M4; Home derives from events via `homeStopsProvider`) |
| `lib/features/home/widgets/next_stop_hero_card.dart` | Live (`home_page.dart:222`) | UI; literal leave-by headline (:100-110), stored ETA pill (:76-95) | `docs/design/home/spec.md` (H-R1–H-R36; PRODUCT DECISIONs open) | MIGRATED (M4; Home derives from events via `homeStopsProvider`) |
| `lib/features/home/widgets/later_today_stop_card.dart` | Live (`home_page.dart:242`) | UI; literal leave-by text (:54) | `docs/design/home/spec.md` (H-R1–H-R36; PRODUCT DECISIONs open) | MIGRATED (M4; Home derives from events via `homeStopsProvider`) |
| `lib/features/events/models/calendar_event.dart` | Live (`events_provider.dart:10`, `events_page.dart:6`) | Re-export of the freezed `CalendarEvent` (now `lib/data/events/models/calendar_event.dart`) plus `EventDayGroup`. Controller `EventsController` replaced by Riverpod `Events` notifier in `lib/features/events/providers/events_provider.dart` (removed in M2). **Sample data** moved to `lib/data/fakes/sample_events.dart`, demo flavor only (removed from production in M2). **Stub ETAs** removed; ETAs derived on read from `etaEstimatorProvider` (removed in M2). Hand-rolled date formatting removed; `intl` via `lib/features/events/event_time_format.dart` (removed in M2). `restoreSampleEvents()` deleted (approved by Marcus, 2026-11-15); `setEvents` kept (covered by tests) | `` `docs/design/events/spec.md` (R1–R43, all DECIDED) `` | MIGRATED |
| `lib/features/events/events_page.dart` | Live (`app_shell.dart:103`) | UI (`ConsumerWidget`, reads `eventsProvider`). Permission copy moved to `events_strings.dart` (M2). Still takes `placesController` (legacy `ChangeNotifier`, see Places). Literal strings and hard-coded spacing remain until M5 | `` `docs/design/events/spec.md` (R1–R43, all DECIDED) `` | MIGRATED |
| `lib/features/events/widgets/event_row_card.dart` | Live (`events_page.dart:240`) | UI; ETA badge fed from the provider (`etaMinutes`, derived on read). Literal strings and hard-coded spacing remain until M5 | `` `docs/design/events/spec.md` (R1–R43, all DECIDED) `` | MIGRATED |
| `lib/features/events/widgets/event_detail_sheet.dart` | Live (`events_page.dart:33`) | UI (`ConsumerWidget`); ETA from the provider. Duplicate English date arrays removed (removed in M2); dates via `event_time_format.dart`. **Stub kept:** "Start directions" SnackBar (:418-423), per decision D4, until M4. Literal strings and hard-coded spacing remain until M5 | `` `docs/design/events/spec.md` (R1–R43, all DECIDED) `` | MIGRATED |
| `lib/features/events/widgets/event_editor_sheet.dart` | Live (`events_page.dart:45`, `event_detail_sheet.dart:41`) | UI (`ConsumerWidget`). Stub ETA table removed (removed in M2). Hand-rolled date label removed; uses `event_time_format.dart` (removed in M2). Literal strings and hard-coded spacing remain until M5 | `` `docs/design/events/spec.md` (R1–R43, all DECIDED) `` | MIGRATED |
| `lib/features/places/models/place.dart` | Deleted (M6) | Was model, `PlacesController`, sample data, stub autocomplete. Replaced by `lib/data/places/` (freezed `SavedPlace`, drift `DriftPlacesRepository`, Google `AddressSearch`) and `lib/features/places/providers/`; samples in `lib/data/fakes/sample_places.dart` (demo only) | `docs/design/places/spec.md` (P-R1–P-R58, all DECIDED) | MIGRATED |
| `lib/features/places/places_page.dart` | Live (`app_shell.dart`) | UI (`ConsumerStatefulWidget` over `placeEntriesProvider`); Go opens platform Maps; tokens + l10n | `docs/design/places/spec.md` (P-R1–P-R58, all DECIDED) | MIGRATED |
| `lib/features/places/widgets/place_row_card.dart` | Live (`places_page.dart`) | UI (takes `PlaceEntry`); tokens + l10n | `docs/design/places/spec.md` (P-R1–P-R58, all DECIDED) | MIGRATED |
| `lib/features/places/widgets/place_editor_sheet.dart` | Live (`places_page.dart`) | UI; Google Places autocomplete, read-only for viewers, move to group; tokens + l10n | `docs/design/places/spec.md` (P-R1–P-R58, all DECIDED) | MIGRATED |
| `lib/features/groups/models/group_models.dart` | Live (via `groups_controller.dart:6`) | Models + JSON (`SharedGroup`, `GroupMember`, `GroupPlace`, `GroupEvent`, `GroupDaySheet`, `SyncResponse`), `NmdApiException` | `docs/design/groups/spec.md` (G-R1..G-R55; contract in `docs/integrations/nmd-backend.md`) | MIGRATED (deleted in M3; replaced by `lib/data/groups/` and `GroupsNotifier`) |
| `lib/features/groups/data/nmd_api_client.dart` | Live* (compiled via `groups_controller.dart:5`, but **never constructed anywhere in `lib/`**: `GroupsController()` is built without `apiClient` at `app_shell.dart:43`; only `test/features/groups/nmd_api_client_test.dart:18` builds it). Runtime-dead today. It is the future real data layer, not a deletion candidate | Data client (`dart:io` `HttpClient`) | `docs/design/groups/spec.md` (G-R1..G-R55; contract in `docs/integrations/nmd-backend.md`) | MIGRATED (deleted in M3; replaced by `lib/data/groups/` and `GroupsNotifier`) |
| `lib/features/groups/controllers/groups_controller.dart` | Live (`app_shell.dart:7,43`) | Controller (`GroupsController`), **sample data** (:82-157), **stub tokens/codes** (:84, :89, :159-163, :260-271, :322-333), offline fallbacks that fake every mutation when `apiClient == null` | `docs/design/groups/spec.md` (G-R1..G-R55; contract in `docs/integrations/nmd-backend.md`) | MIGRATED (deleted in M3; replaced by `lib/data/groups/` and `GroupsNotifier`) |
| `lib/features/groups/groups_hub_page.dart` | Live (`settings_page.dart:213`) | UI; stubs (fake QR scanner dialog + `XK92P4`, :97-152) | `docs/design/groups/spec.md` (G-R1..G-R55; contract in `docs/integrations/nmd-backend.md`) | MIGRATED (M3; a11y defects tracked as skipped tests) |
| `lib/features/groups/group_detail_page.dart` | Live (`groups_hub_page.dart:75-80,173-179,313-319`) | UI; hand-rolled time (:48-57); stub (Go SnackBar, :529-538) | `docs/design/groups/spec.md` (G-R1..G-R55; contract in `docs/integrations/nmd-backend.md`) | MIGRATED (M3; a11y defects tracked as skipped tests) |
| `lib/features/groups/widgets/group_invite_members_sheet.dart` | Live (`group_detail_page.dart:89-95`) | UI; stubs (placeholder QR icon, :385-406; "Share" only copies to clipboard, :91-102) | `docs/design/groups/spec.md` (G-R1..G-R55; contract in `docs/integrations/nmd-backend.md`) | MIGRATED (M3; a11y defects tracked as skipped tests) |
| `lib/features/assisted_care/assisted_care_home_page.dart` | Live (`app_shell.dart:58,62`; only when `assistedCareEnabled`) | UI; stubs (SnackBars, :315-323, :404-411, :473-480); English date arrays (:21-50) and `DateTime.now()` (:118); reads `homeStopsProvider` (M4 rewire, H-R36) and `placeEntriesProvider` (M6 rewire); no Groups sync trigger | `docs/design/assisted-care/spec.md` (AC-R1..AC-R40) | MIGRATING (M8) |

**Dead files: none.** Nothing here is proposed for deletion. (Dead *members* are below, for Marcus to approve or keep.)

Note (M3, 2026-11-15): line numbers in the Groups rows above were refreshed after `dart format`; older line references elsewhere in this file to `groups_controller.dart`, `nmd_api_client.dart`, `group_models.dart`, `groups_hub_page.dart`, `group_detail_page.dart` and `group_invite_members_sheet.dart` are stale by roughly 5-30 lines. `docs/design/groups/spec.md` and `docs/integrations/nmd-backend.md` carry the current numbers.

Note (M4, 2026-11-15): the Home rows above carry current line numbers (post-M2). Older references elsewhere in this file to `home_stop.dart`, `home_page.dart` and the hero/later cards use the baseline numbers (about 5-30 lines off, e.g. `HomeNotice` at `home_stop.dart:98`, the stubs at `home_page.dart:15-53`, the sample stops at `home_stop.dart:132-169`). `docs/design/home/spec.md` carries the current numbers.

Note (M7, 2026-11-15): the Settings and Onboarding rows above keep baseline line numbers (Settings/onboarding code was not edited by M2-M6 except `appearance_page.dart`, which M5 moved to tokens and l10n, so its line numbers shifted). `docs/design/settings/spec.md` carries the current numbers.

### Dead members inside live files

| Member | Evidence it is unused in `lib/` |
|---|---|
| `HomeController.setNotice` / `HomeNotice` banner | Defined `home_stop.dart:177,98`; never called in `lib/`. The Next Up banner (`home_page.dart:211-217`) can therefore never show. M4: removal recommended (Home spec H-R34, PRODUCT DECISION). |
| `HomeController.setStops`, `restoreSampleStops`, `clearStopsForPreview` | `home_stop.dart:187-200`; only `clearStopsForPreview` is used, by `test/features/home/home_page_test.dart:74`. M4: deleted with `HomeController` (Home spec section 4). |
| `EventsController.setEvents`, `restoreSampleEvents` | `calendar_event.dart:364-373`; no callers. Resolved in M2: `restoreSampleEvents` deleted (approved by Marcus, 2026-11-15); `setEvents` kept on the `Events` notifier (not approved for deletion; covered by tests). |
| `GroupsController.syncAll`, `loadMembers`, `selectGroup` (also unused by UI: `renameGroup`, place and event CRUD, `selectedGroup(Id)`, `isLoading`, `error`) | `groups_controller.dart:558, 852, 48`; `syncAll` is only called from `test/features/groups/nmd_api_client_test.dart:218,224`. No UI triggers a sync or loads members. |
| `NmdApiClient.checkHealth`, `restoreTokens` (only via `syncAll`), `updateMyMember` | `nmd_api_client.dart:31, 191, 293`; no non-test callers. |
| `GroupRole.canEdit` | `group_models.dart:17`; never read. Viewers see the same edit UI (see risks §6). Decided in M3 (Q5): viewers get a read-only UI (spec G-R28). |
| `SettingsController` fields: `siriIntegrationEnabled`, `contrastPreference`, `densityPreference`, `emphasizePlaces`, `appIcon`, `leaveByReminders`, `autoStartNavigation`, `speakDestination`, `simpleDisplay`, `mapsApp`, `assistedGroupId` | Stored and (mostly) togglable in UI, but **no consumer** in `lib/` outside `app_settings.dart` and the settings/onboarding pages. `assistedGroupId` is read only at `calendar_event.dart:405` (M7 note: now `events_provider.dart:301`) and has no UI to set it. `siriIntegrationEnabled` has no UI row. M7: per-field keep/remove recommendations in `docs/design/settings/spec.md` section 5 (`mapsApp` is wired in M7). |
| `AppEnv.googleMapsApiKey`, `msalTenantId`, `nmdApiBaseUrl`, `googleIosClientId`, `googleWebClientId` values | `app_env.dart:3-31`; only emptiness is tested (`:33-36`). `nmdApiBaseUrl` is not used by `NmdApiClient`, which hard-codes the same URL (`nmd_api_client.dart:15`). |

## Tests under `test/`

Test files import production code and therefore depend on the sample data; they pin today's behavior, including the stubs.

| File | What it pins |
|---|---|
| `test/widget_test.dart` | Smoke: `NavigateMyDayApp` renders "Next Up" (:7). |
| `test/features/home/home_page_test.dart` | Next Up shows sample stops "Dentist Appointment", "Leave by 1:42 PM", "Route all (3)", "LATER TODAY", two "Go" buttons (:14-37); Start directions SnackBar text (:49-52); empty-state copy after `clearStopsForPreview` (:76-87); the 4-tab `IndexedStack` switch (:97-143). Depends on `HomeController.defaultSampleStops`. M4: re-pointed or deleted per Home spec section 4. |
| `test/features/events/events_page_test.dart` | With `now = 2026-11-15 09:00`: header, `Google` badge, `Today`/`Tomorrow` headers, sample events, "Read-only" (:44-70); detail sheet ETA "18 min driving" then "38 min walking" after override (:90-97, i.e. the stub ETA table); add-event flow with the Saved places tab (:111-151). Depends on `EventsController._buildSampleEvents`. |
| `test/features/places/places_page_test.dart` | `PlaceRowCard` rendering (:18-79); sections PINNED / MY PLACES / SHARED, search, filter chips, Go SnackBar, add/edit/move-to-group/delete (:82-209; the file is 210 lines). Depends on `PlacesController` sample places. |
| `test/features/groups/groups_ui_test.dart` | Settings -> Shared groups -> hub shows sample group "Family Care" and "1 active group" (:28-55); create dialog, sample-QR join, detail tabs, invite sheet (:57-210). Depends on `GroupsController._seedSampleData` and `XK92P4`. |
| `test/features/groups/nmd_api_client_test.dart` | Real contract tests against a local `HttpServer`: headers (`X-Device-Id`, `Content-Type`, no deviceId in body, :38-87), join (:89-129), sync request body (:131-165), the 410 `gone` -> cursor-reset path of `syncAll` (single test at :167-236), `leaveGroup` (:238-263), `putDaySheet` (:265-311), health check (:313-346). **Not tested: the 401 -> `restoreTokens` restore-once path (`groups_controller.dart:583-591`) and `NmdApiClient.restoreTokens` (`nmd_api_client.dart:191`).** These are the only tests that exercise real HTTP behavior and the only caller of `syncAll`. |
| `test/features/settings/settings_ui_test.dart` | `PermissionRecoverySheet` (S15), `CalendarPickerPage` (S13), `AppearancePage` (S14), `SettingsPage` (S12) rows incl. "Replay onboarding" and "Permission recovery preview"; onboarding 4-step flow and the "Join a shared group" callback (:327-415); app shows onboarding when `!hasOnboarded` (:417+). |
| `test/features/assisted_care/assisted_care_home_test.dart` | Assisted Care replaces the tabs when enabled without page bar (:30-51); "Take me there" SnackBar names "Dentist Appointment" (:53+). Depends on `HomeController` sample stops. M4: needs re-pointing (Home spec H-R36). |

No fixtures directory, no fakes, no goldens, no `integration_test/` exist.

## Risk hotspots

### 1. Sample / storyboard data in production paths

All of this runs in release builds. It is constructed by default constructors and is not gated by any flavor.

| Where | What | Evidence |
|---|---|---|
| `calendar_event.dart` | 4 sample events (dentist, care team, US Holidays all-day, PT) used when `initialEvents == null` | :177-179, :201-257 |
| `home_stop.dart` | 3 sample stops with hard-coded `startTimeLabel`, `timeRangeLabel`, `leaveByLabel`, `etaMinutes` | :143-146, :149-186 |
| `place.dart` | 4 sample places; address-autocomplete pool of 12 addresses (11 Boston + 1 Brookline, `place.dart:153-164`); groups `['Family group','Care Team']` | :113-145, :152-165, :168 |
| `groups_controller.dart` | Seeded group "Family Care" (join code `XK92P4`, token `token_family_care_sample`), 3 members, 1 place, 2 events, a day sheet for today; called from the constructor | :24, :82-157 |
| `app_settings.dart` | 9 sample calendars with fake accounts `alex@fenna.tech` / `alex@outlook.com`, fixed default choices | :438-525 (accounts :467, :490) |
| `groups_hub_page.dart` | "Use code XK92P4" auto-fills the join field | :139-148 |
| `app_shell.dart` | Production tabs bind to the sample-backed controllers | :40-50 |

Inconsistencies inside the sample data: Next Up (`HomeController`) and Events (`EventsController`) are **separate datasets** that share the id `sample-dentist` (`home_stop.dart:151`, `calendar_event.dart:205`) but disagree (Next Up has Pharmacy 4:00 PM and Dinner 6:30 PM; Events has Care Team 4:00 PM). Place groups are plain strings (`place.dart:135`, `:168`) disjoint from `GroupsController` groups (`groups_controller.dart:83-92`): "Family group" vs "Family Care". Creating or editing an event never touches Next Up, and vice versa.

### 2. Stubbed services

| Stub | Evidence |
|---|---|
| ETAs are a fixed table (driving 18, walking 38, transit 24, cycling 22 minutes) regardless of origin or destination, duplicated in two places | `calendar_event.dart:314-324`, `event_editor_sheet.dart:115-124`; sample ETAs: Events dataset 18/12/20 at `calendar_event.dart:215,229,254`; Home dataset 18/12/25 at `home_stop.dart:157,169,181` |
| Leave-by is a literal string, not computed | `home_stop.dart:156,168,180`; displayed at `next_stop_hero_card.dart:99`, `later_today_stop_card.dart:54` |
| "Start directions", "Route all", "Take me there", "Go" show a SnackBar only; no Maps handoff, no TTS | `home_page.dart:19-57`; `assisted_care_home_page.dart:296-305,385-390,455-460`; `event_detail_sheet.dart:414-423`; `places_page.dart:18-27`; `group_detail_page.dart:529-538` |
| Fake group tokens when no client: `'token_$id'`, `'token_family_care_sample'` | `groups_controller.dart:270,332,84` |
| Fake group create/join/rotate/rename/day-sheet/place/event mutations when no client (local-only). Ids come from `DateTime.now()` only for create, join, place and event (`groups_controller.dart:261,323,631,751`); rotate, rename and day-sheet keep the existing ids | `groups_controller.dart:260-271, 322-333, 377-383, 419-424, 539-544, 629-636, 750-757` |
| Random 6-char join code generator | `groups_controller.dart:159-163` |
| Sample QR: the scanner dialog is an icon in a box, the invite QR is `CupertinoIcons.qrcode` | `groups_hub_page.dart:97-152`, `group_invite_members_sheet.dart:385-406` |
| "Share" only copies the deep link to the clipboard | `group_invite_members_sheet.dart:91-102` |
| Permission state defaults to `fullAccess` and is never read from the OS; "Grant Full Access (Preview)" flips it; location/notification toggles are in-memory bools | `app_settings.dart:180-182`, `permission_recovery_sheet.dart:194-199`, `onboarding_flow.dart:497,563` |
| "OAuth client ID not configured in env — using preview calendars" banner; no sign-in anywhere | `calendar_picker_page.dart:54-58,120-152` |
| Address autocomplete from a static list | `place.dart:322-347` |
| Debug/preview controls shipped in production UI | `onboarding_flow.dart:309-333` ("Preview .writeOnly recovery"), `settings_page.dart:296-306` ("Permission recovery preview") |
| Everything is in memory; nothing persists across launches | no storage, keychain or file code in `lib/`; `pubspec.yaml:30-47` has no storage package |

### 3. Date / timezone handling

| Issue | Evidence |
|---|---|
| All `DateTime`s are local; nothing is stored or converted as UTC. The events controller captures "now" once at construction and never refreshes it (stale after midnight or a long session) | `calendar_event.dart:176,184,259-264` |
| Window filter uses `startsAt` only: [today 00:00, today+30d 23:59:59.999]. A multi-day or in-progress event that started before today is dropped; the all-day sample ends 23:59:59 on its day | `calendar_event.dart:259-275`, sample `:236` |
| Sort is start, then all-day first, then end. Grouping key is the local calendar date of `startsAt` (a multi-day event appears only on its first day) | `calendar_event.dart:270-275, 277-281, 429-434` |
| All-day is a flag with an "All day" label; no provider mapping (Google's exclusive end date) and the editor cannot create or toggle an all-day event | `calendar_event.dart:18,377-379`; `event_editor_sheet.dart:133-146` |
| Hand-rolled formatting with `padLeft`, English weekday/month arrays, manual 12-hour AM/PM and shared-meridiem ranges; no `intl`, no locale | `calendar_event.dart:413-479`; `event_detail_sheet.dart:22-42`; `event_editor_sheet.dart:275-299`; `group_detail_page.dart:48-57`; `assisted_care_home_page.dart:25-54`; `groups_controller.dart:75-80` |
| The 24-hour setting is honored only in Events and the editor; Next Up, Assisted Care and Group detail always show 12-hour (Next Up uses pre-formatted strings) | `calendar_event.dart:381`, `event_editor_sheet.dart:206,292` vs `home_stop.dart:20-24`, `group_detail_page.dart:48-53` |
| Group events: `DateTime.parse` of API strings (UTC if it ends in `Z`), missing values become epoch 0; outgoing `toIso8601String()` on possibly-local `DateTime`s emits **no offset**, so the wire value is ambiguous. Group detail then formats `dt.hour` without `toLocal()`, so a `Z` time displays in UTC (spec G-R18..G-R20) | `group_models.dart:263-289`; `nmd_api_client.dart:440-445,481-482`; `group_detail_page.dart:48-53` |
| Day-sheet date key is local `YYYY-MM-DD`; "today" is recomputed each build but the selected-event state is captured once per page instance | `groups_controller.dart:75-80`; `group_detail_page.dart:25,36-46,148` |
| Event editor default start is `hour + 1` at minute 0 (rolls into the next day at 23:xx) with a 45-minute default duration | `event_editor_sheet.dart:44-51` |

### 4. Hard-coded user-facing strings (no l10n)

No `intl` / `flutter_localizations` in `pubspec.yaml:30-47`; no `.arb` files.

**Count method (reproducible).** Ripgrep, line-level, over `lib/`, with this exact regex (count of matching lines per file; `Grep` `output_mode: count`, or `rg -c`):

```
(\bText\(|\b(title|label|hintText|placeholder):)\s*['"]
```

It matches a `Text(`, `title:`, `label:`, `hintText:` or `placeholder:` immediately followed (optional whitespace) by a string literal on the same line. Result: **102 lines across 17 files**. It is an undercount: it ignores `Text(` with the literal on the next line, `const` before the literal, other widgets/params (`subtitle:`, `message:`, `content:`, `child: Text(...)` split lines), and interpolated strings in other positions. The earlier 285/20 figure used an unrecorded looser pattern and is superseded.

Per file: `settings_page.dart` 19, `group_invite_members_sheet.dart` 17, `event_editor_sheet.dart` 13, `groups_hub_page.dart` 12, `onboarding_flow.dart` 6, `places_page.dart` 5, `app_shell.dart` 4, `calendar_event.dart` 4, 3 each in `assisted_care_home_page.dart`, `place_editor_sheet.dart`, `home_page.dart`, `home_stop.dart`, `appearance_page.dart`, `group_detail_page.dart`, `groups_controller.dart` 2, 1 each in `main.dart`, `permission_recovery_sheet.dart`. (Sum 102.)

Strings also live in enums (`app_settings.dart:6-79`, `home_stop.dart:4-13`, `place.dart:19-30`, `group_models.dart:6-15`) and in the English weekday/month arrays above. Raw exception text is shown to users: `groups_hub_page.dart:88,186`, `group_detail_page.dart:77`, `group_invite_members_sheet.dart:66,142,186,232`.

### 5. Hard-coded colors and spacing outside `lib/core/theme/`

- Color literals (`Color(0x…)`, `Colors.*`, `CupertinoColors.*`): 94 matching lines in `lib/`, 28 of them in `app_theme.dart`, so **66 outside the theme** (CLAUDE.md's "~66" is right). Per file: `settings_page.dart` 15, `onboarding_flow.dart` 14, `appearance_page.dart` 5, `groups_hub_page.dart` 5, `group_invite_members_sheet.dart` 4, `place_editor_sheet.dart` 4, `next_stop_hero_card.dart` 3, `event_detail_sheet.dart` 3, `events_page.dart` 3, 2 each in `calendar_picker_page.dart`, `group_detail_page.dart`, `assisted_care_home_page.dart`, 1 each in `event_editor_sheet.dart`, `event_row_card.dart`, `permission_recovery_sheet.dart`, `places_page.dart`.
- Calendar/event colors are hard-coded integer data: `app_settings.dart:438-525`, `calendar_event.dart:213-252`, `event_editor_sheet.dart:99-101` (`0xFF2563EB`, group `0xFF0D9488`).
- **CLAUDE.md understated spacing** (resolved: corrected by commit `0a530fc`): `EdgeInsets.` appears on **203 lines across 19 files** (not ~45); `fontSize:` on 242 lines; `BorderRadius.circular` / `Radius.circular` on 145 lines. Largest `EdgeInsets` counts: `event_editor_sheet.dart` 23, `onboarding_flow.dart` 22, `group_detail_page.dart` 21, `place_editor_sheet.dart` 17, `group_invite_members_sheet.dart` 16, `groups_hub_page.dart` 16, `appearance_page.dart` 14, `event_detail_sheet.dart` 14. There are no spacing, radius or type-scale tokens; `AppTextStyles` only provides `tabular()` (`app_theme.dart:131-141`).
- Contrast and density preferences exist (`app_settings.dart:38-56`) but the theme has no high-contrast or density variants (`app_theme.dart:156-213`).

### 6. Other behavioral risks found while tracing

- `NavigateMyDayApp` builds `SettingsController()` whose default is `hasOnboarded = true` (`main.dart:34`, `app_settings.dart:165`): **first-run onboarding never appears in a normal launch**. M7 (decided 2026-11-15): the default becomes `false`, persisted once completed (`docs/design/settings/spec.md` S-R2).
- `syncAll` retries on 410 with no attempt cap (`groups_controller.dart:580-582`); the `hasMore` loop has no page cap either (`:570-578`).
- Role gating is absent: `GroupRole.canEdit` is unused, and viewers can save the day sheet (`group_detail_page.dart:757-766`).
- `GroupsController.loadMembers` is never called, so the Members tab shows only locally stubbed members even if an API client were wired (`group_invite_members_sheet.dart:562`, `groups_controller.dart:852`).
- When a server is used, create/join overwrite the member list with one fabricated "You (...)" member, and a response without `token` stores `''`, after which every later mutation silently takes the offline-fake branch (`groups_controller.dart:275-282,337-344`; `nmd_api_client.dart:152,185`).
- The Events screen ignores the Settings calendar source and primary/extra choice: `groupedEvents` does not filter by `activeChoice` (`calendar_event.dart:259-275`); changing the source only re-notifies (`:190-192`).
- Deleting an event has no confirmation (`event_detail_sheet.dart:454-457`).
- The Android release build is signed with the debug key (`android/app/build.gradle.kts:34-36`).
- No deep-link scheme is registered on either platform: no `CFBundleURLTypes` in `ios/Runner/Info.plist`, no VIEW intent filter in `android/app/src/main/AndroidManifest.xml:23-26` (only MAIN/LAUNCHER), although the invite UI renders `navigatemyday://join/<CODE>` (`group_invite_members_sheet.dart:79,92,411`).

## Doc vs code disagreements

Docs: README = `docs/legacy/README.md` (moved by commit `9e8eb9b`), TA = `docs/technical-architecture.md`, SB = `docs/storyboard-v1.md`, DR = `docs/design-research.md`; CMD = `CLAUDE.md` (only its two numeric claims about the code). Resolution is always "code wins"; "Not implemented" means a planned parity feature, not a bug.

| # | Doc (path:section) | Doc claims | Code reality | Resolution |
|---|---|---|---|---|
| 1 | README:Project Identity; TA:§1 | Android application ID is `tech.fenna.NavigateMyDay` | Android `applicationId` / `namespace` is `tech.fenna.navigatemyday` (`android/app/build.gradle.kts:8,19`); iOS is `tech.fenna.NavigateMyDay` (`ios/Runner.xcodeproj/project.pbxproj:387,569,592`) | Code wins; noted in app-map.md (Platform) and both integrations docs |
| 2 | README:header | "100% feature and backend parity with the SwiftUI app" | A prototype with in-memory sample data; the only real data code is a group-sync client that is not wired (`app_shell.dart:43`) | Code wins; parity is a plan, not a state |
| 3 | TA:§3 | Google Calendar v3 sync with scopes `calendar.calendarlist.readonly`, `calendar.events`, daily-reset `nextSyncToken` | No Google code, no packages (`pubspec.yaml:30-47`), no scopes requested; only a client-ID-present check (`app_env.dart:33-34`) | Not implemented; recorded as "Planned" in integrations/google.md |
| 4 | TA:§3 | Microsoft Graph via MSAL (`User.Read`, `Calendars.ReadWrite`), delta query with `Prefer: outlook.timezone="UTC"` | No Microsoft code; `msalClientId` only gates a banner (`app_env.dart:36`, `calendar_picker_page.dart:57`) | Not implemented; "Planned" in integrations/microsoft.md |
| 5 | TA:§3 | Apple Calendar via native EventKit channel, id format `apple:<id>:<ts>`, observe `EKEventStoreChanged` | No platform channel; the only Swift sources in `ios/Runner/` are `AppDelegate.swift` and `SceneDelegate.swift` (plus the template `ios/RunnerTests/RunnerTests.swift`); Apple is hard-coded `hasCredentials = true` (`calendar_picker_page.dart:55`) | Not implemented; noted in app-map.md |
| 6 | TA:§1 | MSAL redirect `msauth.tech.fenna.NavigateMyDay://auth`; schemes `navigatemyday://join/<CODE>` and `navigatemyday://navigate?event=<id>` | No URL types in `Info.plist`, no intent filters (`AndroidManifest.xml:23-26`); `navigatemyday://join/` is only rendered/copied text (`group_invite_members_sheet.dart:79,92,411`); `navigate?event=` appears nowhere | Not implemented |
| 7 | TA:§1 | iOS App Group `group.co.marcusfan.NavigateMyDay`, key `nmd.widget.snapshot.v2`, BG refresh id `com.fenna.NavigateMyDay.refresh` | No entitlements and no widget / CarPlay / App Intents targets under `ios/`; no background code | Not implemented |
| 8 | TA:§2, §5 | `X-Device-Id` is a persistent UUID in Keychain; per-group tokens in Keychain (`nmd.deviceID`, `nmd.token.<groupID>`, `nmd.msal.accountID`) | `NmdApiClient` takes `deviceId` as a required constructor argument (`nmd_api_client.dart:14`) and is never constructed in `lib/`; tokens are an in-memory map (`groups_controller.dart:12`) holding fake values (`:84,270,332`); no secure-storage package | Not implemented (M3 decided: `flutter_secure_storage`, spec G-R52/G-R53) |
| 9 | TA:§2 | `Idempotency-Key` on all queued outbox mutations | Header is sent if the caller passes a key, non-GET only (`nmd_api_client.dart:60-64`); no UI passes one; no outbox exists | Partly: header support only |
| 10 | TA:§2 | 401: call `POST /groups/restore` once and retry; 410 on `/sync`: reset cursor and full resync | Implemented in `GroupsController.syncAll` (`groups_controller.dart:580-591`). Only the 410 cursor-reset path is tested (`nmd_api_client_test.dart:167-236`); the 401 restore-once path (`groups_controller.dart:583-591`) and `restoreTokens` (`nmd_api_client.dart:191`) are untested. Nothing in the app calls `syncAll`. 410 reset is uncapped | Rules confirmed in code (410 also tested); not reachable from UI; M3 caps and broadens (spec G-R44/G-R45) |
| 11 | TA:§2 | Outbox protection; transient errors increment `attempts`; permanent errors (400/403/404/409) drop the item, reset cursor, resync, show a notice | No outbox, attempts or notices; errors are stringified into `_error` (`groups_controller.dart:597-599`) | Not implemented (out of M3) |
| 12 | TA:§2 | Health check `GET https://fenna.tech/api/health` -> `{"ok": true}` | `checkHealth` exists (`nmd_api_client.dart:31-41`) and tests only for HTTP 200 (does not parse the body); never called outside tests | Partly implemented |
| 13 | TA:§3 | Sync window today 00:00 through +30 days | Implemented for the sample events: [today 00:00, today+30d 23:59:59.999] by `startsAt` (`calendar_event.dart:259-275`); no provider sync | Rule confirmed; data is fake |
| 14 | TA:§3 | `CalendarChoice { primary, extras }` per source; switching preserves choices | Implemented in memory (`app_settings.dart:130-161,222-226,290-330`), **but Events ignores it** (`calendar_event.dart:259-275`) | Partly |
| 15 | TA:§3 | Per-event travel override persisted as `nmd.travelOverrides` | Held in memory on the event (`calendar_event.dart:303-331`); lost on restart | Not persisted |
| 16 | TA:§4 | Location: significant-change + on-demand, re-estimate if moved >= 1,000 m; `nmd.lastLocation` | No location code and no permission strings in `Info.plist` / manifest; the onboarding toggle is a bool (`onboarding_flow.dart:497`) | Not implemented |
| 17 | TA:§4 | ETA via native `MKDirections.calculateETA`; cache key and TTL (10 min / 2 min), max 3 concurrent, minimum 1 min | Fixed table 18/38/24/22 (`calendar_event.dart:314-324`, `event_editor_sheet.dart:115-124`) | Not implemented; stub |
| 18 | TA:§4; SB:S1 | Maps handoff: Google/Apple URL builders, CarPlay `comgooglemaps://`, TTS with 8 s fallback | Every "Go" / "Start directions" shows a SnackBar (risks §2); `mapsApp`, `autoStartNavigation`, `speakDestination` have no consumer. M4 (Home spec H-R23..H-R28) adds a real Maps hand-off for Home, with the URL parameters still to be verified (TA elides them). M7 makes the launcher honor `mapsApp` (`docs/design/settings/spec.md` S-R30) | Not implemented; M4 in progress |
| 19 | TA:§5 | Local store `nmd-store.json`; `SharedPreferences` `nmd.settings.v1` | Nothing is persisted | Not implemented (M7 decided: settings persist in the drift DB, `docs/design/settings/spec.md` S-R42/S-R43) |
| 20 | TA:§5 | WidgetKit, CarPlay `CPListTemplate`, App Intents, `UNCalendarNotificationTrigger`, `BGAppRefreshTask` | None exist; no notification code. `leaveByReminders` and `siriIntegrationEnabled` are unused bools (`app_settings.dart:175-176`) | Not implemented |
| 21 | SB:§1 flow; S16 | On launch a `LocalStore OK?` branch leads to "S18: Storage Recovery" (the inventory calls it S16) | No storage and no recovery screen; the storyboard itself is inconsistent (S18 in the flowchart, S16 in the inventory) | Not implemented |
| 22 | SB:§1; S0 | Onboarding shows on first launch (`!hasOnboarded`) | `hasOnboarded` defaults `true` (`app_settings.dart:165`) and `main.dart:34` uses the default: onboarding appears only via Settings -> "Replay onboarding" (`settings_page.dart:290-293`) | Code wins; likely a bug. Decided 2026-11-15 (M7): default `false`, persisted once completed (`docs/design/settings/spec.md` S-R2) |
| 23 | SB:S0 Step 1 | "Join a Shared Group" link for care recipients | The link just calls `completeOnboarding()` (`main.dart:67-69`, `onboarding_flow.dart:225-231`); it does not open the join flow | Code wins (M7 spec S-R4, PRODUCT DECISION Q3) |
| 24 | SB:S0 Step 2 | Triggers OAuth or EventKit Full Access; `.writeOnly` shows S15 inline | Selecting a card only sets `activeSource` (`onboarding_flow.dart:281-300`); a debug button "Preview .writeOnly recovery" opens S15 (:309-333) | Code wins (M7: the button is dev/demo only, spec S-R11, S-R12) |
| 25 | SB:S0 Step 3 | Requests Location + Local Notifications (OS prompts) | Two `CupertinoSwitch`es bound to in-memory bools (`onboarding_flow.dart:497,563`); copy says "Reminds you 5-10 minutes before departure" (:551) | Code wins (M7: switches move to `PermissionService`, spec S-R13) |
| 26 | SB:S1 | Tap card opens S4 Event Detail | Opens a separate, simpler `_showStopDetailSheet` (`home_page.dart:55-147`), not `EventDetailSheet` | Code wins (M4: keep or switch is Home spec H-R29, PRODUCT DECISION) |
| 27 | SB:S1 | Non-blocking re-auth banner when Google has expired | `HomeNotice` exists but nothing sets it (`home_stop.dart:177`); no auth | Not implemented (M4: remove recommended, Home spec H-R34) |
| 28 | SB:S1; DR:§1 | Today's remaining located stops, with `Route All (3)` | Next Up renders `HomeController.stops` (static samples); the Route all count is all stops including the hero (`home_page.dart:178-206`) and it is a SnackBar | Code wins (M4: stops derived from Events, Route all removed, Home spec H-R1, H-R27) |
| 29 | SB:S2 | Hero "Next: <Event Title>"; "Leave at <Time>" or "Starts at <Time>" | Header "Your next stop", overline `LEAVE AT <leave-by>` (`assisted_care_home_page.dart:121,247`); never "Starts at" | Code wins |
| 30 | SB:S2 | Later Today = primary + `assistedGroupID` events; Quick Places = `assistedGroupID` shared places | Later Today = `HomeController` stops (`:181-186`); Quick Places = places that are shared **or pinned**, first 4, else first 4 of all (`:89-95`); `assistedGroupId` is never read there and has no UI | Code wins; PRODUCT DECISION on the filter |
| 31 | SB:S2 | "Long-press / Gear -> Settings"; no tab bar when `showPageBar` is off | Gear tap only (`assisted_care_home_page.dart:143-168`). With `showPageBar` on, Assisted Care becomes tab 0 inside the tab bar (`app_shell.dart:88-93`) | Code wins (the page-bar rule matches) |
| 32 | SB:S3 | Sticky day headers "Today, Nov 14" | Non-sticky headers in a `SliverList` (`events_page.dart:243-262`); label format "Today · Sun, Nov 15" (`calendar_event.dart:442-456`) | Code wins |
| 33 | SB:S3 | Event row: lock icon if read-only or group badge if group; travel pill otherwise | Trailing badge precedence is read-only, then group, then ETA (`event_row_card.dart:35-103`); a group event never shows its ETA | Code wins |
| 34 | SB:S3 | Offline / OAuth-expired banner | Absent; only a calendar-permission banner with "Fix" (`events_page.dart:126-192`) | Code wins |
| 35 | SB:S3; DR:§2 | Events from primary, extra and group calendars | All events are shown regardless of selection or source (`calendar_event.dart:259-275`) | Code wins (see #14) |
| 36 | SB:S4 | Override control `Default \| Drive \| Walk \| Transit \| Cycle` | Four modes plus a separate "Reset to default" button (`event_detail_sheet.dart:309-401`); the editor does have "Default" (`event_editor_sheet.dart:883-889`) | Code wins |
| 37 | SB:S4 | Mini route summary "18 min · Leave by 1:42 PM" | Shows only "<n> min <mode>" (`event_detail_sheet.dart:270-280`); no leave-by | Code wins |
| 38 | SB:S5 | Start/End pickers joined by a dotted line (Luma) | Two plain rows `Starts` / `Ends` (`event_editor_sheet.dart:440-527`); no connector; no all-day toggle | Code wins |
| 39 | SB:S5; TA:§2 | Saving to a group writes optimistically to LocalStore + `OutboxItem` | A group destination is just a name tag on a local event (`event_editor_sheet.dart:143`); `GroupsController.createEvent` is never called from Events; the destination is always the hard-coded "Family Care" (`calendar_event.dart:404-408`) | Code wins |
| 40 | SB:S6 vs DR:§3 | SB: chips `All, Pinned, Private, Groups`. DR: `All \| Pinned \| Shared Groups` | Four chips: All, Pinned, Private, Groups (`place.dart:12-31`, `places_page.dart:292-327`) | Code matches SB; DR is stale (doc-vs-doc conflict) |
| 41 | SB:S6; DR:§3 | Swipe/menu actions Pin, Move to Group, Edit, Delete; Siri pill "Hey Siri, take me to Gym" | No swipe/menu; a row tap opens the editor, which holds Pin / Move / Delete (`place_editor_sheet.dart:528-680`); the pill shows the saved phrase in quotes, e.g. `"Take me to Gym"` (`place_row_card.dart:116`) | Code wins |
| 42 | SB:S7 | Live address autocomplete | Static pool plus saved addresses, minimum 2 characters, maximum 4 results (`place.dart:322-347`); no network | Code wins |
| 43 | SB:S7 | "Move to Group" uploads to the group and deletes the private copy "per FEATURES.md" (not in this repo) | Sets `groupName` on the same in-memory place, from the hard-coded list `['Family group','Care Team']` (`place.dart:168,309-319`); no upload | Code wins |
| 44 | SB:S8, S9 | Role badge on hub rows; separate camera-QR screen (S9); identity prompt with a Google/Microsoft ID token or `deviceName` | Hub row shows text `"Owner · 3 members"`, no badge (`groups_hub_page.dart:364-372`); S8 and S9 are one page (`groups_hub_page.dart:8`); the scanner is a mock dialog (`:97-152`); join passes no `deviceName` / `provider` / `idToken` (`:161-164`) | Code wins (identity on join is out of M3) |
| 45 | SB:S9 | Deep link `navigatemyday://join/<CODE>` opens S9 | No handler (see #6) | Not implemented |
| 46 | SB:S10 | Header with role badge and `Invite` / `Members` buttons; Day Sheet via `PUT /groups/:id/daysheet/:date` | The app bar has one "Members" button that opens the invite + members sheet (`group_detail_page.dart:196-224`); no role badge; the day-sheet PUT is wired (`groups_controller.dart:514-556`) and only for **today** (`group_detail_page.dart:148,568-621`) | Code wins |
| 47 | SB:S11 | Members tab is owner-only | Members tab is visible to every role; Revoke only for owners and not for self; Leave for non-owners (`group_invite_members_sheet.dart:560-646,720`) | Code wins |
| 48 | SB:S11 (omission) | No mention of deleting a group | Owners get a "Delete group" button with confirmation (`group_invite_members_sheet.dart:199-243,607-646`); `DELETE /groups/:id` exists (`nmd_api_client.dart:265-277`) | Doc omits what code does |
| 49 | SB:S11 | "Share" via a share sheet | "Share" copies the link to the clipboard (`group_invite_members_sheet.dart:91-102`) | Code wins |
| 50 | SB:S12 | Navigation includes Siri Integration; Shared Groups has Device Name; Assisted Care has an Assisted Group selector; Support & Legal has Privacy Policy / Terms | Missing from UI: Siri row (controller field only, `app_settings.dart:176`), Device Name, Assisted Group selector, Privacy / Terms. Present but undocumented: "Permission recovery preview" row (`settings_page.dart:296-306`) | Code wins (M7 spec S-R17, PRODUCT DECISION Q10; the preview row becomes dev/demo only, S-R23) |
| 51 | SB:S12; DR:§6 | Appearance items live in Settings | They live on a pushed Appearance page (`settings_page.dart:263-277`), matching S14 | Code wins |
| 52 | SB:S13 | OAuth sign-in on the source picker; re-auth banner | No sign-in; only a "credentials not configured" info banner (`calendar_picker_page.dart:120-152`) | Code wins |
| 53 | SB:S14 | Contrast, Density, Emphasize Places, Show Page Bar, alternate icons (`Default`, `Monochrome`, `Founder's`) | UI exists, but only Theme (`main.dart:52-56`), 24-hour (Events and editor) and Page Bar (`app_shell.dart:76-93`) have effects; the icon choice is not wired to a native icon | Partly (M7 spec S-R33..S-R35, PRODUCT DECISION Q2) |
| 54 | SB:S15; DR:§5 | Recovery for `Full Access` (Calendars) or `Always` (Location); "Open Settings" deep link | Calendar only; "Open iOS Settings" is a SnackBar; triggers fire on a state that is never read from the OS (`permission_recovery_sheet.dart:165-171`, `app_settings.dart:180`) | Code wins (M7 spec S-R36, S-R37) |
| 55 | SB:S17 | Widget, CarPlay, Siri / App Intents | None exist | Not implemented |
| 56 | CMD:Project conventions (Theme) | "~45 literal `EdgeInsets`" | 203 `EdgeInsets.` lines in 19 files (this inventory's count) | Code wins; **resolved**: CLAUDE.md corrected in commit `0a530fc` |
| 57 | CMD:Project conventions (l10n) | "~50+ literal `Text('…')` strings" | 102 matching lines in 17 files under the §4 pattern (an undercount) | Code wins; **resolved**: CLAUDE.md corrected in commit `0a530fc`; the PM syncs it to the §4 figure |

Total: **57 rows**: 55 between a Gemini doc and the code (#40 is also a doc-vs-doc conflict; #48 and #50 are partly "docs omit what code does") and 2 between CLAUDE.md and the code (both resolved).

### Things the code does that no doc mentions

- Owner "Delete group" with `DELETE /groups/:id` (#48); `PATCH /groups/:id/members/me` (`nmd_api_client.dart:293-319`) and `GET /groups/:id/members` (`:321-343`) exist in the client; neither is in the docs. Both are now in `docs/integrations/nmd-backend.md`.
- Cursor-based `/sync` with `hasMore` paging and `revokedGroupIds` / `deletedXIds` tombstones (`group_models.dart:390-456`, `groups_controller.dart:186-232,558-603`); the docs mention only `cursor`.
- snake_case / camelCase tolerant JSON parsing throughout (`group_models.dart:51-62` etc.).
- Cupertino page transitions forced on Android and desktop (`app_theme.dart:145-154`).
- Dark theme and a System/Light/Dark preference wired to `MaterialApp.themeMode` (`main.dart:52-62`).
- `AppEnv` keys including `GOOGLE_MAPS_API_KEY` that no code uses (`app_env.dart:13-16`); `.env.example` lists them but nothing loads the file.
- Form validation: event title required, end-before-start auto-corrected by 45 minutes (`event_editor_sheet.dart:79-84,127-130`); place name required (`place_editor_sheet.dart:106-113`).
- Home: `SettingsController.mapsApp` is selectable in Settings and onboarding but nothing reads it (Home spec H-R24); `NowRefresher` runs only while `EventsPage` is built (Home spec H-R12). M7: the launcher will honor it (`docs/design/settings/spec.md` S-R30).

## Gemini docs disposition

CLAUDE.md says the originals move to `docs/legacy/` once anything still true is merged. The PM moves the files; this is the recommendation per doc.

| Doc | Recommendation | Reason |
|---|---|---|
| `docs/README.md` | **Done**: moved to `docs/legacy/README.md` in commit `9e8eb9b` (superseded by `docs/app-map.md`) | Only an index plus identity. The identity facts are merged into app-map.md; one of them (the Android ID) is wrong. No unique value. |
| `docs/technical-architecture.md` | **Keep in place for now**; move after its rules are extracted into `docs/design/<feature>/spec.md` and a backend note. Add a banner: "PLANNED, NOT IMPLEMENTED unless confirmed in app-map.md; code wins". M3 update: the backend contract (§2) is now extracted into `docs/integrations/nmd-backend.md`; the remaining unique content is §3-§5 outbox/Keychain/local-store plans (outbox and local store out of M3). M4 note: §4 Maps handoff is partly consumed by the Home spec (H-R25) but its parameter lists are elided, so keep the file. | The backend contract (headers, 401/410 rules) is merged into app-map.md and confirmed. But §3-§5 are the only written source for planned parity rules (ETA cache TTL and grid, Maps URL formats, leave-by wake formula, Keychain key names, outbox error taxonomy, widget/CarPlay/Siri). None of it is in a template, none of it is implemented, and agents may not read `docs/legacy/`, so moving it now would hide it. |
| `docs/storyboard-v1.md` | **Keep in place** until each feature has a `spec.md` and Figma frames, then move. Same banner. | It is the only screen-by-screen statement of intended behavior (S0-S17), and many of its claims have no implementation (see the table). Design agents need it as intent; `spec.md` Behavior rules are the destination. It is also internally inconsistent (S16 vs S18). |
| `docs/design-research.md` | **Keep in place, low priority; move after `ui-researcher` seeds `docs/design/<feature>/research.md` from it.** | Its only unique content is the list of Mobbin reference screens and why each pattern was picked; nothing else holds them. The decisions it records are already embodied in the code and the storyboard, so there is no behavior rule to extract. The links carry tracking parameters (`utm_source=antigravity`); strip them when copying. Honest judgement: the lowest-value of the four; moving it later costs little. |

## Open questions for Marcus (PRODUCT DECISION)

1. ~~First-run onboarding default: `hasOnboarded = true` skips onboarding on every cold start (#22). Intended?~~ Decided 2026-11-15 (M7): no, default `false`, persisted once completed (`docs/design/settings/spec.md` S-R2).
2. Should the Events screen honor the selected calendar source and primary/extra calendars (#14, #35)?
3. ~~Assisted Care "Quick Places" and "Later Today" data sources~~ Decided 2026-11-15 (M8): Later Today = Home's Next Up rules plus the assisted group's events; Quick Places = the assisted group's shared places, else pinned/saved places, max 4 (`docs/design/assisted-care/spec.md` AC-R11..AC-R19).
4. ~~Debug/preview controls in production UI ("Preview .writeOnly recovery", "Permission recovery preview", "Grant Full Access (Preview)"): remove, or gate behind a demo flavor?~~ Decided 2026-11-15 (M7): shown only when `APP_FLAVOR` is dev or demo (`docs/design/settings/spec.md` S-R38).
5. ~~Do viewers get a read-only group UI?~~ Answered 2026-11-15 (M3): yes, via `GroupRole.canEdit` (spec G-R28).
6. ~~Where should the NMD backend contract live?~~ Decided 2026-11-15 (M3): `docs/integrations/nmd-backend.md` (written; the section in app-map.md can be reduced to a pointer once M3 lands).
7. Home (M4): the open PRODUCT DECISIONs are in `docs/design/home/spec.md` section 9 (Q1-Q14).
8. Settings and onboarding (M7): the open PRODUCT DECISIONs are in `docs/design/settings/spec.md` section 9 (Q1-Q20).
