# Events: behavior spec (extracted from live code, M2)

Source: `lib/features/events/**`, `lib/app/app_shell.dart`, `lib/features/settings/models/app_settings.dart`. Extracted 2026-11-15, branch `feature/events-migration`. Describes **today's** behavior. Rules marked `KNOWN BUG` or `PRODUCT DECISION` are not yet safe to build.

Decided conventions this migration follows (CLAUDE.md "Current vs target", 2026-11-15): Riverpod 2 + codegen; freezed + json_serializable; `intl`; `lib/data/` + `lib/data/fakes/`; sample data only in `test/fixtures/` and `lib/data/fakes/`. Hard rules that apply: dates stored in UTC and formatted with `intl` (respecting the 24-hour setting); explicit all-day mapping (Google's end date is exclusive); no sample data in production paths.

## 1. Summary and public surface

Events is tab 1 of `AppShell`: a 30-day lookahead list grouped by day, a detail sheet (travel-mode override, delete), and an editor sheet (create/edit). Data is in memory only (no Google/Microsoft/Apple read); the demo flavor seeds sample events. State is Riverpod (`eventsProvider`); `EventsController` no longer exists.

| Symbol | Where | Used by |
|---|---|---|
| `CalendarEvent` (freezed; timed events UTC, all-day events local dates with exclusive end) | `lib/data/events/models/calendar_event.dart` (re-exported by `lib/features/events/models/calendar_event.dart`) | `EventRowCard`, detail and editor sheets, `EventsPage` |
| `EventDayGroup` (`dateKey`, `headerLabel`, `events`) | `lib/features/events/models/calendar_event.dart` | `EventsPage` |
| `eventsProvider` (`Events` notifier, `@riverpod`, state = `List<CalendarEvent>` from the repository, reloaded on every mutation and on any `SettingsController` change) | `lib/features/events/providers/events_provider.dart` | `EventsPage`, sheets, `AppShell` (keeps it alive) |
| `Events.now`, `.events`, `.groupedEvents`, `.effectiveTravelMode(event)`, `.setTravelModeOverride(id, mode?)`, `.addEvent`, `.updateEvent`, `.deleteEvent(id)`, `.formatTimeRange(event)`, `.timeFormat`, `.writableDestinations`, `.etaMinutes(event)`, `.etaMinutesFor(location:, mode:)` | same | page and sheets |
| `.setEvents` | same | no callers; kept (not approved for deletion; covered by tests). `.restoreSampleEvents` was deleted (approved by Marcus, 2026-11-15) |
| `settingsControllerProvider` (bridge to the `ChangeNotifier` `SettingsController`) | `lib/features/events/providers/settings_controller_provider.dart` | `Events`, page, editor |
| `eventsRepositoryProvider` (`EventsRepository`: demo flavor `FakeEventsRepository`, else `InMemoryEventsRepository`) | `lib/data/events/events_repository_provider.dart` | `Events` |
| `etaEstimatorProvider` (`EtaEstimator`: demo and tests `FixedEtaEstimator`; dev/prod `CachingEtaEstimator` on iOS and Android, else `NoEtaEstimator`) | `lib/data/eta/eta_estimator_provider.dart` | `Events` |
| `clockProvider` (`Clock`), `sessionNowProvider`, `currentNowProvider` (`CurrentNow.refresh()` re-reads the clock) | `lib/data/clock_providers.dart` | `Events`, `NowRefresher` |
| `NowRefresher` (refreshes `currentNowProvider` on resume and at local midnight) | `lib/features/events/widgets/now_refresher.dart` | `AppShell` (R28) |

No other feature (Home, Assisted Care, Groups) reads `EventsController` or `CalendarEvent`. Home's only link is the "View Events" button that switches tab (`home_page.dart:388`). Home "Next Up" uses its own `HomeStop` sample data, not Events.

Other touched types: `TravelMode` (`lib/features/home/models/home_stop.dart:4-13`, labels Driving/Walking/Transit/Cycling); `CalendarInfo`, `CalendarChoice`, `CalendarSource`, `CalendarPermissionState` in `app_settings.dart:16,70,92,132`; `PlacesController.suggestAddresses` (`place.dart:322`, stub autocomplete: min 2 chars, saved addresses + fixed pool).

## 2. Behavior rules

Window, grouping, sorting (`groupedEvents`)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R1 | An event is listed only if `startsAt` is in [today 00:00, today+30 days 23:59:59.999] (inclusive both ends), where "today" is the controller's `now` (`calendar_event.dart:260-268`) | Event starting earlier today but already finished is still listed (no "past" filtering). Event starting at today+31 00:00 is excluded. Local `DateTime`, no UTC (violates the Dates hard rule; see R42) | DECIDED |
| R2 | An event is listed if it overlaps the window [today 00:00, today+30 days 23:59:59.999]: an all-day or multi-day event that started before today and ends today or later is listed on each window day it spans; a timed event that crosses one local midnight is listed once, under max(start date, today); a timed event that crosses two or more local midnights is listed on every window day it covers, like an all-day event (D2 follow-up) | An in-progress timed event that started yesterday is shown under Today. A timed event ending exactly at 00:00 does not cover that day | DECIDED (D2)
| R3 | Within a day, all-day events come first; then by `startsAt` ascending; then `endsAt` ascending (`:270-275`) | Full ties (same start, all-day flag and end) have no defined order: Dart `List.sort` is not stable. All-day first applies even when a timed event listed under the day started earlier (e.g. an in-progress event from yesterday listed under today); a timed 00:00 event and an all-day event (a local date at 00:00, D3) are ordered by the flag | DECIDED |
| R4 | Events are grouped by the local calendar date; group key is `yyyy-MM-dd`; groups appear in chronological order; days with no events have no group. An all-day or multi-day event is listed under every window day it spans; a timed event that crosses one local midnight (e.g. 22:00 to 01:00, or Mon 10:00 to Tue 11:00) is listed once, under max(start date, today); a timed event that crosses two or more local midnights (e.g. Mon 10:00 to Wed 11:00) is listed on every window day it covers (`:277-292,429-434`) | CURRENT CODE DIFFERS: a timed event crossing two or more midnights appears only on its start day (D2 follow-up; target test skipped) | DECIDED (D2)
| R5 | Group header label: `Today · EEE, MMM d` when the date is today, `Tomorrow · EEE, MMM d` for today+1, otherwise `EEE, MMM d`; English abbreviations, no year (`:442-456,413-427`) | Hand-rolled English arrays, not `intl`/l10n (target: `intl` + l10n). "Today" is relative to the frozen `now` (R28). Dates beyond the current year have no year | DECIDED |
| R6 | When no group remains, the page shows the empty state: calendar icon, "No events scheduled", "Your upcoming appointments for the next 30 days will appear here." (`events_page.dart:198-237`) | Same empty state shown when permission is denied or write-only (the banner is shown above it, R24) | DECIDED |
| R7 | `groupedEvents` and `events` return unmodifiable lists; the controller notifies on every mutation and on any `SettingsController` change (`:188,190-192,294`) | Settings changes unrelated to events also rebuild the page | DECIDED |

Calendar source and selection

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R8 | The Events screen header shows the active source's short label as a badge (`settingsController.activeSource.shortLabel`, `events_page.dart:96`) | Label only; no data effect | DECIDED |
| R9 | The list shows only events from the active source's primary and extra calendars, plus all group events (events with a `groupName`); changing the source or the primary/extra choice re-filters the list (`calendar_event.dart:190-192,260-275`; `app_settings.dart:222-226`) | CURRENT CODE DIFFERS: the list ignores the active source and the primary/extra choice; changing either only re-notifies, and sample events with `google_*` IDs show under the Apple source (D1) | DECIDED (D1) |

Time formatting

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R10 | `formatTimeRange` returns `All day` for any all-day event, regardless of start/end (`:377-379`) | English literal, not l10n | DECIDED |
| R11 | With the 24-hour setting off, the range is `h:mm – h:mm AM/PM`; if start and end share a meridiem the period is shown once at the end (`9:00 – 9:45 AM`), otherwise on both (`11:30 AM – 12:15 PM`); hour 0 and 12 display as 12; separator is an en dash with spaces (`:464-479`) | Hand-rolled; end on a different date is not indicated (an overnight event reads `10:00 PM – 1:00 AM`). Target: `intl` | DECIDED |
| R12 | With the 24-hour setting on, the range is `HH:mm – HH:mm` zero-padded (`:381-385,458-462`) | Same overnight caveat. Setting default is off (`app_settings.dart:196`) | DECIDED |
| R13 | The detail sheet shows `EEE, MMM d, yyyy · <time range>` using the date of `startsAt` only (`event_detail_sheet.dart:38-42,214`) | Duplicate English arrays (`:22-36`) of the list's. A multi-day event shows no end date | DECIDED |
| R14 | The editor shows start/end as `MMM d, <time>` with 24-hour or 12-hour (`h:mm AM`) per the setting, and the date picker uses `use24hFormat` from the same setting (`event_editor_sheet.dart:206,290-299`) | A third hand-rolled copy. No year shown | DECIDED |
| R15 | Row subtitle is `<time range> · <location>` when location is non-blank, else just the time range; one line, ellipsized (`event_row_card.dart:109-112,169-179`) | Blank means `trim().isEmpty` | DECIDED |

All-day

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R16 | All-day events are stored as local calendar dates: a start date and an exclusive end date (Google convention), with no timezone conversion. They show the "All day" label and sort first within their day (R3). A one-day event has end = next day (`:231-242`) | CURRENT CODE DIFFERS: all-day is a boolean flag on an instant pair, with the sample end at 23:59:59 on the same day; there is no exclusive end date (D3) | DECIDED (D3) |
| R17 | The editor has no All-day toggle for M2. An existing all-day event stays all-day and the editor shows **date-only** pickers (no time) for start and end. The end label and picker show the **last day covered** (inclusive): a one-day event on Nov 23 shows "Nov 23" to "Nov 23". The end picker cannot go before the start day. On save the last day is converted back to the stored exclusive end (last day + 1), so storage is unchanged (D3) (`event_editor_sheet.dart:133-161`) | Coupling (R32), in whole days: picking a start on or after the stored end moves the end to start + max(previous span, 1 day); a picked last day before the start moves the start to that day. Saving an all-day event whose stored end is on or before its start sets end = start + 1 day (R31). CURRENT CODE DIFFERS: shows date+time pickers (R17 decision 2026-11-15) | DECIDED (D3) |

Travel mode and ETA

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R18 | `effectiveTravelMode(event)` is `event.travelModeOverride` if set, else `settingsController.defaultTravelMode` (default `driving`, `app_settings.dart:171`) (`:298-300`) | Icon on the row follows the effective mode | DECIDED |
| R19 | An event's ETA is **derived when read**, never stored: `EtaEstimator.estimateMinutes(destination: location, mode: override ?? defaultTravelMode)`, and null when the location is missing or blank. `setTravelModeOverride(id, mode)`: no-op for an unknown id; otherwise stores `mode` (null clears) and notifies. Tests read the estimator through `etaEstimatorProvider` overrides | Works on read-only events too (no `isWritable` check). The fixed table (driving 18, walking 38, transit 24, cycling 22) is a fake used only in the demo flavor and tests; dev and prod use the live estimator (R43) | DECIDED (D9; ETA decision, Marcus, 2026-11-15) |
| R20 | Because the ETA is derived (R19), it follows the effective mode: when `defaultTravelMode` changes, events without an override show the new mode's icon and the new minutes together; events with an override are unchanged | Replaces the stored `etaMinutes` (`:298-300` vs `:303-331`), which went stale (icon and minutes disagreed) | DECIDED (D9; ETA decision, Marcus, 2026-11-15) |
| R21 | Sample events carry no hard-coded ETAs. In the demo flavor their ETAs come from the fixed table (R19), so they equal the table value for the effective mode (18 for driving) | Replaces the hard-coded 18, 12, 20 (`:215,229,254`) | DECIDED (D9; ETA decision, Marcus, 2026-11-15) |
| R22 | Row trailing badge, in priority order: not writable → lock + "Read-only"; else has `groupName` → "Group" pill; else the derived ETA (R19) is non-null → mode icon + `<n>m`; else nothing. When the estimator returns null, no ETA badge is shown on the row, and the detail sheet shows no ETA either (R23) (`event_row_card.dart:35-103`) | A group event never shows its ETA on the row, even though the detail sheet does (R23). A read-only event with a location shows no ETA on the row. Outside demo, dev and prod show live ETAs when available (R43); none while the estimate is pending or unknown (no location permission, transit on Android, unsupported platform) | DECIDED (D9; ETA decision, Marcus, 2026-11-15) |
| R23 | Detail sheet: location text or "No location" (muted); when the derived ETA (R19) is non-null shows `<n> min <mode label lowercased>` (e.g. `18 min driving`) using the effective mode (`event_detail_sheet.dart:246-282`) | English literals. Hidden when the ETA is null (blank location, no estimate, or still pending; R43) | DECIDED |
| R24 | Detail sheet mode picker: all four modes; a chip is selected if it equals the override, or (no override and it equals the effective default); tapping a chip sets that override even if it equals the default; "Reset to default" appears only when an override exists and clears it (`event_detail_sheet.dart:308-400`) | Explicitly choosing the default mode creates an override, so the override survives a later change of the default setting | DECIDED |
| R25 | "Start directions" shows a SnackBar `Starting directions to <title>...` and does nothing else. It stays a stub in M2; the real maps hand-off is deferred to M4 (`event_detail_sheet.dart:414-423`) | Stub; no navigation hand-off (D4) | DECIDED (D4) |

Permissions and banner

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R26 | When `permissionState != fullAccess` the page shows a permission empty state **in place of** the event list and **without** the warning banner. The empty state carries the action button itself, which opens `PermissionRecoverySheet`: "Fix" for `writeOnly`/`denied`, "Allow" for `notDetermined`. Copy: `writeOnly` and `denied` use today's banner texts as the empty-state text ("Write-only calendar access. Cannot read upcoming events." / "Calendar access denied. Tap Fix to enable access."); `notDetermined` (not asked yet): title "Allow calendar access", body "NavigateMyDay needs your calendar to show upcoming events.", button "Allow" (`events_page.dart:59-61,126-192`) | CURRENT CODE DIFFERS: a warning banner sits above the list, events are still listed in every state, and `notDetermined` shows the "denied" text (D5) | DECIDED (D5) |

Create, edit, delete (editor and detail)

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R27 | A new event's default start is the next whole hour of `controller.now` (`now.hour + 1`, minute 0) and default end is start + 45 min (`event_editor_sheet.dart:43-51`) | Uses the frozen `now` (R28). At 23:xx `hour + 1 = 24` rolls to next day 00:00 via `DateTime` normalization | DECIDED |
| R28 | "Now" comes from `clockProvider` and is refreshed: it is re-read when the app resumes and at local midnight, and the window (R1/R2), Today/Tomorrow labels (R5) and editor defaults (R27) follow it | Replaces `EventsController.now` captured once at construction (`:174-176,184,261`), which went stale after midnight or a long session. The refresh trigger (resume + local midnight) was decided by the PM as the obvious fix, not by Marcus | DECIDED (R28 fix; PM, 2026-11-15) |
| R29 | Save requires a non-blank title (`trim()`); otherwise a "Event title is required" error is shown, the border turns red, and nothing is saved; the error clears on the next keystroke (`event_editor_sheet.dart:79-84,401-405,425-436`) | Title and location are stored trimmed | DECIDED |
| R30 | Location is stored as `null` when blank after trim (`:94-96`) | | DECIDED |
| R31 | On save, if end is before start, end becomes start + 45 min. Start and end may be equal (`:127-130`) | Equal start/end allowed (zero duration) | DECIDED |
| R32 | Picker coupling: changing start so that end < start moves end to start + previous duration (45 min if the previous duration was negative); changing end so that end < start moves start to end − 45 min. Picker changes apply on save only, and Cancel reverts them (`:207-226`) | CURRENT CODE DIFFERS: the picker applies changes live on scroll and Cancel does not revert them (D6) | DECIDED (D6) |
| R33 | Destination list (`writableDestinations`) = the writable calendars of the active source's primary and extra calendars, listed primary first (it is also the default for new events, R34), then the extras in the source's calendar order, followed by one group destination named "Family Care" with id `settingsController.assistedGroupId ?? 'group_family_care'` (`:391-411`) | CURRENT CODE DIFFERS: lists all writable calendars of the active source, not only primary/extra (D1). Group name is hard-coded and `assistedGroupId` has no UI to set it; the group destination stays a local tag until M3 (D8) | DECIDED (D1, D8) |
| R34 | Initial destination: for an existing event, its `calendarId` if still in the list, else the first destination; for a new event, the first destination; fallback id `google_primary` if the list is empty (`event_editor_sheet.dart:57-69`) | Empty list cannot happen while the group destination is always appended | DECIDED |
| R35 | New event: `id = 'event-<DateTime.now().microsecondsSinceEpoch>'`, `isWritable: true`, `groupName` = destination name only if the destination is the group, color = group teal `0xFF0D9488` for group, else the destination calendar's color, else blue `0xFF2563EB`; no stored ETA (derived, R19); `travelModeOverride` as chosen (`:132-146,98-125`) | ID from wall clock (not injectable). Hard-coded colors are a token/data question | DECIDED |
| R36 | Editing: `copyWith` of the existing event; changes title, location, start, end, calendar, name, color, group name and override; keeps `id`, `isAllDay`, `isWritable`; `updateEvent` matches by `id` and silently does nothing for an unknown id (`:148-162`; `calendar_event.dart:340-346`) | ETA is derived (R19), nothing to recompute. Moving an event to a non-group calendar clears `groupName` | DECIDED |
| R37 | The Edit button is shown only for writable events; read-only events show a "Read-only" label instead (`event_detail_sheet.dart:122-150`) | | DECIDED |
| R38 | `deleteEvent(id)` returns false and changes nothing for an unknown id or a non-writable event; otherwise removes it, notifies and returns true. The detail sheet's Delete button (writable only) asks the user to confirm before deleting (`calendar_event.dart:349-361`) | CURRENT CODE DIFFERS: Delete removes the event and pops the sheet immediately, with no confirmation (D7) | DECIDED (D7) |
| R39 | If the event shown in the detail sheet no longer exists in the controller (deleted), the sheet renders nothing (`event_detail_sheet.dart:77-80`) | Sheet is popped by Delete anyway | DECIDED |
| R40 | In M2, group-destination events are a local-only tag (`groupName`); nothing is sent to `GroupsController` or the backend (`event_editor_sheet.dart:143`) | Per inventory #39. Sharing flow is out of scope for M2; real sync is M3 (D8) | DECIDED (D8) |
| R41 | Saved places tab fills the location field with the place address; the chip is "selected" when the trimmed field equals the place address; the search tab shows `suggestAddresses` (min 2 chars) (`event_editor_sheet.dart:312,696-760`) | Stub autocomplete owned by Places (M-other) | DECIDED |

Cross-cutting date handling

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R42 | **Timed** events store `startsAt`/`endsAt` as UTC instants and are converted to the user's local timezone for display, day grouping and window boundaries | All-day events: see R16/D3 (local calendar dates, exclusive end). Whether the boundary timezone is the device zone or the event's own zone for travelers is open (folded into D2/D3) | DECIDED |
| R43 | Outside the demo flavor `etaEstimatorProvider` returns the live `CachingEtaEstimator` on iOS (Apple MapKit, `MKDirections`, traffic-aware driving, channel `nmd/eta`) and Android (fenna.tech proxy `GET {NMD_API_BASE_URL}/eta`, no traffic); `NoEtaEstimator` on other platforms. The demo flavor and tests use `FixedEtaEstimator`. No ETA appears (rows or detail sheet) when the estimate is null or pending | Caching (`lib/data/eta/caching_eta_estimator.dart`): 10 min per destination, mode and ~500 m origin cell; 2 min within 30 min of the event; single-flight; max 3 concurrent. Transit on Android gives no estimate; no location permission gives no estimate. Wired by `etaLiveOverrides()` in `main.dart`; origin from `locationLiveOverrides()` | DECIDED (D9; M13, Marcus 2026-11-15/16) |

## 3. Product decisions

**D1 (R9, R33): does Events honor the selected calendar source and primary/extra calendars? (inventory Q2)**
- A. Show only events whose `calendarId` is the active source's primary or one of its extras; group events always shown. Matches the Settings picker UX and inventory #14/#35.
- B. Show events from all of the active source's calendars (ignore primary/extra), plus group events. Primary/extra then only affects Home/"Later Today".
- C. Keep today: show everything, ignore the selection (not recommended; the picker would do nothing).
- Recommended: **A**. Then R33 should offer only the primary plus extras that are writable (plus the group destination), so you cannot create an event into a calendar you then do not see.

**Decision (Marcus, 2026-11-15):** Option A. Show only the active source's primary and extra calendars; group events are always shown. Editor destinations (R33) offer only calendars that will be visible.

**D2 (R2, R4): multi-day or in-progress events that started before today**
- A. Include any event that overlaps the window, listed once under max(start date, today).
- B. Same inclusion, but repeated on every day the event spans.
- C. Keep today: only `startsAt` counts; in-progress and multi-day events vanish.
- Recommended: **B** for all-day/multi-day events, **A** for timed events that cross midnight. If simpler: **A** for all. Also confirm that events finished earlier today stay visible (R1; recommended: yes, keep).

**Decision (Marcus, 2026-11-15):** Mixed. All-day and multi-day events that overlap the window repeat on every day they span. A timed event crossing midnight is listed once, under max(start date, today). Events already finished today stay visible (R1 unchanged).

**Follow-up (Marcus, 2026-11-15):** A timed event that crosses two or more local midnights (e.g. Mon 10:00 to Wed 11:00) repeats on every window day it covers, like an all-day event. A timed event that crosses only one midnight (22:00 to 01:00, or Mon 10:00 to Tue 11:00) is still listed once, under max(start date, today). Multi-day events will not appear on Home once Home reads events (M4).

**D3 (R16, R17): all-day events**
- Display: keep the "All day" label and sort first within the day (recommended). Multi-day all-day shows "All day" on each day (with B above).
- End-date semantics, internal model: (A, recommended) store start and an exclusive end date like Google, convert Apple/Microsoft to it, never use the 23:59:59 convention; (B) inclusive end date; (C) keep start/end instants and the flag as is.
- All-day events are anchored to calendar dates, not instants: (A, recommended) store as local dates with no timezone conversion so a Nov 16 holiday stays Nov 16 when travelling; (B) store UTC midnight of the device zone at creation.
- Editor: add an All-day toggle (hides times, date-only pickers), or (recommended for M2) keep it out of scope and make existing all-day events read-only-time in the editor. Needs Marcus's call because it changes UI.

**Decision (Marcus, 2026-11-15):** Exclusive end date (as Google does), stored as local calendar dates with no timezone conversion. Keep the "All day" label, sorted first within a day. No All-day toggle in the editor for M2.

**Follow-up (Marcus, 2026-11-15):** For an existing all-day event the editor shows date-only pickers (no time). The event stays all-day and its end date is stored exclusive. Still no All-day toggle (R17).

**Follow-up (Marcus, 2026-11-15):** For all-day events the editor's end label and picker show the last day covered (inclusive), so a one-day event on Nov 23 shows "Nov 23" to "Nov 23". The value is converted back to an exclusive end on save; storage is unchanged (R17).

**D4 (R25): "Start directions"**: (A) keep stub until a maps hand-off exists (recommended for M2, tracked out of scope); (B) open the user's chosen maps app (`mapsApp` setting) with the address; (C) hide the button when there is no location. Recommended: A now, C as a cheap interim.

**Decision (Marcus, 2026-11-15):** Keep the "Start directions" stub for M2 (real handoff belongs to M4).

**D5 (R26): behavior when calendar permission is not full access**
- A. Keep banner and still list whatever events exist (today).
- B. Hide the list and show a permission empty state instead of "No events scheduled" when state is writeOnly/denied/notDetermined (recommended; the banner already says events cannot be read).
- C. Banner only for denied/writeOnly; `notDetermined` triggers the system permission prompt.
- Recommended: **B**, with `notDetermined` getting its own copy ("Allow calendar access") rather than the "denied" text.

**Decision (Marcus, 2026-11-15):** When permission is not full access, show a permission empty state instead of the list, with separate copy for `notDetermined` (not asked yet). The Fix / recovery entry stays available.

**Follow-up (Marcus, 2026-11-15):** The permission empty state replaces the banner (no banner above it) and carries the Fix / Allow action itself. `notDetermined` copy: title "Allow calendar access", body "NavigateMyDay needs your calendar to show upcoming events.", button "Allow". `writeOnly` and `denied` use today's banner wording as empty-state text (R26).

**D6 (R32): editor picker coupling and Cancel**: (A) keep live coupling but make Cancel revert the picker change (recommended); (B) apply only on Done; (C) keep as is.

**Decision (Marcus, 2026-11-15):** Cancel in the editor reverts start/end picker changes. Changes apply on save only.

**D7 (R38): delete confirmation**: (A) immediate delete (today); (B) confirmation sheet (recommended for a care audience); (C) immediate delete with an Undo snackbar.

**Decision (Marcus, 2026-11-15):** Ask for confirmation before deleting an event.

**D8 (R40): group destination semantics**: (A) local tag only for M2 (today, recommended; real sync belongs to the Groups data-layer migration M3); (B) call `GroupsController.createEvent` on save; (C) remove the group destination until M3.

**Decision (Marcus, 2026-11-15):** Keep the group destination as a local tag until M3.

**D9 (R19-R22, R43): ETA source**

**Decision (Marcus, 2026-11-15):** Originally there was no ETA engine, so non-demo builds showed no ETA. M13 replaced that no-estimate estimator: outside demo, dev and prod get the live caching estimator on iOS and Android (R43), and `NoEtaEstimator` on other platforms. The fixed table (`FixedEtaEstimator`) is used only in the demo flavor and in tests. An event's ETA is derived on read from the estimator for `override ?? defaultTravelMode` and the location, never stored; this also fixes the stale ETA (R20) and the hard-coded sample ETAs (R21).

## 4. Scaffolding to extract

| What | Where | Goes to |
|---|---|---|
| 4 sample events (dentist 14:00-14:45 ETA 18, care team 16:00-16:30 group ETA 12, all-day US Holidays tomorrow read-only 00:00-23:59:59, physical therapy +2 days ETA 20), built relative to `now` | `calendar_event.dart:201-257`; used when `initialEvents == null` (`:177-179`) | `test/fixtures/events_fixtures.dart` (builder taking a clock/`now`), exposed through `FakeEventsRepository` in `lib/data/fakes/fake_events_repository.dart`, wired only via the demo flavor and tests. Production default is an empty list until a real repository exists |
| Fixed ETA table (driving 18, walking 38, transit 24, cycling 22) | `calendar_event.dart:314-324` | `EtaEstimator` interface in `lib/data/` (`int? estimateMinutes({origin, destination, mode})`, synchronous for now; see the note below), `FixedEtaEstimator` in `lib/data/fakes/` returning the table; real implementation owned by `api-integrator` (out of scope for M2) |
| Duplicate ETA table | `event_editor_sheet.dart:113-125` | Deleted; the editor calls the same `EtaEstimator` via the controller (rule R19/R35 stay) |
| Stale `now` captured at construction | `calendar_event.dart:174-176,184,187`; read at `event_editor_sheet.dart:43` | Clock abstraction (`Clock`/`now` provider in `lib/data/`), `FixedClock` in fakes/tests; the controller derives window and labels from it (fixes R28) |
| Hard-coded "Family Care" group destination, id `group_family_care` | `calendar_event.dart:404-408` | Fixture/fake group list (see Groups M3) |
| Hard-coded colors `0xFF2563EB`, `0xFF0D9488`, sample event colors | `event_editor_sheet.dart:99-101`; `calendar_event.dart:213,227,240,252` | Colors from the calendar/group data (fixtures for samples); fallbacks become theme tokens (`lib/core/theme/` today) |
| Event ID from wall clock | `event_editor_sheet.dart:134` | Id generator behind the repository (injectable for tests) |
| "Start directions" SnackBar stub | `event_detail_sheet.dart:414-423` | Stays a stub (D4); not migrated in M2 |
| Dead API `setEvents`, `restoreSampleEvents` | `calendar_event.dart:364-373` | `restoreSampleEvents` deleted (approved by Marcus, 2026-11-15); `setEvents` kept (no callers in `lib/`, covered by tests) |
| Hand-rolled formatters and English arrays (3 copies) | `calendar_event.dart:413-479`; `event_detail_sheet.dart:22-42`; `event_editor_sheet.dart:275-299` | `intl` `DateFormat` (locale + 24-hour setting) in one formatter; strings to l10n |

**Data interfaces are synchronous for now.** `EventsRepository`, `EtaEstimator` and `Clock` (`lib/data/`) return plain values, not `Future`s: their only sources today are in memory (the empty in-memory repository, the demo `FakeEventsRepository`, `FixedEtaEstimator`, `SystemClock`/`FixedClock`), so the Events state stays synchronous. Real providers (Google/Microsoft calendars, a network ETA engine) will make these interfaces async, and the events notifier with them; that change is owned by `api-integrator` and is out of scope for M2.

Existing test `test/features/events/events_page_test.dart` depends on `EventsController._buildSampleEvents` and `EventsController(now:)` (`:18-24`); it must be re-pointed at the fixtures.

## 5. Callers affected by moving `EventsController` to Riverpod 2 + codegen

| Caller | Change needed |
|---|---|
| `lib/app/app_shell.dart:6,33,49-50,55` | Stops constructing/disposing the controller; `EventsController` becomes a provider (`@riverpod` notifier). It currently depends on `SettingsController` passed in (`:49-50`) and tracks `_ownsSettingsController` (`:34,43-48,59-61`). Settings is still a `ChangeNotifier` (not migrated in M2), so the provider needs a bridge to read it (e.g. a `ChangeNotifierProvider` override or a settings snapshot provider) |
| `lib/app/app_shell.dart:105-109` | `EventsPage(controller:, placesController:, settingsController:)` constructor params removed or reduced; `placesController` is still a `ChangeNotifier` (needed by editor `:313,700`) |
| `lib/main.dart` | Needs a `ProviderScope` at the root (not yet present; app wraps `MaterialApp` at `main.dart:8` (`runApp`), `:58` (`MaterialApp`), `:71` (`AppShell`); a `ProviderScope` must wrap `runApp`) |
| `lib/features/events/events_page.dart:21,55-58,268-271` | `ListenableBuilder` + `controller.groupedEvents/effectiveTravelMode/formatTimeRange` become `ref.watch`; also keeps merging `settingsController` (`:56`) for banner and source badge (`:59,96`) |
| `lib/features/events/events_page.dart:30-34,43-47` | Sheets receive `controller:` explicitly; with Riverpod they read providers (sheets are pushed with `showModalBottomSheet` and inherit the `ProviderScope` from the root navigator) |
| `lib/features/events/widgets/event_detail_sheet.dart:18,63-65,74-82,214,320-324,385-389,455` | `controller` field, `ListenableBuilder`, lookup by id, `setTravelModeOverride`, `deleteEvent`, `formatTimeRange` |
| `lib/features/events/widgets/event_editor_sheet.dart:17,43,57,86,103,111,134,147,161,206,239,292,304` | Reads `controller.now`, `writableDestinations`, `settingsController.activeCalendars/defaultTravelMode/use24HourTime`, creates ids, `addEvent`/`updateEvent`. The reach-through `controller.settingsController` (`:103,111,206,292`) must be replaced by a settings provider |
| `lib/features/events/widgets/event_row_card.dart:17` | Takes `CalendarEvent`; model becomes freezed (same fields). No controller use |
| `test/features/events/events_page_test.dart:16-24` | Constructs `EventsController(settingsController:, now:)`; becomes a `ProviderScope` with overrides (fixed clock, fake repository) |
| `lib/features/home/home_page.dart:388` | No dependency; only a tab switch. No change |
| `lib/features/assisted_care/**`, `lib/features/groups/**` | No dependency on Events. No change |

Constraint: `CalendarEvent` and `TravelMode` imports. `calendar_event.dart:3` imports `TravelMode` from `home/models/home_stop.dart`, and `event_*` widgets import `home_stop.dart` only for `TravelMode`; moving `TravelMode` to a shared location touches Home as well (`home_stop.dart:4`, `events/**`, `app_settings.dart:171`).

## 6. Fixtures and fakes needed

- `test/fixtures/events_fixtures.dart`: the four sample events (builder with injected `now`), plus edge fixtures for the rules above: event starting at today 00:00, at today+30 23:59:59.999, at today+31 00:00; multi-day event started yesterday ending tomorrow; all-day event with Google-style exclusive end; all-day and timed event with the same start; two events with full ties; overnight event (22:00-01:00); event with blank location; read-only event with a location; group event with a location.
- `lib/data/fakes/`: `FakeEventsRepository` (seeded from fixtures), `FixedEtaEstimator` (the 18/38/24/22 table), `FixedClock`.
- Demo flavor wires the fakes; production has no events source until a provider-backed repository exists (out of scope for M2: "a real ETA engine and real calendar providers").
