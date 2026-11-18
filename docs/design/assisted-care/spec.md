# Assisted Care: behavior spec (extracted from live code, M8)

Source: `lib/features/assisted_care/assisted_care_home_page.dart` (the whole feature, one file), its wiring in `lib/app/app_shell.dart`, the Assisted Care rows in `lib/features/settings/settings_page.dart`, the onboarding toggle in `lib/features/onboarding/onboarding_flow.dart:547-562`, and `test/features/assisted_care/assisted_care_home_test.dart`. Extracted 2026-11-15, branch `feature/assisted-care-migration`. Describes **today's** behavior (after the M4 Home rewire and the M6 Places rewire), then the M8 target. Rules marked `KNOWN BUG` or `PRODUCT DECISION` are not safe to build until resolved.

Abbreviations: `ac` = `lib/features/assisted_care/assisted_care_home_page.dart`, `shell` = `lib/app/app_shell.dart`, `sp` = `lib/features/settings/settings_page.dart`, `hs` = `lib/features/home/providers/home_stops_provider.dart`, `hp` = `lib/features/home/home_page.dart`, `pn` = `lib/features/places/providers/places_notifier.dart`, `pp` = `lib/features/places/providers/places_providers.dart`, `gn` = `lib/features/groups/providers/groups_notifier.dart`, `ac_t` = `test/features/assisted_care/assisted_care_home_test.dart`.

Conventions (CLAUDE.md "Current vs target"): Riverpod 2 + codegen (provider files must not import Flutter widgets, `build.yaml`); freezed; repositories in `lib/data/<domain>/` returning `Result<T, AppFailure>`; fakes in `lib/data/fakes/` backed by `test/fixtures/`; tokens in `lib/theme/`; strings in `lib/l10n/app_en.arb`; UTC for stored dates, `intl` for display.

Decisions made before extraction (Marcus, 2026-11-15, `docs/tasks.md` -> "M8: Assisted Care migration" -> "Decided") are marked `DECIDED (M8 brief)`:
1. **Later Today** = Home's Next Up rules (today's remaining timed events with an address, primary + extra calendars) **plus the assisted group's events** when `assistedGroupId` is set.
2. **Quick Places** = the assisted group's shared places when set; otherwise pinned/saved places; max 4.
3. **Assisted-group selector** in Settings -> Assisted Care, over the user's real groups (Groups repository), with "None"; hidden when the user has no groups.

Earlier decisions that bind M8: Home H-R36 (Assisted Care reads Home's provider, no `LEAVE AT`, stubs kept for M8), Places P-R54/P-R55 (Quick places order; the card tap moves to `MapsLauncher` in M8), Settings S-R21/S-R30/Q2 (`showLaterToday`, `simpleDisplay` and `assistedGroupId` kept for M8; `mapsApp` honored by the launcher).

## 1. Summary and public surface

Assisted Care is a simplified, large-type "next stop" dashboard that replaces tab 0 (Next Up) when `assistedCareEnabled` is on. Content, top to bottom: date line, heading `Your next stop` and a settings gear; a hero card for the first stop with a `Take me there` button; an optional `LATER TODAY` card; `SAVED PLACES · CARE GROUP` and a 2-column grid of up to four place cards (`ac:105-230`). Today **all three directions actions are SnackBar stubs** (`Starting directions to <name>...`): hero button `ac:315-323`, Later Today row `ac:404-411`, place card `ac:473-480`. (The inventory and the M8 brief cite `:296-305`, `:385-390`, `:455-460`: those are the pre-M4/M6 line numbers; the current ones are above.) `assistedGroupId` is stored and persisted (`lib/data/db/app_settings_table.dart:53`) but has **no UI** and is read only by the Events editor's destination fallback (`lib/features/events/providers/events_provider.dart:302`).

| Symbol | Where | Used by |
|---|---|---|
| `AssistedCareHomePage` (`ConsumerWidget`, no parameters) | `ac:18-232` | `AppShell` (`shell:58,62`) |
| `_HeroCard(stop, timeFormat, now)`, `_LaterTodayCard(stops, timeFormat)`, `_CarePlaceCard(place, icon)` | `ac:234-510` | the page only |
| `homeStopsProvider` -> `HomeStopsState.stops` (`List<HomeStop>`) | `hs:22-86`, `lib/features/home/providers/home_stops_state.dart` | Home and Assisted Care (H-R36) |
| `HomeStop` (freezed: `eventId`, `title`, `address`, `startsAt`, `endsAt`, `travelMode`, `etaMinutes`, `calendarName`) | `lib/features/home/models/home_stop.dart:15-29` | both pages |
| `placeEntriesProvider` (`AsyncValue<List<PlaceEntry>>`), `buildPlacesSections` | `pp:52-79`, `lib/features/places/places_selection.dart:44` | Places and Assisted Care |
| `PlaceEntry` (`private(SavedPlace)` / `shared(GroupPlace, groupName, role)`; `isShared`, `isPinned`, `category`, `groupId`) | `lib/data/places/models/place_entry.dart:11-68` | Places, Events, Assisted Care |
| `settingsNotifierProvider` (`showLaterToday`, `use24HourTime`, `defaultTravelMode`, `mapsApp`, `assistedCareEnabled`, `showPageBar`, `simpleDisplay`, `assistedGroupId`) | `lib/features/settings/providers/settings_notifier.dart:152-164` | page, shell, Settings |
| `currentNowProvider` | `lib/data/clock_providers.dart:29-37` | page (hero overline only) |
| `mapsLauncherProvider`, `MapsLauncher.openDirections({address, mode, app})` | `lib/data/maps/maps_launcher_provider.dart:13`, `lib/data/maps/maps_launcher.dart:18-22` | Home, Events, Places; **not** Assisted Care yet |
| `PlacesActions.go(PlaceEntry)` (`placesActionsProvider`) | `pn:217-240` | Places "Go"; **not** Assisted Care yet |
| `groupsNotifierProvider` (`GroupsState.groups`, `.places`, `.events`, `hasSyncedOnce`, `syncFailure`; `eventsFor(groupId)`; `restoreIfEmptyThenSync()`, `syncAll()`) | `gn:20-100`, `lib/features/groups/providers/groups_state.dart:13-34` | Groups, Places, Settings |

Data available: the personal Next Up stops (Home provider), private saved places (drift), shared places and events of the user's groups (in-memory `GroupsState`, filled only by a sync), the settings above. **Not** available: any ETA or leave-by (hidden app-wide, H-R16), per-place travel mode, group event travel-mode override, group event `isAllDay`, coordinates used by the launcher (address text only), any persistence of group data (G-R54), a group-sync trigger inside Assisted Care.

## 2. Behavior rules

Status legend: `DECIDED (M8 brief)` = Marcus's decisions above; `DECIDED (<rule>)` = an earlier spec's decision; `DECIDED (current code)` = today's behavior kept; `KNOWN BUG`; `PRODUCT DECISION` (each has a recommendation in section 9). "Today" describes legacy behavior, "Target" the M8 behavior.

### 2.1 Entry, shell and navigation

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| AC-R1 | Assisted Care is tab 0 of the `IndexedStack` when `assistedCareEnabled` (`shell:61-63`). With `assistedCareEnabled && !showPageBar` it is the **whole screen** inside a bare `Scaffold`, with no bottom bar (`shell:57-59`). Settings -> Assisted Care and onboarding step 4 turn it on (`sp:237-239`, `onboarding_flow.dart:558-561`) | With the page bar off, Home, Events, Places and Settings tabs are not built, so nothing that lives inside them runs (Places' Groups sync, AC-R27). Switching it off needs Settings (AC-R3). Default is off. No deep link, notification or route name | DECIDED (current code; Home H-R33) |
| AC-R2 | The shell mounts `NowRefresher` and `HomeRefresher` once above every mode (`shell:53-54`) and keeps `eventsProvider` alive (`shell:35`), so "now" (resume, midnight, a stop ending) and the Next Up list stay current on this page too | Required by Home H-R12/H-R13; without it the hero would never advance in the no-page-bar mode | DECIDED (Home H-R12, H-R13) |
| AC-R3 | The gear (tooltip `Open settings`) pushes a `CupertinoPageRoute` holding `SettingsPage` in a new `Scaffold` with a back button (tooltip `Back`) (`ac:140-177`). It is the only way to Settings (to turn Assisted Care off, change the group, change the Maps app) when the page bar is off | The gear box is 44 x 44 (`ac:141-142,149-152`); AGENTS.md requires 48 x 48 (AC-R37). The pushed Settings page shows its own title, so the screen shows an app bar plus the title | DECIDED (current code); size KNOWN BUG |

### 2.2 Header

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| AC-R4 | The date line reads `<Weekday>, <Month> <d>` (e.g. `Sunday, November 15`), 14 pt semibold, muted (`ac:46-50,117-126`). It is built from two hard-coded English arrays (`ac:21-44`) and **`DateTime.now()`** (`ac:118`), not from `currentNowProvider` | KNOWN BUG: it ignores the injected clock (tests cannot pin it), does not move at local midnight with the rest of the app, and is English-only (AGENTS.md Dates rule). Target: format the local day of `currentNowProvider` with `intl` and the current locale, keeping the long form (`DateFormat.MMMMEEEEd(locale)`, `Sunday, November 15` in `en_US`; proposed) | KNOWN BUG; format PRODUCT DECISION (Q14) |
| AC-R5 | The heading is always `Your next stop` (28 pt bold), also when there is no stop (the all-clear hero, AC-R10) (`ac:128-136`) | Not a link; no live-region semantics today | DECIDED (current code) |

### 2.3 Hero card

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| AC-R6 | The hero describes the **first stop** of the Next Up list: today's timed events that have not ended, with a non-blank address, on the primary and extra calendars of the active source plus locally tagged group events, no all-day, no multi-day, ordered by start, end, title (case-insensitive), id (`ac:75,183-187`, `hs:22-86`; Home H-R2..H-R9, H-R36). Target: the list also contains the assisted group's events (AC-R12, AC-R13) | An in-progress event can be the hero (Home H-R6). Overlapping events: the earlier-starting one stays hero until it ends (Home H-R10) | DECIDED (Home H-R36; M8 brief for the group part) |
| AC-R7 | Overline (13 pt bold, primary, uppercased): `Starts at <time>` when `startsAt` is after "now", else `Started <time>` (`ac:258-275`, arb keys `homeStartsAt`/`homeStartedAt`). `LEAVE AT` was removed in M4 (Home H-R16, H-R17) | `startsAt == now` is "Started". "Now" is `currentNowProvider` (refreshed at resume, midnight and when a stop ends, AC-R2) | DECIDED (Home H-R16, H-R17, H-R36) |
| AC-R8 | Below the overline: the title (22 pt, weight 800) and one metadata line `<time range> · <address>` (15 pt, muted, tabular figures) (`ac:277-296`). The metadata `Text` has **no** `maxLines`, so a long address wraps (Home's hero ellipsizes to one line, H-R20). No ETA pill, no travel-mode label and no calendar name are shown here | Keep wrapping: the page is for readers who may need the whole address. Time range uses `EventTimeFormat` (AC-R36); an overnight event shows `10:00 PM – 1:00 AM` with no end date (Events R11 caveat) | DECIDED (current code) |
| AC-R9 | **`Take me there`** (full width, 54 high, filled `primaryFill`, location icon) opens directions to the hero stop's trimmed address with the stop's effective travel mode and the user's Maps app: `MapsLauncher.openDirections(address: stop.address, mode: stop.travelMode, app: settings.mapsApp)`, origin omitted, auto-start follows the Settings switch (S-R48/S-R49, B11) (Home H-R23, H-R25; Settings S-R30). If the launch returns `false` or throws, show the failure SnackBar (AC-R38) and do nothing else. Today: a floating SnackBar `Starting directions to <title>...` and nothing opens (`ac:298-325`) | For a group event the mode is `settings.defaultTravelMode` (AC-R12). Double taps are harmless (the launcher is stateless) | DECIDED (M8 brief; Places P-R55, Home H-R36) |
| AC-R10 | With no stops the hero is the all-clear card: green check, `You're all clear today` (20 pt bold), body `Tap any saved place below for directions.` (`ac:329-361`). No button | Copy differs from Home's (`You're all clear for today` + `No remaining stops with addresses...`). The same card shows when calendar access is not full (Home's provider returns no stops, `hs:33-36`; `ac_t:167-173`), so it can mean "no access", not only "nothing planned". The body points at saved places even when there are none (AC-R26). See AC-R16, Q7 | DECIDED (current code); not-full-access and empty-places wording PRODUCT DECISION |

### 2.4 Later Today

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| AC-R11 | `LATER TODAY` shows the Next Up stops **after the first**, in order, only when `settings.showLaterToday && stops.length > 1` (`ac:189-196`). No cap on the number of rows. With `showLaterToday` off the card is gone but the hero is unchanged | Group events (AC-R12) count toward `stops.length`. Hidden card leaves no gap (the 24 pt spacer is inside the condition) | DECIDED (current code; Home H-R10; Settings S-R21) |
| AC-R12 | **Group events (target).** When `assistedGroupId` names a group the user belongs to (AC-R28), that group's events (`GroupsState.events[groupId]`, `GroupEvent`: `id`, `title`, `address`, `startsAt`, `endsAt` as UTC instants) join the Next Up list under the same rules as personal stops: timed (a `GroupEvent` has no all-day flag), `endsAt` after now, `startsAt` before the next local midnight (`DateTime(y, m, d + 1)`), trimmed address non-blank, not a timed event covering three or more local days (Home H-R3..H-R7). Each becomes a `HomeStop` with `eventId` = the group event id, `travelMode` = `settings.defaultTravelMode`, `etaMinutes` = null, `calendarName` = empty. When `assistedGroupId` is null (or unresolved) no group event is added | Group events never pass through `eventsProvider`/`isEventVisible`: they come from the Groups state, so the calendar selection does not filter them. Locally tagged group events (Events R40, `groupName` set) are already in the personal list for every user regardless of this setting (Home H-R2), under the same ids as nothing in the Groups state, so there is no duplicate by id; the same appointment entered both ways would show twice (not deduped). Group events may be geocoded (`lat`/`lng`); the launcher uses text only | DECIDED (M8 brief); derived details follow Home's rules |
| AC-R13 | **Order and hero.** The personal and group stops are merged into one list ordered like Home (H-R9): start, end, title (case-insensitive), id. The hero is the first of the merged list; Later Today is the rest. A group event that starts before the first personal stop therefore becomes `Your next stop` | The alternative (hero = personal only, group events only in Later Today) would show a "later" row that starts before the hero. Ties by start/end/title/id are deterministic (Home H-R9) | PRODUCT DECISION (Q1; recommended: merged) |
| AC-R14 | Each Later Today row: a primary dot, `<start time> · <title>` on one line, ellipsized (16 pt semibold, tabular), a chevron; minimum height 44; separated by the card padding only (`ac:399-451`). The card has the `LATER TODAY` overline (12 pt bold, letter-spaced) (`ac:387-397`) | No end time, address, ETA or calendar name. Start time uses `EventTimeFormat.time` (AC-R36) | DECIDED (current code); height see AC-R37 |
| AC-R15 | Tapping a row opens directions for **that row's stop** exactly like the hero (AC-R9): its address, its effective travel mode, `app: settings.mapsApp`; failure SnackBar (AC-R38). Today: SnackBar `Starting directions to <title>...` (`ac:404-411`). There is no separate "Go" button and no detail sheet (Home's `_showStopDetailSheet` is not used here) | The whole row is the target (`InkWell` over the row) | DECIDED (M8 brief; Places P-R55 pattern) |
| AC-R16 | **Calendar access and group events.** Home's provider returns no stops unless calendar permission is `fullAccess` (`hs:33-36`, Home H-R31). Group events do not depend on calendar permission (they come from the NMD backend). With access not full: personal stops are absent, group stops (if any) are still shown | The shell is not blocked either way: Assisted Care shows no `PermissionEmptyState` (Home does). A user in Assisted Care with `denied` calendar access and no group sees the all-clear hero (AC-R10) | PRODUCT DECISION (Q7; recommended: keep group stops, keep the all-clear card, no permission UI) |

### 2.5 Quick Places

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| AC-R17 | **Source when a group is selected.** When `assistedGroupId` resolves to one of the user's groups (AC-R28), Quick Places are that group's **shared places** (`PlaceEntry.shared` with `groupId == assistedGroupId`, from `placeEntriesProvider`), not private places | A group with no places, or whose places are not loaded yet: see AC-R19. Viewer role is enough to see places (no editing here) | DECIDED (M8 brief) |
| AC-R18 | **Source otherwise** (no `assistedGroupId`, or it does not resolve): the user's **private** places: the pinned ones; when none is pinned, the saved ones. Today the pool is "shared **or** pinned, else all" (`ac:97-103`), which includes the shared places of every group, so with no assisted group the shared places of all groups no longer qualify | Interpretation of "pinned/saved places": pinned only when any is pinned (a user with one pinned place sees one card, not four), else the first saved places. Shared places of other groups are excluded: PRODUCT DECISION (Q3) | DECIDED (M8 brief); shared-places exclusion PRODUCT DECISION |
| AC-R19 | **Count and order: at most 4.** Within the source, order is the Places order: private places by name (case-insensitive), then `createdAt`, then id (`compareSavedPlaces`, P-R2); shared places by name (case-insensitive), then id. When the source is private and any private place is pinned, the pool is the pinned private places in Home pin order (`pinOrder`, V-PL-5; R5), else all private places in the order above (`buildPlacesSections`, P-R54). The first four are shown, no "more" link | With more than four places the others cannot be reached from this page (the Settings gear and Places tab are the way, when the page bar is on). When the selected group has no places or its data is not loaded, the pool falls back to AC-R18 (Q2) | DECIDED (M8 brief; P-R54 for order); fallback PRODUCT DECISION |
| AC-R20 | A place with a blank (trimmed) address cannot be navigated to. Places hides "Go" for it (P-R16) | Today the card is shown and (after M8) would do nothing. Target: such places are not eligible for Quick Places, so the four slots hold usable places | PRODUCT DECISION (Q4; recommended: exclude from the pool before taking four) |
| AC-R21 | The section heading is the fixed literal `SAVED PLACES · CARE GROUP` (12 pt bold, letter-spaced) and is shown even with zero places or when the source is private places (`ac:198-210`) | The text says "care group" when the places are the user's own, and an empty grid sits under a heading. Target heading and empty state are open | PRODUCT DECISION (Q5) |
| AC-R22 | Layout: `GridView.count`, 2 columns, 12 gap both ways, fixed `childAspectRatio` 1.55, non-scrolling, inside the page `ListView` (`ac:212-225`) | A fixed aspect ratio gives a fixed height per width; at large text scale (this page's audience) or in landscape/tablet widths cards can clip text or become very tall. No `textScaler` handling exists (app-map "Platform differences") | PRODUCT DECISION (Q15; design item) |
| AC-R23 | Icon by `PlaceEntry`: house when `category == home` or the lower-cased name contains `home`; bandage when `clinic` or name contains `clinic`; bolt when `fitness` or name contains `gym`; briefcase when `work`; else map pin (`ac:52-69`, Cupertino icons, 24 pt, primary). Checked in that order | Shared places have category `other` (P-R41), and private places are created as `other` (P-R22), so for real users only the **name** heuristics fire: English words, substring match (`Homestead`, `Gymnasium` match). Wording heuristics stay (P-R54) | DECIDED (Places P-R54); l10n of the words PRODUCT DECISION (Q16) |
| AC-R24 | Card content: icon and the place name only (16 pt bold, one line, ellipsized), minimum height 72, 1.5 pt border, surface fill (`ac:458-510`). No address, group name or pin marker | Two places with the same name are indistinguishable. A long name is cut with no way to read it | DECIDED (current code) |
| AC-R25 | Tapping a card opens directions to the place's trimmed address with `settings.defaultTravelMode` and `app: settings.mapsApp`, through `PlacesActions.go(entry)` (`pn:217-240`, Places P-R14), which returns `Err` for a blank address or when no maps app opened; on `Err` show the failure SnackBar (AC-R38). Today: SnackBar `Starting directions to <name>...` (`ac:473-480`) | Places have no per-place travel mode. `go` is an `autoDispose` notifier; reading it from a button handler is fine | DECIDED (M8 brief; Places P-R55) |
| AC-R26 | Loading and error: `placeEntriesProvider` is an `AsyncValue`; the page uses `.valueOrNull ?? []` (`ac:80-84`), so loading and a stream error both render as "no places": no spinner, no error text, no retry (Places P-R46) | A drift read error silently leaves the grid empty. Shared places are empty until a Groups sync has run (AC-R27) | DECIDED (Places P-R46; current code) |

### 2.6 Group data and the assisted group

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| AC-R27 | Group data (groups, places, events) is in memory only and filled by `GroupsNotifier` syncs (G-R54, G-R41). Today Assisted Care **never triggers one**: Places syncs once when its tab first becomes visible (`lib/features/places/places_page.dart:39-53`, P-R43), and the Groups hub syncs on open. With the page bar off the Places tab is not built (`ac_t:58-63` notes it), with the page bar on it is built but not visible. So on a cold start Quick Places and Later Today would not see the group's data until the user opens the Groups hub. Target: Assisted Care starts one `restoreIfEmptyThenSync()` the first time it is shown after launch (single-flight, G-R51) and pull-to-refresh on the page runs `syncAll()`; no background or resume sync; no spinner or banner on failure (as P-R43) | While `!hasSyncedOnce` nothing from the group is shown and nothing else changes. A failed sync keeps whatever is loaded. A 401 triggers the repository's restore-once (G-R41). Tokens/secure storage are unchanged | PRODUCT DECISION (Q6; recommended as written) |
| AC-R28 | **Resolving `assistedGroupId`.** The stored id is "resolved" when a group with that id is in `GroupsState.groups`. Unresolved (null, the user left or was removed, or groups not synced yet) behaves as "None" for AC-R12, AC-R17 and the selector label. The stored value is **not** cleared while groups are unloaded (every cold start begins empty). After a clean sync (`hasSyncedOnce` and `syncFailure == null`) an id that is still missing is cleared to null | Clearing is a write to the settings row (`setAssistedGroupId(null)`); it never runs on a failed or partial sync (`SyncOutcome.failure`) | PRODUCT DECISION (Q9; recommended as written) |

### 2.7 Settings rows

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| AC-R29 | Settings section ASSISTED CARE: switch **Assisted Care** (default off). Only when it is on do the dependent rows appear: **Simple display**, **Show later today** and (target) the **assisted-group selector** (`sp:229-260`). Section header is stored `Assisted care` and uppercased by the widget | With the page bar off the Settings tab is reachable only through the gear (AC-R3). Turning Assisted Care off from inside the pushed Settings page swaps tab 0 back to Home underneath | DECIDED (current code; Settings S-R21) |
| AC-R30 | `showLaterToday` (default `true`) controls AC-R11. It is the only dependent setting with a consumer today | Persisted (S-R42) | DECIDED (current code) |
| AC-R31 | `simpleDisplay` (default `true`) is stored, persisted and has a Settings switch, but **nothing reads it**: the page always renders the same layout. M7 kept it for M8 to define | There is no designed alternative layout, so `off` has no meaning. Options: remove the row and ignore the stored column (no schema change), keep the row with a defined `off` view, or leave a dead switch | PRODUCT DECISION (Q8; recommended: hide the row, keep the column) |
| AC-R32 | **Assisted-group selector row** (target). A row in the ASSISTED CARE card, after `Show later today`, inside the `assistedCareEnabled` block (AC-R29). Title `Assisted group` (proposed copy); trailing text: the selected group's name, or `None`. Tap opens a Cupertino action sheet in the same pattern as Travel mode (`sp:63-91`, `_sheetOption`): `None` first, then one option per group, the current choice bold with a check, `Cancel` | Selecting writes `settingsNotifierProvider.notifier.setAssistedGroupId(id)` (`null` for None) and closes the sheet; the page updates at once (AC-R12, AC-R17). Selecting the current value is a no-op (setters skip unchanged values, S-R42) | DECIDED (M8 brief); copy, position and sheet text PRODUCT DECISION (Q10) |
| AC-R33 | Options come from `groupsNotifierProvider.select((s) => s.groups)` (the user's real groups, every role including viewer), ordered by name (case-insensitive) then id (the Places SHARED section order); the label is `SharedGroup.name`. Same data source as the `Shared groups` row count (`sp:134`) | Two groups with the same name are indistinguishable (the Groups hub has the same limit). Group names can be renamed by an owner on the next sync | DECIDED (M8 brief); order PRODUCT DECISION (Q10) |
| AC-R34 | The selector row is **hidden** when `GroupsState.groups` is empty (`hasGroupsProvider`, `pp:83-85`). An unresolved stored id (AC-R28) with groups present shows `None` as the label | Because groups load only after a sync (AC-R27), on a cold start the row can be hidden until the first sync completes, even though a group was chosen before. Opening the Groups hub (Settings -> Shared groups) syncs; the row appears when it returns. A user with groups who never synced in this run sees no selector (Q6) | DECIDED (M8 brief); cold-start timing PRODUCT DECISION (Q6) |

### 2.8 Time, formatting, accessibility, feedback

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| AC-R35 | **"Today" and timezone.** Reuse Home's: "now" is `currentNowProvider`; "today" is the device-local calendar day of now; timed instants are UTC and converted to local only to find the day boundary, built with `DateTime(y, m, d + 1)`, so 23/25-hour DST days work (Home H-R3, H-R12; Events R42). Group events use the same boundary. The header date (AC-R4) uses the same now | Traveler in another zone: device zone (open as Events D2/D3, not decided here). A group event that started before today and ends today is included (Home H-R8, accepted) | DECIDED (Home H-R3, H-R8, H-R12) |
| AC-R36 | All times use `EventTimeFormat(use24HourTime: settings.use24HourTime)` (`ac:93-95`): `time(start)` in the overline and rows, `timeRange(start, end)` in the hero metadata; converted to local, 12-hour `h:mm a` by default, en dash ranges (Events R11/R12; Home H-R21) | The 24-hour setting defaults to off (Settings Q15, decided: from the OS on first launch) | DECIDED (Home H-R21; Settings S-R34) |
| AC-R37 | Tap targets are at least 48 x 48 (`AGENTS.md`): the gear (today 44), the back button, every Later Today row (today min 44), the hero button (54, ok) and place cards (min 72, ok) | The pushed Settings route's back `IconButton` is the default 48 | DECIDED (AGENTS.md); gear and rows KNOWN BUG |
| AC-R38 | **Directions failure.** When `openDirections` returns `false` or throws, or `PlacesActions.go` returns `Err`, show one floating SnackBar with the existing copy `Couldn't open Maps. Try again or check that a maps app is installed.` (l10n key `mapsOpenFailed`, `lib/l10n/app_en.arb:119`; Home H-R26), hide any current SnackBar first, 2 s, foreground background, `primaryForeground` text, radius 10 (as `hp:34-52`), and check `mounted` after the await. Nothing else happens: no crash, no retry | Home, Places and the Events detail sheet each carry their own private copy of this SnackBar (`hp:34-52`, `places_page.dart:72`, `event_detail_sheet.dart:101`); a shared helper is a refactor outside M8's files (Q17) | DECIDED (Home H-R26, M8 brief); helper PRODUCT DECISION |
| AC-R39 | No hard-coded user-facing strings, colors or spacing in the migrated page (AGENTS.md, M5 decisions): strings go to `lib/l10n/app_en.arb` (prefix `assistedCare...`; section 7), the two English date arrays are deleted, colors come from `context.palette`, sizes from `lib/theme/` tokens | the Home copy is in arb keys `homeStartsAt`/`homeStartedAt` (the old `HomeStrings` class is deleted); wording shared with Home (`Starts at`, `Started`, `LATER TODAY`) is either moved to arb with both screens using it or duplicated under `assistedCare...` keys: builder's choice, PM to confirm | DECIDED (M5 conventions) |
| AC-R40 | Events' group destination is hard-coded: `writableDestinations` always adds `Family Care` with id `assistedGroupId ?? 'group_family_care'` (`events_provider.dart:301-306`; Events R40, D8: a local tag only). Choosing the real group in Settings does not change this destination's name or id | With real groups the editor tags events with a made-up group that matches no group, and `isEventVisible` shows them everywhere (Home H-R2), including Assisted Care's Later Today for every user. Out of M8's files; the selector (AC-R32) only writes the same field the editor already reads | PRODUCT DECISION (Q11; recommended: leave for a follow-up) |

## 3. Data sources per screen element

| Element | Fields | Source | Latency / failure modes |
|---|---|---|---|
| Hero and Later Today, personal stops | `HomeStop` (title, address, UTC start/end, mode) | `homeStopsProvider` <- `eventsProvider` (events repository: fake in demo, empty elsewhere until calendar providers exist; Events spec section 4), calendar permission, settings, `currentNowProvider` | Synchronous, in memory. Empty outside demo today; empty when calendar access is not full (Q7) |
| Later Today, group events (target) | `GroupEvent` (`id`, `groupId`, `title`, `address`, `startsAt`, `endsAt`, `lat`, `lng`) | `GroupsState.events[assistedGroupId]` <- `GroupsRepository.syncAll` (`POST /sync` with every stored token; NMD backend, `docs/integrations/nmd-backend.md`) | Empty until a sync completes (AC-R27); sync is paged (max 50 pages), 401 restore-once, 410 cursor reset; failures leave existing data and set `syncFailure`; offline: data from the last sync in this run, nothing after a cold start |
| Quick Places, private | `SavedPlace` (name, address, category, isPinned, createdAt) | `savedPlacesProvider` <- `PlacesRepository.watchAll` (drift, `lib/data/db/`) | First emission asynchronous (< 100 ms); error becomes a stream error that the page renders as empty (AC-R26) |
| Quick Places, shared | `GroupPlace` (`id`, `groupId`, `name`, `address`, `lat`, `lng`) + group name and role | `placeEntriesProvider` <- `GroupsState.places` | Same as group events |
| Selector options | `SharedGroup` (`id`, `name`, `role`) | `GroupsState.groups` | Same; empty before the first sync |
| Directions | address text, `TravelMode`, `MapsAppPreference` | `MapsLauncher` (`url_launcher`, `lib/data/maps/url_maps_launcher.dart`) | Returns `false` on no handler; no network call by the app |
| Date line | local day of now | `currentNowProvider` (target) | none |

**Not available:** ETA and leave-by (hidden, H-R16); a travel-mode override for group events or places; any group event write (viewers and editors alike, nothing edits events here); a count or "more places" list; a refresh of "now" other than resume, midnight and stop end (AC-R2).

Auth and permission states: signed out and provider-connected states do not exist (no sign-in anywhere; `docs/app-map.md` "Auth"). Calendar permission not full: personal stops absent (AC-R16). Group token missing or expired: sync restores once, then `syncFailure`; Assisted Care shows nothing about it. OS location/notification permissions are not used by this page. Platform: the page is iOS-styled on both platforms (Cupertino icons and route); the Maps app is per platform (Settings section 3: Apple Maps only on iOS); no size-class or orientation handling (AC-R22).

## 4. Settings fields this feature reads

| Field | Default | Read by Assisted Care | Written from |
|---|---|---|---|
| `assistedCareEnabled` | false | `shell:46-62` | Settings switch, onboarding step 4 |
| `showLaterToday` | true | AC-R11 | Settings switch (Assisted Care on) |
| `simpleDisplay` | true | none (AC-R31) | Settings switch (Assisted Care on) |
| `assistedGroupId` | null | AC-R12, AC-R17, AC-R28, AC-R32 (target) | Selector (target); cleared by AC-R28 |
| `use24HourTime` | false | AC-R36 | Appearance |
| `defaultTravelMode` | driving | AC-R12, AC-R25 | Settings -> Travel mode |
| `mapsApp` | platform default (Settings S-R31) | AC-R9, AC-R15, AC-R25 | Settings -> Maps app (iOS only) |
| `showPageBar` | false | `shell:57` (decides whole-screen vs tab) | Appearance |

`assistedGroupId` is already persisted (`lib/data/db/app_settings_table.dart:53`, `lib/data/settings/drift_settings_repository.dart:116,137`), so M8 needs **no schema change**.

## 5. Fixtures and fakes needed (scaffolding)

Today there is **no sample data in Assisted Care's production code** (the Home and Places sample data was removed in M4/M6). What remains is English date arrays (a token/l10n item, not data, AC-R4). Fixtures the migration needs for tests and the demo profile:

| Item | Where | Notes |
|---|---|---|
| A group fixture with events as well as places | `test/fixtures/` (extend `fxAddGroup` in `places_fixtures.dart:96-121`, which takes places only, or add a `groups_fixtures` helper) driving `FakeGroupsRepository.createEvent` (`lib/data/fakes/fake_groups_repository.dart:320`) | Events built from the fixture clock ("today"), including one before and one after the personal stops, one ended, one blank-address, one three-day, one tomorrow |
| Two groups with places, for "assisted group vs others" | `test/fixtures/places_fixtures.dart` | Verifies AC-R17/AC-R18 exclusion |
| `FakeMapsLauncher` | `lib/data/fakes/fake_maps_launcher.dart` (exists; records calls and the `app` argument) | Assert `app == settings.mapsApp` and `mode` per source |
| Demo profile seed for `assistedGroupId` | `lib/data/fakes/` settings fake (`FakeSettingsRepository.demo`) and `lib/data/fakes/sample_groups.dart:22` (`sampleGroupId = 'group_family_care'`, place `Oak Clinic`, events Cardiology Checkup 10:00-11:30 and Pharmacy Pickup 13:00-13:30 today) | If the demo should show the group's data in Assisted Care, the demo settings must set `assistedGroupId` (Q12). The sample id equals the Events editor's literal fallback (`events_provider.dart:302`) |
| Existing tests that change | `ac_t:199-224` (hero stub), `ac_t:362-384` (P-R55 stub), `ac_t:234-243` and `ac_t:273-311` (assume "shared or pinned"; with no assisted group the shared places drop out, AC-R18), `ac_t:94-97` heading text if Q5 changes it | Pin current behavior first (extract workflow step 2), then change |

## 6. Target design (decisions made; for `feature-builder`)

Described, not invented: these follow the M8 decisions and existing providers. Names marked (proposed) are not decided.

- **Stops (Later Today and hero).** Start from `homeStopsProvider` (`hs:23`): personal stops, already filtered by calendar choice, permission, address, not-ended, not-multi-day and sorted (H-R2..H-R9). Add the assisted group's events from `groupsNotifierProvider` (`GroupsState.events[assistedGroupId]`; `GroupsNotifier.eventsFor` sorts by start, `gn:44-52`) mapped to `HomeStop` (AC-R12) and merge by the Home sort (AC-R13). A derived Riverpod provider under `lib/features/assisted_care/providers/` (proposed `assistedCareStopsProvider`, generator-safe: no Flutter imports) produces the merged `List<HomeStop>`. To keep one definition of the selection rules, the pure per-event filter and sort in `hs` can be extracted to a shared function used by both providers; this touches Home's file, so the PM decides (Q13). The widgets keep taking `HomeStop`.
- **Quick Places.** `placeEntriesProvider` (`pp:52`) supplies `PlaceEntry`s (private from drift plus shared from `GroupsState`). Selection (proposed pure function in `lib/features/assisted_care/`): if the assisted group resolves (AC-R28), `entries.where((e) => e.groupId == assistedGroupId)`; else the private pinned entries, else the private saved entries; apply the blank-address rule (Q4), the Places order (`compareSavedPlaces` for private, name then id for shared; `buildPlacesSections` already yields pinned then private then shared order) and `take(4)`. Keep the icon function (AC-R23).
- **Maps launcher.** Hero and Later Today rows: `ref.read(mapsLauncherProvider).openDirections(address: stop.address, mode: stop.travelMode, app: ref.read(settingsNotifierProvider).mapsApp)` in a `try`/`on Object`, as Home's `_startDirections` (`hp:56-71`). Place cards: `ref.read(placesActionsProvider.notifier).go(entry)` (`pn:217-240`), which already passes `defaultTravelMode` and `mapsApp` and maps failure to `Err`. Both show `mapsOpenFailed` (AC-R38). No change to `MapsLauncher` or `UrlMapsLauncher`; tests override `mapsLauncherProvider` with `FakeMapsLauncher`.
- **Today and timezone.** Reuse Home's: `currentNowProvider` (`lib/data/clock_providers.dart:29`), refreshed by the shell's `NowRefresher`/`HomeRefresher` (`shell:53-54`); the hero already receives `now` (`ac:76,186`). Replace `DateTime.now()` (`ac:118`) with it and format with `intl` (AC-R4). No new boundary logic.
- **Assisted-group selector.** Location: `lib/features/settings/settings_page.dart`, the ASSISTED CARE `_buildGroupedCard` (`sp:231-260`), inside the `if (settings.assistedCareEnabled)` block after `Show later today`, hidden when `groupsNotifierProvider` has no groups. Data: `groupsNotifierProvider.select((s) => s.groups)` (the same select as the `Shared groups` count, `sp:134`). Sheet: a `_showAssistedGroupSheet` modelled on `_showTravelModeSheet` (`sp:63-91`) using `_sheetOption`. Write: `settingsNotifierProvider.notifier.setAssistedGroupId`. New l10n keys `settingsAssistedGroup*` (proposed). The AC-R28 clearing runs where the Groups sync result is observed (builder's choice; must not run before a clean sync).
- **Group sync trigger and refresh.** `AssistedCareHomePage` calls `groupsNotifierProvider.notifier.restoreIfEmptyThenSync()` once after the first frame in which it is visible (the pattern of `places_page.dart:39-53`; the page is `ConsumerWidget` today, so it becomes stateful or the trigger lives in the shell), and wraps the `ListView` in a `RefreshIndicator` calling `syncAll()` (AC-R27).
- **Remaining stubs and replacements.**

  | Stub (current line) | Replacement |
  |---|---|
  | Hero `Take me there` SnackBar (`ac:315-323`) | `openDirections` + failure SnackBar (AC-R9) |
  | Later Today row SnackBar (`ac:404-411`) | `openDirections` for that row's stop (AC-R15) |
  | Place card SnackBar (`ac:473-480`) | `PlacesActions.go(entry)` (AC-R25) |
  | English weekday/month arrays and `DateTime.now()` (`ac:21-50,118`) | `intl` + `currentNowProvider` (AC-R4) |
  | Fixed heading `SAVED PLACES · CARE GROUP` (`ac:200-210`) | Per Q5 |

- **No new dependency, no schema change, no new repository.** Group data stays in `GroupsState` (G-R54); Assisted Care only reads it.
- **Tests.** `test/features/assisted_care/assisted_care_rules_test.dart` (proposed): one test per rule `AC-R<n>`; the existing `assisted_care_home_test.dart` is kept for the behaviors that do not change and re-pointed where listed in section 5.

## 7. Token and l10n questions (hard-coded literals; M8 adopts tokens and strings)

Not decisions on values; the builder converts each to an existing token/l10n key, or raises a question if none fits. `ac` is already on `context.palette` and `AppTextStyles.tabular`; everything else is literal.

### 7.1 Tokens (`ac` line numbers)

| Kind | Literals | Notes |
|---|---|---|
| Page padding and gaps | `EdgeInsets.all(20)` (`:107`), spacers 4, 20, 24, 12, 8, 6, 18, 10 (`:127,180,191,199,211,276,286,297,398,426`), hero padding 18, later card padding 16, row padding 8/4, card padding 14/12 | Map to `AppSpacing` |
| Radii | 20 (hero), 18 (later card), 16 (place card), 14 (button), 10 (row ink), 2 none | `AppRadius` |
| Borders | hero 2 pt primary, later card 1 pt, place card 1.5 pt | `AppStroke`; 1.5 may need a token (question to `color-designer`/theme) |
| Sizes | gear box 44 and icon 24 (`:141-152`; becomes 48, AC-R37), hero button height 54, place card min 72, row min 44 (becomes 48), dot 8, chevron 16, button icon 20, empty icon 24, grid aspect 1.55 | `AppSizes` where a token exists |
| Type | 12 / 13 / 14 / 15 / 16 / 17 / 20 / 22 / 28 pt, weights 500-800, letterSpacing -0.5 / -0.3 / 0.6 / 0.8 | Use the `TextTheme` / `AppTextStyles` roles; the large-type intent of this page means sizes should be scale-aware (Q15) |
| Colors | `Colors.transparent` (`:160,401`) only; the rest already `palette.*` (`primaryFill` for the button, `success` for the check) | Replace `Colors.transparent` per theme guidance |
| Snackbar | the SnackBar styling copied from Home (AC-R38) | Shared helper (Q17) |

### 7.2 l10n

Keys go in `lib/l10n/app_en.arb`, lowerCamelCase, prefix `assistedCare...` (selector keys `settingsAssistedGroup...`), reuse `mapsOpenFailed` and `commonCancel`. Strings to convert:

- `ac`: `Your next stop`; `Open settings` and `Back` (tooltips); the date line (intl, no string); `Take me there`; overline `Starts at <time>` / `Started <time>` (uppercased in the widget; share with Home's arb keys `homeStartsAt`/`homeStartedAt`); `You're all clear today`; `Tap any saved place below for directions.`; `LATER TODAY`; `SAVED PLACES · CARE GROUP` (stored sentence case, uppercased in the widget); the three stub strings are deleted; the icon-name heuristics (`home`, `clinic`, `gym`) are English words in code (Q16).
- Settings: selector row title, sheet title and message, `None`, plus a trailing-text pattern when the group has no name. Existing: `settingsSimpleDisplayTitle`, `settingsShowLaterTodayTitle` (`app_en.arb:419-425`).
- Semantics (for `a11y-designer`): heading role for `Your next stop`, labels for the gear, hero button (include the stop title), rows and place cards (name + "directions"), live-region behavior when the hero advances. Not decided here.

## 8. Out of scope

- Real calendar providers (Google/Microsoft/EventKit) and ETA/leave-by; Home stays the owner of Next Up selection (Home spec).
- Writing group events or places from Assisted Care; the Events editor's `Family Care` destination and its `'group_family_care'` fallback (AC-R40, Events R40/D8).
- Real OS permissions and notifications (Settings M7: fake `PermissionService`).
- High-contrast, larger-type or density modes. The code comment says "High-contrast" but nothing applies contrast; `contrastPreference` was removed in M7 (Settings Q2).
- Extracting a shared SnackBar helper or restructuring Home's/Places' files beyond what Q13 allows.
- Landscape/tablet layout beyond AC-R22, localization beyond English.

## 9. Open questions (for Marcus, with the recommendation)

| # | Question | Recommendation | Rule |
|---|---|---|---|
| Q1 | Can a group event be the hero, or only appear in Later Today? | Merge personal and group stops and take the first as hero | AC-R13 |
| Q2 | Selected group has no places, or its data is not loaded yet: empty section or fall back? | Fall back to the pinned/saved pool (AC-R18); flips to group places after the sync | AC-R19 |
| Q3 | With no assisted group, do the shared places of the user's other groups still qualify as Quick Places (today they do)? | No: follow the decision text, "otherwise pinned/saved places" (private only) | AC-R18 |
| Q4 | Places with a blank address as Quick Places | Exclude them before taking four (they cannot navigate) | AC-R20 |
| Q5 | Heading and empty state of the places section (`SAVED PLACES · CARE GROUP` is wrong for private places) | Group source: `<Group name> places` (or `Care group places`); private source: `Saved places`; hide heading and grid when there are no cards, and change the all-clear body to `Tap any saved place below for directions.` only when cards exist | AC-R21, AC-R10 |
| Q6 | Who syncs Groups for Assisted Care, and does the selector wait for it | Assisted Care runs one `restoreIfEmptyThenSync()` on first show per launch, pull-to-refresh runs `syncAll()`, no background sync, no failure banner; the selector appears when groups load | AC-R27, AC-R34 |
| Q7 | Calendar access not full: group stops, all-clear card, permission UI | Keep group stops; keep the all-clear card and no permission UI in Assisted Care (a care recipient cannot act on it); caregiver fixes it in Settings | AC-R10, AC-R16 |
| Q8 | Meaning of `simpleDisplay` | Hide the Simple display row and ignore the column (the page is already the simple view); no migration | AC-R31 |
| Q9 | Stored `assistedGroupId` that no longer matches a group | Treat as None; clear it after a clean sync only (never while unloaded or after a failed sync) | AC-R28 |
| Q10 | Selector copy, position and order | Row `Assisted group` after `Show later today`, sheet title `Assisted group`, message `Choose whose events and places this screen shows`, `None` first, groups A-Z (case-insensitive), then id | AC-R32, AC-R33 |
| Q11 | Events editor `Family Care` destination and the `'group_family_care'` fallback | Leave for a follow-up (Events/Groups): out of M8's files; note that locally tagged events show for everyone | AC-R40 |
| Q12 | Demo profile: seed `assistedGroupId = sampleGroupId` so demo Assisted Care shows the Family Care group's place and events | Yes (demo only; `assistedCareEnabled` stays off) | section 5 |
| Q13 | Share the Next Up selection between Home and Assisted Care by extracting the pure filter/sort from `home_stops_provider.dart` | Extract a pure function (no behavior change, Home tests unchanged); alternative is a copy in the new provider, which can drift | section 6 |
| Q14 | Date line format | Keep the long form via `intl` (`Sunday, November 15`) | AC-R4 |
| Q15 | Fixed grid aspect ratio and fixed font sizes at large text scale | Cards size to content with a minimum height, text follows the system scale, one column when the width or scale is large; design item for `ui-layout-engineer` | AC-R22 |
| Q16 | Icon heuristics on English words in names (`home`, `clinic`, `gym`) | Keep as is for M8 (P-R54), revisit with a category picker (Places P-R22) | AC-R23 |
| Q17 | Shared directions-failure SnackBar helper | Not in M8: each page keeps a private copy; extract when a fourth caller would otherwise be added (PM decides) | AC-R38 |

## Decisions log

Pending (2026-11-15): Q1-Q17 await Marcus. The three M8 brief decisions are recorded below.

- 2026-11-15 (Marcus, `docs/tasks.md` M8 "Decided"):
  - **Later Today** = Home's Next Up rules (today's remaining timed events with an address, primary + extra calendars) plus the assisted group's events when `assistedGroupId` is set (AC-R11..AC-R13). Resolves the open Later Today question from the legacy migration (Later Today part).
  - **Quick Places** = the assisted group's shared places when set; otherwise pinned/saved places; max 4 (AC-R17..AC-R19). Resolves open question 3 (Quick Places part).
  - **Assisted-group selector** in Settings -> Assisted Care over the user's real groups (Groups repository), with "None"; hidden when the user has no groups (AC-R32..AC-R34). Resolves the missing selector in inventory item #50 and gives `assistedGroupId` (kept in Settings Q2) its meaning.
- 2026-11-15 (carried from earlier specs, no new decision): the three stubs become `MapsLauncher` hand-offs in M8 (Places P-R55, Home H-R36); the Maps launcher honors `mapsApp` (Settings S-R30); `LEAVE AT` stays removed (Home H-R16).
- 2026-11-15 (app-bridge extraction notes, no decision): the stub line numbers in the M8 brief and the inventory (`:296-305`, `:385-390`, `:455-460`) are stale; current lines are `:315-323`, `:404-411`, `:473-480`. `AssistedCareHomePage` never triggers a Groups sync (AC-R27); this is the main gap not covered by the three decisions. `simpleDisplay` still has no consumer (AC-R31). The Events editor still hard-codes `Family Care` (AC-R40).
- 2026-11-15 (Marcus, M8 product decisions): every question in the open-questions section (Q1–Q17) is **DECIDED as recommended** there. Explicitly confirmed: Q6 sync once per launch via `restoreIfEmptyThenSync()` when the page first shows, plus pull-to-refresh calling `syncAll()`, no failure banner; Q3 with no assisted group, Quick Places use private pinned/saved places only (no other groups' shared places).
