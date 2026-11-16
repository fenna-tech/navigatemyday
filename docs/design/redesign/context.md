# Redesign (D1) context: navigation

Facts the navigation redesign must respect. Not a design. Code wins over docs. Evidence is `path:line` on branch `feature/redesign-storyboard` (3dd2fa3).

Brief: replace the edge-docked bottom tab bar with a floating bar (detached pill) or no bar. `canvas-designer` builds 3 options (1 floating bar, 2 no bar). Baseline frames: `docs/design/current-state/flow.md` (Figma page `70:2`).

Doc drift found (fix in `docs/app-map.md` next pass): `app-map.md` says "Deep links: None" and "Notifications: None". Both exist now (leave-by reminders and tap handling in `lib/app/app_shell.dart:50-59,83-90`, `lib/app/reminder_coordinator.dart`; join links in `lib/main.dart:152-168`, `docs/integrations/universal-links.md`). `docs/design/settings/spec.md` S-R4 ("Join a shared group only completes onboarding") is also stale: `lib/main.dart:198-207` now opens the Groups hub.

## 1. Destinations and how each is reached today

Root: `MaterialApp(home:)` is `OnboardingFlow` while `!settings.hasOnboarded`, else `AppShell` (`lib/main.dart:227-229`). One root `Navigator` (key `_navigatorKey`, `main.dart:89,219`). No named-route table, no router.

### Top level (shell)

| Destination | Reached by | Evidence |
|---|---|---|
| Tab 0 "Next Up" (`HomePage`) | Bottom bar item 0; default on shell start; onboarding finish | `app_shell.dart:33,109-111,149-155` |
| Tab 1 "Events" (`EventsPage`) | Bar item 1; Next Up empty-state button; reminder tap (programmatic) | `app_shell.dart:156-162,88`, `home_page.dart:357` |
| Tab 2 "Places" (`PlacesPage`) | Bar item 2; Next Up empty-state button | `app_shell.dart:163-169`, `home_page.dart:370` |
| Tab 3 "Settings" (`SettingsPage`) | Bar item 3 only (no other in-app link, except the Assisted Care gear, below) | `app_shell.dart:170-176` |

- The bar is `Scaffold.bottomNavigationBar`, a full-width `Container` (surface fill, top hairline), `SafeArea(top: false)`, `minHeight: AppSizes.navBarHeight` (52, `lib/theme/app_sizes.dart:9`), `IntrinsicHeight` so it grows with text. Each item is `Expanded` with icon 22, gap 3, label 10 pt (`app_shell.dart:131-183,206-233`; `app_sizes.dart:12-18`). Labels `navTabNextUp`, `navTabEvents`, `placesTitle`, `settingsTitle`.
- Icon pairs: compass, calendar / calendar_today, map_pin / map_pin_ellipse, gear / gear_solid (`app_shell.dart:151-173`). Selected colour `palette.primary`, else `mutedForeground` (`:204`).
- Tab order and indices are a contract: `onSwitchTab` passes 1 = Events, 2 = Places (`home_page.dart:357,370`); `_onSwitchTab` ignores an index outside 0-3 or the current tab (`app_shell.dart:75-79`); Home spec H-R33.
- Selected tab is `_AppShellState._currentIndex`, not persisted (`app_shell.dart:33`); a cold start always lands on tab 0.
- Hint: no tab has its own `Navigator`. Pushes go to the single root navigator, so a pushed page covers the tab bar entirely (Groups hub, calendar picker, appearance; see "Push routes"). Today the bar is hidden on every pushed page.

### Assisted Care (two modes)

| Mode | Condition | What the user sees | Evidence |
|---|---|---|---|
| With page bar | `assistedCareEnabled && showPageBar` | Same 4-tab shell; tab 0 is `AssistedCareHomePage` instead of `HomePage` | `app_shell.dart:109-111`; Figma `78:339` |
| No bar | `assistedCareEnabled && !showPageBar` (default for `showPageBar` is false) | `Scaffold(body: AssistedCareHomePage())`. No bar, no tabs. Events, Places and Settings are not built | `app_shell.dart:105-107`, `app_settings.dart:62`; Figma `78:417`; AC-R1 |

- Setting names: Settings > Assisted Care toggle (`settings_page.dart:424-430`); "Show page bar" switch in Appearance (`appearance_page.dart:104-110`, key `appearanceShowPageBarTitle`; its subtitle copy is about a "floating step scrubber during travel", `docs/design/theme/spec.md:167-168`, so the label and the bar are already conflated in copy).
- Assisted Care is a **precedent for "no bar"** (section 7).

### Push routes (full-screen, over the shell and its bar)

All `Navigator.of(context).push(CupertinoPageRoute)` on the root navigator (swipe-back on iOS).

| Route | Pushed from | Evidence |
|---|---|---|
| `CalendarPickerPage` | Settings row "Calendar source" | `settings_page.dart:382-395` |
| `GroupsHubPage` (name `/groups`, `groups_hub_page.dart:28`) | Settings row "Shared groups"; join link; onboarding "Join a shared group" | `settings_page.dart:398-413`; `main.dart:187-194` |
| `GroupDetailPage` | Hub row, after create or join | `groups_hub_page.dart:178,232,483` |
| `AppearancePage` | Settings row "Appearance" | `settings_page.dart:462-473` |
| Settings (Assisted Care, no bar) | Gear in the Assisted Care header; pushed as `Scaffold` + back `IconButton` + `SettingsPage` | `assisted_care_home_page.dart:107-130,203-214` |

`SettingsPage` is a tab body, not a route, in the 4-tab shell; it has its own `Scaffold` (`settings_page.dart:287`).

### Modal sheets, dialogs and action sheets (all on the root navigator, above the bar)

| Kind | Items | Evidence |
|---|---|---|
| `showModalBottomSheet` | Event detail, event editor (Events); Next Up stop detail (Home); place editor and group picker (Places); permission recovery (Settings); group invite members; QR scan | `events_page.dart:29-45`, `home_page.dart:77`, `place_editor_sheet.dart:96,464`, `permission_recovery_sheet.dart:47`, `group_invite_members_sheet.dart:26`, `qr_scan_sheet.dart:45` |
| `showCupertinoModalPopup` (action sheet) | Remind me, travel mode, maps app, assisted group (Settings); event editor pickers | `settings_page.dart:81,122,155,183`, `event_editor_sheet.dart:357,461` |
| Dialogs | Delete or leave confirmations, create group, calendar switch confirm | `group_detail_page.dart:48`, `groups_hub_page.dart:127`, `calendar_picker_page.dart:312`, `event_detail_sheet.dart:67`, `place_editor_sheet.dart:46,530` |
| `PopScope` | Place editor (blocks dismiss while dirty) | `place_editor_sheet.dart:592` |

Sheets and dialogs stack above the bar, so a floating bar is covered by a modal scrim as the bar is today (the bar is part of the shell route, not an overlay).

### Onboarding

- 4 steps in local state `_currentStep` (`onboarding_flow.dart:53,79-88`): Welcome, Calendar, Permissions, Maps and mode. Back chevron on steps 2-4; no Skip; no `PopScope` (S-R9). Finish and "Join a shared group" both end at the shell (S-R3).
- No bottom bar during onboarding; step progress is `Step N of 4` plus 4 pills (`onboarding_flow.dart:126-160`).
- "Replay onboarding" (Settings > Support) sets `hasOnboarded` false, which swaps the whole `home:` and discards shell state (S-R1, `settings_page.dart:483-488`).
- Completion lands on tab 0 (new `AppShell`, `_currentIndex = 0`).

## 2. Programmatic navigation that must keep working

| # | Trigger | What happens today | Evidence |
|---|---|---|---|
| P1 | Reminder tap (cold start payload or warm tap) | `_openEventFromReminder(eventId)`: no-op when `assistedCareEnabled && !showPageBar`; else switch to tab 1 and set `pendingEventIdProvider`. `EventsPage` opens `EventDetailSheet` once the event is in the list; if absent it refreshes once, then drops the request | `app_shell.dart:55-58,83-90`; `events_page.dart:85-109`; `pending_event_provider.dart:6` |
| P2 | Universal link `https://fenna.tech/join/<CODE>`, Android App Link, legacy `navigatemyday://join/<CODE>` | Stores code in `pendingJoinCodeProvider`; after first frame: if not onboarded, completes onboarding and pushes hub; else `popUntil` an open `/groups` route or the first route, then pushes `GroupsHubPage` if none is on top. Hub prefills the code, never auto-joins | `main.dart:98-105,152-194`; `groups_hub_page.dart:53-69`; `deep_link_providers.dart:13`; `docs/integrations/universal-links.md` |
| P3 | Onboarding "Join a shared group" | `completeOnboarding()` then pushes hub after the next frame (double tap guarded) | `main.dart:198-207`; `onboarding_flow.dart:93-97` |
| P4 | Next Up empty state buttons | "View Events" calls `onSwitchTab(1)`, "Saved Places" `onSwitchTab(2)` | `home_page.dart:297-299,357,370` |
| P5 | Settings rows | Push calendar picker, Groups hub, Appearance (above); action sheets for Remind me, travel mode, maps app, assisted group | `settings_page.dart:382-473` |
| P6 | Assisted Care gear | Push Settings (above) | `assisted_care_home_page.dart:107-130` |
| P7 | Permission "Allow" / "Fix" in Events | Opens `PermissionRecoverySheet` | `events_page.dart:47-77` |

Facts a new model must account for:
- P1 requires a way to show **Events** by id from outside any tab. It is a no-op today in the no-bar Assisted Care mode (`app_shell.dart:86-87`), so a notification tap there does nothing. That gap exists today.
- P1 and P2 do not pop already pushed routes before acting (only P2 pops to `/groups`). A reminder tapped while, say, Appearance is open switches the shell tab behind it; the detail sheet is a root-navigator sheet, so it still appears above (inferred from `showModalBottomSheet` using the root navigator; not verified on device).
- P2 uses the route name `/groups` (`GroupsHubPage.routeName`) to avoid stacking duplicates (`main.dart:177-183`); `settings_page.dart:405-411` names the route too. Any new model that opens the hub must keep the name or an equivalent single-instance guarantee.
- P2 must work from a cold start before the shell exists (`main.dart:159-166`: pending code plus a post-frame callback; onboarding case handled separately).
- Not present (do not design as if it were): widget tap deep link `navigatemyday://navigate?event=<id>` (`docs/legacy-inventory.md` "Planned, not built"; `docs/design/home/spec.md:172`).

## 3. State kept alive across tab switches

| State | Where | Preserved by | What a non-tab model must keep |
|---|---|---|---|
| Tab widgets and their element state (scroll offsets, Places search text and `PlacesFilter` chip, Events list scroll, Settings scroll) | `IndexedStack` children all built once (`app_shell.dart:114-122`); `places_page.dart:34-35` (widget state) | `IndexedStack` keeps all 4 children mounted. Settings spec S-R24: "scroll position persists while the app runs" | Either keep each section mounted, or accept losing scroll and filter state on leaving a section, or move that state to providers. PRODUCT DECISION |
| `eventsProvider` (events, group events, ETAs, travel overrides, "now" R28) | `ref.listenManual(eventsProvider, ...)` in `AppShell.initState` (`app_shell.dart:45`); provider is `AutoDisposeNotifier` (`events_provider.dart:77`) | The shell's listener, not the Events tab. Needed in no-bar Assisted Care where Events is not built (comment at `:42-44`) | Keep the shell-level listener; reminder sync (`reminder_coordinator.dart:37`) and Siri sync depend on events being live regardless of which section is shown |
| Reminder coordinator | Started in `AppShell` post-frame, stopped in dispose (`app_shell.dart:46,50-73`) | Shell lifetime | A new shell must start it once, and handle the launch payload (P1) |
| `NowRefresher`, `HomeRefresher` | Wrap the shell so "now" stays current on every tab (`app_shell.dart:101-102`) | Shell | Keep above all sections |
| `pendingEventIdProvider` | `StateProvider`, consumed by a mounted `EventsPage` listener (`events_page.dart:95-109`) | Needs a mounted `EventsPage` | If Events is not mounted until opened, the consumer must exist when the id is set (or the id must survive until Events mounts: it is not auto-cleared today until consumed or after one refresh) |
| `groupsNotifierProvider` (keep-alive), `savedPlacesProvider`, `homeStopsProvider`, settings | Riverpod providers | Providers, independent of the tab widgets | Nothing extra |
| Selected tab index | `_currentIndex`, not persisted | Shell state | Last-visited section is not restored after cold start today (always Next Up) |
| Open modal state | Sheets own their state | Root navigator | Nothing: sheets are not tied to tab state |

Replay or completing onboarding discards the shell and everything above (S-R1).

## 4. Siri and CarPlay

Neither depends on in-app navigation.
- App Intents "Next stop in My Day" / "Go to <place> with My Day": `openAppWhenRun = false`; result is `OpenURLIntent` of a prebuilt maps URL (`ios/Runner/AppIntents/NextStopIntent.swift:10,20`, `GoToPlaceIntent.swift:10,33`). They read the snapshot from `UserDefaults` `nmd.siri.snapshot` (`docs/integrations/siri.md`).
- CarPlay: `CPListTemplate` scene reads the same snapshot and opens URLs with the scene (`ios/Runner/CarPlay/CarPlaySceneDelegate.swift:92-112`).
- They do not open Flutter routes or switch tabs. The only coupling is data: stops and places follow Assisted Care mode (`siri.md` "Source rule"), driven by `assistedCareEnabled`, not by `showPageBar`. A navigation redesign that keeps that setting needs no Siri or CarPlay change.
- Background refresh (`docs/integrations/background-refresh.md`) is also navigation-independent.

## 5. Platform constraints

| Topic | Fact | Evidence |
|---|---|---|
| Platforms | iPhone only (`TARGETED_DEVICE_FAMILY = 1`), portrait and landscape left/right; Android also shipped. No `LayoutBuilder`/adaptive layout; landscape unspecified | `docs/app-map.md` Platform differences; `Info.plist` |
| Bottom safe area | Bar uses `SafeArea(top: false)` inside `bottomNavigationBar`, so the home indicator inset (iOS 34 pt in Figma frames, `docs/design/current-state/flow.md:94`) is added under the bar's content. Tab bodies use their own top `SafeArea` (`events_page.dart:153`, `home_page.dart:85,215`, `places_page.dart:154`, `settings_page.dart:289`), and no body pads for the bar because `Scaffold` shrinks the body to above the bar | `app_shell.dart:142` |
| Floating bar implication | A detached bar no longer reduces the body height automatically (`Scaffold.bottomNavigationBar` does). Every scrolling body needs bottom padding for the bar plus the inset, or content hides behind it. Floating action areas that exist today: Places and Events "+" are in-body buttons (not FABs; no `floatingActionButton` in `lib/features`), snackbars use `SnackBarBehavior.floating` (`assisted_care_home_page.dart:71`) and would collide with a floating bar | Grep of `lib/features` |
| Text scaling | M15 made the bar grow: `ConstrainedBox(minHeight: 52)` + `IntrinsicHeight`, label `maxLines: 1` with ellipsis at 10 pt fixed `fontSize` (not scaled by a token). Assisted Care switches its Quick Places to one column above 1.3 text scale (`assisted_care_home_page.dart:33-34,162-163`); place editor stacks above its own threshold (`place_editor_sheet.dart:946`) | `app_shell.dart:144-146,221-229` |
| Tap targets | 48 x 48 dp minimum (`AGENTS.md`; `AppSizes.minTapTarget = 48`, `app_sizes.dart:4`). Known gaps: Onboarding back chevron 44, Assisted Care gear was 44 (AC-R37, now 48 in code via `constraints`, `assisted_care_home_page.dart:209-212`) | |
| Screen readers | Tab items are `InkResponse` + icon + `Text` with no `Semantics(selected:, button:)` and no tab index/count hint (`app_shell.dart:206-233`), so VoiceOver/TalkBack announce neither "tab", nor "selected", nor "1 of 4" today. This is an existing a11y gap the redesign should close; icon-only items need explicit labels | |
| Android back | Root `Navigator` pops pushed routes and sheets first. At the shell root, back leaves the app on every tab (no `PopScope`, no "back to Next Up" rule) and during onboarding (S-R9). `android:launchMode="singleTop"` (`AndroidManifest.xml:24`). No `enableOnBackInvokedCallback` attribute in the manifest, so predictive back is not opted in | `app_shell.dart` has no `PopScope`; manifest grep |
| iOS back | `CupertinoPageRoute` gives edge swipe-back on pushed pages. Any model that uses horizontal swipe between pages competes with it at the left edge | `settings_page.dart:391` |
| Keyboard | `windowSoftInputMode="adjustResize"` (Android). Places search and sheets with text fields: a floating bar must hide or sit above the keyboard (today the bar rides above the body and is pushed up or covered by the resize) | `AndroidManifest.xml:29` |
| Dark mode and contrast | Bar colours come from `AppPalette`; a floating pill needs a surface that stays legible over scrolling content (shadow or stroke tokens: `AppStroke.hairline`, palette `border`/`surface`) | `app_shell.dart:136-141` |
| Landscape | Not adaptive. A full-width bar and a pill both have to cope with ~393 pt tall landscape heights | `docs/app-map.md` |

## 6. The open routing decision (constraints only, no recommendation)

CLAUDE.md "Current vs target" Routing row: current `IndexedStack` + imperative `Navigator`; target `go_router`; Decision `TARGET? ask Marcus`. No packages for routing in `pubspec.yaml` (`AGENTS.md` dependency list has no `go_router`). Today deep links are handled by hand in `main.dart` (section 2).

| Navigation family | Implies for routing |
|---|---|
| **Floating bar** (same 4 sections as tabs, detached pill) | Behaves exactly like tabs. Fits the current `IndexedStack` + root `Navigator` unchanged; `onSwitchTab` and `pendingEventIdProvider` keep working. With `go_router` it is a `StatefulShellRoute` (4 branches, each with its own navigator, so pushed pages could keep the bar visible if desired). Layout work is body padding and a bar overlay (section 5), not routing |
| **Hub/home that launches sections** (no persistent bar; Next Up or a launcher is the home, sections are pushed pages with back) | Sections become push routes on the root navigator (today only Settings sub-pages are). The "selected section" concept disappears, so `_currentIndex`, `onSwitchTab(int)` and the `IndexedStack` go away; P4 becomes a push; P1 becomes "push Events (if not on top) then set `pendingEventIdProvider`". Section state is lost on pop unless held in providers (section 3). Works with imperative `Navigator` (name the routes, like `/groups`) or with named `go_router` routes; deep-link re-entrance needs a "pop to home then push" rule like `_showGroupsHub`. Android back naturally returns to the hub; the hub root exits the app. iOS swipe-back works with `CupertinoPageRoute` |
| **Swipe between pages** (pager of the 4 sections, with or without indicator) | A `PageView` replaces `IndexedStack` (children stay mounted with keep-alive or are rebuilt). Index remains an int, so `onSwitchTab` and P1 map to `animateToPage`. No per-section back stack unless sections hold their own navigators. Horizontal gestures conflict with iOS edge swipe-back on pushed pages (only if sections are routes), with horizontally scrollable content (none today in lists; Places filter chips scroll horizontally, check `places_page.dart`) and with TalkBack/VoiceOver swipe navigation. Android back does not step through pages unless a rule is added (`PopScope`). Needs an explicit page indicator or label for discoverability and a11y |
| **Menu or sheet** (a button opens a sheet/popover listing sections; or a command-style launcher) | Sheet is a modal route on the root navigator (like existing sheets), so it dismisses with the back gesture and scrim. Choosing an item then switches the body (`IndexedStack`, if one section is shown at a time) or pushes a route. Same P1/P2/P4 mapping as the matching body model. Menu trigger must be reachable at 48 dp and stay visible while scrolling; a sheet adds one tap per switch |
| Any of the above with `go_router` | Brings URL/route table, redirect for `hasOnboarded` (replacing the `home:` switch at `main.dart:227-229`), and builder-level deep links for `https://fenna.tech/join/<CODE>` (replacing the `app_links` listener and `_showGroupsHub`). `FlutterDeepLinkingEnabled` is deliberately off (`universal-links.md` section 6) and must stay consistent with that choice. Riverpod already owns state, so router state would be added beside it |
| Any of the above without a router | Keep root `MaterialApp(home:)`; the shell owns whatever replaces `_currentIndex`; deep-link code in `main.dart` stays |

Not decided by the code: whether Settings stays a top-level section, and whether Assisted Care's gear pattern (push Settings) generalises. See PRODUCT DECISION list in section 8.

## 7. Assisted Care no-bar mode (precedent)

What it shows (`assisted_care_home_page.dart:150-257`; Figma `78:417`; spec `docs/design/assisted-care/spec.md` AC-R1 to AC-R3):
- A single scroll page in `SafeArea`: date line, heading "Your next stop" (header semantics), hero card with a directions button, optional "Later today" card (`settings.showLaterToday`), "Places" grid (Quick Places, one column above 1.3 text scale), pull to refresh.
- One chrome control: the gear `IconButton` at the top right of the header, 48 x 48, tooltip `assistedCareSettingsTooltip`.
- No bottom bar; Events, Places and Settings tabs are not built, so nothing in them runs. Groups sync for Assisted Care runs once per launch from the page itself (`assisted_care_home_page.dart:53-58`, AC-R27).

How the user leaves:
- Gear pushes `SettingsPage` in a `CupertinoPageRoute` with a 48 dp back chevron (tooltip `assistedCareBackTooltip`) (`:107-130`). From Settings the user can reach calendar picker, Groups hub, Appearance, and turn Assisted Care off or turn the page bar on. That is the **only** way out (AC-R3); Events and Places are unreachable in this mode.
- Reminder taps do nothing in this mode (P1 no-op, `app_shell.dart:86-87`). Join links still open the hub through the root navigator (P2).
- Android back on this screen exits the app; on the pushed Settings it returns.

Precedent value: an existing, shipped "no bar, one hub screen, a single settings door, sections reached by push" pattern, with its own gaps (Events and Places unreachable; reminder tap is a no-op; gear is the only door).

## 8. Must-haves for any option

1. **NC-1 Four destinations stay reachable in normal mode:** Next Up (index 0), Events (1), Places (2), Settings (3), with the same labels (`navTabNextUp`, `navTabEvents`, `placesTitle`, `settingsTitle`), reachable in at most the cost of a tab tap today (one tap, or the equivalent single gesture). A no-bar option must say how each is reached, including from every screen.
2. **NC-2 Leave-by reminder tap works:** from cold start and while running, any state, the user lands on the Event detail for that id (P1: `pendingEventIdProvider`, `app_shell.dart:83-90`, `events_page.dart:85-109`). A no-bar option must also decide what this does in Assisted Care no-bar mode (today a silent no-op).
3. **NC-3 Join links work from anywhere:** `https://fenna.tech/join/<CODE>` and `navigatemyday://join/<CODE>` open the Groups hub with the code prefilled, never auto-joining, never stacking a second hub, also on cold start and during onboarding (P2, P3; `main.dart:152-207`).
4. **NC-4 Onboarding is unchanged:** 4 steps, no navigation bar, "Join a shared group" completes it and opens the hub; Finish lands on Next Up (S-R3, S-R8, S-R9).
5. **NC-5 Next Up empty state links:** "View Events" and "Saved Places" still lead to Events and Places (P4, `home_page.dart:357,370`).
6. **NC-6 Settings sub-pages stay pushes with back:** calendar picker, Groups hub (and detail), Appearance; plus the Settings action sheets; all keep iOS swipe-back and Android back behaviour (P5).
7. **NC-7 Assisted Care:** both modes survive. The no-bar mode keeps its gear to Settings and its way to turn Assisted Care off (AC-R1, AC-R3); the page-bar-on mode keeps tab 0 as `AssistedCareHomePage`. `showPageBar` ("Show page bar") must still do something coherent under the new model, or the option must state its replacement (PRODUCT DECISION if dropped).
8. **NC-8 State that must outlive navigation:** `eventsProvider` listener, reminder coordinator, `NowRefresher`/`HomeRefresher` stay mounted at shell level independent of which section is visible; any unmounted section must not lose "now", events or the reminder sync (section 3).
9. **NC-9 Section state policy is explicit:** each option states whether Events/Places/Settings keep scroll position, Places search and filter chip while hidden (today: yes, `IndexedStack`).
10. **NC-10 Text scaling:** the navigation control grows with text, never clips or truncates labels to unreadable (M15; today `minHeight 52` + `IntrinsicHeight`, 1-line ellipsis label), and every body stays scrollable above it. Show it at default and at large text (>= 1.3).
11. **NC-11 Targets and semantics:** every control is at least 48 x 48 dp (`AppSizes.minTapTarget`), has a text label (tooltip or `Semantics`), and exposes selected state and position for VoiceOver/TalkBack (today missing, section 5). Any gesture-only path (swipe, long press) needs a visible, non-gesture equivalent.
12. **NC-12 Safe areas and obstruction:** nothing sits under the iOS home indicator or the Android gesture bar; a floating or overlaid control never covers the last list row, an inline "+" button, a snackbar, or the keyboard, and Scaffold-level body padding is part of the spec (section 5).
13. **NC-13 Back behavior:** define Android back and iOS swipe-back for every state (section, pushed page, sheet, hub root, onboarding). Predictive back is not enabled today; a new option must not rely on it.
14. **NC-14 Modals stay above navigation:** sheets, action sheets and dialogs cover the bar (or the hub) with their scrim as they do today (section 1, modals).
15. **NC-15 Tokens only:** colours from `AppPalette`, spacing from `AppSpacing`, radius `AppRadius`, sizes `AppSizes`, strokes `AppStroke`, motion `AppMotion`; strings from `lib/l10n/app_en.arb` (no hard-coded labels, `app_shell.dart:98-122` is already migrated per code, see `navTab*` keys). Dark mode as well as light.
16. **NC-16 No data-layer change:** Siri, CarPlay and background refresh need nothing from navigation (section 4); the redesign must not require new endpoints, providers or settings migrations beyond the PRODUCT DECISIONs below.

### Open items (PRODUCT DECISION, for Marcus)

- PRODUCT DECISION: routing target (`IndexedStack` + `Navigator` vs `go_router`) per option (section 6).
- PRODUCT DECISION: keep "Show page bar" as a setting, repurpose it, or drop it (copy mismatch noted in section 1, NC-7).
- PRODUCT DECISION: reminder tap in Assisted Care no-bar mode: keep as a no-op, open a read-only detail, or switch to the page-bar layout.
- PRODUCT DECISION: whether Events and Places stay reachable in Assisted Care no-bar mode.
- PRODUCT DECISION: whether the selected section is restored after a cold start.
- PRODUCT DECISION: whether the new control stays visible on pushed pages (Groups hub, Appearance) or is hidden as today.
