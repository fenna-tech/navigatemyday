# Settings and Onboarding: behavior spec (extracted from live code, M7)

Source: `lib/features/settings/**` (`models/app_settings.dart`, `settings_page.dart`, `appearance_page.dart`, `calendar_picker_page.dart`, `widgets/permission_recovery_sheet.dart`), `lib/features/onboarding/onboarding_flow.dart`, the root wiring in `lib/main.dart`, and their callers (`lib/app/app_shell.dart`, `lib/features/{events,home,places,groups,assisted_care}/**`). Extracted 2026-11-15, branch `feature/settings-onboarding-migration`. Describes **today's** behavior, then the M7 target. Rules marked `KNOWN BUG` or `PRODUCT DECISION` are not safe to build until resolved.

Abbreviations: `st` = `lib/features/settings/models/app_settings.dart`, `sp` = `settings_page.dart`, `ap` = `appearance_page.dart`, `cp` = `calendar_picker_page.dart`, `rs` = `widgets/permission_recovery_sheet.dart`, `ob` = `lib/features/onboarding/onboarding_flow.dart`, `main` = `lib/main.dart`, `shell` = `lib/app/app_shell.dart`, `env` = `lib/core/config/app_env.dart`, `ml` = `lib/data/maps/url_maps_launcher.dart`, `ac` = `lib/features/assisted_care/assisted_care_home_page.dart`, `ep` = `lib/features/events/providers/events_provider.dart`, `scp` = `lib/features/events/providers/settings_controller_provider.dart`, `st_t` = `test/features/settings/settings_ui_test.dart`.

Conventions (CLAUDE.md "Current vs target"): Riverpod 2 + codegen; freezed + json_serializable; repositories and interfaces in `lib/data/<domain>/` returning `Result<T, AppFailure>` (`lib/data/result.dart`); fakes in `lib/data/fakes/` backed by `test/fixtures/`, wired only for `APP_FLAVOR=demo` and tests; tokens in `lib/theme/`; strings in `lib/l10n/app_en.arb`; drift for on-device data (M6); UTC for stored dates. Generated provider files must not import Flutter widgets (`build.yaml`).

Decisions made before extraction (Marcus, 2026-11-15, `docs/tasks.md` -> "M7: Settings and onboarding migration" -> "Decided") are marked `DECIDED (M7 brief)`:
1. Onboarding shows on first launch: `hasOnboarded` defaults `false` and is persisted once completed.
2. Debug/preview controls ("Permission recovery preview", "Preview .writeOnly recovery", "Grant Full Access (Preview)") are shown only when `APP_FLAVOR` is `dev` or `demo`.
3. The Maps picker is wired up: the Maps launcher (M4/M6) honors `mapsApp` instead of always using the platform Maps app.
4. Settings and `hasOnboarded` persist in the existing drift DB (no new dependency).
5. OS permissions are not made real in M7: a `PermissionService` interface + fake replaces the in-memory bools; real OS permissions come with calendar-provider work.
6. Demo default settings unchanged: "US Holidays" stays hidden (not an extra calendar by default).

## 1. Summary and public surface

Settings is tab 4 of `AppShell` (`shell:86`) and is also pushed from the Assisted Care gear (`ac:173`); onboarding is a full-screen replacement of the whole app (`main:82-89`). All state is one in-memory `ChangeNotifier`, `SettingsController` (`st:161`), created in `_NavigateMyDayAppState.initState` (`main:33-46`; tests may inject one, `main:25`), exposed to Riverpod through the override `settingsControllerProvider` (`main:60`, `scp:16-21`; without an override the provider builds a fresh controller, `scp:18`), and passed by constructor to `SettingsPage`, `AppearancePage`, `CalendarPickerPage`, `OnboardingFlow`, `PermissionRecoverySheet`, `AssistedCareHomePage`, `AppShell`. Nothing is persisted. The constructor seeds nine sample calendars with fake accounts in every build (`st:436-523`).

| Symbol | Where | Used by |
|---|---|---|
| `MapsAppPreference` {appleMaps, googleMaps} + English `label` | `st:6-13` | `sp:66-89`, `ob:640-659`; no other reader (the launcher ignores it) |
| `CalendarSource` {apple, google, microsoft} + `label`, `shortLabel` | `st:16-25` | `sp:187`, `cp`, `ob:240-295`, `events_page.dart:120` |
| `AppThemePreference` {system, light, dark} | `st:28-36` | `main:68-72`, `ap:60-77` |
| `AppContrastPreference` {standard, high}, `AppDensityPreference` {comfortable, compact} | `st:39-56` | `ap` only (no effect) |
| `AppIconOption` {standard, monochrome, founders} + `label` | `st:59-67` | `sp:260` (label), `ap:218-256` (localized) |
| `CalendarPermissionState` {fullAccess, writeOnly, denied, notDetermined} + `label` | `st:70-79` | `cp:47-49,182`, `rs:195`, `events_page.dart:84,155`, `home_page.dart:228`, `home_stops_provider.dart:29` |
| `CalendarInfo` (`id`, `name`, `accountLabel`, `colorValue`, `isWritable`) | `st:83-128` | `cp`, `ep:213-221`, `event_editor_sheet.dart:243` |
| `CalendarChoice` (`primaryId`, `extraIds`) | `st:132-158` | `cp`, `ep:209`, `home_stops_provider.dart:35` |
| `SettingsController` | `st:161-433` | everything above |
| `SettingsPage(settingsController:)`, `AppearancePage(controller:)`, `CalendarPickerPage(controller:)`, `OnboardingFlow(controller:, onJoinGroup:)`, `PermissionRecoverySheet.show(context, controller:, titleOverride:, descriptionOverride:)` | | the overrides are never passed (grep: no callers outside `rs`) |

Data available: the preference values above and the in-memory calendar lists. **Not** available: any OS permission state (`permissionState` defaults to `fullAccess` and is never read from the OS, `st:177`), any real calendar list or account (all sample), any persisted setting, any consumer for eleven of the preference fields (section 5), a real "Open Settings" deep link, location recovery (`.always`, inventory #54).

## 2. Behavior rules

Status legend: `DECIDED (M7 brief)` = Marcus's decisions above; `DECIDED (current code)` = today's behavior kept; `KNOWN BUG`; `PRODUCT DECISION` (each has a recommendation in section 9). "Target" in a row describes the M7 behavior; "Today" the legacy behavior.

### 2.1 Root wiring and the onboarding gate (`main.dart`)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| S-R1 | `MaterialApp.home` is `OnboardingFlow` while `!hasOnboarded`, else `AppShell` (`main:82-89`). The `MaterialApp` is rebuilt on every settings change (`main:65-67`). There is no router: switching is a rebuild | Completing or replaying onboarding disposes the other subtree: `AppShell` state (tab index, pushed pages, tab scroll positions, search text in Places/Events) is lost on replay and recreated at tab 0 on completion | DECIDED (current code) |
| S-R2 | **`hasOnboarded` defaults to `false` on a fresh install** and is persisted the moment onboarding completes. Today the controller default is `true` (`st:162`, `main:43`), so onboarding never appears on a cold start (inventory #22). Target: the repository returns `false` when nothing is stored (S-R42) | Existing test installs (TestFlight) have nothing stored, so they see onboarding once after the update. Tests that pump `NavigateMyDayApp` or `SettingsController()` and rely on the old `true` default (`scp:18`, most widget tests) must set it explicitly | DECIDED (M7 brief) |
| S-R3 | `completeOnboarding()` sets `hasOnboarded = true`, persists it, and is a no-op when already true (`st:417-421`). Callers: "Finish setup" (`ob:815-817`), "Join a shared group" (`ob:216-222`, `main:85-87`) | Step progress is not stored, so completing is the only exit; there is no Skip | DECIDED (current code) |
| S-R4 | "Join a shared group" (step 1) **only completes onboarding**; it does not open the Groups join flow (`ob:216-222`; inventory #23). The storyboard intends it to lead care recipients to join a group | Target options: keep (user finds Settings -> Shared groups -> Join), or complete onboarding then open `GroupsHubPage` with the join dialog. See Q3 | PRODUCT DECISION |
| S-R5 | "Replay onboarding" (Settings -> Support & setup) calls `replayOnboarding()`: sets `hasOnboarded = false` (only when true) and the root swaps to `OnboardingFlow` at step 1 at once (`sp:279-286`, `st:423-427`). Existing choices (source, maps app, travel mode, assisted care) stay and are shown pre-selected | Not a debug control: it stays in every profile. Whether the `false` is persisted (killing the app mid-replay shows onboarding again next launch) or replay is session-only is open, see Q4 | PRODUCT DECISION |
| S-R6 | Startup must know `hasOnboarded` (and the theme) before the first frame, so the first route is the right one and the theme does not flash. Target: `main()` loads settings from the repository before `runApp` and overrides the settings provider with the loaded value (like `secureStoreProvider`, `main:61-63`) | If the read fails: fall back to defaults (and therefore to onboarding). See Q5 | PRODUCT DECISION |
| S-R7 | Root also sets `localizationsDelegates`/`supportedLocales` (`main:76-77`), `AppTheme.light/dark` (`main:78-79`), `themeMode` from the theme preference (S-R32), and calls `initializeDateFormatting()` before `runApp` (`main:15`) | Keep all four in the migrated root | DECIDED (current code) |

### 2.2 Onboarding flow (`onboarding_flow.dart`, 4 steps)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| S-R8 | The flow has four steps, in order: 1 Welcome, 2 Connect calendar, 3 Location & leave-by alerts, 4 Maps & mode. The current step is local widget state (`_currentStep`, `ob:20`), not persisted: relaunching during onboarding restarts at step 1 | Choices made on earlier steps are applied immediately through the controller (and, in target, persisted immediately), so they survive a relaunch even though the step does not | DECIDED (current code) |
| S-R9 | Chrome on every step: a back chevron (44 x 44) on steps 2-4 only, a centered `Step N of 4` label, and four 4 pt progress pills where pill `i` is active when `i <= currentStep` (`ob:46-102`). Continue goes to the next step; step 4's primary button is `Finish setup` and calls S-R3 (`ob:22-28,815-817`) | No Skip, no system-back handling (no `PopScope`): on Android the back button leaves the app. Step label is a literal English string | DECIDED (current code) |
| S-R10 | Step 1 shows the compass icon, headline `Know when to leave`, a one-line summary, three feature cards (calendar providers, leave-by reminders, shared groups and Assisted Care), `Continue`, and `Join a shared group` (`ob:124-236`) | Static copy; the first card claims "Apple, Google, or Outlook ... automatic event synchronization", which nothing implements yet (Q6) | DECIDED (current code) |
| S-R11 | Step 2 lists three cards, Apple Calendar, Google Calendar, Microsoft Outlook. Tapping a card **only** sets `activeSource` (`setCalendarSource`); no sign-in, consent, EventKit request or calendar fetch happens (`ob:238-300`; inventory #24). The selected card has a 2 pt primary border and a filled check. `Continue` is always enabled | Default selected source is **Google** (`st:176`) on every platform, even iOS. Apple Calendar (EventKit) does not exist on Android, but the card is shown there (Q7). Real connection moves to calendar-provider work | DECIDED (current code); platform items PRODUCT DECISION |
| S-R12 | Step 2 shows a "Preview .writeOnly recovery" button that opens the recovery sheet (`ob:297-329`). **Shown only when `AppEnv.flavor` is `dev` or `demo`** (S-R38); in `prod` it is not built | Hidden controls are removed from the tree (no invisible semantics node) | DECIDED (M7 brief) |
| S-R13 | Step 3 has two switches, `Allow Location` and `Allow Leave-By Alerts`, bound today to in-memory bools that default to **on** (`st:178-179`, `ob:485-492,551-558`): the switches say "allowed" although no OS prompt ever ran (inventory #25, KNOWN BUG). Target: the switch value is `PermissionService` status == granted; turning a switch **on** calls the service's request and shows the returned status; `Continue` is always enabled (permissions are optional) | Turning a switch **off** cannot revoke an OS permission: Q8 (disabled-with-hint vs open OS settings). A denied/restricted result leaves the switch off and may show the recovery guidance (Q8). In M7 the service is a fake (S-R41) | KNOWN BUG; target DECIDED (M7 brief); off-behavior PRODUCT DECISION |
| S-R14 | Step 3 also shows a "Privacy-First Guarantee" card: `NavigateMyDay calculates travel times locally on device and only alerts you when it is time to depart` (`ob:383-425`) | The claim is a privacy/legal statement that the code does not back (no location code, no notification code, ETAs are a fixed stub, inventory #16/#20). Q6 | PRODUCT DECISION |
| S-R15 | Step 4 has: Maps app segmented control (Apple Maps / Google Maps, bound to `mapsApp`), Default travel mode segmented control (Driving, Transit, Walking, Cycling, bound to `defaultTravelMode`), and an Assisted Care switch (bound to `assistedCareEnabled`, default off). All apply immediately (`ob:591-835`) | The travel-mode segments are ordered Driving, Transit, Walking, Cycling (`ob:695-722`) but `TravelMode.values` is Driving, Walking, Transit, Cycling (`travel_mode.dart:2-6`, used by the Settings sheet `sp:25`): two orders for the same list (Q9). The Assisted Care subtitle says "High contrast & simplified view" but turning it on changes neither contrast nor `simpleDisplay` (Q9). The Maps control is interactive but unread today; S-R30 makes it real | DECIDED (current code); order and copy PRODUCT DECISION |
| S-R16 | The step content rebuilds on any settings change (`ListenableBuilder`, `ob:106-116`), so a selection updates the card at once | | DECIDED (current code) |

### 2.3 Settings hub (`settings_page.dart`)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| S-R17 | The page is one `ListView`: title `Settings`, then five iOS-style grouped sections in this order: NAVIGATION, CALENDARS & GROUPS, ASSISTED CARE, APPEARANCE, SUPPORT & SETUP (`sp:116-303`). Section headers are uppercase literals today; target stores them sentence case in l10n and uppercases in the widget (as `ap:51-53`) | No search, no sticky header; no version/build row, no Privacy Policy / Terms / Device Name / Siri / Assisted-group rows (inventory #50) | DECIDED (current code); missing rows PRODUCT DECISION (Q10) |
| S-R18 | NAVIGATION rows: **Travel mode** (trailing label of `defaultTravelMode`; opens a Cupertino action sheet of `TravelMode.values`, selected item bold with a check, `Cancel`; default Driving), **Maps app** (same pattern over `MapsAppPreference.values`), **Leave-by alerts** switch (default on), **Auto-start navigation** switch (default off), **Speak destination** switch (default off) (`sp:19-97,131-175`) | `defaultTravelMode` is read by Events (`ep:226`) and Places "Go" (`places_notifier.dart:225`) and the Maps launcher (Home/Events, S-R30). Leave-by alerts, Auto-start and Speak destination have **no consumer** (section 5). Rows are 48 pt min, switch box 44 pt. **B11 (2026-11-18):** Auto-start navigation is a working row again on the v2 Navigation subpage, specified in 2.9 (S-R45 to S-R50), which supersedes the "no consumer" note for that row | DECIDED (current code); unused rows PRODUCT DECISION |
| S-R19 | **Calendar source** row: trailing `shortLabel` of `activeSource` (Apple / Google / Microsoft); pushes `CalendarPickerPage` (`sp:183-197`) | Same source as onboarding step 2 | DECIDED (current code) |
| S-R20 | **Shared groups** row: pushes `GroupsHubPage`; subtitle `1 active group` when exactly one, else `N active groups` (so `0 active groups`); trailing count; N = `groupsNotifierProvider.groups.length` (`sp:109-114,199-212`) | Today's count includes whatever the Groups notifier holds. Not pluralized by locale: target uses an `intl` plural message | DECIDED (current code) |
| S-R21 | ASSISTED CARE: **Assisted Care** switch (default off). When on, two more rows appear: **Simple display** (default on) and **Show later today** (default on) (`sp:218-248`). Only `showLaterToday` has a consumer (`ac:194`); `assistedCareEnabled` swaps tab 0 to `AssistedCareHomePage` (`shell:75-77`) | With Assisted Care on and **Show page bar** off, the shell shows only `AssistedCareHomePage` with no tab bar (`shell:66-73`); Settings is then reachable only from the gear (`ac:173`), and turning Assisted Care off requires going through it. `simpleDisplay` has no consumer. `assistedGroupId` has no UI (section 5) | DECIDED (current code); unused rows PRODUCT DECISION |
| S-R22 | APPEARANCE: one row **Appearance & icon** pushing `AppearancePage`; the trailing text is `appIcon.label` from the hard-coded English enum label (`sp:256-269`). Carried from M5: switch it to the localized icon-name lookup used by `ap:227,236,247` (`appearanceIconStandard/Monochrome/Founders`), then delete `AppIconOption.label` (`st:59-67`) | The row title says "icon" but the icon has no effect (S-R35) | DECIDED (M7 brief, carried from M5) |
| S-R23 | SUPPORT & SETUP: **Replay onboarding** (always shown, S-R5) and **Permission recovery preview** (opens `PermissionRecoverySheet`, `sp:288-298`). The preview row is shown **only when `AppEnv.flavor` is `dev` or `demo`** (S-R38). With the preview row hidden in `prod` the section shows one row | Row/section copy is literal today | DECIDED (M7 brief) |
| S-R24 | Entry points: bottom-bar tab 4 (`shell:86`); `AssistedCareHomePage` gear pushes a full `SettingsPage` (`ac:173`); no deep link, notification or route name exists | Settings tab is part of the `IndexedStack`, so its scroll position persists while the app runs | DECIDED (current code) |

### 2.4 Calendar picker (`calendar_picker_page.dart`)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| S-R25 | A three-way segmented control (Apple, Google, Microsoft) sets `activeSource` (`cp:66-120`). Each source keeps its own `CalendarChoice`; switching never resets them (`st:214,282-285`) | Events and Home read `activeChoice` and `activeCalendars` and filter by them (`ep:209-221`, `home_stops_provider.dart:35`); the legacy Events screen ignored the choice (inventory section 6) but M2 fixed that | DECIDED (current code) |
| S-R26 | No-calendars banner: when the catalog has loaded and the active source has no calendars, the calendar picker shows the neutral banner `Calendar sync isn't set up yet` and the empty lists (`lib/features/settings/calendar_picker_page.dart:59-60`). No credentials check and no developer copy; the banner is hidden while the source has calendars | Outside demo, dev and prod have no calendars (S-R39), so the banner is the normal state there. Copy per Q11 | DECIDED (current code and tests, `test/features/settings/settings_rules_test.dart:473,485`) |
| S-R27 | Restricted-access banner: shown when `permissionState` is `writeOnly` or `denied` (not `notDetermined`), with `Calendar access is restricted (<label>).` and a `Fix access` button that opens the recovery sheet (`cp:47-49,160-220`). Target: state comes from `PermissionService` (S-R41) | The banner applies even when the active source is Google/Microsoft, whose access has nothing to do with OS calendar permission (Q12). `notDetermined` shows no banner here but shows an `Allow` empty state on Events/Home (`events_page.dart:54-60`) | DECIDED (current code); scoping PRODUCT DECISION |
| S-R28 | PRIMARY CALENDAR: a radio list of **all** calendars of the active source (color dot, name, account label, check/circle); tapping sets `primaryId` and removes that id from the extras (`cp:222-264`, `st:287-300`). Read-only calendars (holidays) are selectable as primary | Selecting a read-only primary means new events have no writable default (the editor offers only writable calendars, `ep:291`). Q13 | DECIDED (current code); read-only primary PRODUCT DECISION |
| S-R29 | EXTRA CALENDARS: every calendar except the primary, each with a switch; the primary is excluded from the list and toggling it is a no-op (`cp:57-61,266-324`, `st:302-328`). Read-only calendars show a lock icon after the name. Empty list shows `No additional calendars available.` | The lock is icon-only (no text or semantics label). A choice may reference calendar ids that no longer exist (provider disconnected): nothing prunes them, `activeChoice` falls back to `CalendarChoice(primaryId: '')` only when the source has no entry (`st:219-220`). Q14 | DECIDED (current code); stale ids PRODUCT DECISION |

### 2.5 Maps app, appearance, preferences

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| S-R30 | **The Maps launcher honors `mapsApp`.** `MapsLauncher.openDirections` receives the preference and picks the destination app; origin omitted, address text only (as `docs/integrations/maps.md`); auto-start follows the setting (S-R48, B11). Callers: Home (`home_page.dart:60`), Events detail (`event_detail_sheet.dart:88`), Places "Go" (`places_notifier.dart:224`). Value table in section 3 | Today `UrlMapsLauncher` ignores the setting: Apple Maps on iOS, Google Maps elsewhere (`ml:86-121`). Apple Maps on Android is impossible as an app; see S-R31 | DECIDED (M7 brief); Android/Apple case PRODUCT DECISION |
| S-R31 | Default value and availability by platform: iOS defaults to Apple Maps, Android to Google Maps (not `appleMaps` everywhere as `st:169`). Where an option cannot work on the platform (Apple Maps on Android) the picker must not offer it, in Settings and in onboarding step 4; a stored impossible value is treated as the platform default | Recommended: Android shows Google Maps only, so the Maps app row/segment is hidden there (one option is not a choice). Needs Marcus (Q1) | PRODUCT DECISION |
| S-R32 | Theme preference System / Light / Dark (segmented control, default System) maps to `ThemeMode` at the root (`main:68-72`) and applies to the whole app at once (`ap:51-86`) | The only preference besides 24-hour and page bar with a live effect (inventory #53) | DECIDED (current code) |
| S-R33 | Contrast (Standard / High) and Density (Comfortable / Compact) are stored and shown but have **no effect**: the theme has no high-contrast or density variant (`ap:88-179`; inventory theme row) | Keep, implement, or remove: Q2 | PRODUCT DECISION |
| S-R34 | Display switches: **24-hour time** (default off), **Emphasize places** (default off), **Show page bar** (default off) (`ap:181-215`). 24-hour is read by Events (`ep:283`), Home (`home_page.dart:211`), the event editor (`event_editor_sheet.dart:353`), Group detail (`group_detail_page.dart:34`), Assisted Care (`ac:96`). Page bar is read by the shell (`shell:66-93`). **Emphasize places has no consumer** | 24-hour defaults to off even for users whose OS is 24-hour; AGENTS.md says to respect the 24-hour setting. Q15 | DECIDED (current code); default and unused row PRODUCT DECISION |
| S-R35 | App icon: three cards (Default / Monochrome / Founder's) with a selected border, check, and the preview colors `appIconStandard/Monochrome/Founders` (`ap:218-256`, `app_palette.dart:40-42`). Selection is stored but **no native icon is changed** (inventory #53) | Implementing alternate icons needs platform work (iOS `setAlternateIconName`, Android `activity-alias`) and assets: Q2. Who may use "Founder's" is also open | PRODUCT DECISION |

### 2.6 Permission recovery sheet (`widgets/permission_recovery_sheet.dart`)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| S-R36 | The sheet is a modal bottom sheet (scroll-controlled, transparent route, top radius 20) with a warning card (`Allow full calendar access` + one description), a `HOW TO RESTORE ACCESS` header, three step cards (Open iOS Settings, Tap NavigateMyDay > Calendars, Select Full Access) and two buttons (`rs:21-217`). Opened from: Settings preview row (`sp:293`), Calendar picker `Fix access` (`cp:201`), Events empty state for `notDetermined`/`writeOnly`/`denied` (`events_page.dart:50-70`), Home empty state (`home_page.dart:172-193`), onboarding step 2 preview (`ob:303`) | `titleOverride`/`descriptionOverride` exist but no caller passes them. The copy is calendar-only and iOS-only: no Location (`Always`) variant (inventory #54), no Android wording (Q16). There is no "Not now" button; dismissal is by drag or scrim tap | DECIDED (current code); variants PRODUCT DECISION |
| S-R37 | Buttons today: `Open iOS Settings` only shows a SnackBar `Opening iOS Settings...` and opens nothing (`rs:165-188`, inventory #54); `Grant Full Access (Preview)` sets `permissionState = fullAccess` and pops (`rs:191-211`). Target: `Open iOS Settings` calls the permission service's open-settings action (Q17); on a fake it records the call; **`Grant Full Access (Preview)` is shown only when `AppEnv.flavor` is `dev` or `demo`** and sets the fake's status | In `prod` the sheet has the instructions and the open-settings button only. When the user returns from OS settings the app should re-read the status (resume); with the fake (M7) this is only testable through the fake. Today nothing re-checks | DECIDED (M7 brief); open-settings and resume re-check PRODUCT DECISION |

### 2.7 Profiles, debug gating and sample data

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| S-R38 | Debug/preview controls are built only when `AppEnv.flavor` is `AppFlavor.dev` or `AppFlavor.demo` (`env:1-23`). The flavor is `String.fromEnvironment('APP_FLAVOR', defaultValue: 'dev')`, parsed by `AppFlavor.parse`; unknown/empty falls back to `dev`. Existing code reads it through a pure function so tests can inject the flavor (`eventsRepositoryForFlavor(AppFlavor, Clock)`, `lib/data/events/events_repository_provider.dart:18-34`; `etaEstimatorForFlavor`, `lib/data/eta/eta_estimator_provider.dart:15-25`). The three controls: Settings "Permission recovery preview" (S-R23), onboarding "Preview .writeOnly recovery" (S-R12), sheet "Grant Full Access (Preview)" (S-R37) | A build without `APP_FLAVOR` is `dev`, so unit/widget tests still see the controls; only `prod` (TestFlight/Play internal, `AGENTS.md` Build config) hides them. A shared helper (e.g. `AppEnv.showDebugControls`, or a flavor parameter on the widgets) is the builder's choice; the pure-function pattern is preferred for tests | DECIDED (M7 brief) |
| S-R39 | Sample calendars (3 sources x 3 calendars, fake accounts `alex@fenna.tech` and `alex@outlook.com`, hard-coded colors, `st:436-523`) leave production code. They move to `test/fixtures/` + `lib/data/fakes/` and appear **only in the demo profile and tests**; `dev` and `prod` have **no calendars** until real providers exist (`calendarsBySource` is empty, `activeCalendars` is `[]`) | With no calendars the picker shows empty lists (primary radio list empty, extras `No additional calendars available.`); Events and Home are empty until providers exist. Copy and state for "no calendars connected" is a design item (Q11) | DECIDED (M7 brief); empty-state copy PRODUCT DECISION |
| S-R40 | Demo default selections are unchanged: Apple primary Personal + extra Work; Google primary Primary + extra Family; Microsoft primary Calendar + extra Projects. "US Holidays" / "Holidays in United States" / "United States Holidays" are read-only calendars that are **not** extras, so the demo's holidays stay hidden from Events (`st:509-522`; M2 D1). Outside demo the default choice is `CalendarChoice(primaryId: '')` for every source | Moving the defaults into the demo fixtures means the persisted `choicesBySource` of a demo install can hold ids absent from another build's catalog: see S-R29 stale ids (Q14) | DECIDED (M7 brief) |
| S-R41 | `PermissionService` replaces `permissionState`, `locationAlertsGranted`, `notificationsGranted` on the controller (S-R13, S-R27, S-R37). Home (`home_stops_provider.dart:29`, `home_page.dart:228`), Events (`events_page.dart:84,155`), the picker and the sheet read the service's calendar status instead of `SettingsController`. No OS call in M7 | What the non-demo profiles return in M7 (a fake in a `prod` build would report permission that does not exist) is open: Q18. Today every profile is `fullAccess` | DECIDED (M7 brief); non-demo default PRODUCT DECISION |

### 2.8 Persistence (drift)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| S-R42 | Every preference field in section 4 (including `hasOnboarded`, `activeSource` and the per-source `CalendarChoice`s) is written through to the drift DB on each change and read once at startup (S-R6). Not persisted: the calendar catalog (`calendarsBySource`, comes from a provider/fake) and OS permission status (comes from `PermissionService`) | Setters keep today's no-op-when-unchanged behavior (`st:244-433`), so unchanged values cause no write | DECIDED (M7 brief) |
| S-R43 | Persistence uses the existing app database: a new table (single settings row, or key/value rows; `api-integrator`'s choice) added to `AppDatabase` (`lib/data/db/app_database.dart:14-33`), `schemaVersion` 1 -> 2 with an `onUpgrade` step (`if (from < 2) createTable(...)`) and a migration test. Enums are stored by `name`; an unknown stored value reads as the default. `extraIds` stored as a set of strings | The DB file is opened by `openAppDatabaseConnection` (`lib/data/db/app_database_connection.dart`); tests use `AppDatabase.inMemory()` (`app_database.dart:20`). Backup follows the platform default (Places Q15) | DECIDED (M7 brief) |
| S-R44 | A write that fails keeps the in-memory value (the UI does not roll back) and the failure is reported as an `AppFailure` from the repository, never an exception to the UI. Whether the user is told is Q19 | A read failure at startup falls back to defaults (S-R6) | PRODUCT DECISION |

### 2.9 Auto-start navigation (B11, v2 Settings -> Navigation)

Change to an existing screen: one switch row on the Navigation subpage (v2 frame `132:973`, `settings/navigation/default`). It reuses `SettingsToggleRow` (`lib/ui/settings_toggle_row.dart`, v2 `settings/row-toggle`, Figma `131:798`); no new component, no new token.

**Screen: Settings -> Navigation (`navigation_settings_page.dart`), top to bottom.** Reading order: Travel mode (section label, segmented control), Maps app (section label, radio rows; hidden when the platform has one option), a `space.xxl` gap, then the switch block: **Auto-start navigation**, then **Announce destination**. The two switch rows sit directly against each other with no gap between them (each row carries its own `space.sm` vertical padding), so they read as one group of "what happens when Maps opens"; the `space.xxl` gap above the group is larger than twice the in-group spacing, which keeps the group apart from the radio rows.

Placement reason (PM proposal confirmed): Auto-start decides what Maps does when it opens (guidance or preview) and is the more consequential setting, so it leads (most important first); Announce destination is an add-on to the same hand-off and follows. Announce destination stays where it is; only the new row is inserted above it.

| Part | Value |
|---|---|
| Widget | `SettingsToggleRow`, no `icon` / `badgeColor` (as Announce on this page) |
| Title (text role `AppTextStyles.rowTitle`) | `settingsAutoStartNavigation` = "Auto-start navigation" |
| Subtitle (callout, `mutedForeground`) | `settingsAutoStartNavigationSubtitle` = "Start directions right away when Maps supports it" |
| Row | min height `AppSizes.rowSetting`; padding `space.lg` horizontal, `space.sm` vertical; gap title block to switch `space.md`; title block `Expanded`, switch trailing (end edge) |
| Switch | `AppSwitch`, excluded from semantics; the whole row is the tap target (at least 48 x 48 dp) |
| Value | `settings.autoStartNavigation`; change calls `notifier.setAutoStartNavigation(bool)` |

Subtitle copy: one line of intent, sentence case, no trailing period, same voice as the Announce subtitle ("Say where you're going before Maps opens"). "when Maps supports it" is deliberate: Apple Maps below iOS 18.4 can only preview (S-R49), so the line does not promise guidance everywhere. No version number or platform name in the copy.

**Responsive, text scaling, RTL.** Compact (393 pt) and expanded widths: the row fills the content column; no fixed width, no max lines, no ellipsis. At 200 % text or in a longer translation the title and subtitle wrap inside the `Expanded` column and the row grows (min height, never fixed); the switch stays at the trailing edge, vertically centered, and never shrinks or wraps below the text. RTL: padding is `EdgeInsetsDirectional`, so the text block moves to the right and the switch to the left; the switch itself is not mirrored.

**States.** Off (default): switch off, subtitle shown. On: switch on. Pressed: the standard `AppPressable` feedback of the row, same as Announce. Focus: the row is one focus target with the standard focus ring. Switch thumb motion: the existing `AppSwitch` motion (`AppMotion`); no new motion, and it follows reduced motion as `AppSwitch` does. Loading: the page reads settings from state that is already loaded at startup (S-R6), so there is no loading, empty or error state for this row. Offline: not applicable (local setting, no network). Permission-denied: not applicable (no OS permission). Disabled: the row is never disabled; it stays enabled when the selected Maps app cannot honor it (S-R49), because the setting still applies to Google Maps and to the Siri/CarPlay URLs. Success: the toggle flips at once; there is no toast or confirmation.

**Accessibility (spec side; a11y-designer owns the audit in B11-2).** One merged control: `MergeSemantics` around title, subtitle and the switch, `toggled: value`, activate toggles (as Announce). The announced text is the title then the subtitle.

**l10n keys (final):** `settingsAutoStartNavigation`, `settingsAutoStartNavigationSubtitle` in `lib/l10n/app_en.arb`, English only, sentence case.

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| S-R45 | The Navigation subpage shows an **Auto-start navigation** switch row on every platform (iOS and Android), directly above **Announce destination**, after the `space.xxl` gap that follows the Maps app block; the two rows are adjacent. The row is the existing `SettingsToggleRow` with the title and subtitle in this section, no icon, one control (`MergeSemantics`) like Announce; tapping anywhere on the row toggles it and the change applies immediately. The row is not shown in onboarding, the Settings root or any other screen | The row stays visible when the Maps app picker is hidden (single-option platform) and when Apple Maps is selected on iOS below 18.4 (S-R49); it is never disabled or hidden by platform or OS version | DECIDED (B11 PM, placement; Marcus, row) |
| S-R46 | `autoStartNavigation` defaults to **off** for new installs and for existing users: the settings migration adds the column with default `false` (next `schemaVersion` after the current one, `from >= N` guard as in `app_database.dart`), so no existing user's behavior changes until they opt in. A missing or unreadable stored value reads as `false` (S-R6, S-R43) | A read failure at startup falls back to defaults (S-R6), so the setting reads off | DECIDED (Marcus, B11) |
| S-R47 | The value persists across launches: written through to the drift settings row on each change and read once at startup (S-R42); the setter is a no-op when the value is unchanged (no write); a failed write keeps the in-memory value and surfaces an `AppFailure` from the repository, not an exception (S-R44). It is not synced between devices and not part of a shared group | `autoStartNavigation` is not reset by Replay onboarding (S-R5, existing choices stay) | DECIDED |
| S-R48 | The setting decides the directions URL handed to Maps. **On:** Google Maps URL (`https://www.google.com/maps/dir/?api=1...`) gets `dir_action=navigate`; Apple Maps unified URL (iOS 18.4+, `https://maps.apple.com/directions?...`) has no `start` parameter, so Maps starts guidance. **Off:** Google URL has no `dir_action`; Apple unified URL gets `start=0`, so Maps opens the route preview (today's behavior). `MapsLauncher.openDirections` takes the value as a named `bool autoStart` (default `false`), and every caller passes `settings.autoStartNavigation` at the moment of the tap: Home and Events Directions, Places Go, the announced hand-off, Assisted Care | Changing the switch affects the next tap only; an already opened hand-off is unaffected. Whether Apple's unified URL starts guidance when `start` is omitted is verified on a device (PR Open items) | DECIDED (PM, B11; from legacy `MapsHandoff.swift`) |
| S-R49 | These URLs are **unchanged** by the setting: Apple legacy `?daddr=` URL (iOS below 18.4, no auto-start parameter exists, so it always shows the preview), the Android `geo:` fallback, and CarPlay's `comgooglemaps://` URL (Google Maps has no auto-start option for it). The CarPlay **Apple** driving URLs are not in this list: they follow the setting (S-R50), and on iOS below 18.4 they stay the unchanged legacy URL. The subtitle therefore says "when Maps supports it" and the row does not name versions or apps | On iOS below 18.4 with Apple Maps the switch changes nothing visible; with Google Maps selected it still applies. No hint text or disabled state is shown for this case (the limitation is accepted) | DECIDED (PM, B11) |
| S-R50 | **Siri and CarPlay follow the setting.** The snapshot `url` of `nextStop`, `upcomingStops` and `places` (the same directions URL the app opens; "Next stop", "Go to <place>") is built with `autoStart = settings.autoStartNavigation`. Changing the switch rebuilds and republishes the snapshot (`SiriSnapshotSync` already watches `settingsNotifierProvider`), so Siri and CarPlay use the new value without a calendar refresh. **CarPlay** URLs are built by `CarMapsUrls.build(..., autoStart: settings.autoStartNavigation)` (`lib/data/maps/car_maps_urls.dart`): the Apple driving URL follows the setting wherever it appears, that is `carUrl` when Apple Maps is selected and `carFallbackUrl` when Google Maps is selected (iOS 18.4+: `&start=0` if and only if the setting is off; below 18.4 the legacy URL is unchanged, S-R49). Only `carUrl` = `comgooglemaps://...` (Google selected) is unaffected, because it has no auto-start option | The snapshot read by Siri while the app is closed holds the value from the last publish; it is current as of the last change of the switch because the app was open when it changed | DECIDED (Marcus, B11: Siri and CarPlay follow the setting) |

## 3. Maps launcher: values and platform behavior

`MapsAppPreference` has two values, `appleMaps` and `googleMaps` (`st:6-9`). Today the launcher picks by platform alone: iOS opens Apple Maps (unified `https://maps.apple.com/directions?...` on iOS 18.4+, legacy `?daddr=` below, `ml:37-79,109-115`), every other platform opens `https://www.google.com/maps/dir/?api=1&destination=...&travelmode=...`, with a `geo:` fallback on Android (`ml:19-32,83-84,116-120`). `docs/integrations/maps.md` documents it; Android package visibility already declares `https` and `geo` (`android/app/src/main/AndroidManifest.xml:42-56`), and iOS needs no `LSApplicationQueriesSchemes` for https links.

| Value | iOS | Android | Notes |
|---|---|---|---|
| `appleMaps` | Apple Maps via `appleDirectionsUri` / `appleLegacyDirectionsUri` (current iOS behavior) | **Impossible as an app** (no Apple Maps app on Android; `maps.apple.com` is only a web page) | PRODUCT DECISION (Q1): hide the option on Android (recommended); or open `maps.apple.com` in the browser; or treat a stored `appleMaps` as `googleMaps` |
| `googleMaps` | `googleDirectionsUri` https link: opens the Google Maps app if installed, otherwise Safari (counts as success, like Android today). Not a `comgooglemaps://` scheme, so no `LSApplicationQueriesSchemes` | `googleDirectionsUri`, then the `geo:` fallback (current Android behavior) | Works on both; on iOS without the Google Maps app the user lands in the browser (Q1 asks whether that is acceptable or the option should be conditional on the app being installed) |

Auto-start (B11): the Google and Apple unified URLs carry `dir_action=navigate` / `start=0` per S-R48; the Apple legacy URL, the `geo:` fallback and CarPlay's `comgooglemaps://` URL do not (S-R49). CarPlay's Apple driving URLs (`carUrl` when Apple is selected, `carFallbackUrl` when Google is selected) follow the setting through `CarMapsUrls.build(..., autoStart:)` (S-R50).

Target shape (for `api-integrator`): `MapsLauncher.openDirections({required String address, required TravelMode mode, MapsAppPreference? app, bool autoStart = false})` where `app == null` keeps today's platform default; the enum moves out of `lib/features/settings/models/` to `lib/data/maps/` (the data layer must not import a feature). The three callers read the preference from the settings provider and pass it. `FakeMapsLauncher` (`lib/data/fakes/fake_maps_launcher.dart`) records the `app` argument. Default per platform is S-R31.

## 4. Data model and defaults

Fields of `SettingsController` today (`st:167-199`), their defaults, who reads them, and where they live in the target.

| Field | Type | Default today | Target default | Reads (non-settings) | Target home |
|---|---|---|---|---|---|
| `defaultTravelMode` | `TravelMode` | driving | driving | `ep:226`, `places_notifier.dart:225`, launcher callers | `AppSettings` (persisted) |
| `mapsApp` | `MapsAppPreference` | appleMaps | platform default (S-R31) | none yet; launcher callers (S-R30) | `AppSettings` |
| `autoStartNavigation` | `bool` | false | false (B11, S-R46; Q2 removal reversed) | launcher callers, Siri snapshot (S-R48, S-R50) | `AppSettings` (persisted, S-R47) |
| `speakDestination` | `bool` | false | per Q2 | none | `AppSettings` or removed |
| `leaveByReminders` | `bool` | true | per Q2 | none | `AppSettings` or removed |
| `siriIntegrationEnabled` | `bool` | true | per Q2 | none (and no UI row) | `AppSettings` or removed |
| `activeSource` | `CalendarSource` | google | per Q7 (platform default) | `events_page.dart:120`, `activeChoice` consumers | `AppSettings` |
| `choicesBySource` | `Map<CalendarSource, CalendarChoice>` | demo defaults (S-R40) | `{}` outside demo | `ep:209-221`, `home_stops_provider.dart:35` | `AppSettings` |
| `calendarsBySource` | `Map<CalendarSource, List<CalendarInfo>>` | 9 samples | `{}` outside demo | `ep:213-221`, `event_editor_sheet.dart:243` | calendar catalog (fake in demo), not persisted |
| `permissionState` | `CalendarPermissionState` | fullAccess | from `PermissionService` | Home, Events, picker | `PermissionService` |
| `locationAlertsGranted`, `notificationsGranted` | `bool` | true, true | from `PermissionService` | onboarding only | `PermissionService` |
| `assistedCareEnabled` | `bool` | false | false | `shell:66-77` | `AppSettings` |
| `simpleDisplay` | `bool` | true | per Q2 | none | `AppSettings` or removed |
| `showLaterToday` | `bool` | true | true | `ac:194` | `AppSettings` |
| `assistedGroupId` | `String?` | null | null | `ep:301` (fallback `'group_family_care'`); no UI | per Q2 (kept for M8) |
| `themePreference` | `AppThemePreference` | system | system | `main:68-72` | `AppSettings` |
| `contrastPreference` | enum | standard | per Q2 | none | `AppSettings` or removed |
| `densityPreference` | enum | comfortable | per Q2 | none | `AppSettings` or removed |
| `use24HourTime` | `bool` | false | per Q15 | S-R34 list | `AppSettings` |
| `emphasizePlaces` | `bool` | false | per Q2 | none | `AppSettings` or removed |
| `showPageBar` | `bool` | false | false | `shell:66-93` | `AppSettings` |
| `appIcon` | `AppIconOption` | standard | per Q2 | `sp:260` label only | `AppSettings` or removed |
| `hasOnboarded` | `bool` | **true** | **false** (S-R2) | `main:82` | `AppSettings` |

Note: the inventory says `assistedGroupId` is read at `calendar_event.dart:405`; that code moved in M2 and the only reader is now `ep:301`.

## 5. Unused `SettingsController` fields

No consumer in `lib/` outside the settings and onboarding pages (the "none" rows in section 4). All are stored today and (except where noted) togglable in the UI. Each needs Marcus (Q2) unless noted.

| Field | UI today | Recommendation | Status |
|---|---|---|---|
| `mapsApp` | Settings row, onboarding step 4 | **Keep: wired in M7** (S-R30) | DECIDED (M7 brief) |
| `leaveByReminders` | Settings switch | Keep; wire to notifications when the notification feature is built (Home's leave-by is M4 logic with no scheduler); until then the row does nothing | PRODUCT DECISION |
| `autoStartNavigation` | Settings switch | Was: remove until the launcher supports it. **B11 (2026-11-18): reinstated and wired**, see 2.9 | DECIDED (Marcus, B11) |
| `speakDestination` | Settings switch | Remove (no speech feature exists) | PRODUCT DECISION |
| `siriIntegrationEnabled` | none | Remove (no App Intents; Places phrase is a label only, Places P-R21) | PRODUCT DECISION |
| `contrastPreference` | Appearance segmented control | Remove until a high-contrast theme exists (alternative: keep and build the variant in a theme pass) | PRODUCT DECISION |
| `densityPreference` | Appearance segmented control | Remove until density tokens exist | PRODUCT DECISION |
| `emphasizePlaces` | Appearance switch | Remove (no defined effect) | PRODUCT DECISION |
| `appIcon` | Appearance cards, Settings row | Keep only if alternate icons are built; else remove the cards and the Settings row | PRODUCT DECISION |
| `simpleDisplay` | Settings switch (Assisted Care on) | Keep for M8 (Assisted Care migration owns its meaning); until then the row does nothing | PRODUCT DECISION |
| `assistedGroupId` | none (`ep:301` falls back to the literal `'group_family_care'`) | Keep for M8 and Events R40; no UI in M7 | PRODUCT DECISION |

Recommendation that settles most rows at once: do not persist fields marked Remove, so a removed field never needs a migration; keep rows marked Keep persisted with their default. If the PM keeps a field, its UI row stays and its rule gets a test; if removed, delete the UI row and the enum.

## 6. Target design (decisions made; for `api-integrator` and `feature-builder`)

Described, not invented: these follow `docs/tasks.md` M7 "Decided" and the M3/M6 patterns. Names marked (proposed) are not decided.

- **Settings repository.** `lib/data/settings/settings_repository.dart` (interface; reads all `AppSettings` fields plus `hasOnboarded`, and writes them, returning `Result<T, AppFailure>`); `lib/data/settings/drift_settings_repository.dart` (impl on the existing `AppDatabase`, new table file in `lib/data/db/`, `schemaVersion` 2, S-R43); `lib/data/settings/models/app_settings.dart` (freezed `AppSettings`; proposed); provider file under `lib/data/settings/` (hand-written if it imports Flutter, per `build.yaml`). The M6 database is `lib/data/db/app_database.dart` (`@DriftDatabase(tables: [SavedPlaces])`, `schemaVersion => 1`), provider `lib/data/db/app_database_provider.dart`, connection `lib/data/db/app_database_connection.dart`, table pattern `lib/data/db/saved_places_table.dart`. Fake: `lib/data/fakes/fake_settings_repository.dart` (in-memory, optional seed values for tests).
- **State.** A Riverpod notifier under `lib/features/settings/providers/` replaces the `ChangeNotifier`; `settingsControllerProvider` (`scp`) and its consumers (Events listener `ep:49-56`, Home, Places, Groups detail, Assisted Care, the shell, `main:60`) move to it in the same change. Pages read it with `ref.watch`, not by constructor. The test seam of injecting a controller into `NavigateMyDayApp` (`main:25`) becomes a provider override.
- **Permission service.** `lib/data/permissions/permission_service.dart` (interface): current status and a request for each of calendar access (`CalendarPermissionState`, which moves out of `st` into `lib/data/permissions/`), location, notifications; a fake `lib/data/fakes/fake_permission_service.dart` with settable statuses and call recording. No OS plugin and no real OS call in M7. Whether the interface also exposes an open-OS-settings action and a status re-check on resume is Q17; what the non-demo profiles bind is Q18.
- **Maps launcher** honors `mapsApp` (section 3; S-R30, S-R31).
- **Debug controls** only for `AppFlavor.dev`/`demo` (S-R38; flavor read from `AppEnv.flavor`, `lib/core/config/app_env.dart:23`).
- **Sample calendars** move to `test/fixtures/settings_fixtures.dart` (proposed, pattern `test/fixtures/{events,groups,home,places}_fixtures.dart`) and `lib/data/fakes/` (proposed `fake_calendar_catalog.dart`), wired for demo only (S-R39). A minimal interface for "the calendars available per source" (proposed `lib/data/calendars/calendar_catalog.dart`) is needed so the pickers, Events and the event editor stop reading a map off the controller; its `dev`/`prod` implementation returns empty lists until provider work.
- **Carried items.** `AppIconOption.label` removal (S-R22). Hero-card text alpha 0.82 (4.01:1) is still open for Home (`docs/design/theme/tokens.md` section 3): a Home/theme item, not changed by this feature, noted here so it is not lost. From M2: with D1, the demo's read-only "US Holidays" stays hidden (S-R40, decided "unchanged"). From M4: Home and Events use the platform Maps app today; M7 makes them honor `mapsApp` (S-R30).
- **Strings and tokens.** The onboarding and picker files are fully hard-coded (section 7); the Appearance page (`ap`) is already tokenised and localized and is the reference screen (`AGENTS.md` Theme).

## 7. Token and l10n questions (hard-coded literals; M7 adopts tokens and strings)

Not decisions on values; the builder converts each to an existing token/l10n key, or raises a question if none fits.

### 7.1 Tokens

| File | Literals | Notes |
|---|---|---|
| `sp` | `Color(0xFF...)` badge colors for 11 rows (`sp:136-280`), `Colors.white` icon, `BorderRadius.circular(14)`/`7`, `EdgeInsets` 16/12/14/10, sizes 28, 16, 44, 48, font sizes 28/15/14/12/20 | Row-badge colors are decorative per-row identity: a new palette role or a single `badge` color is a `color-designer` question |
| `ob` | badge colors (`0xFF2563EB`, `F59E0B`, `8B5CF6`, `EF4444`, `0078D4`, `10B981`, `EC4899`), `Colors.white`, alphas 0.2/0.12/0.15, radii 14/18/10/2, paddings, font sizes 26/15/14/13/12, 44/50 button heights, `Duration(milliseconds: 150)` | Provider brand colors (Microsoft `0078D4`) are brand marks, not theme colors (Q20); use `AppMotion` for the 150 ms |
| `cp` | radii 12/14/8, `Colors.white` on the warning button, alpha 0.2/0.5, sizes 12/14/20/22/44/48, fonts 12-18 | Calendar dot colors come from `CalendarInfo.colorValue` data (provider colors), not tokens |
| `rs` | radii 20/14/12/6/2.5, 36 x 5 handle, alpha 0.85, fonts 12-16, `Duration(seconds: 2)` | Use a shared sheet handle if the Places/Events sheets have one |
| `ap` | residual: 44 (switch box), 52 x 52 icon preview, shadow `0.25`/blur 8/offset (0,3), 28 icon size | Already accepted in the reference screen |
| `st` | `colorValue` literals (calendar data, moves to fixtures) | |

### 7.2 l10n

Keys go in `lib/l10n/app_en.arb`, lowerCamelCase, prefixes `settings...`, `onboarding...`, `calendarPicker...`, `permissionRecovery...`. `ap` already has `appearance*` keys; reuse them (`appearanceTitle`, `appearanceSection*`, `appearanceTheme*`, `appearanceContrast*`, `appearanceDensity*`, `appearanceIcon*`). Hard-coded user-facing strings to convert:

- `sp`: `Settings`; 5 section headers; row titles Travel mode, Maps app, Leave-by alerts, Auto-start navigation, Speak destination, Calendar source, Shared groups, Assisted Care, Simple display, Show later today, Appearance & icon, Replay onboarding, Permission recovery preview; sheet titles/messages (`Default Travel Mode`, `Choose your primary transportation method`, `Maps Application`, `Select which app launches when starting directions`), `Cancel`; the groups subtitle (plural message).
- `ob`: `Step {n} of 4`; all step headlines, descriptions, feature cards, card subtitles, `Continue`, `Join a shared group`, `Finish setup`, `Preview .writeOnly recovery` (debug-only, may stay English), `Allow Location`, `Allow Leave-By Alerts`, privacy card, `PREFERRED MAPS APP`, `DEFAULT TRAVEL MODE`, `ASSISTED CARE`, `Assisted Care Mode`, segment labels.
- `cp`: `Calendar Source`, segment labels, the no-calendars banner (S-R26), the restricted banner (with the permission label), `Fix access`, `PRIMARY CALENDAR`, `EXTRA CALENDARS`, `No additional calendars available.`
- `rs`: headline, description, `HOW TO RESTORE ACCESS`, three step texts and sub-texts (the number appears twice today: inside the text, `1. Open iOS Settings`, and in `stepNumber`), `Open iOS Settings`, `Opening iOS Settings...`, `Grant Full Access (Preview)`.
- Enum labels (`st`): `MapsAppPreference.label`, `CalendarSource.label/shortLabel`, `AppThemePreference.label`, `AppContrastPreference.label`, `AppDensityPreference.label`, `AppIconOption.label`, `CalendarPermissionState.label` (shown to users in `cp:182`), and `TravelMode.label` (`lib/data/travel/travel_mode.dart`): move to localized lookups; remove the `label` fields.

## 8. Out of scope

- Real calendar connection: Google/Microsoft sign-in, EventKit, calendar fetch (calendar-provider work; `docs/integrations/google.md`, `microsoft.md`).
- Real OS permissions, notification scheduling, location access (`PermissionService` is a fake in M7).
- Implementing contrast, density, alternate app icons, Siri/App Intents, speech, auto-start navigation (each is a Q2 decision, not an M7 feature; Siri and speech shipped later, auto-start in B11, 2.9).
- Assisted Care migration, its meaning of `simpleDisplay`/`assistedGroupId` and the Events "Family Care" destination (M8; Events R40).
- Groups hub changes (migrated in M3); Places changes (M6) other than the launcher argument.
- Missing storyboard rows: Siri, Device Name, Assisted-group selector, Privacy Policy / Terms (Q10).
- Tablet/landscape layout, localization beyond English.

## 9. Open questions (for Marcus, with the recommendation)

| # | Question | Recommendation | Rule |
|---|---|---|---|
| Q1 | Apple Maps on Android; Google Maps on iOS without the app; platform default | Default iOS Apple, Android Google. Hide the Maps app picker on Android (only Google works). On iOS offer both; a Google choice without the app opens the browser (acceptable). A stored impossible value reads as the platform default | S-R30, S-R31 |
| Q2 | The unused fields (section 5): keep, wire, or remove | Remove: `autoStartNavigation`, `speakDestination`, `siriIntegrationEnabled`, `contrastPreference`, `densityPreference`, `emphasizePlaces`, and the app-icon cards/row. Keep (persisted, row stays, no effect yet): `leaveByReminders`, `simpleDisplay`, `assistedGroupId` (M8). Keep `mapsApp` (wired). If Marcus wants contrast/density/icons, each is a separate feature | S-R18, S-R21, S-R33, S-R35, section 5 |
| Q3 | "Join a shared group" on onboarding step 1 | Complete onboarding, then land on the Groups hub with the join dialog open. Alternative: leave as is | S-R4 |
| Q4 | Is "Replay onboarding" persisted | Session-only: the `false` is not persisted, so a relaunch never re-shows onboarding. Alternative: persist and accept that a killed replay repeats | S-R5 |
| Q5 | Settings load failure at startup | Fall back to defaults silently; log; user sees onboarding again (safe) | S-R6, S-R44 |
| Q6 | Onboarding copy that claims behavior that does not exist (calendar sync, "calculates travel times locally") | Reword to what ships (no sync claim; no "locally" claim until verified) before release; legal/privacy owner confirms the privacy card | S-R10, S-R14 |
| Q7 | Default calendar source and the Apple card on Android | Default Apple on iOS, Google on Android; hide the Apple card on Android (EventKit is iOS only) | S-R11 |
| Q8 | Permission switch being turned off, and a denied result | Switch on = request. Off, or a denied/restricted result: open the recovery sheet instead of toggling; never show "on" when not granted | S-R13 |
| Q9 | Travel-mode order and the Assisted Care onboarding subtitle | One order everywhere (`TravelMode.values`: Driving, Walking, Transit, Cycling). Reword the subtitle to "Simplified view for family caregivers" (or wire contrast, if kept) | S-R15 |
| Q10 | Missing Settings rows from the storyboard (Siri, Device Name, Assisted-group selector, Privacy Policy, Terms, About/version) | Add Privacy Policy, Terms and Version in a later pass (store review needs the links); not in M7 | S-R17 |
| Q11 | Credentials banner copy, and the "no calendars" state outside demo | DECIDED, see S-R26: neutral banner "Calendar sync isn't set up yet" with the empty lists (implemented) | S-R26, S-R39 |
| Q12 | Scope of the restricted-access banner (Apple only?) and `notDetermined` | Show only for the Apple source; include `notDetermined` as an "Allow" banner to match Events/Home | S-R27 |
| Q13 | Read-only calendar as primary | Not allowed: only writable calendars are selectable as primary; read-only ones can still be extras | S-R28 |
| Q14 | Stale calendar ids in a stored choice | When the catalog loads, drop extras that are missing; if the primary is missing, fall back to the first writable calendar, else empty | S-R29, S-R40 |
| Q15 | 24-hour default | Default from the OS setting on first launch, then stored | S-R34 |
| Q16 | Recovery sheet variants (Android wording, Location) | Platform-specific copy (Android: Settings > Apps > NavigateMyDay > Permissions); Location variant when location is real | S-R36 |
| Q17 | Does `PermissionService` expose open-OS-settings and a resume re-check in M7 | Yes: `openAppSettings()` (fake records) and re-read on app resume (testable through the fake) | S-R37 |
| Q18 | What `prod`/`dev` bind for `PermissionService` in M7 | A conservative "unknown" implementation: calendar `notDetermined`, location/notifications not granted, requests return denied, until real OS permissions ship; demo/tests bind the fake. This means prod Home/Events show the "Allow" empty state | S-R41 |
| Q19 | Tell the user when a setting fails to save | No UI; keep the in-memory value and log | S-R44 |
| Q20 | Provider brand colors on onboarding cards | Treat as brand marks (assets or a documented exception), not theme tokens | section 7.1 |

## Decisions log

Pending (2026-11-15): Q1-Q20 await Marcus. The six M7 brief decisions above are recorded as `DECIDED (M7 brief)`.

- 2026-11-15 (Marcus, `docs/tasks.md` M7 "Decided"):
  - Onboarding shows on first launch: `hasOnboarded` defaults `false`, persisted once completed (S-R2). Resolves inventory Q1 (#22).
  - Debug/preview controls ("Permission recovery preview", "Preview .writeOnly recovery", "Grant Full Access (Preview)") only when `APP_FLAVOR` is dev or demo (S-R12, S-R23, S-R37, S-R38). Resolves inventory Q4.
  - The Maps picker is wired: the launcher honors `SettingsController.mapsApp` (S-R30). Supersedes M4's "Home uses the platform Maps app".
  - Settings and `hasOnboarded` persist in the existing drift DB, no new dependency (S-R42, S-R43).
  - OS permissions are not real in M7: `PermissionService` interface + fake replace the in-memory bools (S-R13, S-R41).
  - Demo default settings unchanged: "US Holidays" stays hidden (S-R40).
- 2026-11-15 (app-bridge extraction notes, no decision): the inventory's `assistedGroupId` reference `calendar_event.dart:405` is now `events_provider.dart:301`; `AppEnv.flavor` defaults to `dev`, so builds without `APP_FLAVOR` keep the debug controls.
- 2026-11-15 (Marcus, M7 product decisions): every question in section 9 (Q1–Q20) is **DECIDED as recommended** there. Explicitly confirmed: Q1 platform default Maps (iOS Apple, Android Google), picker shown on iOS only; Q2 remove `autoStartNavigation`, `speakDestination`, `siriIntegrationEnabled`, `contrastPreference`, `densityPreference`, `emphasizePlaces` and the app-icon picker/row, keep `leaveByReminders`, `simpleDisplay`, `assistedGroupId`; Q18 prod/dev bind a conservative "unknown" `PermissionService`, demo/tests bind the fake. Q3–Q17, Q19, Q20 accepted as recommended.
- 2026-11-16 (Marcus, M12): an **Announce destination** switch is added to NAVIGATION after Leave-by alerts (`announceDestination`, default off; subtitle "Say where you're going before Maps opens"). It replaces the removed `speakDestination` placeholder with a working feature (see `docs/tasks.md` → M12). Switch rows are read as one control (`MergeSemantics`).
- 2026-11-18 (Marcus, B11; layout by ui-layout-engineer): the **Auto-start navigation** switch returns to Settings -> Navigation as a working setting (`autoStartNavigation`, default **off** for new and existing users), reversing the M7 Q2 removal. It sits directly above Announce destination so the two "when Maps opens" switches read as one group; title "Auto-start navigation", subtitle "Start directions right away when Maps supports it" (keys `settingsAutoStartNavigation`, `settingsAutoStartNavigationSubtitle`). On: Google Maps gets `dir_action=navigate`, Apple Maps on iOS 18.4+ starts guidance; off: both open the route preview. Apple Maps below iOS 18.4 always previews (no URL option), hence "when Maps supports it". Siri and CarPlay "next stop" / "Go to <place>" follow the setting: the CarPlay Apple URLs (`carUrl` when Apple is selected, `carFallbackUrl` when Google is selected) follow it via `CarMapsUrls.build(..., autoStart:)`; only CarPlay's `comgooglemaps://` URL is unchanged. Switch rows are read as one control (`MergeSemantics`). Rules S-R45 to S-R50.
