# Home (Next Up): behavior spec (extracted from live code, M4)

Source: `lib/features/home/**`, `lib/app/app_shell.dart`, `lib/features/assisted_care/assisted_care_home_page.dart` (consumer of Home's controller), `test/features/home/home_page_test.dart`. Extracted 2026-11-15, branch `feature/home-migration`. Describes **today's** behavior, then the M4 target. Rules marked `KNOWN BUG` or `PRODUCT DECISION` are not yet safe to build.

Conventions (CLAUDE.md "Current vs target"): Riverpod 2 + codegen; freezed if a model is needed; `intl` via `lib/features/events/event_time_format.dart`; repositories/fakes under `lib/data/`; sample data only in `test/fixtures/` and `lib/data/fakes/` (demo flavor and tests). Generated providers must not import Flutter widgets (`build.yaml`).

Decisions made before extraction (Marcus / PM, 2026-11-15, M2 and M4 start) are recorded as `DECIDED` and cite "M4 brief".

## 1. Summary and public surface

Home is tab 0 ("Next Up") of `AppShell`: a hero card for the next stop, a "LATER TODAY" list, a "Route all (N)" pill, an optional notice banner, and an empty state. Today it renders `HomeController.stops`, three hard-coded sample stops with pre-formatted time strings and a literal leave-by (`home_stop.dart:132-169`). It does not read Events at all: the two datasets disagree (Home: dentist 14:00 / pharmacy 16:00 / dinner 18:30; Events: dentist 14:00 / care team 16:00). "Start directions", "Go" and "Route all" only show SnackBars (`home_page.dart:15-53`).

| Symbol | Where | Used by |
|---|---|---|
| `HomePage(controller:, onSwitchTab:)` | `lib/features/home/home_page.dart:9-13` | `AppShell` tab 0 when `!assistedCareEnabled` (`app_shell.dart:84-90`) |
| `HomeStop` (hand-written; pre-formatted `startTimeLabel`, `timeRangeLabel`, `leaveByLabel`; stored `etaMinutes` and `travelMode`; `calendarName`, `isWritable`, `groupName`) | `home_stop.dart:8-94` | `HomePage`, both cards, `AssistedCareHomePage` (`assisted_care_home_page.dart:220,343`) |
| `HomeNotice` (`message`, `actionLabel`) | `home_stop.dart:98-121` | `_NoticeBanner` (`home_page.dart:258-310`); **never constructed anywhere in `lib/`** |
| `HomeController` (`ChangeNotifier`: `stops`, `notice`, `setNotice`, `clearNotice`, `setStops`, `clearStopsForPreview`, `restoreSampleStops`, `defaultSampleStops`) | `home_stop.dart:124-201` | created `app_shell.dart:39`, disposed `:57`, passed to `HomePage` (`:90`) and `AssistedCareHomePage` (`:78,87`) |
| `TravelMode` (re-exported from `lib/data/travel/travel_mode.dart`) | `home_stop.dart:2-4` | imported **via `home_stop.dart`** by `app_settings.dart:3`, `onboarding_flow.dart:4`, `settings_page.dart:7`, `app_shell.dart:10`, `event_editor_sheet.dart:9`, `event_row_card.dart:5`, `event_detail_sheet.dart:9` (must be repointed before `home_stop.dart` is deleted) |
| `NextStopHeroCard`, `LaterTodayStopCard` | `widgets/` | `HomePage` |

Home's links out: "View Events" switches to tab 1 and "Saved Places" to tab 2 via `onSwitchTab` (`home_page.dart:372,385`; `app_shell.dart:62-66`). Cards open Home's own simplified `_showStopDetailSheet` (`home_page.dart:55-147`), not Events' `EventDetailSheet`.

## 2. Behavior rules

### Which events appear (selection)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| H-R1 | Home derives its stops from the events data (`eventsProvider` state, i.e. the `EventsRepository`); it has no dataset of its own. `HomeController`, `HomeStop.defaultSampleStops` and the `HomeStop` model are replaced by a derived Riverpod provider (see section 5). Home and Events can no longer disagree | Today the three sample stops are baked in (`home_stop.dart:132-169`; `HomeController()` at `app_shell.dart:39`). Production default is an empty events list, so Home is empty outside the demo flavor until a real calendar repository exists | DECIDED (M4 brief) |
| H-R2 | Calendar selection is the same as Events (R9, D1): events on the active source's primary calendar or one of its extra calendars, plus every group event (`groupName != null`) (`events_provider.dart:198-206`) | Changing source or primary/extra in Settings re-filters Home live. Today Home ignores the selection (static samples). The filter is **private** in `Events` (`_isVisible`); see section 6 | DECIDED (M4 brief) |
| H-R3 | "Today" is the device-local calendar day of "now" (H-R12). A timed event is a candidate when `startsAt` is before the next local 00:00 and `endsAt` is after now. Timed instants are UTC; convert to local only to find the day boundary (Dates hard rule, Events R42). Build the boundary with `DateTime(y, m, d + 1)`, not `+ Duration(days: 1)` | DST days are 23/25 h: `DateTime(y, m, d + 1)` handles it (as `events_provider.dart:95,169`). Traveler in another zone: device zone, same open question as Events R42 | DECIDED (M4 brief; zone question folded into Events D2/D3) |
| H-R4 | All-day events (`isAllDay`) never appear on Home, including a one-day all-day event today | An all-day event with an address is still excluded | DECIDED (Marcus, M2; `docs/tasks.md` M4) |
| H-R5 | Multi-day events never appear on Home. Same definition as Events D2 follow-up: a timed event covering three or more local days (it crosses two or more local midnights, e.g. Mon 10:00 to Wed 11:00) is multi-day (`events_provider.dart:162-184`). All-day spanning several days is covered by H-R4 | A timed event that crosses exactly one midnight (22:00 to 01:00) is **not** multi-day; see H-R8. Today Events repeats multi-day events on each day; Home must not | DECIDED (Marcus, M2) |
| H-R6 | An event is "remaining" while it has not ended: it is included when `endsAt` is after now (`!endsAt.isAfter(now)` means ended). An event in progress (started, not ended) is still included | `endsAt == now` counts as ended (Events' end-exclusive convention, `events_provider.dart:171`). A zero-length event at 14:00 drops out at 14:00:00. In-progress events can be Next Up, so the hero may describe something already underway | DECIDED (M4 brief "remaining, not ended"; boundary follows Events) |
| H-R7 | Only events **with an address** appear: `location` is non-null and non-blank after `trim()`. The trimmed address is what is shown and what is sent to Maps | Same blank test as Events R15/R19. A group or read-only event with an address is included. Today the empty copy already says "with addresses" (`home_page.dart:357`) but nothing filters | DECIDED (M4 brief) |
| H-R8 | A timed event that started before today and is still running, crossing exactly one midnight (e.g. started yesterday 22:00, ends today 01:00) | Events lists it under Today (R2, R4). It is "remaining" under H-R6 but the user is already past leaving | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) include it, consistent with Events and H-R6; (B) include only events whose `startsAt` is today or later. Not covered by Marcus's M4 note |
| H-R9 | Order: `startsAt` ascending, then `endsAt` ascending, then a deterministic tiebreak | Today: list order as given, no sort (`home_page.dart:158,223`). Events leaves full ties undefined (R3: Dart `List.sort` is not stable); Home's hero must not flip between runs | DECIDED (Marcus 2026-11-15: recommendation accepted): recommended tiebreak = title (case-insensitive), then `id`. Alternative: keep insertion (repository) order with a stable sort |
| H-R10 | Next Up (hero) = the first stop; "LATER TODAY" = all remaining stops after it, in order. The "LATER TODAY" label and list are hidden when there is only one stop (`home_page.dart:222-248`) | Overlapping events (A 14:00-14:45, B 14:30-15:00): A stays hero until it ends, B is "later" even though it has started. No cap on the later list (every remaining stop is rendered) | DECIDED (current code; M4 brief) |

### Time, refresh, and "Next Up ends while open"

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| H-R11 | Home recomputes whenever events change (add/edit/delete in Events, travel-mode override) and whenever settings change (calendar choice, default travel mode, 24-hour). `Events` already notifies on both (`events_provider.dart:52-58,236-258`) | Today Home reacts only to its own controller | DECIDED |
| H-R12 | "Now" comes from `currentNowProvider` (`clock_providers.dart:29-37`), the same value Events uses (R28), re-read on app resume and at local midnight by `NowRefresher` (`now_refresher.dart:39-55`) | `NowRefresher` is mounted **only inside `EventsPage`** (`events_page.dart:260`). Home works today only because the `IndexedStack` builds every tab. If Home is built without `EventsPage` (assisted care without the page bar) nothing refreshes "now". Resume/midnight alone is not enough for H-R13 | DECIDED (M4 brief: "'now' refreshes like Events"); mounting point is a PRODUCT DECISION, see H-R13 |
| H-R13 | When the Next Up stop ends while the screen is open: the list is recomputed, the stop disappears, the next stop is promoted to the hero, and when none remain the empty state (H-R32) shows. Recommended mechanism: while Home has stops, schedule one timer for the earliest `endsAt` among displayed stops (computed from `clockProvider`), call `currentNowProvider.notifier.refresh()` when it fires, then reschedule; cancel on dispose; also run on resume and at local midnight. Mount this (and `NowRefresher`) once at `AppShell` rather than inside `EventsPage` | Refreshing `currentNowProvider` also rebuilds `Events` (its `build` watches it, `events_provider.dart:43`), which is cheap (in-memory) and keeps the two tabs in sync. Today nothing ever removes a stop. A Home detail sheet (H-R29) that is open when its stop ends keeps showing its snapshot; "Start directions" still works | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) end-time timer + resume + midnight, mounted in `AppShell`; (B) a fixed 60 s tick (simpler, up to 1 min late, wakes the app every minute); (C) resume + midnight only (a finished stop stays until the user leaves and returns: not recommended) |

### Travel mode, ETA, leave-by

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| H-R14 | A stop's travel mode is the event's effective mode: `event.travelModeOverride` if set, else `SettingsController.defaultTravelMode` (default `driving`) (`events_provider.dart:222-224`, Events R18). Home has no control to change it; the override is set in Events' detail sheet (Events R24) | Today `HomeStop.travelMode` is stored per stop, all three samples are driving, and it ignores the setting and the override (`home_stop.dart:141,153,165`). The Maps hand-off (H-R23) uses this mode | DECIDED (M4 brief) |
| H-R15 | ETA is derived on read, never stored: `Events.etaMinutes(event)` -> `EtaEstimator.estimateMinutes(destination: location, mode: effective mode)`, null when the location is blank or the estimator has no estimate (`events_provider.dart:66-75`). Outside the demo flavor the estimator is the live `CachingEtaEstimator` on iOS and Android (MapKit or the `/eta` proxy; Events R43), `NoEtaEstimator` on other platforms, and nothing shows while an estimate is pending; the demo and tests use `FixedEtaEstimator` (driving 18, walking 38, transit 24, cycling 22) | Every Home ETA UI element is hidden when the value is null: hero ETA pill (`next_stop_hero_card.dart:76-95`), the `(<n>m)` in the later row (`later_today_stop_card.dart:54`), the ETA part of the detail row (`home_page.dart:107`). Today the ETA is stored (18/12/25) and always shown | DECIDED (M4 brief; Events D9) |
| H-R16 | Leave-by is **hidden everywhere** until a real ETA/leave-by engine exists: no "Leave by ..." headline, no "Leave <time>" in the later row, no leave-by in the detail sheet row. No literal strings and no computed value (not even start time minus ETA) | Today: hero headline `Leave by <leaveByLabel>` (`next_stop_hero_card.dart:100-110`), later row `<start> · Leave <x> (<n>m)` (`later_today_stop_card.dart:54`), detail `<range> · Leave by <x>` (`home_page.dart:95-96`), all from literals. `SettingsController.leaveByReminders` (`app_settings.dart:172`) has no consumer and stays out of scope | DECIDED (M4 brief) |
| H-R17 | With leave-by hidden, the hero's large headline line (22 pt bold, `next_stop_hero_card.dart:100`) needs a replacement | The storyboard (S2) used "Starts at <Time>" when no leave time exists (inventory item 29) | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) headline = `Starts at <start time>` (H-R21), or `Started <start time>` when the event is already in progress; (B) the event title becomes the headline and the time range moves to the metadata row. Needs a design pass either way |
| H-R18 | Hero overline reads `NEXT STOP · <MODE LABEL UPPERCASED>` (e.g. `NEXT STOP · DRIVING`) using the effective mode (H-R14) (`next_stop_hero_card.dart:66`) | English literal (l10n, M5). Mode labels come from the `TravelMode` enum (`travel_mode.dart:3-6`) | DECIDED (current code) |
| H-R19 | Later Today row subtitle: `<start time>` always; `<start time> · <n>m` when an ETA exists (H-R15). Title one line, ellipsized | Today `<startTimeLabel> · Leave <x> (<n>m)` (`later_today_stop_card.dart:54`). The `<n>m` wording matches Events' row badge (Events R22) | DECIDED (follows H-R15, H-R16; wording proposed) |
| H-R20 | Hero metadata row: `<time range> · <address>`, one line, ellipsized (`next_stop_hero_card.dart:135`). The ETA pill (`<n> min`) is shown only when an ETA exists | Same pattern as Events R15 | DECIDED |

### Time formatting

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| H-R21 | All Home times use `EventTimeFormat(use24HourTime: settings.use24HourTime)`: `timeRange(start, end)` for ranges and `time(start)` for single times, converted to local. Hero metadata and detail sheet use the range; the later row and the H-R17 headline use the start time | KNOWN BUG today: Home always shows 12-hour because the strings are pre-formatted literals (`home_stop.dart:137-138`; inventory section 6, "24-hour setting is honored only in Events"). Inherits Events R11/R12 caveat: an overnight event shows `10:00 PM – 1:00 AM` with no end date | KNOWN BUG (fix in M4) |
| H-R22 | Stops are never all-day (H-R4), so Home never needs the "All day" label | | DECIDED |

### Actions: Maps hand-off

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| H-R23 | Hero "Start directions", later-row "Go", and the detail sheet's "Start directions" all open directions to **that stop's address** with **that stop's effective travel mode** (H-R14). The origin is omitted (the maps app uses the current location). Opened through `url_launcher` (`launchUrl`, external application mode) | Today all three only show `Starting directions to <title>...` (`home_page.dart:35-53`). `url_launcher` is **not** in `pubspec.yaml`; named in the M4 brief, so adding it is part of M4. The detail-sheet button closes the sheet first, then launches (`home_page.dart:122-125`); the failure SnackBar must use the page's context and check `mounted` | DECIDED (M4 brief) |
| H-R24 | Which Maps app: Apple Maps on iOS, Google Maps on Android | Conflict with an existing setting: `SettingsController.mapsApp` (`MapsAppPreference.appleMaps` default, `app_settings.dart:169,203`) is chosen in Settings (`settings_page.dart:58-71,147`) and onboarding (`onboarding_flow.dart:640-661`) but **has no consumer**. Ignoring it leaves a dead setting; honoring it with the Apple default would send Android users to `maps.apple.com` in a browser | DECIDED for M4 per brief (platform picks the app; setting ignored). PRODUCT DECISION on the setting: (A, recommended) ship platform-based now, and have Settings (M7) either remove the picker or make it override with a platform-aware default; (B) honor `mapsApp` in M4 and default it by platform (touches Settings/onboarding, outside M4 files) |
| H-R25 | URL formats (built with `Uri` and `queryParameters` so the address is encoded; no coordinates, address text only). **Google Maps:** `https://www.google.com/maps/dir/?api=1&destination=<address>&travelmode=<driving\|walking\|transit\|bicycling>` (cycling maps to `bicycling`), plus `&dir_action=navigate` only when `autoStartNavigation` is on. **Apple Maps, iOS 18.4+:** `https://maps.apple.com/directions?destination=<address>&mode=<driving\|walking\|transit\|cycling>` (Apple's current unified URLs); `&start=0` is appended when auto-start is off (route preview), and there is no `start` parameter when it is on (Maps starts guidance). **Apple Maps, iOS below 18.4 or unparseable version:** legacy `https://maps.apple.com/?daddr=<address>&dirflg=<d\|w\|r>` (driving d, walking w, transit r; cycling omits `dirflg`, the legacy form has no cycling flag); unchanged by the setting, as is the Android `geo:` fallback (S-R49). Addresses are percent-encoded with `Uri.encodeComponent` (spaces as `%20`) | The former Gemini architecture doc (in git history) names `https://www.google.com/maps/dir/?api=1...` and `https://maps.apple.com/directions?...` but elides the parameters, so the exact parameter names are **not settled by the docs or code**. The values above are the publicly documented forms and must be verified against Apple's and Google's current docs by `api-integrator` before build. `dir_action=navigate` (Google) / `start=0` (Apple) in the architecture doc depend on `autoStartNavigation` (B11 2026-11-18: now consumed, see S-R48/S-R49) | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) the forms above, no auto-start; (B) add `dir_action=navigate` when `autoStartNavigation` is on (Google only, no Apple equivalent chosen). Verify parameter names before build. **Auto-start now follows the Settings switch (S-R48/S-R49, B11 2026-11-18)**, which supersedes the "no auto-start" decision |
| H-R26 | If the launch returns `false` or throws (no handler, malformed address), show a friendly floating SnackBar and do nothing else: no crash, no retry. SnackBar styling stays as today (`palette.foreground` background, `primaryForeground` text, 2 s, floating, radius 10; `home_page.dart:37-52`) | The URL is `https`, so no `LSApplicationQueriesSchemes` is needed on iOS and no `canLaunchUrl` pre-check is needed; if a `canLaunchUrl` check is added on Android 11+, `AndroidManifest.xml:41-46` needs an `https` VIEW `<intent>` in `<queries>`. On Android without Google Maps the https link opens in the browser (still counts as success) | DECIDED (M4 brief); copy is a PRODUCT DECISION. Recommended: `Couldn't open Maps. Try again or check that a maps app is installed.` |
| H-R27 | "Route all (N)" is removed: no header pill, no `Routing all N stops...` SnackBar, no multi-stop route | `home_page.dart:15-33,178-206`; the pill counted all stops including the hero. The `openAll` waypoint handoff stays unbuilt (former architecture doc, in git history). Test `home_page_test.dart:20,71,85` asserts the pill and is deleted | REMOVED (M4 brief) |
| H-R28 | Events' detail sheet "Start directions" is the same action and must use the same launcher, not its own stub (Events R25, D4: "real handoff belongs to M4") | `event_detail_sheet.dart:414-423`, outside Home's files. One shared `MapsLauncher`-style helper serves both | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) include Events' button in M4 via the shared helper, so the app has one directions behavior; (B) Home only, Events stays a stub (two behaviors behind one label) |

### Detail sheet

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| H-R29 | Tapping a hero or later card opens a bottom sheet (`showModalBottomSheet`, surface background, top radius 20) with: title; clock row `<time range>` (leave-by removed, H-R16); pin row with the address; compass row `<mode label>` plus ` · <n> min ETA` only when an ETA exists; calendar row `<calendarName>` when non-empty; a full-width 48 dp "Start directions" button (`home_page.dart:55-147`) | It is **not** `EventDetailSheet`: no edit, delete, or travel-mode override. The sheet holds a snapshot of the stop it was opened with (H-R13) | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) keep Home's simplified read-only sheet (matches current code, no data-loss risk from a glance screen); (B) open Events' `EventDetailSheet` (the storyboard S1 says "Tap card opens S4 Event Detail", inventory item 26, but it brings edit/delete to Home) |
| H-R30 | The detail sheet is read-only: nothing on Home creates, edits, deletes, or re-times events, or sets a travel-mode override | `HomeStop.isWritable` and `HomeStop.groupName` are never read by any Home UI (`home_stop.dart:19-20`) and are dropped with the model | DECIDED |

### Empty and permission states

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| H-R31 | When `SettingsController.permissionState != fullAccess` (`writeOnly`, `denied`, `notDetermined`) Home shows the same permission empty state as Events (R26, D5), **in place of** the hero and list, with the same copy and the same action that opens `PermissionRecoverySheet`. The gate lives in the Home provider (not only in the page), so any consumer gets "no stops" while access is not full | Today Home ignores permission and would still show stops. The repository is in memory and does not depend on permission, so without the gate Home would show events that Events hides. Reuse `PermissionEmptyState` (`events/widgets/permission_empty_state.dart`), the `eventsPermission*` arb keys (`lib/l10n/app_en.arb:1160-1180`) and `PermissionRecoverySheet.show`; these live under `features/events` and `features/settings`, so Home imports across features or they move to a shared folder | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) reuse as above; (B) a Home-specific message |
| H-R32 | At full access with no stops, Home shows one empty state: check-seal icon, title `You're all clear for today`, body `No remaining stops with addresses on today's schedule.`, and two outlined buttons: "View Events" (tab 1) and "Saved Places" (tab 2) (`home_page.dart:312-403`; `onSwitchTab` indexes `:372,385`) | One copy covers all four causes: no events today, all ended, none with an address, all filtered out by calendar selection. The code cannot tell them apart without extra counts, and the copy already says "remaining" and "with addresses". The "Saved Places" button leads to a tab that does not affect this list | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) keep the single copy; (B) distinguish "no events today" from "events without an address" (needs counts in the provider and two more strings) |
| H-R33 | `onSwitchTab` indexes are fixed: Events = 1, Places = 2, Settings = 3 (`app_shell.dart:62-66,129-148`); `AppShell` ignores an out-of-range index or the current tab | Home is tab 0 only when assisted care is off; with assisted care on, tab 0 is `AssistedCareHomePage`, and with assisted care on and no page bar Home is never built (`app_shell.dart:73-90`) | DECIDED (current code) |
| H-R34 | `HomeNotice` banner: a dismissible warning strip (message + action label; the action only calls `clearNotice`) above the list (`home_page.dart:211-217,258-310`) | **Never shown today**: `setNotice` has no caller and no test sets a notice (inventory, dead members). The storyboard's re-auth banner (S1: "non-blocking re-auth banner when Google has expired", inventory item 27) needs real provider auth, which does not exist. Permission problems are now covered by H-R31 | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) remove the banner, `HomeNotice` and the notice state in M4; reintroduce with the real sign-in/offline work, spec'd then; (B) keep the widget and model unwired (dead code kept on purpose); (C) wire it to a source (permission, sync error), which has no source yet |
| H-R35 | No loading or error state: the events repository is synchronous and in memory (Events spec section 4), so Home renders immediately. When the repository becomes async (real Google/Microsoft calendars), Home inherits loading and failure states from that work | Typical latency 0; failure modes none today | DECIDED |

### Assisted Care coupling

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| H-R36 | `AssistedCareHomePage` reads `HomeController.stops` (`assisted_care_home_page.dart:79-84`) for its hero (`LEAVE AT <leaveByLabel>`, `:240`) and Later Today (`:176-178`), and `app_shell.dart:78,87` passes it in. Removing `HomeController` breaks it, and `assisted_care_home_test.dart:64-76` expects `Starting directions to Dentist Appointment...` from the sample stop | M8 (Assisted Care) depends on M4 and owns its migration; M4 must not leave it uncompilable or on sample data | DECIDED (Marcus 2026-11-15: recommendation accepted): (A, recommended) the new Home provider also serves Assisted Care (same selection and ordering H-R2..H-R10); M4 makes the minimal rewire: read the provider instead of `HomeController`, drop the `LEAVE AT` text per H-R16 (the overline needs a replacement, as H-R17), keep its SnackBar stubs for M8; (B) keep `HomeController` and its sample stops alive until M8, which breaks the Home acceptance "no sample stops in production paths" |

## 3. Behavior today vs target (summary of KNOWN BUGs and mismatches)

| # | Today | Target | Rule |
|---|---|---|---|
| 1 | Static sample stops; Home and Events datasets disagree | Derived from events provider | H-R1 |
| 2 | No filtering (calendar, day, ended, address, all-day, multi-day) | Filters H-R2..H-R7 | H-R2..H-R7 |
| 3 | A stop never leaves the list when it ends | Timer-driven recompute | H-R13 |
| 4 | Always 12-hour, pre-formatted | `intl` + 24-hour setting (KNOWN BUG) | H-R21 |
| 5 | Leave-by literals; ETA stored and always shown | Leave-by hidden; ETA derived, hidden when null | H-R15, H-R16 |
| 6 | Travel mode fixed per stop | Override, else default setting | H-R14 |
| 7 | Directions, Go, Route all are SnackBar stubs | Real Maps hand-off; Route all removed | H-R23..H-R27 |
| 8 | Permission ignored | Permission empty state | H-R31 |
| 9 | Notice banner unreachable | Remove (recommended) | H-R34 |

## 4. Fixtures and fakes needed (scaffolding)

Classified as **scaffolding** (sample data or stubbed behavior; none of it is a product rule):

| What | Where | Goes to |
|---|---|---|
| 3 sample stops (Dentist 123 Main St Suite 400 14:00-14:45; Pharmacy 450 Oak Ave 16:00-16:15; Dinner with Alex 78 Market St 18:30-20:00) with pre-formatted `startTimeLabel`/`timeRangeLabel`, literal `leaveByLabel` (1:42 PM, 3:48 PM, 6:05 PM), stored `etaMinutes` (18, 12, 25), `calendarName: Personal` | `home_stop.dart:132-169` | **Deleted.** Demo already gets events from `buildSampleEvents` (`lib/data/fakes/sample_events.dart:10-64`: dentist 14:00, care-team group event at `Oak Clinic` 16:00, an all-day holiday, physical therapy in +2 days). Tests build their own events (below) |
| `HomeController` state: `setStops`, `clearStopsForPreview`, `restoreSampleStops`, `setNotice`, `clearNotice` | `home_stop.dart:177-200` | Deleted. `clearStopsForPreview` is used only by `home_page_test.dart:74`; tests control Home through `FakeEventsRepository`/fixtures and provider overrides |
| "Starting directions to <title>..." and "Routing all N stops..." SnackBars | `home_page.dart:15-53` | Deleted (real hand-off; Route all removed) |
| Fixed ETA table | Already a fake (`lib/data/fakes/fixed_eta_estimator.dart`, demo and tests only) | Unchanged; Home reads it only through `etaEstimatorProvider` |

Needed in `test/fixtures/` (extend `test/fixtures/events_fixtures.dart` with Home helpers, built from an injected `now`; use `FixedClock`):
- Remaining, timed, with address: one event later today, plus three for ordering; one in progress (started 30 min ago, ends in 30 min); one that ends exactly at now (excluded, H-R6).
- Excluded cases: all-day today with address; multi-day timed (Mon 10:00 to Wed 11:00); timed ending before now; timed with no location, `null` location, and whitespace-only location; tomorrow's event; event on a calendar that is not the primary or an extra (excluded); a group event with address on a non-selected calendar (included).
- Ordering: same start with different ends; full tie (same start, end, title: id tiebreak, H-R9).
- Edge: overnight event that started yesterday 22:00 and ends today 01:00 (H-R8); event 23:00 today to 02:00 tomorrow; DST-day `now`.
- 24-hour setting on and off; `NoEtaEstimator` and `FixedEtaEstimator` (ETA hidden/shown); each travel mode (override and default), for the Maps URLs.
- Permission states: `fullAccess`, `writeOnly`, `denied`, `notDetermined`.
- A fake `url_launcher` platform (`UrlLauncherPlatform.instance` test double) recording the launched URL and returning true/false/throwing.

Existing tests to re-point or delete: `test/features/home/home_page_test.dart` (every case depends on sample stops, `HomeController`, "Route all (3)", leave-by text, and the SnackBar stub); `test/features/assisted_care/assisted_care_home_test.dart:64-76`; `test/widget_test.dart` only asserts "Next Up" (unaffected). The tab-switch test (`home_page_test.dart:89-133`) stays but must stop asserting `Dentist Appointment` unless the demo flavor/fixture provides it.

## 5. Data layer target (for `api-integrator` / `feature-builder`)

- **Provider** `lib/features/home/providers/next_up_provider.dart` (`@riverpod`; no Flutter widget imports): watches `eventsProvider`, `currentNowProvider` and `settingsControllerProvider`; returns a state of `permissionRequired(CalendarPermissionState)` or `ready(List<NextUpStop>)`.
- **Model** `NextUpStop` (freezed): `CalendarEvent event`, `TravelMode travelMode`, `int? etaMinutes`. Times and strings are formatted in widgets with `EventTimeFormat` (H-R21), not stored. Replaces `HomeStop`.
- **Selection** as a pure function (`lib/features/home/next_up_selection.dart`: events, now, `CalendarChoice`, ... -> ordered events) so H-R2..H-R10 are unit-testable without widgets.
- **Maps launcher**: interface plus a `url_launcher`-backed implementation under `lib/data/maps/` (platform check, URL building H-R25, returns a result the UI maps to the SnackBar, H-R26); a fake for tests. Owned by `api-integrator`.
- **Refresh**: H-R13 timer widget (or extend `NowRefresher`) mounted in `AppShell`.
- **Delete** `home_stop.dart` (model, notice, controller). First repoint the seven `TravelMode` imports listed in section 1 to `lib/data/travel/travel_mode.dart`.
- `AppShell`: remove `_homeController` (`:31,39,57`); pass nothing to `HomePage` except `onSwitchTab`; Assisted Care rewire per H-R36.
- `pubspec.yaml`: add `url_launcher` (named in the M4 brief). No other dependency.

## 6. What Events' providers cannot give Home as-is

1. `Events` state is the **raw repository list**; the calendar filter `_isVisible` is private (`events_provider.dart:198-206`). Home needs it exposed (a public `visibleEvents` getter or a shared pure function) or it would duplicate rule H-R2/Events R9.
2. `groupedEvents` (`:92-125`) is shaped for the Events list: it includes all-day and multi-day events, events already ended, events without an address, and groups by day. Home needs its own selection (H-R3..H-R9). The all-day/multi-day test (`_listedDays`, `:138-196`) is private too; only the "covers three or more local days" idea is reusable.
3. Sort comparator (`:98-103`) is inline and private, and does not break full ties.
4. `currentNowProvider` moves only on resume and local midnight (`now_refresher.dart:39-55`), and `NowRefresher` is mounted only by `EventsPage` (`events_page.dart:260`). Home needs finer refresh (H-R13) and a mount point independent of the Events tab.
5. `Events` is auto-dispose and kept alive only by `AppShell`'s `listenManual` (`app_shell.dart:52`). A Home provider that watches it is fine inside the shell; tests that pump `HomePage` alone need a `ProviderScope` with overrides.
6. `Events.formatTimeRange` returns the English literal `All day` for all-day events (`:270-276`); Home never shows all-day, and should call `EventTimeFormat` directly (`timeFormat` getter, `:279-280`).
7. Reusable as-is: `Events.effectiveTravelMode` (`:222-224`), `Events.etaMinutes` (`:74-75`), `EventTimeFormat.time`/`.timeRange`, `etaEstimatorProvider`, `clockProvider`, `FixedClock`, `FixedEtaEstimator`, `FakeEventsRepository`, `buildSampleEvents`, `PermissionEmptyState`, `eventsPermission*` arb keys (permission copy), `PermissionRecoverySheet`.

## 7. Token and l10n questions (hard-coded literals; M5 adopts tokens/strings, M4 must not add new ones)

| Item | Where |
|---|---|
| Strings: `Next Up`, `LATER TODAY`, `NEXT STOP · `, `Start directions`, `Go`, `min`, `(<n>m)`, `Leave by`, `You're all clear for today`, `No remaining stops with addresses on today's schedule.`, `View Events`, `Saved Places` | `home_page.dart:170,231,347,357,374,387`, `next_stop_hero_card.dart:66,86,101,162`, `later_today_stop_card.dart:54,85` |
| Colors: `Colors.white` button in light theme, `Colors.black` at 20% on the ETA pill, `Colors.transparent`; gradient and shadow alphas | `next_stop_hero_card.dart:23,29,82` |
| Sizes/spacing: font sizes 11-28, radii 10-20, paddings, 44/46/48 dp heights (hero button is 46 dp, below the 48 dp project tap-target rule; the later-row "Go" is 48x44) | all four Home files |

KNOWN BUG (a11y, tap targets): hero "Start directions" is 46 dp tall (`next_stop_hero_card.dart:153,176`) and later-row "Go" is 44 dp tall (`later_today_stop_card.dart:72,81`); the project rule is at least 48x48 dp (`AGENTS.md`).

## 8. Out of scope

- Real leave-by computation, real ETA engine, location (Home shows no leave-by and an ETA only when the estimator returns one).
- Multi-stop routing ("Route all"), speak-destination/TTS, CarPlay, widget tap deep link (`navigatemyday://navigate?event=<id>`, see `docs/legacy-inventory.md` Planned, not built), leave-by reminders. (Auto-start navigation was listed here; B11, 2026-11-18, supersedes that: it is in scope as a Settings switch, S-R48/S-R49.)
- Real calendar providers, sign-in or re-auth banners, sync errors, offline state.
- Home as a place to edit events or set travel-mode overrides.
- Assisted Care's own migration (M8) beyond the minimal rewire in H-R36.
- Theme tokens and l10n adoption (M5).

## 9. Open questions (for Marcus, with the recommendation)

| # | Question | Recommendation | Rule |
|---|---|---|---|
| Q1 | What does the hero show instead of "Leave by"? | `Starts at <time>` (design pass) | H-R17 |
| Q2 | When the Next Up stop ends while Home is open | End-time timer + resume + midnight, mounted in `AppShell` | H-R13 |
| Q3 | Ordering ties | End time, then title (case-insensitive), then id | H-R9 |
| Q4 | Timed events that started before today and cross one midnight | Include (same as Events) | H-R8 |
| Q5 | Maps app: platform default vs `mapsApp` setting | Platform default in M4; Settings (M7) removes or reconciles the picker | H-R24 |
| Q6 | Exact Maps URL parameters (docs elide them) | The documented forms in H-R25; verify before build; auto-start follows the Settings switch (B11, 2026-11-18, supersedes "no auto-start"; S-R48/S-R49) | H-R25 |
| Q7 | Failure SnackBar copy | `Couldn't open Maps. Try again or check that a maps app is installed.` | H-R26 |
| Q8 | Events detail "Start directions" in M4 | Yes, via the shared launcher | H-R28 |
| Q9 | Card tap: Home's own sheet or Events' `EventDetailSheet` | Keep Home's read-only sheet | H-R29 |
| Q10 | Permission state on Home | Reuse Events' permission empty state | H-R31 |
| Q11 | Empty-state copy variants | Keep the single copy | H-R32 |
| Q12 | `HomeNotice` banner | Remove | H-R34 |
| Q13 | Assisted Care after `HomeController` goes | Shared provider + minimal rewire in M4 | H-R36 |
| Q14 | Demo flavor late in the day: the sample dentist (14:00) and care-team (16:30 end) events are built from the real current day, so after 16:30 local the demo Home is empty (the sample events are not rolled forward) | Accept for M4, or seed demo events relative to now (a fakes change, outside Home) | H-R1 |

## Decisions log (2026-11-15, Marcus)
- All PRODUCT DECISION recommendations in this spec and Open questions accepted as written.
- H-R17: Next Up headline is "Starts at <time>" (24-hour setting honored).
- H-R36: minimal Assisted Care rewire in M4: it reads the new Home provider and drops "LEAVE AT"; the rest stays in M8.
- H-R28: the Events detail sheet's "Start directions" uses the same Maps launcher.
- Q14: demo sample events are seeded relative to now so the demo Home is never empty late in the day.
- M7 carry-over: reconcile the unused Settings/onboarding Maps app picker (`SettingsController.mapsApp`).
