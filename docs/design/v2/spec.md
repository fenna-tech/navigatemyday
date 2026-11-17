# v2 behavior and layout spec

Build contract for R1 to R10 (`docs/tasks.md`). Written by `ui-layout-engineer` for R0-2, 2026-11-16, branch `feature/redesign-specs`.

Inputs, in priority order: the "Decided" blocks in `docs/tasks.md` (v2 review answers and the R0 feasibility decisions, including go_router `StatefulShellRoute`); `docs/design/v2/feasibility.md` (C-1..C-15, PD-1..PD-13, M-1..M-11, A-1..A-4); the Figma page `v2` (`114:2`) with `docs/design/v2/flow.md` and `brief.md`; `docs/design/redesign/context.md` (NC-1..NC-16) and `tokens.md`; the six feature specs under `docs/design/{home,events,places,settings,groups,assisted-care}/spec.md`. The feature specs stay as they are. This file says, per area, which old rules are kept, changed or dropped.

Frames are linked by node id; every id below is a link to `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>`. Visuals are not re-described: the frame is the visual source. This spec fixes structure, grouping, reading order, tokens, states and behavior. Reference frame is an iPhone 393 x 852.

Rule format: `| ID | Rule (edge cases inline) | Source | Testable how | Status |`. `DECIDED` rules are built; a `PRODUCT DECISION` rule would be listed in Open items and its tests written as `skip:` (none open now). Rule ids: `V-GLB`, `V-NAV`, `V-HOME`, `V-PL`, `V-EV`, `V-SET`, `V-GR`, `V-ONB`, `V-DIR`, `V-SYS`, `V-AC`. Tests are named `V-HOME-3: <rule>` in `test/features/<area>/<area>_v2_rules_test.dart` (shell and global: `test/app/`).

Source column abbreviations: `frame <id>`; `D:<n>` = decision from `docs/tasks.md` (D:review = v2 review answers, D:R0 = R0 feasibility decisions); `PD-n`, `C-n`, `M-n`, `A-n` = `feasibility.md`; `H-R`, `R`, `P-R`, `S-R`, `G-R`, `AC-R` = old feature spec rule; `NC-n` = `redesign/context.md`; `a11y SC<n>` / `A11Y-...` / `VETO-n` / `D:PD-A1` / `D:PD-A2` = `docs/design/v2/a11y.md` and Marcus's decisions on it; `brief` = `v2/brief.md`; `design` = this spec's layout decision (no prior source).

## Contents

1. Global (grid, tokens, type, motion, large text, dark, schemes)
2. Navigation with go_router (V-NAV): route table, back, preservation, pill visibility, auto-hide
3. Home (V-HOME)
4. Places (V-PL)
5. Events (V-EV)
6. Settings (V-SET)
7. Groups (V-GR)
8. Onboarding (V-ONB)
9. Start directions (V-DIR)
10. System states (V-SYS)
11. Assisted Care (V-AC)
12. Component mapping
13. FIGMA CHANGE list for R0-4
14. Open items

---

## 1. Global

### 1.1 Layout grid, safe areas, content padding

- Reference width 393 dp. Content column = screen width minus `AppSpacing.lg` (16) on each side (361 at 393). Sheets use `AppSpacing.xl` (20) inner padding. Under 320 dp the margins stay 16.
- The status bar (59) and home indicator (34) in the frames are device chrome: use `SafeArea`/`MediaQuery.padding`, never the numbers. Backgrounds and the pill's scroll content bleed to the screen edges; controls and text stay inside margins and safe areas.
- Branch roots (Places, Home, Events) are scrollables with `bottomPadding = NavPillClearance` (V-NAV-14). Pushed pages (Settings tree, Groups) have no pill, so bottom padding = `AppSpacing.xxl` + safe area.
- Wide screens and landscape: content column is capped at 640 dp, centered; the pill stays centered with its own width. Landscape is not designed separately; it must scroll, never clip.
- Two-column or side-by-side arrangements at 1.0 text (Cancel|Save, Edit|Delete, theme cards) collapse to one column when text scale is >= 1.3 or the label no longer fits (see 1.5).
- Hierarchy rule used everywhere: space groups first (gap between groups >= 2x the gap inside a group: rows 8, groups 16 to 24), cards second, divider lines last. One primary action per view (filled `btn` primary); secondary actions are `secondary`/`text` kinds.

### 1.2 Tokens (names from `lib/theme/`; no literals in widgets)

| Use | Token | Value |
|---|---|---|
| Spacing scale | `AppSpacing.xxs/xs/sm/md/lg/xl/xxl/xxxl/huge` | 2/4/8/12/16/20/24/32/48. Used: 4 icon-to-text, 8 between rows, 12 inside cards, 16 margin and group gap, 20 sheet padding, 24 group gap on settings, 32 around hero blocks |
| Radius | `AppRadius.xs/sm/md/lg/xl/pill` | 4/8/12/16/20/999. Card, row, field = `lg`; chip, small button = `md`; pill, nav, avatar = `pill` |
| Stroke | `AppStroke.hairline` / `selected` | 1 / 2 (selected theme card, selected radio, focus ring) |
| Sizes | `AppSizes.minTapTarget` | 48 |
| Motion | `AppMotion.fast` | 150 ms |
| Palette | `AppPalette` (35 roles) plus `navSurface`, `navShadow` | `docs/design/redesign/tokens.md` |
| Icons | `AppIcons` (R2-1), Phosphor regular, fill for selected or active | one icon family |

NEW TOKEN (for `color-designer` / PM; values read from the v2 frames; R1-3 confirms each against the component with `get_design_context`):

| New token | Value | Why |
|---|---|---|
| `AppRadius.xxl` | 24 | hero card, large cards (Figma 22 and 24) |
| `AppRadius.sheet` | 28 | top radius of sheets (Figma 28). Figma radii 10, 14, 22 and 40 snap to `md`, `lg`, `xxl`, `pill` (ties round up) |
| `AppSizes.navPillHeight` / `navPillWidth` / `navPillItemWidth` / `navPillBottomGap` | 68 / 296 / 92 / 8 | pill geometry (frame [`123:71`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-71)); replaces the legacy `navBar*` constants |
| `AppSizes.buttonHeight` | 52 | `btn` (min height; grows with text) |
| `AppSizes.rowSetting` / `rowPlace` / `rowEvent` / `chipPlace` | 56 / 74 / 76 / 44 | row minimum heights (grow with text); `chipPlace` is the visual height of a place pill, hit area stays 48 |
| `AppSizes.fieldHeight` | 52 input (75 with label) | `field` |
| `AppSizes.iconCell` | 52 high, 4 per row | icon picker cell |
| `AppSizes.grabber` | 36 x 5 | sheet grabber |
| `AppSizes.avatar` | 36 / 40 | `avatar/initial` |
| `AppSizes.qr` | 170 | invite QR |
| `AppTextStyles.largeTitle` | 34 / bold | `nav/large-title` ("Settings", "Places", "Events") |
| `AppTextStyles.sectionLabel` | 13 / 600 / uppercase / +6 % tracking / `mutedForeground` | Figma text style `text/section-label` |
| `AppTextStyles.display` / `headline` | 30-32 bold (date on Home, "Leave by 9:27") | the two display sizes in the frames; R1-3 assigns 30 vs 32 per use |
| `AppTextStyles.rowTitle` | 17 semibold | row titles (17 in frames; existing slots are 16 and 18) |
| `AppMotion.medium` / `slow` | 200 ms / 300 ms | pill fade, overlay dissolve / sheet present, icon cross-fade |
| `AppMotion.standard` | `Cubic(0.2, 0, 0, 1)` | the curve for every transition below; `Curves.easeOut` for exits |
| `AppMotion.pillIdle` / `toast` / `toastAction` / `undoWindow` / `splash` / `stagger` | 5 s / 3 s / 5 s / 5 s / 1.5 s / 100 ms | timers and stagger (1.5 s, 3 s, 5 s are the prototype timers) |
| `AppMotion.pressScale` | 0.96 | pressed button scale |

Type roles used (existing slots plus the NEW ones): large title 34, display 30-32, sheet and hero title 20-22, row title 17, body 16, subtitle 15, caption 14, section label 13, nav label and badge 12. Weights as in the frames. Numbers that must align (times, ETAs, codes) use `AppTextStyles.tabular`.

### 1.3 Motion

| Where | Motion | Duration / curve | Reduce Motion |
|---|---|---|---|
| Press on buttons, pills, pin button | scale to 0.96, never on a disabled control | `fast` (150 ms), `easeOut` | no scale; the pressed color change stays |
| Toggle, chip, segmented, radio, checkbox, theme card, tab selection | color and icon swap, instant or <= `fast` | `fast` | same (no movement involved) |
| Pill fade out / in (auto-hide) | opacity only, no translation | `medium` (200 ms), `standard` | instant (V-NAV-10) |
| Sheets (all `sheet/*`) | slide up; exit slide down | present `slow` (300 ms) `standard`; exit `fast` | cross-fade (opacity) `fast`, no slide |
| Scrim | opacity 0 to 0.54 (`color/alpha/scrim-54`) | with the sheet | same |
| Overlay swaps (sheet to hand-off screen, toast to toast) | dissolve | `medium` | same |
| Toast and banner appear | opacity + 12 dp rise (toast); banner height expands | `medium` in, `fast` out | opacity only |
| Onboarding step content | opacity + 12 dp rise, staggered 100 ms per block (title, text, cards, actions) | `slow` in, instant out (back) | opacity only |
| Theme scheme or mode switch | no color animation: set `themeAnimationDuration` to zero for the change | 0 | same |
| Skeletons | static, no shimmer | | |
| Page push / pop | platform default (`CupertinoPageRoute` on iOS, Material on Android) | | platform default |

High-frequency interactions (tab switch, chip, toggle, row press) respond at once or within `fast`. Expressive motion is limited to sheets, onboarding steps and the pill. Every animated change also has a static cue (color, icon, label): a selected tab changes icon fill and capsule, a banner has icon and text.

### 1.4 The four schemes and dark mode

- Schemes: Earth (default), Forest, Coast, Dusk, each light and dark (`tokens.md`); mode System / Light / Dark. The scheme is persisted (`colorScheme`, M-5); an unknown stored name reads as Earth. `AppTheme.light` and `.dark` stay as the Earth defaults; `AppTheme.of(scheme, brightness)` is added.
- Dark `primaryFill` is a light accent with a dark label: every filled surface paints its content with `primaryForeground`, never `onAccent` or `Colors.white` (C-13; fix the five widgets listed in T4 in R1). Hero in Earth dark is the light-peach card with dark text (frame [`123:377`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-377)).
- Pressed overlay: light = `scrim` at 10 %, dark = `onAccent` at 12 % (`tokens.md` section 5).
- Only Home has a dark frame. Other screens in dark are derived from tokens: golden tests in R2-3 and per-area R-tasks cover light and dark for each screen state in section "States".
- Status is never color alone: banners, toasts, role chips, calendar state and validation always have an icon and text.

### 1.5 Large text (1.3x and above), 200 %, long strings, RTL

- Every screen is tested at text scale 1.0, 1.3 and 2.0 on a 320 x 640 dp surface: no overflow, no clipped or hidden action, vertical scrolling available everywhere, no fixed heights on text containers (use `minHeight`).
- At >= 1.3: rows wrap to 2 lines (title) and 3 (subtitle) before ellipsizing; trailing values in settings rows move under the title; two-button rows stack (primary on top); `segmented/3` and `segmented/4` become vertical radio rows when any label would not fit on one line (checked with the real text, not a fixed 1.5 threshold); the icon grid stays 4 columns (icons only); the Home pinned row stays one scrolling row up to 1.99x and wraps into rows at 2.0, place pill labels (not the nav pill) wrap to two lines from 1.3; the nav pill keeps one-line labels and grows (V-NAV-15).
- Home at 1.3x (frame [`123:275`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-275)): date wraps, hero text wraps, the Directions button grows; Oak Clinic pill is off-screen and reachable by scroll.
- Large titles (`LargeTitleBar`, 34 pt) wrap by character rather than clip and the bar has a `minHeight`, not a fixed height (a11y SC22).
- Pinned action bars (onboarding, Groups hub, sheet buttons) scroll with the content when they would take more than a third of the viewport (2.0 on 320 x 640, or landscape; a11y SC17).
- Truncated values the user needs (address, event title, group name) wrap up to the limits above; if still cut, tapping opens the detail (rows) or the full text is the accessible label.
- Translated strings grow 40 % and one-word buttons more: buttons use `minWidth`, never a fixed width; labels have no `maxLines: 1` except pill labels (V-NAV-15) and tabular values.
- RTL: layouts use `EdgeInsetsDirectional`, `AlignmentDirectional`, start/end. The pill order mirrors (Places at the leading edge), back chevrons and row chevrons mirror, the gear moves to the leading edge. Not mirrored: map pin, gear, clock, QR, flashlight, the Directions arrow, the check mark, logos. English only ships today, but widget tests pump `Directionality.rtl`.

### 1.6 Global rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-GLB-1 | Four schemes x light and dark exist; default Earth; mode System/Light/Dark; the chosen scheme applies app-wide at once and is persisted; an unknown stored scheme name reads as Earth | D1, M-5, T3 | unit: palette per scheme equals `tokens.md` hex; settings round trip; unknown name gives Earth | DECIDED |
| V-GLB-2 | Changing scheme or mode does not animate colors (`themeAnimationDuration` zero for that change) | better-ui | widget: pump after switch, no intermediate frame color | DECIDED |
| V-GLB-3 | Widgets built for v2 use tokens only: no `Color(0x`, `Colors.` (except `Colors.transparent`), literal `EdgeInsets`, `BorderRadius.circular(<literal>)`, no hard-coded user strings | AGENTS.md | grep test over `lib/ui` and v2 feature files | DECIDED |
| V-GLB-4 | Text and icons on a `primaryFill`, `error` or `warning` fill use `primaryForeground` / `errorForeground` / `onAccent` as listed in `tokens.md`; contrast of every label on its fill is >= 4.5:1 (icons 3:1) in all 8 palettes | C-13, tokens.md | unit: contrast per palette and widget pair | DECIDED |
| V-GLB-5 | Every interactive control has a hit area >= 48 x 48 dp (visual may be 44 inside a 48 hit area) The hit area is built into the widget (`ConstrainedBox(minWidth, minHeight: 48)` around the `InkResponse`), so it is part of the component and not of the call site: `AppChip` (lead-time chips), `DateTimeChip`, `PlacePill`, `AddPinPill`, `AppSwitch` and the coach mark "Got it" button carry it. Hit areas never overlap and independent targets keep >= 8 dp between visuals | AGENTS.md, brief, a11y SC13, A11Y-GLB-6 | widget: `meetsGuideline(androidTapTargetGuideline)` on every screen state | DECIDED |
| V-GLB-6 | Each screen state renders without overflow at scale 1.0, 1.3 and 2.0 on 320 x 640 | brief, 1.5 | widget matrix over screens x states | DECIDED |
| V-GLB-7 | Each screen renders without overflow under `Directionality.rtl`; directional icons mirror, non-directional do not | better-layout | widget: rtl pump | DECIDED |
| V-GLB-8 | Press scale 0.96 over 150 ms applies to buttons and pills, never to a disabled control, and is off under Reduce Motion | better-ui | widget: scale during press; none when `disableAnimations` | DECIDED |
| V-GLB-9 | With `MediaQuery.disableAnimationsOf` true: no translation, scale or slide; sheets and toasts use an opacity fade; the pill hides and shows instantly | brief, NC | widget: pump with `disableAnimations` | DECIDED |
| V-GLB-10 | Icons use one family (Phosphor): regular by default, fill for selected or active; color comes from the icon theme (one asset per icon); no `CupertinoIcons` remain | brief, I1 | grep test; widget: selected tab uses fill glyph | DECIDED |
| V-GLB-11 | Times and dates follow the 24-hour setting and `intl` (existing rules R5, R11-R14, H-R21) | AGENTS.md | existing tests stay green | DECIDED |
| V-GLB-12 | Content is at most 640 dp wide and centered on wider surfaces | `theme/spec.md` s5 | widget: 900 dp surface | DECIDED |
| V-GLB-13 | Disabled controls and required fields: every required field shows the visible word "Required" in its label line (not in the placeholder, not by color): Events Title, Places Name and Address, Create group Name, Join Invite code. A control that is disabled until valid (Save, Create, Join) exposes `enabled: false` and a `hint` naming the cause, which changes as the cause changes ("Add a title to save"; "Add a name and an address to save", then "Add an address to save"; "Enter the invite code, at least 4 characters"). Loading is not disabled (V-SYS-10) | a11y D-5, SC7 | semantics: `isEnabled` false and the hint text per cause; label contains "Required" | DECIDED |

---
## 2. Navigation with go_router (V-NAV)

Decided (D:R0): `go_router` with `StatefulShellRoute.indexedStack` (dependency approved, adopted in R3). It replaces the `MaterialApp(home:)` switch, the `IndexedStack` shell, `onSwitchTab(int)`, `pendingEventIdProvider` and the manual `_showGroupsHub` stack logic in `lib/main.dart`. `FlutterDeepLinkingEnabled` stays off (`docs/integrations/universal-links.md` s6): `app_links` keeps delivering links, and its handler calls the router. Frames: pill [`121:105`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-105), Home [`123:71`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-71), idle [`123:173`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-173), Places [`123:479`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-479), Events [`123:578`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-578).

### 2.1 Route table

Two navigator keys: `rootKey` (pushed pages, sheets, dialogs, onboarding) and one per branch. Every pushed page and every sheet route uses `parentNavigatorKey: rootKey`, so it covers the shell and its pill completely (NC-14).

| Path | Screen | Branch / navigator | Pill | Notes and deep links |
|---|---|---|---|---|
| `/onboarding` | `OnboardingFlow` (no in-app splash, 6 steps) | root | no | Redirect target while `!hasOnboarded`. Steps are local state, not sub-routes. `?replay=1` (or a replay flag in state) starts at Welcome with no splash and no coach mark |
| `/places` | `PlacesPage` | shell branch 0 | yes | initial index 0 |
| `/home` | `HomePage` (or `AssistedCareHomePage`, V-NAV-22) | shell branch 1 | yes, except AC no-pill | **initial location**; the launch destination on every cold start |
| `/events` | `EventsPage` | shell branch 2 | yes | |
| `/events/:id` | `EventDetailSheet` as a modal page over the Events list | root key, child of branch 2 | no (scrim over it) | **Reminder tap** (normal mode). Cold or warm start, from any state. Unknown id after one refresh: ignored, user stays on `/events` |
| `/home/event/:id` | `EventDetailSheet` over Home / AC Home | root key, child of branch 1 | no | **Reminder tap in AC no-pill mode** (D:R0: "a reminder tap opens the event sheet there") |
| `/home/settings` | `SettingsRoot` | root key, child of `/home` | no | Home gear. Back chevron returns to Home |
| `/home/settings/navigation`, `/reminders`, `/calendars`, `/assisted-care`, `/appearance`, `/about` | the six subpages | root key | no | |
| `/home/settings/calendars/choose` | calendar picker | root key | no | |
| `/home/settings/groups` | `GroupsHubPage` (route `name: 'groups'`) | root key | no | **Join link target**. Single instance by construction: `go` rebuilds the stack, so two hubs never stack |
| `/home/settings/groups/:groupId` | `GroupDetailPage` | root key | no | |
| `/join/:code` | none (redirect) | | | `https://fenna.tech/join/<CODE>`, `navigatemyday://join/<CODE>` and the Android App Link. Stores the code in `pendingJoinCodeProvider` and redirects to `/home/settings/groups`; the hub opens its Join sheet with the code prefilled (V-GR-18). Never auto-joins |

Sheets that are not routes (opened with `showModalBottomSheet` on `rootKey`): place editor, event editor, Starting directions, pick-a-place, create and join group, invite, QR scan, every confirmation sheet, permission recovery. Dialogs and action sheets are gone in v2 except OS prompts.

Because Settings is nested under `/home`, any deep link to `/home/settings/...` yields the stack Home > Settings > page, so back always has somewhere correct to go (join link: hub back goes to Settings, then Home; D:design).

Redirects (single `redirect` using a `refreshListenable` on settings):
1. `!hasOnboarded` and path is not `/onboarding` and not `/join/*`: go to `/onboarding` (a join code is kept in `pendingJoinCodeProvider`).
2. `hasOnboarded` and path is `/onboarding` and not replay: go to `/home`.
3. AC no-pill mode (V-NAV-22) and path starts with `/places` or `/events`: go to `/home` (for `/events/:id`: `/home/event/:id`).
4. `/join/:code`: store code, go to `/home/settings/groups`.

### 2.2 Back behavior

| State | Android back | iOS |
|---|---|---|
| Keyboard open | dismiss keyboard | dismiss keyboard |
| Sheet, dialog or toast action open | dismiss it (= Cancel; a dirty editor shows the discard sheet instead) | scrim tap or swipe down; dirty editor shows the discard sheet |
| Pushed page (Settings tree, Groups, detail) | pop to the previous page | edge swipe-back (`CupertinoPageRoute`) and the 48 dp back chevron |
| `/events` or `/places` root | go to Home (`goBranch(home)`) | no system back; use the pill |
| `/home` root | exit the app (default) | none |
| AC no-pill root | exit the app | none |
| Onboarding step 2-6 | previous step (choices kept) | Back button only (no edge swipe) |
| Onboarding Welcome | exit the app | none |
| Join link arrives while a sheet or pushed page is open | sheets and dialogs are dismissed first, then the stack is rebuilt | same |

Predictive back is not enabled and nothing relies on it (NC-13). No horizontal pager exists, so the iOS edge swipe-back never competes with a section swipe.

### 2.3 Section state preservation

`indexedStack` keeps all three branches mounted: scroll offsets, Places search text, Events list scroll and Home scroll survive branch switches and any pushed page while the app runs. Nothing is persisted across launches, and the last section is not restored (always Home). Settings and Groups are pushed pages and start fresh (their scroll position no longer persists; S-R24 dropped). Shell-level state outlives every branch and every mode (V-NAV-24).

### 2.4 Pill visibility per route

| Location | Pill |
|---|---|
| `/places`, `/home`, `/events` (branch roots) | shown, subject to auto-hide (2.5) |
| Any pushed page (`/home/settings/**`, `/home/event/:id`, `/events/:id`) | not shown (covered; the pill is part of the shell route) |
| Any open sheet, dialog, OS prompt | covered by the scrim |
| Keyboard open | not displayed, timer stopped |
| Onboarding native launch screen | not built (no in-app splash, R9) |
| AC no-pill mode | not built |
| Coach mark visible (first Home after onboarding) | shown and held visible (V-ONB-9) |

### 2.5 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-NAV-1 | The shell has three branches in this order: Places (index 0), Home (1), Events (2). Home is the initial location and the launch destination on every cold start; the last section is not restored | D1, D:R0 routing, C-1 | router test: initial location `/home`; branch order; cold start after visiting Events lands on Home | DECIDED |
| V-NAV-2 | Pill items: Places (map-pin), Home (house), Events (calendar-blank); each has icon and label. Selected item: Fill icon on a `primaryFill` capsule with `primaryForeground`; unselected: Regular icon, `mutedForeground`. Selection follows the current branch | brief, frame [`121:105`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-105) | widget: selected glyph and colors per branch | DECIDED |
| V-NAV-3 | Pill surface is `navSurface` (alpha 0.92) with a 20 dp background blur and `navShadow` (alpha 0.18 light / 0.5 dark, blur 24, y 8); fully rounded (`AppRadius.pill`); detached: centered, `navPillBottomGap` (8) above the bottom safe area, 296 wide at 393 (min of that and screen width minus 32). With high-contrast on, the blur is dropped and `navSurface` is opaque | tokens.md 1, 3.2, NC-12 | widget: geometry at 393 and 320; golden light and dark | DECIDED |
| V-NAV-4 | Each item exposes `Semantics(button, selected)` with label "<Name>, tab <i> of 3" (l10n ICU, i = 1 for Places, 2 Home, 3 Events); the group is a navigation container | NC-11, brief | semantics test: labels, `isSelected`, order | DECIDED |
| V-NAV-5 | Tapping an unselected item switches branch (`goBranch`) with no page transition; tapping the selected item does nothing | design | router test: branch index changes; same item no-op | DECIDED |
| V-NAV-6 | Search text and scroll offset of Places, scroll of Events and Home survive branch switches and any pushed page | NC-9, 2.3 | widget: type in search, go to Events and back, text and offset kept | DECIDED |
| V-NAV-7 | The Home header gear pushes Settings at `/home/settings` (48 dp target, label "Settings"); the Settings root has a 48 dp back chevron to Home; Home scroll is unchanged on return | D1, N2, frame [`145:6242`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=145-6242) | router test; widget: back keeps Home offset | DECIDED |
| V-NAV-8 | Groups is reachable from the Settings "Groups" row and from a join link only; there is no other in-app link and no tab | D1, brief | router test: hub route only via settings or `/join/:code` | DECIDED |
| V-NAV-9 | The pill is shown only on the three branch roots, hidden on every pushed page and while a sheet, dialog or the keyboard is open, and absent in onboarding and AC no-pill mode (2.4) | brief, N4 | widget: pill finder per route, sheet, keyboard | DECIDED |
| V-NAV-10 | Auto-hide: with no user activity for `AppMotion.pillIdle` (5 s) the pill fades out over `AppMotion.medium` (200 ms, opacity only) using `FadeTransition(alwaysIncludeSemantics: true)`. While hidden the pill **stays in the semantics tree with all its nodes and actions and stays keyboard-focusable**; no `ExcludeSemantics`, `Offstage`, `Visibility(maintainSemantics: false)` or `IgnorePointer` wraps it. With Reduce Motion it hides and shows instantly (no fade) | D1, brief, a11y SC1, VETO-1, A11Y-NAV-3 | fakeAsync: visible at 4.9 s, hidden at 5.0 s; opacity ramp; instant under `disableAnimations`; semantics: after 5 s the pill nodes exist and have `SemanticsAction.tap`; grep: no `IgnorePointer` or unguarded `Opacity` in `lib/ui/nav_pill*` | DECIDED |
| V-NAV-11 | Restore triggers (each makes the pill visible **before** the action runs): any pointer down anywhere in the shell (including scroll and drag starts), any key event, keyboard focus entering the pill, semantic focus, tap or `didGainAccessibilityFocus` on a pill node, app resume, return to a branch root. A hidden pill returns in `medium` (instant with Reduce Motion). A semantic tap on a hidden item restores the pill and switches branch. The **same tap still reaches the content**: the activity listener is a translucent `Listener` that does not consume the event, and pointer pass-through over a hidden pill uses a small custom render object whose `hitTest` returns false while hidden (not `IgnorePointer`, which also strips semantic actions) | D1, N3, a11y SC1, VETO-1, A11Y-NAV-4, A11Y-NAV-5 | widget: tap a row while hidden: row's `onTap` fires and pill is visible; tap in the hidden pill's area hits the content below; semantics: `performAction(tap)` on a hidden item restores and switches branch; each trigger restores the pill | DECIDED |
| V-NAV-12 | Auto-hide is off while `MediaQuery.accessibleNavigation` is true and off whenever "Always show navigation" is on (V-NAV-28). The Flutter SDK documents `accessibleNavigation` only for **TalkBack and VoiceOver**; Switch Control, Switch Access, Voice Control, Voice Access and a hardware keyboard are not documented as setting it and are **device checks** (`a11y.md` section 8, items 1 and 2, which gate R3). Those users are covered by V-NAV-10 and V-NAV-11 (the hidden pill stays reachable) and by the toggle. The timer is also stopped while the app is not resumed, while any sheet, dialog or pushed page is above the shell, while the keyboard is open, while a pill item has focus, while the coach mark is shown and while the toast host shows a persistent toast. On return to the shell the pill is visible and the timer restarts | D:spec open items, D1, NC-11, N4, bridge answer, a11y SC2, VETO-1, A11Y-NAV-6 | widget: `accessibleNavigation` true, 30 s, still visible; open sheet at 4 s, close, hidden only after a fresh 5 s; **device check:** VoiceOver, Switch Control, TalkBack, Switch Access on real devices, record whether the pill auto-hides; widget: flag true, 30 s, still visible; each stop condition; device checks 1 and 2 recorded | DECIDED |
| V-NAV-13 | Hiding or showing the pill never changes content layout: the bottom clearance (V-NAV-14) is constant | brief | widget: scroll extent and row positions equal in both states | DECIDED |
| V-NAV-14 | Every branch-root scrollable pads its end by `NavPillClearance` = measured pill height + `AppSizes.navPillBottomGap` + bottom safe inset + `AppSpacing.lg`. Last rows, in-body "+" buttons, banners and toasts are never covered; toasts and banners anchor above this clearance, also while the pill is hidden Focus-reveal: when focus (keyboard, switch or accessibility) moves to a control, the scrollable reveals it above `NavPillClearance` plus the height of a visible toast or banner, through one shared helper (`AppScrollReveal`: `Focus.onFocusChange` and the semantic `showOnScreen` action) used by every branch-root list | NC-10..12, N5, a11y SC3, A11Y-GLB-12 | widget: last row bottom edge above the pill top at 1.0 and 2.0 text; widget: tab to the last visible row, its rect is above the pill top and above a shown toast, at 1.0 and 2.0 | DECIDED |
| V-NAV-15 | The pill grows with text: height is `max(68, content)`, width `min(content, screen width - 32)`, items equal width with minimum `navPillItemWidth` (92) and horizontal item padding 8 (4 when a label measures wider). Labels use `TextScaler.clamp(maxScaleFactor: 2.0)` (the single allowed clamp, so a 3.1x system size cannot overflow 320 dp), one line each, never ellipsized or hidden. At scale 2.0 on 320 dp there is no overflow | NC-10, a11y SC4, A11Y-NAV-9 | widget matrix 1.0/1.3/2.0 at 320 and 393; no ellipsis (`TextPainter.didExceedMaxLines` false), height > 68 at 2.0 | DECIDED |
| V-NAV-16 | Android back follows 2.2: keyboard, then sheet or dialog, then pushed page, then Places/Events to Home, then exit from Home | NC-13, N6 | widget: `PopScope` / `didPopRoute` sequence | DECIDED |
| V-NAV-17 | iOS: pushed pages support edge swipe-back; sheets dismiss by swipe down; there is no horizontal section pager; a dirty editor blocks swipe-down and shows the discard sheet | NC-13 | widget: dirty editor dismissal | DECIDED |
| V-NAV-18 | Reminder tap (cold start payload or warm tap) in normal mode goes to `/events/:id`: pushed pages and sheets above the shell are dismissed first, the Events list is shown, the detail sheet opens. If the event is not in the list after one refresh the request is dropped and the user stays on Events | NC-2, N7, P1 | router test: link from `/home/settings/appearance` ends at `/events/:id`; unknown id ends at `/events` The router test pumps an open bottom sheet and a dialog first and asserts both are gone before the navigation (the handler pops the root navigator to its first route, then calls `go`; `go` alone is not relied on to close them) | DECIDED |
| V-NAV-19 | Join links (`https://fenna.tech/join/<CODE>`, `navigatemyday://join/<CODE>`, App Link) open the Groups hub at `/home/settings/groups` from cold start and from any state, with the code stored for prefill; they never auto-join, never stack a second hub, and dismiss open sheets first. During onboarding the code is kept, onboarding completes, then the hub opens | NC-3, P2, P3 | router test: from `/events`, from onboarding, twice in a row (one hub); fake `GroupsRepository` records no join call The router test pumps an open bottom sheet and a dialog and asserts both are gone (`Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst)` before `go`, as `_showGroupsHub` does today) | DECIDED |
| V-NAV-20 | Redirect gate: `!hasOnboarded` redirects to `/onboarding`; completing onboarding goes to `/home` (or to the hub when started from "Join a shared group", V-ONB-3); Replay onboarding sets the in-memory flag false and redirects to `/onboarding` at Welcome, discarding shell state | S-R1, S-R5, S-R6 | router test per transition | DECIDED |
| V-NAV-21 | Home empty-state buttons "View Events" and "Saved Places" call `goBranch(events)` / `goBranch(places)` | NC-5, P4 | widget: tap, branch index | DECIDED |
| V-NAV-22 | Assisted Care modes. (a) AC off: normal shell. (b) AC on and "Show navigation pill" on: the Home branch root is `AssistedCareHomePage`, the pill is shown and Events and Places stay reachable. (c) AC on and "Show navigation pill" off (default): the Home branch root is `AssistedCareHomePage` only, no pill, `/places` and `/events*` redirect to `/home`, Settings only via the AC gear, reminder tap goes to `/home/event/:id` and opens the event sheet over AC Home | NC-7, D:R0 AC, C-12 | router + widget per mode, incl. reminder tap in (c) | DECIDED |
| V-NAV-23 | The setting "Show page bar" is renamed "Show navigation pill" (stored column and default `false` unchanged, no migration). It lives on the Settings > Assisted Care page and only matters while Assisted Care is on; outside AC the pill is always shown | D:R0 AC, brief | unit: setting key unchanged; widget: row only when AC on | DECIDED |
| V-NAV-24 | Shell-level state is mounted once above all branches and in every mode, including AC no-pill: the `eventsProvider` listener, the reminder coordinator (and its launch payload), `NowRefresher`, `HomeRefresher`. Leaving a branch never stops them | NC-8, N7 | widget: AC no-pill still advances "now"; reminder coordinator started once | DECIDED |
| V-NAV-25 | Sheets, dialogs and OS prompts cover the pill with their scrim; they are not part of the shell route | NC-14 | widget: pill hit test under a sheet fails | DECIDED |
| V-NAV-26 | Reading and focus order on a branch root: header, content (top to bottom), then the pill last; the pill is not the first focus target | NC-11, better-layout | semantics traversal order test | DECIDED |
| V-NAV-27 | A Home or Settings gear tap and a pill tap are never blocked by an active toast; the toast sits above the pill clearance and does not overlap the pill | NC-12 | widget: toast then pill tap | DECIDED |
| V-NAV-28 | Setting "Always show navigation" (Settings > Appearance, default off, persisted `alwaysShowNavigation`): when on, the pill never auto-hides (the timer does not run) **and** Undo, Retry and other action toasts and error toasts stay open until dismissed, each with a 48 dp Dismiss button (the same persistent mode as under `accessibleNavigation`, V-SYS-6). It does not change where the pill is shown (V-NAV-9). Works in every mode where the pill exists (including Assisted Care with the pill on) | D:spec open items, V-NAV-12, D:PD-A1 | widget: toggle on, 30 s, pill visible; off, hides at 5 s; widget: toggle on, 30 s, pill and a Retry toast still present with Dismiss | DECIDED |


### 2.6 States

| State | What the user sees | What the user can do |
|---|---|---|
| Default (loading, empty and error belong to the screen inside the branch) | pill visible at the bottom of each branch root | switch branch |
| Idle | pill faded out after 5 s without activity; content layout unchanged | any tap restores the pill and still acts on the content |
| Accessibility service on | pill always visible, never auto-hides | switch branch |
| Sheet, dialog, pushed page or keyboard open | pill covered or not displayed | the modal's own actions |
| AC no-pill mode | no pill | Settings via the AC gear |
| Large text (>= 1.3) | pill taller and wider (up to screen width minus 32), labels complete | switch branch |
| Dark | `navSurface` and `navShadow` dark values | same |

### 2.7 Old navigation constraints (`docs/design/redesign/context.md`)

| Old | Status | Where |
|---|---|---|
| NC-1 four destinations | changed | three branches plus Settings from the Home gear (V-NAV-1, V-NAV-7); Groups from Settings (V-NAV-8) |
| NC-2 reminder tap | kept | V-NAV-18, V-AC-3 (no-pill no longer a no-op) |
| NC-3 join links | kept | V-NAV-19, V-GR-18 |
| NC-4 onboarding | changed | 6 steps, Join link kept (V-ONB-1..3) |
| NC-5 empty state links | kept | V-NAV-21 |
| NC-6 Settings sub-pages are pushes | kept | V-NAV-7, V-SET-3 |
| NC-7 Assisted Care | changed | V-NAV-22, V-NAV-23 |
| NC-8 shell-level state | kept | V-NAV-24 |
| NC-9 section state policy | kept | V-NAV-6 |
| NC-10 text scaling | kept | V-NAV-14, V-NAV-15 |
| NC-11 targets and semantics | kept | V-NAV-4, V-GLB-5 |
| NC-12 safe areas and obstruction | kept | V-NAV-14, V-SYS-6 |
| NC-13 back behavior | kept | 2.2, V-NAV-16, V-NAV-17 |
| NC-14 modals above navigation | kept | V-NAV-25 |
| NC-15 tokens only | kept | V-GLB-3 |
| NC-16 no data-layer change | changed | v2 adds `colorScheme`, `coachMarkSeen`, place `icon` and `pinOrder`, the `place_pins` table and the Events pending-delete state (all decided) |

---
## 3. Home (V-HOME)

### 3.1 Screens

| Screen | Frame | Hierarchy and reading order | Reuse |
|---|---|---|---|
| Home | [`123:71`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-71) (idle [`123:173`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-173), 1.3x [`123:275`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-275), Earth dark [`123:377`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-377)) | 1 banner (at most one, V-SYS-4) under the header; 2 `home/header` (eyebrow "Today", date, gear 48); 3 pinned places row (`pill/place` x n, `pill/add-pin`); 4 `hero/next-stop`; 5 section label "Later today" (`text/section-label`) and `row/event` x n; 6 bottom clearance | `lib/features/home/home_page.dart` (rewrite), `HomeStop`, `homeStopsProvider`, `lib/features/events/widgets/permission_empty_state.dart`; new `HeroNextStop`, `PlacePill`, `AddPinPill`, `EventRow` (R2-2) |
| Hero states | default [`121:219`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-219), updating [`141:5220`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5220), empty (component variant) | headline, title, metadata, ETA line, Directions | `HeroNextStop` with `state` default / updating / empty |
| Skeleton | [`141:5081`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5081) | header real; pills, hero and two rows as `skeleton` | `AppSkeleton` |
| Banners | offline [`141:5713`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5713), location off [`141:5805`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5805) | `banner` warning, icon + text (+ action) | `AppBanner` |
| Pinned from editor / list | [`133:4387`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4387), [`133:4460`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4460) | Home with a newly pinned pill at the end of the row | |
| Coach mark | [`124:969`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-969) | dark bubble above the pill (V-ONB-9) | `CoachMark` |
| Pick-a-place sheet | no frame (FIGMA CHANGE 12) | grabber, title, list of unpinned saved places (`row/place` without pin button), Cancel | `SheetContainer`, `PlaceRow` |
| Home detail sheet (later-today row) | no frame (FIGMA CHANGE 15) | title, time range, address, mode and ETA, calendar, Directions | `SheetContainer`; old H-R29 |

Spacing: margin 16; header to pills 16; pills to hero 16; hero to section label 16 (group gap >= 2x the 8 between rows); rows 8 apart (`rowEvent` 76 min). Pills 8 apart, 44 visual / 48 hit, row scrolls horizontally and lets the next pill peek >= 16 dp as the hidden-content cue.

### 3.2 States

| State | What the user sees | What the user can do |
|---|---|---|
| Default | header, pills, hero for the next stop, "Later today" rows | gear, pill, "+ Pin", Directions, row |
| Loading (first data, cache empty) | real header; skeleton pills, hero, two rows (static) | gear works; nothing else |
| Hero updating (ETA pending) | hero with "Updating travel time…" and a spinner, headline falls back to "Starts at <time>" | Directions (opens the sheet, ETA shows "…") |
| ETA unavailable (null, not pending) | hero without ETA chip, ETA line and leave-by; headline "Starts at <time>" | Directions |
| Empty (no stops today) | hero `empty` ("You're all clear for today", body, View Events, Saved Places); pills row stays; no "Later today" | the two buttons, pills, "+ Pin" |
| No pins | pills row shows only "+ Pin" | "+ Pin" |
| Calendar permission not full | `PermissionEmptyState` instead of hero and list; pills row stays | Allow / Fix (recovery sheet) |
| Offline | warning banner under the header (no action); data shown from cache | everything; banner clears after a successful refresh |
| Location off | warning banner with "Open settings" (OS settings) | open OS settings; ETAs stay unknown until allowed |
| Error | none specific: a failed ETA is "unavailable"; a failed sync is the offline or sync-failed banner on Events | |
| Large text (>= 1.3) | wrapped header and hero text, taller Directions button, taller pills, rows grow | same; nothing clipped |
| Dark | Earth dark per frame [`123:377`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-377); other schemes from tokens | same |
| Idle (pill hidden) | same content, pill faded | any tap restores the pill and acts |

### 3.3 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-HOME-1 | Reading order is: banner, header, pinned row, hero, "Later today" label, rows. The date is a heading; "Later today" is a heading | brief, 3.1 | semantics traversal | DECIDED |
| V-HOME-2 | Header: eyebrow "Today" and the date (`EEEE, MMM d`, locale, from `currentNowProvider`); the gear is a 48 x 48 button labelled "Settings" at the trailing edge and pushes `/home/settings`. The date follows midnight rollover | frame [`121:114`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-114), H-R12, V-NAV-7 | widget with `FixedClock`; midnight tick | DECIDED |
| V-HOME-3 | Pinned row: pins in `pinOrder` ascending (ties by name), each pill = icon + name (icon from the place `icon`, default map pin), 44 visual / 48 hit, horizontally scrollable with the next pill peeking; the trailing "+ Pin" pill is last. Tapping a pill opens the Starting directions sheet for that place (V-DIR) At text scale >= 1.3 the pill label wraps to two lines; at scale 2.0 the row wraps into rows so every pill, "+ Pin" included, is visible without scrolling | brief, M-2, H12, a11y SC15 | widget: order, peek, tap opens sheet with that place | DECIDED |
| V-HOME-4 | The row is derived from `pinnedPlacesProvider` over private places and pinned shared places (one `pinOrder` sequence, V-PL-5); a pinned shared place whose group is left or whose place is deleted disappears from the row at once. A legacy place with a blank address is not shown (P-R16) | D:R0 Places, PD-2, P-R16 | provider test: group tombstone removes pill | DECIDED |
| V-HOME-5 | "+ Pin" opens the pick-a-place sheet listing saved places that are not pinned (private and shared, A to Z), each row = icon, name, address; tapping one pins it at the end of the row (`pinOrder` max + 1), closes the sheet and shows the success toast "Pinned to Home". With zero pins the row is only "+ Pin". When there is nothing to pin (no unpinned saved places) the sheet shows a short empty message ("Nothing left to pin" with the line "Add a place to pin it to Home.") and an "Add a place" button that closes the sheet, goes to Places (`goBranch(places)`) and opens the add editor | D:R0 Places, PD-10, D:spec open items | widget: pick, row gains the pill, toast; zero-pin row; empty sheet and its button opens the add editor | DECIDED |
| V-HOME-6 | Hero (default): overline `NEXT STOP · <MODE>` (effective mode of the first stop, H-R14); ETA chip (mode icon + `<n> min`, fill `scrim` at alpha 0.20 in both light and dark, text `primaryForeground`; contrast 7.52 Earth, 8.27 Forest, 7.99 Coast, 8.37 Dusk light and 5.15 to 5.57 dark, `tokens.md` section 5) only when the ETA is known; headline; title (event title); metadata `<time range> · <address>` (one line at 1.0, wraps at >= 1.3); ETA line; full-width primary "Directions" button (`heroButton` / `heroButtonForeground`, >= 52 high). Hero shows the first stop of the Next Up list (H-R2..H-R10 unchanged) | frame [`121:219`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-219), H-R10, H-R18, H-R20, a11y VETO-3, SC24 | widget: golden light/dark; text per state; unit: chip pair contrast >= 4.5 in all 8 palettes | DECIDED |
| V-HOME-7 | Leave-by: when the ETA is known the headline is "Leave by <time>", with time = `startsAt - etaMinutes` formatted by the 24-hour setting (no reminder lead time). If that time is not after "now" the headline is "Leave now". When the ETA is unknown or pending there is no leave-by and the headline is "Starts at <time>" (or "Started <time>" for a stop in progress). Home and event detail only (Assisted Care keeps AC-R7) | D:R0 leave-by, C-2, PD-6, H-R17 | unit: leaveBy for eta 18 and 0 and null; widget headline per case | DECIDED |
| V-HOME-8 | ETA line: known = "Live ETA <n> min" when the platform is iOS and the effective mode is driving (traffic-aware MapKit), otherwise "ETA <n> min" (iOS walking, cycling, transit and every Android case); there is no "updated <age>" text. The wording keys off (platform, mode), never off a field of the ETA result (the result is a bare minute count and has no traffic flag). Pending = "Updating travel time…" with a progress spinner (static under Reduce Motion is fine, it is a progress indicator); unknown = no line. The pending / value / unavailable state per (destination, mode) comes from a new public accessor on `Events` (M-7; the current `etaMinutesFor` returns `int?` and cannot tell pending from unknown). No fetch time is exposed | M-7, H6, H13, D:spec open items, bridge answer | widget: iOS+driving "Live ETA", iOS+walking and Android+driving "ETA"; three states | DECIDED |
| V-HOME-9 | "Later today": the Next Up stops after the first, in order, only when there are 2 or more stops (H-R10). Row = title, subtitle `<start time> · <location> · <n> min` (location first line; `<n> min` only with an ETA), chevron; row min height 76 and >= 48 hit. The "Go" button is gone. Tapping a row opens the read-only Home detail sheet (H-R29, kept); its Directions button opens the Starting directions sheet | frame [`121:236`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-236), H-R10, H-R19, H-R29, H7 | widget: row text; tap opens sheet; no Go | DECIDED |
| V-HOME-10 | Empty state (no remaining stops): the hero `empty` variant with "You're all clear for today", the existing body copy, and the buttons "View Events" and "Saved Places" (V-NAV-21). The pills row stays above it | H-R32, H8 | widget | DECIDED |
| V-HOME-11 | With calendar permission not full, the permission empty state replaces the hero and list, as Events; the gate stays in the provider. Pills stay | H-R31 | widget per permission state | DECIDED |
| V-HOME-12 | Loading: while `HomeStopsState.isLoading` (cache empty and first emission pending) Home shows the skeleton in the same geometry as the loaded layout (no layout shift on swap). The skeleton appears only if loading lasts > 150 ms and then stays >= 300 ms | M-8, H9, V-SYS-2 | fakeAsync | DECIDED |
| V-HOME-13 | Banners on Home: offline (warning, no action, clears on the next successful refresh) and location off (warning, action "Open settings" opens the OS app settings, not the in-app Settings). At most one banner is shown, offline first (V-SYS-4). Banners push content down; they do not overlay. `openAppSettings()` returns `Future<bool>`; on `false` (unknown permission service) nothing happens and no error shows | M-9, H10, H11, brief | widget | DECIDED |
| V-HOME-14 | The hero advances without user action when the first stop ends (H-R13 kept); "now" comes from `currentNowProvider` (H-R12) | H-R12, H-R13 | existing tests | DECIDED |
| V-HOME-15 | Directions on the hero opens the Starting directions sheet for the first stop (V-DIR-1) | PD-12, H4 | widget | DECIDED |
| V-HOME-16 | At text scale >= 1.3 the header wraps, the hero text wraps and the Directions button grows; pill labels wrap to two lines and the pinned row stays one scrolling row up to 1.99x and wraps into rows at 2.0 (V-HOME-3); rows grow; nothing is clipped at 2.0 on 320 dp | brief, frame [`123:275`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-275), a11y SC15 | widget matrix | DECIDED |
| V-HOME-17 | Dark: hero uses `heroButton*` roles and the Earth dark frame; pills and rows use `surface`/`border`; no `Colors.white` or `Colors.black` (the two literals in `next_stop_hero_card.dart` go) | C-13, T4 | golden dark; grep | DECIDED |
| V-HOME-18 | Semantics: the hero is one labelled region; the Directions button label includes the destination ("Directions to <title>"); each pill is a button "<name>, directions"; the gear is "Settings" | NC-11 | semantics test | DECIDED |
| V-HOME-19 | Home has no pull-to-refresh and no in-body "Go"; refresh runs through the shell (resume, midnight, stop end) | H-R12, design | widget: no `RefreshIndicator` | DECIDED |

### 3.4 Old Home rules (`docs/design/home/spec.md`)

| Old rules | Status | Note |
|---|---|---|
| H-R1 to H-R14 | kept | selection, ordering, time, "now" refresh, travel mode unchanged |
| H-R15 | changed | ETA is a tri-state (pending, value, unavailable, M-7), V-HOME-8 |
| H-R16 | changed | leave-by is shown when the ETA is known, V-HOME-7 (D:R0). Reverses "hidden everywhere"; AC keeps it hidden |
| H-R17 | changed | "Starts at / Started" is now only the fallback headline when leave-by is unavailable |
| H-R18 | kept | overline `NEXT STOP · <MODE>` |
| H-R19 | changed | row subtitle gains the location, V-HOME-9 |
| H-R20 | changed | metadata line kept; ETA moves to a chip and a separate line, V-HOME-6 |
| H-R21, H-R22 | kept | |
| H-R23 | changed | Directions first opens the Starting directions sheet, then the launcher (V-DIR) |
| H-R24, H-R25 | kept | maps app by setting (S-R30/S-R31), URL forms unchanged |
| H-R26 | changed | the SnackBar becomes the error toast, V-DIR-8 / V-SYS-6 |
| H-R27 | kept | "Route all" stays removed |
| H-R28 | changed | Events detail Directions also opens the sheet (V-DIR-1) |
| H-R29 | kept | read-only Home detail sheet, restyled (FIGMA CHANGE 15) |
| H-R30 | kept | |
| H-R31 | kept | |
| H-R32 | changed | restyled hero `empty`; buttons use `goBranch` |
| H-R33 | changed | index contract replaced by branches Places 0, Home 1, Events 2 and `goBranch` (V-NAV-1, V-NAV-21) |
| H-R34 | changed | `HomeNotice` stays gone; offline and location-off banners are new (V-HOME-13) |
| H-R35 | changed | loading and offline states now exist (V-HOME-12, V-HOME-13) |
| H-R36 | kept | Assisted Care reads the same provider |

---
## 4. Places (V-PL)

### 4.1 Screens

| Screen | Frame | Hierarchy and reading order | Reuse |
|---|---|---|---|
| Places list | [`133:1779`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1779) (nav copy [`123:479`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-479)) | `nav/large-title` "Places" with "+" (48) > search field (D:R0: kept) > "My places" rows > one "Shared · <group>" section per group > clearance. Section headers only when at least one shared section is visible (V-PL-6) | `lib/features/places/places_page.dart` and `places_selection.dart` (search, sections, A-Z); `PlaceRow` (new, `row/place` [`121:254`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-254): icon, name, address, `btn/pin` [`121:164`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-164)) replaces `PlaceRowCard` |
| Empty | [`133:4533`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4533) | icon, title, body, "Add a place"; "+" also adds | `placesNoneTitle/Body` |
| Editor (add) | [`133:1792`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1792), typing [`133:1932`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1932), filled [`133:2092`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-2092), pinned [`133:2230`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-2230), saving [`133:2370`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-2370), [`133:2510`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-2510) | grabber > title > Name > Address (+ suggestions) > Siri phrase (private only) > Icon picker 4x4 ([`132:1274`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1274)) > "Pin to Home" row > Cancel and Save | `place_editor_sheet.dart` (restyle), `AddressSearch`, `row/suggestion` [`132:1319`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1319) |
| Editor (edit) | [`133:4592`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4592) | same, prefilled, plus "Move to shared group" row (eligible private places) and red text "Delete place" last | |
| Unpin sheet | [`133:4734`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4734) (component [`141:6580`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6580)) | `sheet/with-actions` primary "Unpin from Home?" | `SheetWithActions` |
| Delete sheet | [`141:6561`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6561) | `sheet/with-actions` destructive | |
| Result frames | [`133:4099`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4099), [`133:4195`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4195), [`133:4288`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4288) | list after save, unpinned, pinned with toast | |
| Saving | [`141:5377`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5377) | Save button loading | `AppButton` loading |

Editor sheet: top radius `AppRadius.sheet`, inner padding `AppSpacing.xl`, fields 8 to 16 apart, icon cells 8 apart in 4 columns, actions row 12 apart, max height 90 % of the screen, scrolls when the keyboard or large text needs it. Cancel and Save side by side at 1.0, stacked (Save on top) at >= 1.3.

### 4.2 States

| State | What the user sees | What the user can do |
|---|---|---|
| Default | search, rows (pin button filled for pinned), shared sections | search, tap row, pin, "+" |
| Loading | static skeleton rows x4 under the search field; never the empty state | search field |
| Empty (no places) | `places/list/empty`; "Add a place" | add |
| No match | "No places found" + "Try a different search." | clear search |
| Error (read) | inline card "Couldn't load your places." with Retry | Retry |
| Error (save, delete, move) | inline message in the sheet, buttons re-enabled; list-level failures (pin) use the error toast | retry |
| Saving | Save shows spinner, both buttons disabled, fields disabled | wait |
| Offline | local places unaffected; shared sections show what the last sync loaded; address suggestions show the inline failure line | type address manually |
| Permission | none (no OS permission); no key means no suggestions (`NoAddressSearch`) | manual address |
| Large text | rows wrap; icon grid stays 4 columns; actions stack | |
| Dark | tokens | |

### 4.3 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-PL-1 | Order: large title with "+", search field, sections, clearance. "+" (48 dp, "Add place") opens the add editor | frame [`133:1779`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1779), P-R17 | widget | DECIDED |
| V-PL-2 | Row: icon (the place `icon` key, null = map pin), name (1 line, ellipsis at 1.0; wraps to 2 at >= 1.3), address (same), and a trailing 48 x 48 pin button. Tapping the row opens the editor (read-only for a shared place the user cannot edit, P-R36); the "Go" pill no longer exists on rows | frame [`121:254`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-254), P-R12, P-R13 | widget: row content; no "Go" | DECIDED |
| V-PL-3 | Pin button on a private place: pin (outline to fill) appends the place to the Home row (`pinOrder` = max + 1) and shows the success toast "Pinned to Home"; unpin (fill to outline) first opens the "Unpin from Home?" primary confirmation sheet, then clears the pin; no toast on unpin. Semantics: one constant label "Pin <name> to Home" with the `toggled` state (the label never flips to "Unpin" while `toggled` is also set); the filled versus outline icon is the visual cue | frames [`133:4195`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4195)..[`133:4734`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4734), PD-2, a11y SC8, A11Y-PL-5 | widget: pin appends; unpin needs confirm; semantics | DECIDED |
| V-PL-4 | Shared (group) places have the same pin button (including for viewers: a pin is local). A shared pin is stored in a local table `place_pins(place_id, pin_order)` (M-3), removed when the place is tombstoned or the group is left; `PlaceEntry.isPinned` reads it. `buildPlacesSections` sorts pinned places (private and shared) by `pinOrder`; the CarPlay places list (Assisted Care off) inherits this through `selectCarPlaces`. The Siri places list (private only, repository order, no pin data) is unchanged by v2 | D:R0 Places, PD-2, M-3, C-3, bridge answer | repo test: pin survives sync, removed on tombstone; unit: `buildPlacesSections` pinned order by `pinOrder` across private and shared; unit: `selectCarPlaces` order | DECIDED |
| V-PL-5 | Pin order is one sequence across private and shared pins: pin appends at max + 1 over both; unpin clears; no reorder UI. Existing pinned rows are backfilled by name then `createdAt` | M-2, P3 | unit | DECIDED |
| V-PL-6 | The list is "My places" (private, A-Z, case-insensitive, then `createdAt`, then id; P-R2) followed by one "Shared · <group name>" section per group with matches (group A-Z, then id). A pinned place stays in its section (no PINNED section). Section headers are shown only when at least one shared section is visible; otherwise one flat list as drawn. Header = `sectionLabel`, group name uppercased by the widget, wraps | D:R0 Places, frame [`133:1779`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1779), P-R1..P-R3 | unit: `places_selection`; widget: headers appear with a shared section | DECIDED |
| V-PL-7 | Search is kept: live, trimmed, case-insensitive substring over name, address, voice phrase and group name; the clear button shows only with text. Filter chips (All / Pinned / Private / Groups) are dropped (D:spec open items) | D:R0 Places, D:spec open items, P-R7, P-R10, frame [`133:1779`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1779) | unit and widget: no chip row | DECIDED |
| V-PL-8 | Empty: with no saved places at all, the empty state shows ("No saved places yet", body, "Add a place" opens the add editor); with places but no search match, "No places found" | P-R4, Q2, [`133:4533`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4533) | widget both | DECIDED |
| V-PL-9 | Loading shows four static skeleton rows (after 150 ms, held >= 300 ms) and never the empty state; a read error shows the inline card with Retry; pull-to-refresh runs the Groups sync (shared sections) The list exposes the custom action "Refresh" (V-EV-4) | P-R46, P-R47, P-R43, Q14, a11y SC23 | fakeAsync; widget | DECIDED |
| V-PL-10 | Editor field order: Name (max 120), Address (max 400, required) with suggestions, Siri phrase (private only, "Take me to ..."), Icon picker, Pin to Home toggle row, then for an existing private place "Move to shared group" (only when the user belongs to a group where `role.canEdit`), then Cancel and Save, then red text "Delete place" (edit only). Title "Add place" / "Edit place" | D:R0 Places, P-R19..P-R22, P-R38, frames [`133:1792`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1792), [`133:4592`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4592) | widget: order per mode | DECIDED |
| V-PL-11 | Address autocomplete is unchanged: >= 2 characters, at most 4 suggestions, 300 ms debounce, session token, latest request wins, Google attribution shown, details fetched in the background, coordinates discarded on edit, inline failure line `placeEditorSuggestionsFailed`, saving never blocked. Suggestion rows use `row/suggestion` (main + secondary text); the list sits inside the scroll, above the keyboard | P-R27..P-R34, frame [`133:1932`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1932) | existing tests re-pointed | DECIDED |
| V-PL-12 | Icon picker: 16 cells in a 4 x 4 grid, keys in order house, briefcase, graduation-cap, barbell, coffee, first-aid, shopping-cart, tree, airplane, fork-knife, heart, star, church, book-open, baby, dog; Regular glyphs, the selected cell uses Fill and `AppStroke.selected`; a new place has no selected cell; choosing a cell selects it, choosing the selected cell again clears it (back to the default map pin). Each cell is a button "<icon name>", `selected` state, min 48 high The selected cell carries the hint "Double tap to clear and use the map pin"; clearing announces "No icon, using the map pin" (A11Y-PL-8) | frame [`132:1274`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1274), P2, a11y SC20 | widget: select, clear; semantics | DECIDED |
| V-PL-13 | Pin to Home row (`ph/push-pin`, title "Pin to Home", subtitle "Shows on your Home screen", toggle): default off for a new place; the whole row is the tap target (>= 48 dp); a place pinned from the editor goes to the end of the Home row. Shown for private and shared places | frame [`133:1914`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1914), D:R0 Places | widget: toggle then save appends | DECIDED |
| V-PL-14 | Save is disabled until the place is valid: the trimmed name is non-empty (max 120, enforced on input) and the trimmed address is non-empty (max 400, enforced on input). No inline "required" error text is shown for an empty field (same pattern as Events V-EV-12); Name and Address labels show "Required" and the disabled Save exposes the hint "Add a name and an address to save" ("Add an address to save" once the name is filled), V-GLB-13. Replaces the old inline errors | D:spec open items, P-R19, P-R20, V-EV-12, a11y SC7 | widget: disabled then enabled; no error text | DECIDED |
| V-PL-15 | Save: spinner on Save and both buttons and fields disabled while the call runs; on success the sheet closes and the success toast "Place saved" shows; on failure the sheet stays with the inline message (P-R47) | frames [`133:2370`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-2370), [`141:5377`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5377), P-R47 | widget with fake repo that delays / fails | DECIDED |
| V-PL-16 | Dirty guard: Cancel, back or swipe-down with changes opens the discard sheet ("Discard changes?", destructive Discard, "Keep editing"); without changes the sheet closes at once. Replaces P-R18 "discard with no confirmation" | frame [`141:6656`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6656), P-R18, E14 | widget | DECIDED |
| V-PL-17 | Delete place (edit mode): destructive confirmation sheet ("Delete this place?"; shared places add "This removes it for everyone in <group>"); on confirm the place is deleted, the editor and sheet close, the pin disappears from Home. Shared place delete needs owner or editor | frame [`141:6561`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6561), P-R25, P-R36 | widget | DECIDED |
| V-PL-18 | Move to shared group is kept in the editor: chooser then the primary confirmation sheet naming the group and what is lost (voice phrase, category); uploads the form's current name and address with the place id as client id; deletes the private copy only on success. The pin carries over because the id is reused | D:R0 Places, P-R38..P-R40 | existing tests re-pointed; pin by id | DECIDED |
| V-PL-19 | Shared place permissions are unchanged: owner and editor edit name and address and delete; a viewer sees "Place details" read-only (no Save, no Delete, no Move) but can pin and unpin | P-R36, P-R37 | widget per role | DECIDED |
| V-PL-20 | The Siri phrase stays a stored label (private places): searchable, shown nowhere on the row, editable in the editor | D:R0 Places, P-R21 | widget | DECIDED |
| V-PL-21 | Data: `SavedPlace.icon` (String? Phosphor key from the 16), `pinOrder` (int?, `isPinned` = `pinOrder != null`), drift migration bumps the schema in merge order; backfill `icon` from `category` (home to house, clinic to first-aid, fitness to barbell, work to briefcase, other to null); `category` stays for the event editor and Assisted Care until they move | M-1, M-2, P2, P3 | migration test from v5 | DECIDED |
| V-PL-22 | Keyboard: the sheet resizes, the focused field is scrolled into view, Save stays reachable by scroll; the pill is not displayed (V-NAV-9) | N5 | widget with `viewInsets` | DECIDED |
| V-PL-23 | Semantics: rows "<name>, <address>"; section headers are headings; the icon picker is a radio group; the suggestion list is announced "<n> suggestions" politely | NC-11 | semantics test | DECIDED |

### 4.4 Old Places rules (`docs/design/places/spec.md`)

| Old rules | Status | Note |
|---|---|---|
| P-R1 | changed | no PINNED section, flat "My places" plus shared sections, V-PL-6 |
| P-R2 | kept | |
| P-R3 | changed | headers only when a shared section is visible |
| P-R4 | changed | split into none / no match (Q2, now built), V-PL-8 |
| P-R5, P-R6 | kept | one scroll; search and scroll survive while mounted (V-NAV-6) |
| P-R7, P-R10 | kept | search |
| P-R8 | dropped | filter chips are dropped (D:spec open items) |
| P-R9 | changed | search only |
| P-R11 | changed | no Groups chip; shared sections and the move action are hidden when the user has no groups |
| P-R12 | changed | row = icon, name, address, pin button; no phrase pill, no "Go" (V-PL-2) |
| P-R13 | kept | |
| P-R14, P-R15 | dropped | "Go" leaves the row; directions come from Home pills and the Starting directions sheet. `PlacesActions.go` stays for Assisted Care (AC-R25) |
| P-R16 | changed | a blank-address legacy place is hidden from Home pills (V-HOME-4) |
| P-R17 | kept | |
| P-R18 | changed | sheet restyled; dirty guard added (V-PL-16) |
| P-R19, P-R20 | changed | Save is disabled until name and address are valid; no inline required errors (V-PL-14); limits 120 and 400 kept |
| P-R21 | kept | V-PL-20 |
| P-R22 | changed | the category is replaced by the icon picker (V-PL-12, V-PL-21); the column stays |
| P-R23 | changed | shared places can be pinned (V-PL-4); toggle renamed "Pin to Home" |
| P-R24 | kept | |
| P-R25 | changed | confirmation sheet (V-PL-17) |
| P-R26 | kept | |
| P-R27 to P-R34 | kept | V-PL-11 |
| P-R35 | kept | |
| P-R36 | kept | viewer can still pin (V-PL-19) |
| P-R37 | changed | the Pin to Home row is now shown for shared places; phrase stays hidden |
| P-R38, P-R40 | kept | V-PL-18 |
| P-R39 | changed | the pin carries over (same id); phrase and category are still dropped |
| P-R41 | changed | a shared place shows the default map pin (null icon) |
| P-R42, P-R43 | kept | |
| P-R44 to P-R49 | kept | `pinOrder` and `icon` added to the table (V-PL-21) |
| P-R50 to P-R53 | kept | event editor Saved places tab reads `savedPlacesProvider`, order pinned first then A-Z |
| P-R54, P-R55 | superseded | by AC-R17..AC-R25 (V-AC) |
| P-R56 to P-R58 | kept | |

---
## 5. Events (V-EV)

### 5.1 Screens

| Screen | Frame | Hierarchy and reading order | Reuse |
|---|---|---|---|
| Events list | [`132:1385`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1385) (nav copy [`123:578`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-578), with new event [`132:1480`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1480), edited [`132:1554`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1554), deleted [`132:1622`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1622)) | `nav/large-title` "Events" with "+" (48) > banner (offline or sync failed) > day header (`Today · Mon, Nov 16`, `sectionLabel`) > `row/event` x n > clearance | `lib/features/events/events_page.dart`; `EventRow` replaces `EventRowCard`; `EventsPage` day grouping `groupedEvents` unchanged |
| Detail sheet | [`133:5385`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5385) (updated [`133:5605`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5605), read-only [`133:5502`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5502)) | grabber > title row (title, close 48) > info (calendar-blank + date and time, map-pin + location, calendar dot + calendar name) > travel card (mode icon, "<n> min", "Leave by <t>") > "Travel mode for this event" + segmented/4 + caption > Directions > Edit and Delete | `event_detail_sheet.dart` restyled; route `/events/:id` |
| Editor (create) | empty [`133:3086`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3086), autocomplete [`133:3217`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3217), filled [`133:3368`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3368), calendar picker [`133:3499`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3499), date picker [`133:3642`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3642), saving [`133:3966`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3966), discard [`148:6201`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=148-6201) | header (Cancel, title "New event", Save) > Title > Location (suggestions) > date card (Starts, Ends chips) > Calendar > Travel mode segmented/4. **No all-day row, no Notes** | `event_editor_sheet.dart` restyled; `row/suggestion`, `events/dt-chip` [`133:3078`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3078) |
| Editor (edit) | prefilled [`133:4944`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4944), date picker [`133:5073`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5073), changed [`133:5256`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5256), discard [`133:5722`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5722) | same; Calendar is read-only | |
| Delete confirm | [`133:5860`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5860) | `sheet/with-actions` destructive | `SheetWithActions` |
| Skeleton, pull, banner | [`141:5130`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5130), [`141:5325`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5325), [`141:5898`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5898) | | `AppSkeleton`, refresh label, `AppBanner` |

Editor frames [`133:3831`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3831) (validation error) is dropped (V-EV-11). Spacing: margin 16; day header to first row 8 (group gap 16 between day groups); rows 8 apart; sheet padding 20, fields 16 apart; header buttons 48 high.

### 5.2 States

| State | What the user sees | What the user can do |
|---|---|---|
| Default | day groups and rows (mode icon + `<n> min`, lock for read-only, "Group" pill) | open, "+", pull to refresh |
| Loading (cache empty, first sync pending) | static skeleton: header and 4 rows | none |
| Refreshing | "Updating events…" at the top of the list while pulling or refreshing | wait |
| Empty | "No events scheduled" + body (R6) | "+" |
| Permission not full | permission empty state replaces the list (R26) | Allow / Fix |
| Offline | warning banner under the title (cached events shown) | everything cached |
| Sync failed | error banner with Retry (kind-specific copy: needs re-auth, admin consent, denied, other) | Retry; "Fix" opens Settings > Calendars for re-auth kinds |
| Detail (read-only calendar) | Edit and Delete disabled with a note "Read-only calendar"; Directions enabled only with a location | Close, Directions |
| Detail (no ETA) | travel card without "<n> min" and "Leave by"; text "No travel time yet" is not shown, the card shows the mode only | change mode |
| Editor saving | Save shows spinner; Cancel disabled | wait |
| Editor error | inline message above the actions "Couldn't save this event. Try again." and buttons re-enabled | retry |
| Delete pending | event hidden, toast "Event deleted" with Undo for 5 s | Undo |
| Large text | row titles wrap; date chips stack; header buttons stay on one row, title wraps under; segmented becomes a radio list when labels don't fit | |
| Dark | tokens | |

### 5.3 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-EV-1 | List data and grouping are unchanged: window today to today + 30 days, day groups with `Today · EEE, MMM d`, `Tomorrow · ...`, all-day first, then start, then end, multi-day repeated, calendar selection, "now" refresh (R1-R7, R9) | R1..R9 | existing rule tests | DECIDED |
| V-EV-2 | Row: time range (24-hour setting), title, location (when present), trailing badge in priority read-only lock + "Read-only", "Group" pill, ETA (mode icon + `<n> min`), nothing (R22). The source badge from the old header is gone. Tap opens `/events/:id` | R15, R22, frame [`132:1385`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1385) | widget | DECIDED |
| V-EV-3 | "+" (48 dp) opens the create editor; the default start is the next whole hour and end is start + 45 min (R27) | R27 | widget | DECIDED |
| V-EV-4 | Pull to refresh runs the sync; while refreshing the label "Updating events…" is shown; the list also exposes a custom accessibility action "Refresh" (pull gestures are not reachable by screen readers); a failure produces the sync-failed banner The same "Refresh" custom action exists on every pull-to-refresh list (Events, Places V-PL-9, Groups hub V-GR-3, Assisted Care V-AC-1) | frame [`141:5325`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5325), Y4, a11y SC23 | widget; semantics action | DECIDED |
| V-EV-5 | Skeleton shows only while the cache is empty and the first sync is pending (`isRefreshing` and has-synced-once state); with cached data the list shows at once. 150 ms delay, 300 ms minimum | M-8, Y3, V-SYS-2 | fakeAsync | DECIDED |
| V-EV-6 | Detail sheet is route `/events/:id`: title with a 48 dp Close, info rows, travel card, mode override, Directions, Edit and Delete. A sheet for an id that was deleted renders nothing and closes (R39) | frame [`133:5385`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5385), R39 | router + widget | DECIDED |
| V-EV-7 | Travel card shows the effective mode icon, "<n> min" when the ETA is known and "Leave by <time>" (`startsAt - eta`, 24-hour setting) when it is known; no leave-by without an ETA; if leave-by is not after now it reads "Leave now". Group events show the card like any event | D:R0 leave-by, PD-6, R23 | unit + widget | DECIDED |
| V-EV-8 | Mode override: segmented/4 in the order Drive, Transit, Walk, Bike; selected = override, or the effective default when none; tapping a segment sets the override even if it equals the default; "Reset to default" shows only with an override; caption "Default is <mode>. Pick another mode to override it here." The same order is used in Settings and onboarding | R24, brief, frame [`133:5481`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5481) | widget | DECIDED |
| V-EV-9 | Directions opens the Starting directions sheet (V-DIR-1) above the detail sheet; Cancel returns to the detail. It is disabled when the location is blank (R23) and is enabled for read-only events that have a location | PD-12, frame [`133:5502`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5502) | widget | DECIDED |
| V-EV-10 | Read-only events (`isWritable` false): Edit and Delete are shown disabled (not hidden) with a visible note "Read-only calendar"; mode override and Directions still work | E13, R37 | widget | DECIDED |
| V-EV-11 | Editor has no all-day toggle and no Notes field. An existing all-day event keeps date-only Starts and Ends (inclusive last day, stored exclusive, R17). The validation-error frame is dropped | D:review, D:R0 Events, R17 | widget: all-day edit shows date-only chips | DECIDED |
| V-EV-12 | Save is disabled until the trimmed title is non-empty; no error text is shown for an empty title. Title and location are stored trimmed, blank location stored null (R30) The Title label shows "Required" and, while Save is disabled, Save exposes the hint "Add a title to save" (V-GLB-13) | D:review, R29, R30, a11y SC7 | widget: disabled then enabled | DECIDED |
| V-EV-13 | End before start is fixed silently as before: picker coupling (R32) and, on save, end = start + 45 min if end < start (R31); no "Ends must be after starts" message | D:R0 Events, R31, R32 | existing tests | DECIDED |
| V-EV-14 | Starts and Ends are each two `dt-chip`s (date, time; labels "Start date, Mon, Nov 16", "Start time, 12:00 PM"; hit area 48 high, they stack at large text). Each opens the **native platform picker**: on iOS `CupertinoDatePicker` in a sheet, on Android Material `showDatePicker` and `showTimePicker` (keyboard entry supported). Cancel and Done are 48 dp; Done commits the chip value to the draft, Cancel reverts that picker session, focus returns to the chip; nothing is saved until Save (D6). The custom day strip and wheels in the frames are not built | frames [`133:3642`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3642), [`133:5073`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5073), R32, a11y VETO-2, SC5, A11Y-EV-8 | widget; widget: platform picker type per `defaultTargetPlatform`; Done and Cancel; device check 12 (pickers adjust with VoiceOver and TalkBack) | DECIDED |
| V-EV-15 | Calendar field on create lists the writable calendars of the active source's primary and extras with their color dot, primary first, and the group destination as today (R33); on edit the field is read-only (no caret) and shows the event's own calendar | R33, C-9, E6 | widget both modes | DECIDED |
| V-EV-16 | Location field: suggestions are saved places first (de-duplicated) then provider suggestions, 2 characters minimum, 4 at most (R41, P-R52); choosing one fills only the location text | R41, P-R52 | existing tests | DECIDED |
| V-EV-17 | Save loading: spinner on Save, Cancel disabled; success closes the sheet; creating shows the success toast "Event added" (3 s); editing shows no toast and reopens/returns to the updated detail | frames [`133:3966`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3966), [`132:1400`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1400), [`133:5605`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5605) | widget | DECIDED |
| V-EV-18 | Discard guard: Cancel, back or swipe-down with unsaved changes opens "Discard changes?" (destructive "Discard", text "Keep editing"); Keep editing returns to the editor; Discard closes it (create: to the list; edit: to the detail); an untouched editor closes at once | E14, frames [`148:6201`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=148-6201), [`133:5722`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5722) | widget: dirty vs clean | DECIDED |
| V-EV-19 | Delete: the detail Delete button opens the destructive "Delete event?" sheet; on confirm both sheets close, the event is removed at once from the published `Events` state (a pending-delete set inside `Events`, so it disappears everywhere that reads `eventsProvider`: the Events list, Home, the reminder plan and the Siri snapshot), and the info toast "Event deleted" with a 48 dp Undo action shows for 5 s (duration and persistence per V-SYS-6); announced "Event deleted. Undo is available." and the list also exposes the custom action "Undo delete" while the delete is pending | D:R0 Events, R38, E12, M-10, a11y SC6, A11Y-EV-12 | widget; unit on `Events` | DECIDED |
| V-EV-20 | Delayed delete: the hiding lives in the `Events` state, not in a widget. Reminders: the next reminder sync (about 1 s debounce) cancels the hidden event's notification because it is no longer in the plan; Siri and CarPlay: the snapshot drops it from `nextStop` and `upcomingStops` at once. Undo within 5 s returns the event (all its fields) to the state, and the next sync re-plans and reschedules its reminder and the snapshot restores it. Otherwise the delete is committed when the toast ends, when the app is paused, when another delete starts (at most one pending), or when the user leaves the app flow; if the app is killed in the window the event stays; a failed commit restores the event and shows the error toast. **Accepted limitation:** background refresh reads the calendar cache directly and does not see the pending hide, so a refresh that runs inside the 5 s window could re-schedule the reminder; the commit-on-pause rule narrows it and it is accepted Under persistent toasts (V-SYS-6: `accessibleNavigation` or "Always show navigation") the Undo toast has no timer, so the commit happens when the toast is dismissed, the user leaves the branch, the app is paused or another delete starts; a later toast never replaces a pending-delete Undo toast. Undo announces "<title> restored" and moves focus to the restored row | PD-11, M-10, D:spec open items, bridge answer, a11y SC6, A11Y-SYS-5 | fakeAsync + fake repository: hidden event absent from `eventsProvider`, `planReminders` input and `homeStopsProvider`; Undo restores state and the reminder is re-planned; fakeAsync: no timer when the flag is on; focus on restored row | DECIDED |
| V-EV-21 | Events banners: offline (warning) and sync failed (error, Retry, kind-specific copy); at most one (V-SYS-4); Retry runs `refresh()`; clears on success | Y6, M-9, frame [`141:5898`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5898) | widget | DECIDED |
| V-EV-22 | Reminder tap opens `/events/:id` (V-NAV-18) | NC-2 | router test | DECIDED |
| V-EV-23 | Editor header: Cancel (start) and Save (end) are text buttons 48 high on one row, the title below or between and wrapping; at >= 1.3 the title moves under the buttons. The keyboard resizes the sheet and Save stays in the header, so it is always reachable | frame [`133:3086`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3086), design | widget at 2.0 | DECIDED |
| V-EV-24 | Semantics: day headers are headings; rows read "<title>, <time>, <location>, <n> minutes" (title first, as in the visual order); Save "disabled" state is exposed; the editor is a modal route with the title as its label | NC-11, a11y SC16 | semantics test | DECIDED |
| V-EV-25 | Permission and empty states are unchanged (R6, R26): permission empty state replaces the list without a banner; empty state "No events scheduled" | R6, R26 | existing tests | DECIDED |

### 5.4 Old Events rules (`docs/design/events/spec.md`)

| Old rules | Status | Note |
|---|---|---|
| R1 to R7 | kept | R5 labels come from `intl`/l10n |
| R8 | dropped | no source badge in the v2 header; the source is visible in Settings |
| R9, R10 to R15 | kept | |
| R16, R17 | kept | all-day edit keeps date-only pickers; no toggle (V-EV-11) |
| R18, R20, R21 | kept | |
| R19 | changed | ETA is the tri-state of M-7 (pending / value / unavailable); derived on read still holds |
| R22 | kept | |
| R23 | changed | travel card gains "Leave by" and shows "<n> min" with the mode icon (V-EV-7) |
| R24 | kept | UI is segmented/4 in order Drive, Transit, Walk, Bike |
| R25 | changed | Directions opens the Starting directions sheet, then the launcher |
| R26 to R28 | kept | |
| R29 | changed | Save disabled until titled, no error text (D:review) |
| R30 | kept | |
| R31, R32 | kept | no validation error (PD-5) |
| R33 | changed | edit shows the calendar read-only; the Family Care destination stays until the Groups follow-up (AC Q11) |
| R34 to R36 | kept | |
| R37 | changed | Edit and Delete are shown disabled with a note for read-only events |
| R38 | changed | confirmation stays; delete is delayed with Undo (V-EV-19/V-EV-20) |
| R39 | kept | |
| R40 | kept | group destination is a local tag until the follow-up |
| R41 to R43 | kept | |

---
## 6. Settings (V-SET)

### 6.1 Screens

Settings is a pushed route tree under `/home/settings` (V-NAV-7). Every page has a `nav/large-title` [`119:129`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-129) with a 48 dp back chevron, a scrolling body with 16 margins, and no pill.

| Screen | Frame | Hierarchy and reading order | Reuse |
|---|---|---|---|
| Root | [`132:879`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-879) (1.3x [`133:2965`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-2965)) | large title "Settings" > 7 `row/setting` [`121:272`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-272) (icon badge, title, right-aligned value, chevron; 56 min, 8 apart): Navigation, Reminders, Calendars, Groups, Assisted Care, Appearance, About & support | `settings_page.dart` (split into pages); badge colors `badge*` roles |
| Navigation | [`132:973`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-973) | section "Default travel mode" > segmented/4 (Drive, Transit, Walk, Bike) > section "Maps app" > 2 `row/radio` (Apple Maps, Google Maps; iOS only) > `settings/row-toggle` "Announce destination" (subtitle "Say where you're going before Maps opens") | `AppSegmented`, `AppRadioRow`, `SettingsToggleRow` |
| Reminders | granted [`132:1037`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1037), denied [`132:1109`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1109) | toggle "Leave-by alerts" > "Remind me" + 5 `chip`s (5, 10, 15, 20, 30 min) > Notifications status row ("Allowed") or warning banner (denied) | `AppChip`, `AppBanner` |
| Calendars | [`132:1749`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1749), picker [`132:1804`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1804) | source `row/radio` rows (Apple on iOS, Google, Microsoft; account state in the row text) > "Default for new events" row > "Choose calendars" row > per-source action ("Disconnect Google", "Disconnect Microsoft", "Manage in iOS Settings" for Apple) | `calendar_picker_page.dart`, `CalendarAccounts` |
| Assisted Care | on [`132:1864`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1864), off [`132:1944`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1944) | toggle "Assisted Care" > (on) toggle "Show later today", toggle "Show navigation pill", row "Assisted group" (hidden with no groups). No "Simple display" | `settings_page.dart` AC block |
| Appearance | [`132:1986`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1986) | section "Color theme": 4 `theme-card` [`124:609`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-609) in a 2 x 2 grid > section "Mode": segmented/3 (Light, Dark, System) > toggle "24-hour time" > toggle "Always show navigation" (subtitle "Keeps the navigation pill and message actions on screen") | `appearance_page.dart` (reference screen) |
| About & support | [`132:2098`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-2098) | "Replay onboarding" row > "Privacy" row (opens the privacy page in the browser) > "Version 1.0.0 (1)" static row; dev/demo: debug rows | |
| Sheets | turn off reminders [`141:6637`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6637), remove account [`141:6618`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6618) | `sheet/with-actions` | `SheetWithActions` |

### 6.2 States

| State | What the user sees | What the user can do |
|---|---|---|
| Default | rows as above, current values | everything |
| Loading | none: settings are read before the first frame (S-R6); account state rows show "Checking…" only while an account refresh runs | |
| Empty | Calendars with no calendars: the neutral banner "Calendar sync isn't set up yet" and empty lists (S-R26); Assisted group row hidden with no groups | |
| Error | a failed setting write keeps the value and shows nothing (S-R44); a failed connect shows the error toast and keeps the previous source | retry |
| Permission denied (notifications) | Reminders: warning banner with "Open settings"; toggle stays as the user set it | open OS settings |
| Permission not asked | Reminders banner with "Allow" requests the permission | Allow |
| Calendar access restricted (Apple) | banner "Calendar access is restricted" + "Fix access" opens the recovery sheet (S-R27) | Fix access |
| Large text | rows grow, value moves under the title, segmented becomes a radio list, theme cards go to one column | |
| Dark | tokens; theme cards show each scheme's own colors (not the active theme's) | |

### 6.3 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-SET-1 | Root rows in order: Navigation, Reminders, Calendars, Groups, Assisted Care, Appearance, About & support. Each row is one button (>= 56 high, >= 48 hit) pushing its page; the value text is right-aligned (under the title at >= 1.3) | brief, frame [`132:879`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-879) | widget: order, targets | DECIDED |
| V-SET-2 | Row values: Navigation = default mode label; Reminders = "On, <n> min" or "Off"; Calendars = active source short label; Groups = ICU plural count ("No groups", "1 group", "N groups"); Assisted Care = "On"/"Off"; Appearance = scheme name; About = none | design, S-R20 | widget with fixture settings | DECIDED |
| V-SET-3 | Subpages are pushed with the same back chevron and large title; the root and subpages do not keep scroll position when popped | NC-6, S-R24 | router test | DECIDED |
| V-SET-4 | Navigation page: travel mode segmented (order Drive, Transit, Walk, Bike) writes `defaultTravelMode`; the Maps app radio rows (Apple Maps, Google Maps) show on iOS only (Android has one option, S-R31); "Announce destination" toggle writes `announceDestination` (default off); the toggle row is read as one control | S-R18, S-R30, S-R31, M12, frame [`132:973`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-973) | widget per platform | DECIDED |
| V-SET-5 | Reminders page: toggle "Leave-by alerts" (master switch, default on, `leaveByReminders`); "Remind me" chips 5, 10, 15, 20, 30 min (default 10) write `leaveByLeadMinutes`, are single-select, and are disabled (dimmed) while the toggle is off | M14, brief | widget | DECIDED |
| V-SET-6 | Turning the toggle on asks for the notification permission when it is not determined; granted shows the status row "Allowed"; denied or restricted shows the warning banner with "Open settings"; not determined shows "Allow". The banner and status row never rely on color alone. "Open settings" calls `PermissionStatusNotifier.openAppSettings()` (`Future<bool>`); on `false` nothing happens and no error shows | M14, brief, frames [`132:1037`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1037), [`132:1109`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1109) | widget with fake `PermissionService` | DECIDED |
| V-SET-7 | Turning the toggle **off** opens the confirmation sheet "Turn off reminders?" (primary kind, "Turn off" and Cancel); only "Turn off" applies the change and cancels pending reminders; Cancel keeps it on. Turning it on needs no confirmation | frame [`141:6637`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6637), Y8 | widget | DECIDED |
| V-SET-8 | Calendars page: source rows are radio rows with the account state in the text (account label, "Not connected", "Needs sign-in"); Apple is shown on iOS only. Selecting a source writes `activeSource` (each source keeps its own choice); a source that is not connected starts the connect flow (OS prompt for Apple, provider sign-in for Google and Microsoft); on cancel or failure the previous source stays and the error toast shows | S-R25, CalendarAccounts, O3 | widget with fake accounts | DECIDED |
| V-SET-9 | Per-source action under the sources: "Disconnect Google" and "Disconnect Microsoft" (red text button) open the destructive "Remove calendar account" sheet; "Manage in iOS Settings" (Apple) opens the OS settings. After a disconnect the source shows "Not connected" and its cached events disappear. Apple has no in-app disconnect | D:R0 (St4), C-14, frame [`141:6618`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6618) | widget per source and platform | DECIDED |
| V-SET-10 | "Choose calendars" pushes the picker with checkbox rows (calendar color dot, name, account label, lock + "Read-only" text for read-only calendars): a checked calendar is visible (primary or extra in `CalendarChoice`). The Calendars page has a row "Default for new events" under the sources that opens a choice among the checked, writable calendars of the active source (read-only calendars cannot be the default); it writes the persisted per-source setting `defaultCalendarIds` (drift v9; D:Marcus 2026-11-17, R7), which is resolved on read with `resolveDefaultCalendarId`. The existing prune fallback applies (`pruneCalendarChoice`): if the default is unchecked, missing from the catalog or read-only, it becomes the first writable calendar in catalog order, else empty (`''`), and the row then reads "None"; with no checked writable calendar the row is disabled with a note. The event editor still lists the default first | D:spec open items, S-R28, S-R29, C-14, bridge answer, frame [`132:1804`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1804) | unit: prune cases (default unchecked, removed, read-only, none writable); widget: row choices exclude read-only and unchecked; editor default first | DECIDED |
| V-SET-11 | Calendar banners are kept: neutral "Calendar sync isn't set up yet" when the source has no calendars; "Calendar access is restricted" with "Fix access" (Apple) opening the permission recovery sheet | S-R26, S-R27, S-R36, S-R37 | existing tests | DECIDED |
| V-SET-12 | Groups row opens the hub (`/home/settings/groups`) | St5, V-NAV-8 | router test | DECIDED |
| V-SET-13 | Assisted Care page: master toggle (default off); only when on: "Show later today" (default on), "Show navigation pill" (default off, V-NAV-23) and the "Assisted group" row (action sheet of groups with "None" first; hidden with no groups; AC-R32..AC-R34). No "Simple display" row (the stored column is ignored) | D:R0 AC, AC-R29..AC-R34, C-12 | widget: on/off rows | DECIDED |
| V-SET-14 | Appearance page: four `theme-card`s (Earth, Forest, Coast, Dusk) in a 2 x 2 grid; each card previews its own scheme in the current mode; the selected card has `AppStroke.selected`, a check icon and `selected` semantics; tapping a card writes `colorScheme` and re-themes the whole app at once (no animation, V-GLB-2). Segmented Light / Dark / System writes `themePreference`. Toggle "24-hour time" writes `use24HourTime`. Toggle "Always show navigation" writes `alwaysShowNavigation` (V-NAV-28) | brief, M-5, frame [`132:1986`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1986) | widget: tap card, theme changes, persisted | DECIDED |
| V-SET-15 | About & support: "Replay onboarding" (always shown; session-only, S-R5) starts onboarding at Welcome; "Privacy" is always shown and opens `https://www.fenna.tech/apps/navigate/privacy` in the external browser; "Version <x.y.z> (<build>)" from `package_info_plus` is a static row; debug rows (permission recovery preview) only for `dev` and `demo` | D:R0 About, S-R5, S-R23, S-R38, D:privacy URL | widget: privacy hidden; version text with fake `PackageInfo`; debug rows per flavor; widget: row opens that exact URI through a fake `url_launcher` (external mode) | DECIDED |
| V-SET-16 | Official Apple, Google and Microsoft logos are used as assets on the Calendars and onboarding source rows (not Phosphor stand-ins); `brandMicrosoft` stays for the Microsoft color | D:R0 logos | widget: asset finders; assets exist | DECIDED |
| V-SET-17 | Switch rows (toggle + title + subtitle) are one semantics node ("<title>, <subtitle>, on/off"); the whole row toggles; chips and cards expose `selected` | S-R18, NC-11 | semantics test | DECIDED |
| V-SET-18 | Settings persist through the existing repository on every change; unchanged values do not write; persisted fields added by v2: `colorScheme`, `coachMarkSeen` (V-ONB-9), `alwaysShowNavigation` (V-NAV-28), `defaultCalendarIds` (V-SET-10) | S-R42, M-5, M-6 | repo tests | DECIDED |
| V-SET-19 | The permission recovery sheet is kept (restyled as `SheetContainer`): warning card, three steps, "Open settings"; `Grant Full Access (Preview)` only in dev/demo | S-R36, S-R37 | existing tests | DECIDED |
| V-SET-20 | At >= 1.3 the segmented/4 becomes a vertical radio list if any label does not fit; theme cards go to one column; the chips row wraps to two lines | 1.5 | widget at 2.0 on 320 dp | DECIDED |
| V-SET-21 | Appearance has the toggle "Always show navigation" (default off, one semantics node with its subtitle "Keeps the navigation pill and message actions on screen"): on, the navigation pill never auto-hides and Undo, Retry and error toasts persist with a Dismiss button (V-NAV-28, V-SYS-6); it is the guard for assistive technology that `accessibleNavigation` may not detect (V-NAV-12) | D:spec open items, V-NAV-12, D:PD-A1 | widget: row exists, writes the setting; semantics | DECIDED |

### 6.4 Old Settings and onboarding rules (`docs/design/settings/spec.md`)

| Old rules | Status | Note |
|---|---|---|
| S-R1 | changed | the root gate is go_router `redirect` (V-NAV-20) |
| S-R2 | kept | `hasOnboarded` defaults false |
| S-R3 | changed | finishing or "Join a shared group" completes onboarding, then the router goes to `/home` or the hub |
| S-R4 | changed | "Join a shared group" completes onboarding and opens the Groups hub with the Join sheet (V-ONB-3). Supersedes the stale rule |
| S-R5, S-R6, S-R7 | kept | Replay is session-only; startup reads settings first; root keeps l10n, theme, `initializeDateFormatting` |
| S-R8 | changed | 6 steps instead of 4 (V-ONB-1) |
| S-R9 | changed | chrome: progress, Back, Continue, Skip / Not now; Android back = previous step (V-ONB-2, V-ONB-10) |
| S-R10 | changed | Welcome keeps three feature cards and the Join link; copy reworded to what ships (Q6) |
| S-R11 | changed | Continue connects the source (V-ONB-4); default Apple on iOS, Google on Android; Apple hidden on Android |
| S-R12 | kept | the debug recovery preview moves out of onboarding (flavor-gated, About page) |
| S-R13 | changed | location and notifications are separate steps with real requests (V-ONB-5, V-ONB-6) |
| S-R14 | dropped | the "Privacy-First Guarantee" card is not in v2 (Q6: the claim is not backed) |
| S-R15 | changed | Maps and mode step; the Assisted Care toggle leaves onboarding (Settings only); travel-mode order Drive, Transit, Walk, Bike |
| S-R16 | kept | |
| S-R17 | changed | seven grouped rows (V-SET-1) |
| S-R18 | changed | Navigation page; Leave-by alerts moved to Reminders; unused switches were already removed (M7 Q2) |
| S-R19 | changed | Calendars page (V-SET-8) |
| S-R20 | changed | Groups row with ICU plural count |
| S-R21 | changed | Assisted Care page; "Simple display" dropped; "Show navigation pill" and group selector added |
| S-R22 | dropped | the app-icon row was removed in M7 (Q2); "Appearance" row shows the scheme name |
| S-R23 | changed | About & support (V-SET-15) |
| S-R24 | changed | Settings is opened from the Home gear; no tab; scroll no longer persists |
| S-R25 | changed | segmented control becomes radio rows (V-SET-8) |
| S-R26, S-R27 | kept | V-SET-11 |
| S-R28, S-R29 | changed | picker is checkbox rows; the primary becomes the "Default for new events" row among checked writable calendars (V-SET-10); read-only still cannot be the default (Q13 kept); prune fallback kept |
| S-R30, S-R31 | kept | maps app per platform |
| S-R32 | kept | plus the scheme (V-SET-14) |
| S-R33 | dropped | contrast and density were removed in M7 |
| S-R34 | changed | Appearance has 24-hour only; "Show page bar" is "Show navigation pill" on the AC page; "Emphasize places" was removed |
| S-R35 | dropped | app-icon cards were removed in M7 |
| S-R36, S-R37, S-R38 | kept | V-SET-15, V-SET-19 |
| S-R39 to S-R44 | kept | data layer |

---
## 7. Groups (V-GR)

Reached from Settings > Groups (`/home/settings/groups`) and by join links. No pill. Roles Owner, Editor and Viewer are shown to users (D:review). Non-owners see their role only: no member list, no member count, no invite (D:R0 Groups; the backend gives members and the join code to the owner only).

### 7.1 Screens

| Screen | Frame | Hierarchy and reading order | Reuse |
|---|---|---|---|
| Hub | [`137:4199`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4199) (empty [`137:4248`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4248), left toast [`137:4291`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4291)) | large title "Groups" > group rows (name, `chip/role` [`145:6119`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=145-6119), owner: member count, chevron) > pinned bottom actions "Create group" (primary), "Join group" (secondary) | `groups_hub_page.dart`; `RoleChip`, `AppButton` |
| Create | name empty [`138:4379`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=138-4379), filled [`138:4449`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=138-4449), creating [`138:4519`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=138-4519) | sheet: title, Name field, Create (disabled until named), Cancel | `SheetContainer`, `AppField` |
| Created and invite | [`138:4600`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=138-4600), invite sheet [`139:4836`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-4836) | "Group created" (or the group name) > QR 170 > code (28-32 bold, 12 % tracking) > link > Share, Copy > Done | `group_invite_members_sheet.dart` pieces, `qr_flutter`, `share_plus` |
| Join | code empty [`140:5765`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5765), wrong [`148:6420`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=148-6420), filled [`140:5831`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5831), error [`140:5897`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5897), joining [`140:6025`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-6025), joined [`140:6049`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-6049) | sheet: title, code field, "Join as viewer" switch (FIGMA CHANGE 6), "Scan QR code", Join, Cancel; joined screen "Joined <name>" + "View group" | `groups_hub_page.dart` join card |
| Scan | [`140:5988`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5988) (torch [`140:5985`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5985)) | camera area, torch button 48, "Enter code instead", Cancel; denied and unavailable states (FIGMA CHANGE 6) | `qr_scan_sheet.dart` |
| Detail (owner) | variant of [`139:4678`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-4678) (FIGMA CHANGE 5) | back > title (group name) + role chip > Members card (avatar, name, role chip, owner can remove others) > "Invite" row > Shared places > Shared events > "Delete group" | `group_detail_page.dart` |
| Detail (editor, viewer) | [`139:4583`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-4583) minus Members and Invite (FIGMA CHANGE 5) | back > title + role chip > Shared places > Shared events > "Leave group" | |
| Leave and delete sheets | leave [`139:4993`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-4993) (component [`141:6599`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6599)), delete group (FIGMA CHANGE 4, replaces [`139:5105`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5105)) | `sheet/with-actions` destructive | `SheetWithActions` |

Spacing: hub rows 8 apart, margin 16, bottom actions 12 apart inside `AppSpacing.lg` padding above the safe area, content padded so the last row clears them. Avatars 36 or 40, initials from the display name.

### 7.2 States

| State | What the user sees | What the user can do |
|---|---|---|
| Hub default | rows with role chips; owner rows show "<n> members" once loaded | open, create, join |
| Hub loading | one skeleton row while the first sync runs | create, join |
| Hub empty | "No shared groups yet" body (G-R5) | create, join |
| Hub error | inline banner "Couldn't sync groups" with Retry (G-R41, G-R46) | Retry, pull to refresh |
| Offline | same banner (offline copy); cached groups shown | |
| Create loading | Create shows a spinner, field disabled | wait |
| Create error | inline message under the field (friendly per failure kind) | retry |
| Join loading | Join shows a spinner | wait |
| Join error | "Code not found" under the field for a missing code; other kinds use the generic group failure copy | edit code |
| Scan permission denied | camera-denied state with "Enter code instead" | enter code, open OS settings |
| Detail loading (owner members) | members row skeleton until the members list loads; failure shows Retry in the card | Retry |
| Group removed while open | detail pops to the hub and shows a notice toast (G-R16, G-R50) | |
| Large text | rows wrap, code stays on one line (scales, wraps by characters only if needed), buttons stack | |
| Dark | tokens; QR keeps dark-on-light modules on a light tile | |

### 7.3 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-GR-1 | Hub order: large title, rows in server order (G-R1), pinned bottom actions "Create group" (filled primary) and "Join group" (secondary). Rows are >= 56 high and open the detail. The bottom actions sit in a safe-area bar; the list pads its end so no row hides behind it At text scale 2.0 on 320 x 640 or in landscape (when the bar would take more than a third of the viewport) the action bar scrolls with the content | frame [`137:4199`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4199), G-R1, G-R4, a11y SC17, A11Y-GLB-8 | widget | DECIDED |
| V-GR-2 | Row content: name (wraps), `chip/role` (icon + "Owner", "Editor" or "Viewer", l10n, not color alone), and for owners only "<n> members" (ICU plural) once `GET /members` has loaded; editors and viewers show the role only | D:review, D:R0 Groups, G1 | widget per role | DECIDED |
| V-GR-3 | Hub data states: skeleton row while the first sync runs; empty copy (G-R5); sync failure banner with Retry; pull to refresh runs `syncAll()`; sync also runs on open and once after create or join (G-R41) The hub exposes the custom action "Refresh" (V-EV-4) | G-R5, G-R7, G-R41, a11y SC23 | widget with fake repo | DECIDED |
| V-GR-4 | Create sheet: Name field (trimmed, required); Create is disabled while the trimmed name is empty; no client-side maximum other than trim and non-empty (Q18); loading shows a spinner; failure shows a friendly inline message, never raw text (G-R40) The Name label shows "Required" and the disabled Create exposes the hint "Add a name to create the group" (V-GLB-13) | frames [`138:4379`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=138-4379)..[`138:4519`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=138-4519), G-R8, G-R40, a11y SC7 | widget | DECIDED |
| V-GR-5 | After a successful create the "Group created" screen shows the QR of `https://fenna.tech/join/<CODE>`, the code, the link, Share (system share sheet) and Copy (clipboard, toast "Invite link copied"), and Done (goes to the group detail as owner). Owner only | frame [`138:4600`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=138-4600), G-R29 | widget; fake share/clipboard | DECIDED |
| V-GR-6 | Join sheet: code field (letters and digits, max 12, shown uppercase, submitted trimmed and uppercased), "Join as viewer" switch (kept; the role is chosen by the joiner), "Scan QR code", Join enabled at >= 4 characters and not while joining; Cancel closes The Invite code label shows "Required" and the disabled Join exposes the hint "Enter the invite code, at least 4 characters" (V-GLB-13) | PD-4, G-R10, G-R11, a11y SC7 | widget | DECIDED |
| V-GR-7 | Join failure: a `NotFoundFailure` on join (HTTP 404, which the client documents as covering the join code) shows "Code not found" under the field with an error icon; every other failure kind uses the generic group failure copy (`groupsFailure*`). Whether the server answers 404 for a rotated code, and which status a revoked device gets (it may surface as forbidden or gone and then shows the generic copy), is unconfirmed until A-2 is answered. The field keeps its text | G5, A-2, G-R40, bridge answer | widget per failure kind: notFound shows the message, forbidden and gone show generic copy | DECIDED |
| V-GR-8 | QR scan: a valid invite (https link, legacy link or a bare 4 to 12 character code) closes the scanner and returns to the Join sheet with the code **prefilled**; the user taps Join (no auto-join); an invalid QR keeps scanning with "This QR code isn't a NavigateMyDay invite."; the torch toggles (48 dp, `selected` semantics); denied or unavailable camera shows its state with "Enter code instead" The scanner overlay (title, instruction, Cancel, torch label, viewfinder outline) sits on a `scrim` layer of at least 0.6 and the area outside the viewfinder is dimmed; in the traversal order "Enter code instead" comes before the camera preview | D:R0 Groups (prefill + tap Join), C-6, G-R37, a11y SC18 | widget with fake scanner | DECIDED |
| V-GR-9 | After a successful join the "Joined <name>" screen shows with "View group" (opens the detail); the hub list already contains the group | frame [`140:6049`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-6049) | widget | DECIDED |
| V-GR-10 | Detail for the **owner**: title + role chip, Members card (avatar initial, name, role chip; owner can remove another member through a destructive confirmation sheet, G-R33), "Invite" (opens the invite sheet with QR, code, link, Share, Copy, Rotate join code), Shared places, Shared events, and "Delete group". Members load when the detail opens (loading skeleton, Retry on failure) Each other member's row is a visible tap target (>= 48 high, trailing chevron or "Remove") that opens the remove sheet; there is no swipe-to-remove and no long press | G8, G-R30, G-R31, G-R33, a11y SC14, A11Y-GR-9 | widget owner | DECIDED |
| V-GR-11 | Detail for **editor and viewer**: title + role chip, Shared places, Shared events, "Leave group". No Members card, no member count, no Invite | D:R0 Groups, C-4 | widget editor/viewer: no members row | DECIDED |
| V-GR-12 | Leave (non-owner): "Leave <name>?" destructive sheet; confirm leaves, pops to the hub and shows the info toast "Left group" (3 s) | frame [`139:4993`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-4993), [`141:6225`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6225), G9 | widget | DECIDED |
| V-GR-13 | Owner cannot leave: the owner's detail has "Delete group" instead of Leave, with the destructive sheet "Delete the group instead" copy ("Owners can't leave a group. Deleting it removes its events and places for everyone."); confirm deletes (`DELETE /groups/:id`), pops to the hub and shows the toast "Group deleted". There is no owner-transfer screen Delete group is a visible 52 dp row, not a gesture | D:review, C-5, G10, a11y SC14 | widget; fake repo records delete | DECIDED |
| V-GR-14 | Shared places and events in the detail are two sections in one scroll (no segmented tabs, no Day sheet): places show name and address (the "Go" pill stays hidden, Q16); events are sorted by start, grouped by local day, times via `intl` with the 24-hour setting (G-R17, G-R18) | brief, G-R17, G-R21 | widget | DECIDED |
| V-GR-15 | If the group disappears while the detail is open (left, deleted, revoked, tombstone) the detail pops to the hub and a toast names it ("Removed from <name>" / "<name> was deleted") (G-R16, G-R50) | G-R16, G-R50 | widget with tombstone | DECIDED |
| V-GR-16 | Invite sheet is owner only; Rotate join code (owner) replaces the group and the shown QR and link, with the success toast "Join code rotated" | G-R29, G-R30 | widget | DECIDED |
| V-GR-17 | Roles are l10n strings (`GroupRole.label` moves out of code); a Viewer chip exists (same outline style as Editor); chips have icon + text | G11, `chip/role` | unit: labels; widget | DECIDED |
| V-GR-18 | A join link opens the hub and presents the Join sheet with the code prefilled (Join not pressed, no network call); a second link while the sheet is open replaces the prefilled code; a link that arrives while the hub is already open does not stack a second hub | PD-4, NC-3, V-NAV-19 | widget + router | DECIDED |
| V-GR-19 | Failures use friendly copy per failure kind (offline, timeout, unauthorized, forbidden, notFound, conflict, gone, badRequest, server, invalidResponse, storage); raw exception text is never shown; errors on actions without a sheet use the error toast | G-R40 | widget per kind | DECIDED |
| V-GR-20 | At >= 1.3 hub rows wrap, bottom actions stack (Create above Join), the invite code stays one line and scales (QR fixed at `AppSizes.qr`, other content scrolls), Share and Copy stack Bottom action bars scroll with the content above a third of the viewport (V-GR-1) | 1.5, a11y SC17 | widget at 2.0 on 320 dp | DECIDED |
| V-GR-21 | Semantics: hub rows read "<name>, <role>[, <n> members]"; the QR has the label "Invite QR code for <name>" and the code is selectable text; the torch is "Flashlight, on/off" | NC-11 | semantics test | DECIDED |

### 7.4 Old Groups rules (`docs/design/groups/spec.md`)

| Old rules | Status | Note |
|---|---|---|
| G-R1 | kept | |
| G-R2, G-R3 | superseded | already replaced by M3 (no selection) |
| G-R4 | changed | role chip, member count for owners only (V-GR-2) |
| G-R5, G-R6, G-R7 | kept | skeleton and retry banner are built (V-GR-3) |
| G-R8 | changed | create is a sheet with Create disabled until named (V-GR-4) |
| G-R9 | changed | success goes to the created and invite screen, not a snackbar |
| G-R10, G-R11, G-R12 | kept | "Join as viewer" is kept (PD-4) |
| G-R13, G-R14 | kept | data-layer fixes from M3 |
| G-R15 | changed | the detail has no Events / Places / Day sheet segments; sections in one scroll (V-GR-14) |
| G-R16 | kept | auto-pop with notice (V-GR-15) |
| G-R17 to G-R20 | kept | |
| G-R21 | changed | Go stays hidden |
| G-R22 | kept | no group place or event editing UI |
| G-R23 to G-R28 | dropped | Day sheet removed earlier |
| G-R29 | changed | invite is owner only (Q23); sheet restyled |
| G-R30 | kept | |
| G-R31 | changed | members visible to owners only |
| G-R32, G-R33 | kept | |
| G-R34 | changed | owner: "Delete group instead"; non-owner: Leave; both with `sheet/with-actions` |
| G-R35, G-R36 | kept | fakes only in demo and tests |
| G-R37 | changed | scan prefills the code, user taps Join (kept); restyled; denied state |
| G-R38 to G-R55 | kept | data layer and sync |

---
## 8. Onboarding (V-ONB)

Fresh install flow: native launch screen (no in-app splash, R9), then 6 counted steps, then Home with the one-time coach mark. The router shows it at `/onboarding` while `!hasOnboarded` (V-NAV-20). No pill. D:R0 Onboarding: keeps "Join a shared group", asks notification permission as a step, coach mark on fresh installs only. The Assisted Care toggle and the "Privacy-First" card leave onboarding.

### 8.1 Screens

| Step | Frame | Hierarchy and reading order | Reuse |
|---|---|---|---|
| Splash | [`124:618`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-618) (branding [`122:118`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=122-118)) | F1 icon, wordmark; no controls | native launch screens carry F1 (R9-1) |
| 1 Welcome | [`124:644`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-644) | progress > app icon > headline > one line > three feature cards > Continue > "Join a shared group" text button | `onboarding_flow.dart` (rewrite per step widget) |
| 2 Calendar | [`124:699`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-699), prompt n/a (OS) | progress, Back > headline, text > source rows (Apple on iOS, Google, Microsoft; official logos) > Continue, Skip | `CalendarAccounts.connect` |
| 3 Location | [`124:776`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-776) | progress, Back > icon, headline "Live travel time", text > "Allow location" (primary), "Not now" | `PermissionService.requestLocation` |
| 4 Notifications | new (FIGMA CHANGE 10) | progress, Back > icon, headline, text about leave-by alerts > "Allow notifications" (primary), "Not now" | `requestNotifications` |
| 5 Maps and mode | [`124:829`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-829) | progress, Back > Maps app radio rows (iOS only) > Default travel mode segmented/4 > Continue | `AppRadioRow`, `AppSegmented` |
| 6 Theme | [`124:884`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-884) | progress, Back > 4 `theme-card`s (Earth preselected) > Light/Dark/System segmented/3 > "Finish" | `ThemeCard` |
| Coach mark | [`124:969`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-969) | Home with a dark bubble above the pill: "Tap anywhere to bring it back" and "Got it" | `CoachMark` |

Chrome: `progress` [`119:108`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-108) (segments plus the text "Step n of 6" for assistive tech), Back chevron 48 dp at the leading edge on steps 2 to 6, the primary action in a bottom action bar inside the safe area with 12 between buttons, content above it scrolls. Margins 16, content max width 640.

### 8.2 States

| State | What the user sees | What the user can do |
|---|---|---|
| Default | the step as in the frame | Continue, Back, Skip / Not now |
| Loading | Calendar Continue shows a spinner while the OS prompt or sign-in sheet is open; Location and Notifications buttons show a spinner during the prompt | wait |
| Error | Calendar: inline message under the rows ("Couldn't connect <source>. Try again or skip.") for a failed sign-in; the step stays. A cancelled prompt shows no message | retry, Skip |
| Permission denied | Location and Notifications: the step moves on after a denied answer; the result is visible later (Home location banner, Reminders warning) | continue |
| Empty | not applicable | |
| Large text | content scrolls above the action bar; the bar's buttons stack and grow; progress text wraps | |
| Dark | tokens (the launch screen shows the F1 dark icon in dark mode) | |

### 8.3 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-ONB-1 | The flow has the native launch screen and six counted steps in this order: Welcome, Calendar, Location, Notifications, Maps and mode, Theme. Step state is local and not persisted; relaunching restarts at Welcome. Choices made on earlier steps apply and persist immediately | D:R0 Onboarding, S-R8 | widget: step order and count | DECIDED |
| V-ONB-2 | Chrome on steps 2 to 6: Back chevron (48), progress ("Step n of 6" semantics and segments), a primary Continue (or the named action) and, where optional, a text secondary: Calendar "Skip", Location and Notifications "Not now"; Maps and Theme have none. The last step's action is "Finish" On every step change (Continue, Back, Skip, Not now) focus moves to the new step's heading and "Step <n> of 6: <heading>" is announced once; progress is one node "Step <n> of 6" read before the heading (segments excluded) | brief, frames, a11y SC12, A11Y-ONB-2 | widget per step | DECIDED |
| V-ONB-3 | Welcome: three feature cards (copy reworded to what ships), Continue, and the "Join a shared group" text button, which completes onboarding and then opens the Groups hub with the Join sheet; the router goes `/home/settings/groups` after `completeOnboarding()` (guarded against a double tap) | D:R0 Onboarding, S-R4, NC-4 | widget + router; fake settings sees `hasOnboarded` true | DECIDED |
| V-ONB-4 | Calendar: rows Apple (iOS only), Google, Microsoft with official logos; the default selection is Apple on iOS and Google on Android; Continue calls `CalendarAccounts.connect(source)` (Apple: OS calendar prompt; Google and Microsoft: provider sign-in). `Ok` advances. `Err(CancelledFailure)` (a dismissed prompt or sign-in) keeps the step with **no message** (a cancel is not a failure). Any other `Err` keeps the step and shows the inline message. Skip advances without connecting. This is new wiring: onboarding has no connect call today | D:R0, O3, S-R11, Q7, bridge answer | widget with fake accounts: ok advances, cancelled stays silent, failure shows the message | DECIDED |
| V-ONB-5 | Location: "Allow location" calls the real location request; "Not now" does not; both advance whatever the answer. A denied answer is not an error here | D:R0, O4, M13 | widget with fake permission service | DECIDED |
| V-ONB-6 | Notifications: "Allow notifications" requests the notification permission; "Not now" skips it; both advance. The `leaveByReminders` setting is not changed by this step: after "Not now" or a denial reminders stay on and Settings > Reminders shows the "Allow notifications" banner (V-SET-6) | D:R0 Onboarding, O5, D:spec open items | widget: setting unchanged; Reminders banner after a denial | DECIDED |
| V-ONB-7 | Maps and mode: Maps app radio rows (hidden on Android, S-R31), default travel mode segmented in the order Drive, Transit, Walk, Bike; both preselected with the platform maps app and Driving; changes apply at once | O6, S-R15, brief | widget per platform | DECIDED |
| V-ONB-8 | Theme: four theme cards with Earth preselected (the default value, not a stored choice until the user taps), Light/Dark/System; choosing a card re-themes the screen at once (no animation); "Finish" calls `completeOnboarding()` and the router goes to `/home` | O7, brief | widget: theme changes live; finish routes home | DECIDED |
| V-ONB-9 | Coach mark: shown once on Home after onboarding, only on fresh installs (not after Replay and not for existing installs), and **only when auto-hide can happen**: it is suppressed and `coachMarkSeen` is set when `accessibleNavigation` or "Always show navigation" is on. It is a non-modal bubble above the pill with "Tap anywhere to bring it back", "You can keep it on screen in Settings." and a 48 dp "Got it"; announced once politely, no initial focus, in the traversal just before the pill; "Got it", Escape or any pointer down dismisses it and sets `coachMarkSeen`; while it is visible the pill is held visible and the idle timer is stopped. A migration sets `coachMarkSeen` true for rows with `has_onboarded = 1` | D:R0 Onboarding, O8, M-6, PD-12, a11y SC10, SC25, A11Y-ONB-9 | widget; migration test; widget with the flag: not shown and flag set | DECIDED |
| V-ONB-10 | Back: the chevron and Android back go to the previous step with choices kept; on Welcome Android back exits the app; there is no edge-swipe back on iOS | S-R9, NC-13 | widget | DECIDED |
| V-ONB-11 | Splash: the native launch screen (iOS `LaunchScreen.storyboard`, Android launch theme and the Android 12+ system splash) shows the F1 icon centred on the page background, light or dark with the system mode, no wordmark. There is no in-app splash and no timer: a fresh launch goes straight to Welcome, a regular launch to Home; Replay starts at Welcome | frame [`124:618`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-618), O1, brief, D:Marcus 2026-11-17 (native splash) | assets present (launch storyboard, drawables, v31 styles); widget: first frame of a fresh install is Welcome | DECIDED |
| V-ONB-12 | Replay onboarding (About) restarts at Welcome without the splash and without the coach mark; the existing choices are shown preselected; finishing returns to `/home`; killing the app mid-replay does not show onboarding again (session-only) | S-R5, Q4 | widget | DECIDED |
| V-ONB-13 | A join link received during onboarding keeps the code, completes onboarding when the user finishes or taps "Join a shared group", then opens the hub with the code prefilled | NC-3, P3 | widget + router | DECIDED |
| V-ONB-14 | Entrance: on each step the content blocks (headline, text, cards, actions) enter with opacity and a 12 dp rise, staggered 100 ms, `slow` / `standard`, inside `FadeTransition(alwaysIncludeSemantics: true)` so the semantics tree is complete from frame 0 and every action is focusable and tappable during the animation. Back uses opacity only. With Reduce Motion there is no stagger and no rise: all blocks fade together in one `fast` step | better-ui, a11y SC11, A11Y-ONB-8 | widget with `disableAnimations`; no `Transform` under `disableAnimations`; semantics at frame 0 | DECIDED |
| V-ONB-15 | The primary action is always reachable: the action bar stays inside the safe area, buttons use `minHeight`, content scrolls above; at 2.0 on 320 x 568 nothing is clipped The action bar scrolls with the content when it would take more than a third of the viewport (2.0 on 320 x 640, or landscape) | 1.5, a11y SC17, A11Y-GLB-8 | widget | DECIDED |
| V-ONB-16 | Semantics: progress "Step n of 6"; each source row and theme card is a radio with `selected`; the coach mark is announced once through `A11yAnnouncer` (not also a live region) and dismissible by "Got it"; focus follows V-ONB-2 | NC-11, a11y SC12 | semantics test | DECIDED |

### 8.4 Old onboarding rules (`docs/design/settings/spec.md` S-R8 to S-R16)

| Old rule | Status | Note |
|---|---|---|
| S-R8 | changed | 6 steps: Welcome, Calendar, Location, Notifications, Maps and mode, Theme |
| S-R9 | changed | progress, Back, Skip / Not now, Android back = previous step |
| S-R10 | changed | copy reworded; Join link kept |
| S-R11 | changed | real connect, platform defaults |
| S-R12 | kept | debug recovery preview moves to About (dev/demo) |
| S-R13 | changed | split into Location and Notifications steps with real requests |
| S-R14 | dropped | |
| S-R15 | changed | Assisted Care toggle removed; order Drive, Transit, Walk, Bike |
| S-R16 | kept | |

---

## 9. Start directions (V-DIR)

One sheet, always shown, before the maps hand-off, from: Home hero Directions, Home place pill, Home later-today detail, Events detail Directions. Assisted Care keeps its direct hand-off (V-AC-6). The mock map and End screens are dropped: the real Maps app opens (D:R0).

### 9.1 Screens

| Screen | Frame | Hierarchy | Reuse |
|---|---|---|---|
| Starting directions sheet | event [`139:5250`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5250), place pill [`139:5287`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5287), Google variants [`139:5320`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5320), component [`137:4534`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4534) | grabber > "Starting directions" > destination name + address > mode (icon, label) > ETA "<n> min" > "Leave by <t>" > announce line (only when Announce is on) > primary "Open in <Maps app>" > Cancel | new `StartDirectionsSheet`, `AnnouncedDirections`, `buildAnnouncement` |
| Hand-off | [`139:5357`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5357), [`139:5385`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5385), Google [`139:5413`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5413) | "Opening <Maps app>…" with a spinner and Cancel | |
| Mock maps | [`139:5441`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5441), [`139:5548`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5548) | removed | |

Sheet padding 20, rows 12 apart, buttons 52 min, 12 apart; max height 90 %, scrolls at large text.

### 9.2 States

| State | What the user sees | What the user can do |
|---|---|---|
| Default | sheet as above | Open, Cancel, scrim |
| ETA pending | ETA row "Updating…" and no Leave by | Open |
| ETA unknown | no ETA row, no Leave by (Android before the proxy is deployed, no location permission) | Open |
| Announce preview loading | announce line shows a spinner for up to 3 s (geocode budget) | Open |
| Announce off | no announce line | Open |
| Hand-off waiting | "Opening <Maps app>…" while speech or geocode runs (up to about 11 s with Announce on) | Cancel |
| Error | sheet closed, error toast "Couldn't open Maps" | retry from the origin screen |
| Large text / dark | scrolls, buttons stack; tokens | |

### 9.3 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-DIR-1 | The sheet always shows; it is opened by the hero Directions, a place pill, the Home detail Directions and the Events detail Directions (above the detail sheet; Cancel returns to it). It reads the tapped destination (event or place), never a fixed one | D:R0 Start directions, PD-12, D1 | widget per entry point; place pill shows that place | DECIDED |
| V-DIR-2 | Content: destination title and address, mode (effective mode for events, default mode for places), ETA "<n> min" when known, "Leave by <time>" for events when the ETA is known (V-HOME-7) and "Leave by Now" for a place destination, the announce line "Announcing: <sentence>" only when `announceDestination` is on, "Open in <Maps app>" and Cancel | frames [`139:5250`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5250), [`139:5287`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5287) | widget with fake ETA and settings | DECIDED |
| V-DIR-3 | The Maps app name comes from `MapsAppPreference.resolve` (so Android and an unavailable stored choice read "Google Maps") | D3 | widget per platform | DECIDED |
| V-DIR-4 | The announce line shows the exact sentence that will be spoken, built asynchronously by `buildAnnouncement` (place: name only; event: title and short address; out-of-area suffix). While it computes the line shows a spinner for at most 3 s, then the base sentence; it never blocks Open | M12, M13, D2 | fakeAsync with slow fake geocoder | DECIDED |
| V-DIR-5 | Open closes the sheet and calls `AnnouncedDirections.open`. With Announce off Maps opens at once and no hand-off screen shows. With Announce on, the hand-off screen shows "Opening <Maps app>…" with Cancel while speech runs (8 s timeout) and then Maps opens | PD-12, D4 | widget with fake announcer and launcher | DECIDED |
| V-DIR-6 | Cancel on the hand-off stops the speech (`DestinationAnnouncer.stop()`) and the pending launch and returns to the origin screen; this needs the cancellable `AnnouncedDirections.open` (A-3). A second Open while one is running is ignored (single flight) | A-3, D4 | unit: stop called, launcher not called | DECIDED |
| V-DIR-7 | The mock map and End screens do not exist; leaving the app is the end of the flow | D:R0, C-11, D5 | no widget for them | DECIDED |
| V-DIR-8 | If the launch fails the error toast "Couldn't open Maps" (`mapsOpenFailed`) shows on the origin screen | D6, H-R26 | widget: failing launcher | DECIDED |
| V-DIR-9 | Dismissal: scrim tap, swipe down, Android back and Cancel are equivalent; none triggers speech or a launch | NC-13 | widget | DECIDED |
| V-DIR-10 | Semantics: the sheet title is the route label and the **initial accessibility focus** (never "Open in <Maps app>", so a screen-reader user hears the destination and ETA first); keyboard Tab reaches Open in one step; the announce line is read as text; the hand-off spinner is a polite announcement ("Opening <Maps app>") through `A11yAnnouncer` | NC-11, a11y SC9, A11Y-DIR-1 | semantics test | DECIDED |
| V-DIR-11 | Announce destination with a screen reader running (`accessibleNavigation`, or TalkBack or VoiceOver detected): the app's own TTS is **not** used; the sentence is sent once, politely, through `SemanticsService.sendAnnouncement` (the shared `A11yAnnouncer`), and Maps then opens by the hand-off rules without waiting (there is no completion signal). Without a screen reader the TTS path is unchanged. Siri and CarPlay are unchanged (native) | D:PD-A2, a11y D-2 | unit: with the flag the TTS fake is not called and the announcer receives the sentence; device check 14 records whether the announcement is heard | DECIDED |

Old rules: H-R23 (directions hand-off), H-R26 (failure copy), R25 and H-R28 (Events and Home directions) are **changed** as described in V-DIR-1..8; M12 announce and M13 ETA behavior is **kept**.

---
## 10. System states (V-SYS)

Shared loading, banner, toast and confirmation patterns. Components are built once in R2-2 and used by every area (R10-2 sweeps usage).

### 10.1 Screens and components

| Item | Frame | Structure | Widget |
|---|---|---|---|
| Launch | [`141:5054`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5054) | native launch screen with F1; no in-app spinner | native assets (R9) |
| Skeletons | Home [`141:5081`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5081), Events [`141:5130`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5130) | static shapes: line, pill, circle, hero, row, in the geometry of the loaded layout | `AppSkeleton` [`119:217`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-217) |
| Hero updating | [`141:5220`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5220) | inline spinner and "Updating travel time…" | `HeroNextStop` |
| Pull to refresh | [`141:5325`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5325) | "Updating events…" label above the list | list refresh |
| Button loading | [`141:5377`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5377) | spinner + label inside the button, same size | `AppButton` [`117:88`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=117-88) |
| Banners | components [`141:5637`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5637), offline [`141:5713`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5713), sync failed [`141:5898`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5898), location off [`141:5805`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5805) | icon, text, optional action; full width minus margins; inline under the header; pushes content | `AppBanner` [`119:173`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-173) |
| Toasts | maps failed [`141:5957`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5957)/[`141:5984`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5984), place saved [`141:6017`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6017)/[`141:6066`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6066), event deleted [`141:6119`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6119)/[`141:6170`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6170), left group [`141:6225`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6225)/[`141:6262`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6262) | icon, text, optional action (Undo); floating above the pill clearance | `AppToast`, `ToastHost` [`119:202`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-202) |
| Confirmation sheets | [`141:6542`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6542), [`141:6561`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6561), [`141:6580`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6580), [`141:6599`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6599), [`141:6618`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6618), [`141:6637`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6637), [`141:6656`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6656) | grabber, title, one-line consequence, action button, Cancel | `SheetWithActions` [`141:6541`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6541) |

Confirmation sheet catalogue (kind = primary or destructive; the action label states the outcome, Cancel is a text button below it):

| Sheet | Kind | Opened from |
|---|---|---|
| Delete event | destructive | Events detail Delete |
| Delete place | destructive | Place editor "Delete place" |
| Unpin from Home | primary | Places pin button on a pinned row |
| Leave group | destructive | Group detail (non-owner) |
| Delete group | destructive | Group detail (owner) |
| Remove calendar account | destructive | Settings > Calendars Disconnect |
| Turn off reminders | primary | Settings > Reminders toggle off |
| Discard changes | destructive | Event and place editors with unsaved changes |
| Move to shared group | primary | Place editor |

### 10.2 States

| State | What the user sees | What the user can do |
|---|---|---|
| Loading | skeleton or button spinner; never a blank screen | |
| Empty | each screen's own empty state (see areas) | |
| Error | banner (screen-level, persistent) or toast (action result, temporary) | Retry, Fix, Undo |
| Offline | warning banner; cached data stays | |
| Permission denied | the owning screen's banner or empty state (Home location, Events calendar, Settings reminders, Groups camera) | open OS settings |
| Large text | banners and toasts grow and wrap, actions >= 48 high, nothing clipped | |
| Dark | tokens | |

### 10.3 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-SYS-1 | There is no in-app launch loader: the native launch screen carries F1 and the first Flutter frame shows the screen's skeleton or data | O1, Y1 | no timer widget on regular launch | DECIDED |
| V-SYS-2 | Skeletons are static (no shimmer), use the exact geometry of the loaded content, appear only if loading exceeds 150 ms and stay >= 300 ms, and are replaced without layout shift. They are excluded from semantics except one polite label "Loading" | brief, frames, better-ui | fakeAsync; widget: sizes equal | DECIDED |
| V-SYS-3 | Banner kinds: info (`primarySoft`), success, warning (`warningSoft`), error. Each has an icon and text; success and error use `surface` with a status outline; color is never the only cue. Optional action = text button >= 48 high. Banners are inline, push content (never overlay), and are announced once through `A11yAnnouncer` when they first appear (polite, assertive for errors); they are not also `liveRegion` and the text stays readable by swipe | frames [`141:5637`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5637), tokens.md 3.1, a11y SC19 | widget per kind; semantics | DECIDED |
| V-SYS-4 | At most one banner per screen. Home: offline over location off. Events: sync failed over offline. A banner clears itself when its condition ends (successful refresh, permission granted); it has no dismiss button | design, V-HOME-13, V-EV-21 | widget with two conditions | DECIDED |
| V-SYS-5 | Sync-failed banner copy depends on the failure kind (offline or timeout, needs re-auth, admin consent required, access denied, other); re-auth and consent kinds have an action that opens Settings > Calendars; others have Retry | Y6, M-9 | widget per kind | DECIDED |
| V-SYS-6 | Toast kinds: info, success, warning, error; icon + text (+ optional action >= 48 high). Floating, centered, max width screen minus 32, anchored above `NavPillClearance` (also while the pill is hidden), never over the pill. Duration is the base time times `clamp(textScale, 1.0, 2.0)`: 3 s (`AppMotion.toast`), 5 s with an action (`toastAction`), 5 s for errors. The timer pauses while a pointer is down on the toast, while keyboard or accessibility focus is inside it and while the app is inactive, then resumes with the remaining time. **Persistent mode** (`accessibleNavigation` true, or "Always show navigation" on, V-NAV-28): toasts with an action (Undo, Retry, Open settings) and error toasts have no timer, show a 48 dp Dismiss button and stay until the action runs, they are dismissed or the branch is left. One toast at a time, queued in order, each shown for its full time; a later toast waits behind a persistent one and never replaces it. Enter `medium` with a 12 dp rise, exit `fast`; Reduce Motion: opacity only | frames, V-NAV-14, a11y SC6, D:PD-A1, A11Y-SYS-4, A11Y-SYS-5 | fakeAsync queue; widget position; fakeAsync: duration x scale; pause on focus; flag or toggle: no timer, Dismiss present, queue waits | DECIDED |
| V-SYS-7 | Toasts and banners are announced when first shown through the single `A11yAnnouncer`, the only caller of `SemanticsService.sendAnnouncement` (the deprecated `SemanticsService.announce` is not used): polite for success, info and warning; assertive only for errors that block the current task. De-duplicated (same text within 1 s), queue of at most 3, delayed until the route transition has finished and focus is restored (about 400 ms after a pop). A toast is not also a `liveRegion` | NC-11, a11y SC6, SC19, a11y D-2 | semantics live region; mock `SystemChannels.accessibility`: text, assertiveness, once; grep: no `SemanticsService.announce(` | DECIDED |
| V-SYS-8 | Toast catalogue and kinds: "Couldn't open Maps" (error), "Place saved" (success), "Pinned to Home" (success), "Event added" (success), "Event deleted" + Undo (info), "Left group" (info), "Group deleted" (info), "Invite link copied" (success), "Join code rotated" (success), group removal notices (info). All `SnackBar` use for these messages is replaced by `ToastHost` (R10-2) | brief, frames | grep: no `SnackBar` in v2 features | DECIDED |
| V-SYS-9 | `SheetWithActions`: grabber, title, one line, action button (kind), Cancel (text) below; dismiss by scrim, swipe down or back equals Cancel; the destructive action is never the initial focus; initial focus is the title. Present `slow` slide, exit `fast`; Reduce Motion fades. At >= 1.3 buttons stack and the sheet scrolls | frame [`141:6541`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6541) | widget; focus test | DECIDED |
| V-SYS-10 | Button kinds: primary, secondary, destructive, text x states default, pressed, loading, disabled. Pressed: `scrim` 10 % (light) or `onAccent` 12 % (dark) overlay plus scale 0.96; loading: spinner + label, same width, keeps focus, `Semantics(busy)` and ignores taps (it does not become non-focusable); disabled: opacity 0.4 and not scaling. Min height 52, min width by label, hit area 48 A disabled control exposes `enabled: false` and a reason hint (V-GLB-13) | frame [`117:88`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=117-88), tokens.md 5, a11y SC21, A11Y-SYS-6 | widget per state | DECIDED |
| V-SYS-11 | Offline detection is derived from the last refresh outcome (no connectivity package); offline clears on the next successful refresh | H10, M-9 | unit | DECIDED |
| V-SYS-12 | Skeleton, banner, toast and sheet colors use palette roles only; they must meet contrast in all 8 palettes (V-GLB-4) | tokens.md | unit contrast | DECIDED |

Old rules: Home H-R34/H-R35, Events R26 and Places P-R46/P-R47 are **changed** to use these components; Groups G-R7 and G-R39/G-R40 are **kept** with these components.

---

## 11. Assisted Care (V-AC)

One screen for a care recipient; the pill modes are in V-NAV-22. No Figma frame exists for Assisted Care in v2: layout follows `lib/features/assisted_care/assisted_care_home_page.dart` restyled with the v2 tokens (FIGMA CHANGE 16). Old frames `78:339` and `78:417` are baseline only.

### 11.1 Screen

| Screen | Hierarchy and reading order | Reuse |
|---|---|---|
| AC Home | date line > heading "Your next stop" with the Settings gear (48) > hero card (overline `Starts at / Started <time>`, title, metadata, "Take me there" 54 high) > "Later today" card (optional, `showLaterToday`) > "<group> places" or "Saved places" heading > places grid > clearance when the pill is on | `AssistedCareHomePage`, `HeroNextStop` styling |

### 11.2 States

| State | What the user sees | What the user can do |
|---|---|---|
| Default | as above | Take me there, row, place card, gear, pull to refresh |
| Loading | none (places load in < 100 ms and show empty meanwhile, AC-R26) | |
| Empty | all-clear hero (AC-R10); places heading hidden when no cards (Q5) | places |
| Error | none shown: a failed group sync keeps what is loaded; failed hand-off shows the error toast | |
| Permission denied | personal stops absent, group stops still shown, no permission UI (Q7) | caregiver fixes it in Settings |
| Large text | one-column places grid, cards size to content, text follows system scale | |
| Dark | tokens | |

### 11.3 Behavior rules

| ID | Rule | Source | Testable how | Status |
|---|---|---|---|---|
| V-AC-1 | Content and data rules are unchanged: hero, Later today, Quick Places, group events, group sync once per launch and pull to refresh (AC-R1..AC-R40 as decided) Pull to refresh exposes the custom action "Refresh" (V-EV-4) | AC-R1..AC-R40, a11y SC23 | existing `assisted_care` tests | DECIDED |
| V-AC-2 | The gear (48 x 48, label "Settings") pushes `/home/settings`; Settings has the back chevron; in no-pill mode this is the only way out | AC-R3, AC-R37 | widget | DECIDED |
| V-AC-3 | A reminder tap in no-pill mode opens the event detail sheet over AC Home (`/home/event/:id`); closing it returns to AC Home; it no longer does nothing | D:R0 AC, NC-2, V-NAV-22 | router + widget | DECIDED |
| V-AC-4 | "Show navigation pill" (Settings > Assisted Care, default off): on, the pill appears and Events and Places are reachable with AC Home as the Home branch; off, AC Home is the only screen (V-NAV-22) | D:R0 AC | widget both | DECIDED |
| V-AC-5 | "Simple display" has no row and no effect; the stored column is ignored | D:R0 AC, AC-R31 | grep: no consumer | DECIDED |
| V-AC-6 | Directions from AC stay direct (hero "Take me there", Later today rows and place cards open the maps app without the Starting directions sheet), with the failure shown as the error toast. AC keeps "Starts at" with no leave-by and no ETA | AC-R7..AC-R9, AC-R15, AC-R25, AC-R38 | widget with fake launcher | DECIDED |
| V-AC-7 | The places grid has no fixed aspect ratio: cards size to content with a minimum height, one column at text scale >= 1.3 or narrow width; the date line uses `intl` and `currentNowProvider` | AC-R4, AC-R22, Q15 | widget at 2.0 on 320 dp | DECIDED |
| V-AC-8 | Tap targets: gear 48, Later today rows >= 48, hero button 52 visual with a hit area >= 48 (matches the default hero), place cards >= 72 | AC-R37 | widget | DECIDED |
| V-AC-9 | The AC screen shows no banners and no skeletons (a care recipient cannot act on them); errors appear only as toasts for actions | AC-R26, Q7 | widget | DECIDED |
| V-AC-10 | With the pill on, AC Home pads its end by `NavPillClearance` (V-NAV-14) | V-NAV-14 | widget | DECIDED |

Old rules: AC-R1 is **changed** (modes in V-NAV-22; `showPageBar` is "Show navigation pill"); AC-R2 **kept** (V-NAV-24); AC-R3 **changed** (V-AC-2); AC-R4..AC-R40 **kept** except AC-R22 **changed** (V-AC-7), AC-R29 **changed** (V-SET-13: Simple display removed) and AC-R31 **changed** (V-AC-5); AC-R37 **kept**.

---
## 12. Component mapping (R2 builds these)

Folder proposal `lib/ui/` (the R2-2 work order confirms it). Every widget reads tokens from `lib/theme/` and strings from `app_en.arb`; each has a light and dark golden at 1.0 and 1.3 text (R2-3). Figma components are in section `114:6`.

| Figma component | Node | Flutter widget | Props and states |
|---|---|---|---|
| `btn` | [`117:88`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=117-88) | `AppButton` | `kind` primary / secondary / destructive / text; `loading`, `enabled`; `label`, `leading`, `expand`; pressed per V-SYS-10 |
| `toggle` | [`117:101`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=117-101) | `AppSwitch` | `value`, `onChanged`, disabled; 51 x 31 visual, 48 hit |
| `segmented/4`, `segmented/3` | [`117:144`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=117-144), [`117:181`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=117-181) | `AppSegmented<T>` | `segments`, `value`, `onChanged`, `stackWhenTight` (becomes radio rows when labels don't fit) |
| `row/radio`, `row/checkbox` | [`119:16`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-16), [`119:31`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-31) | `AppRadioRow`, `AppCheckboxRow` | `title`, `subtitle`, `selected`, leading logo or color dot, trailing lock + "Read-only"; `selected` semantics |
| `chip` | [`119:42`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-42) | `AppChip` | `label`, `selected`, `enabled`; 48 dp hit area built in |
| `field` | [`119:70`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-70) | `AppField` | `label`, `hint`, `errorText`, `maxLength`, `trailing` (clear), `loading`, focus ring `primary` |
| `progress` | [`119:108`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-108) | `StepProgress` | `step`, `total`; semantics "Step n of total" |
| `nav/large-title` | [`119:129`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-129) | `LargeTitleBar` | `title` (wraps by character), `minHeight`, `leading` (back 48), `trailing` (48 action, e.g. "+") |
| `sheet/container` | [`119:136`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-136) | `SheetContainer` | grabber, `AppRadius.sheet`, padding `xl`, max height 90 %, scrolls, keyboard inset |
| `sheet/with-actions` | [`141:6541`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6541) | `SheetWithActions` | `kind` destructive / primary, `title`, `body`, `actionLabel`, `cancelLabel`, callbacks |
| `banner` | [`119:173`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-173) | `AppBanner` | `kind` info / success / warning / error, `text`, optional `action` |
| `toast` | [`119:202`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-202) | `AppToast`, `ToastHost`, `ToastController` | `kind`, `text`, optional `action` (Undo), duration, pause, persistent mode with 48 dp Dismiss, queue, pill clearance |
| `skeleton` | [`119:217`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-217) | `AppSkeleton` | `kind` line / pill / circle / hero / row; static |
| `nav/pill` | [`121:105`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-105) | `NavPill` | `selectedIndex`, `onSelect`, `visible` (fade), items with `Semantics` per V-NAV-4; grows with text |
| `home/header` | [`121:114`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-114) | `HomeHeader` | `date`, `onGear` (48) |
| `pill/place`, `pill/add-pin` | [`121:139`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-139), [`121:152`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-152) | `PlacePill`, `AddPinPill` | `icon`, `label`, `onTap`; 44 visual, 48 hit area built in |
| `btn/pin` | [`121:164`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-164) | `PinButton` | `pinned`, `onChanged`, `placeName` for semantics; 48 dp |
| `hero/next-stop` | [`121:219`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-219) | `HeroNextStop` | `state` default / updating / empty; overline, ETA chip, headline, title, metadata, ETA line, Directions |
| `row/event` | [`121:236`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-236) | `EventRow` | title, subtitle, trailing badge (lock, group, ETA), chevron; Home variant and Events variant |
| `row/place` | [`121:254`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-254) | `PlaceRow` | `icon`, `name`, `address`, `pinned`, `onPin`, `onTap` |
| `row/setting` | [`121:272`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-272) | `SettingRow` | badge icon + color, `title`, `value`, chevron |
| `settings/row-toggle` | [`131:798`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=131-798) | `SettingsToggleRow` | `title`, `subtitle`, `value`, badge; one semantics node |
| `theme-card` | [`124:609`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-609) | `ThemeCard` | `scheme`, `selected`; previews its own palette |
| `picker/icon-cell` | [`132:1274`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1274) | `IconPickerCell` | `iconKey`, `selected`; 16 keys from V-PL-12 |
| `row/suggestion` | [`132:1319`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1319) | `SuggestionRow` | `main`, `secondary`, pressed state |
| `sheet/start-directions` | [`137:4534`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4534) | `StartDirectionsSheet` | destination, address, mode, ETA, leave by, `announce` line, maps app; hand-off state |
| `groups/qr-placeholder` | [`138:4340`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=138-4340) | `InviteQr` | `data` (real QR via `qr_flutter`), size 170, light tile in dark mode |
| `groups/torch` | [`140:5985`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5985) | `TorchButton` | `on`, `onChanged`; 48 dp |
| `chip/role` | [`145:6119`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=145-6119) | `RoleChip` | `role` Owner / Editor / Viewer, icon + text |
| `avatar/initial` | [`145:6126`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=145-6126) | `AvatarInitial` | `initial`, `size` 36 / 40, fill and initial color |
| `events/dt-chip` (local) | [`133:3078`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3078) | `DateTimeChip` (events feature) | date, time, `onTap`; 48 dp hit area built in (visual 35); stacks at large text; opens the native picker (V-EV-14) |
| Coach mark (no component) | [`124:969`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-969) | `CoachMark` | bubble, text, 48 dp "Got it", non-modal, anchored above the pill |
| `ph/<name>`, `ph/<name>-fill` | [`114:318`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-318), [`114:319`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-319) | `AppIcons` (R2-1) | Phosphor regular and fill map; `CupertinoIcons` removed |
| `sys/StatusBar`, `sys/HomeIndicator` | [`117:14`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=117-14), [`117:28`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=117-28) | not built | device chrome; use safe areas |

---

## 13. FIGMA CHANGE list (for R0-4)

Frame link base: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>`. Items 1 to 13 refine the list in `feasibility.md` with the decisions; 14 to 22 are new, and 23 to 31 come from the accessibility audit (`a11y.md` section 9.1, merged and de-duplicated: its items 3, 6, 8, 10 and 13 extend items 13, 6, 10, 5 and 21).

1. FIGMA CHANGE: [`133:3368`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3368) Remove the `All-day row` from the 12 Events editor frames (D:review); keep no Notes field (D:R0, dropped) and remove it from the same frames if present.
2. FIGMA CHANGE: [`133:4944`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4944) Make the `calendar field` read-only on edit (no caret) in [`133:4944`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4944), [`133:5073`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5073), [`133:5256`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5256).
3. FIGMA CHANGE: [`133:4944`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4944) Add one frame (or an annotation) for editing an existing all-day event with date-only Starts and Ends.
4. FIGMA CHANGE: [`139:5105`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5105) Replace "Make someone else owner first" with "Owners can't leave a group. Delete it instead", a destructive "Delete group" action and its confirmation sheet; add the "Group deleted" toast; fix the backdrop (it shows Family Care with "You Owner, 3 members").
5. FIGMA CHANGE: [`139:4583`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-4583) For Editor and Viewer remove the Members card, the invite row and "3 members" (here and in [`137:4199`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4199)); keep the role chip, shared places, events and Leave. Add an Owner variant of the detail with Members, Invite and "Delete group". Also (a11y 10): give each member row other than the owner a trailing chevron or "Remove" affordance, 48 high, that opens the remove sheet.
6. FIGMA CHANGE: [`140:5988`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5988) After a scan return to the Join sheet with the code prefilled (not the 6 s timer to joining); add the camera-denied state; add the "Join as viewer" switch to [`140:5765`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5765), [`148:6420`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=148-6420), [`140:5831`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5831), [`140:5897`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5897). Also (a11y 6): put the title, instruction, Cancel, torch label and viewfinder outline on a `scrim` layer of at least 0.6 over a photo-like camera mock and dim the area outside the viewfinder.
7. FIGMA CHANGE: [`133:3831`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3831) Delete `events/editor-create/validation-error` (silent fix kept, PD-5) and rewire its inbound links.
8. FIGMA CHANGE: [`139:5441`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5441) Delete the mock map frames [`139:5441`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5441) and [`139:5548`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5548) and End; on [`139:5357`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5357) show the hand-off only for Announce on (up to about 11 s) and mark Cancel; keep the Google variants [`139:5320`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5320), [`139:5413`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5413) for Android.
9. FIGMA CHANGE: [`132:1749`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1749) Per-source actions on Calendars: "Disconnect Google", "Disconnect Microsoft", "Manage in iOS Settings" (Apple); note Apple is iOS only; on [`132:973`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-973) note the Maps radio is iOS only.
10. FIGMA CHANGE: [`124:644`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-644) Welcome: add the "Join a shared group" text link; add a Notifications step (after Location) with its progress "of 6" on every onboarding frame; calendar step: sign-in sheet, cancelled and failed states, Apple only on iOS, official Apple, Google and Microsoft logos on the source rows (and in Settings). Also (a11y 8): on the calendar step show the selected source row with a visible radio or check and the others unselected, and remove the trailing "Connect" text on the rows (Continue connects).
11. FIGMA CHANGE: [`132:1864`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1864) Remove the "Simple display" row; add the "Show navigation pill" toggle to the AC page on state; drop "Show page bar" from any Appearance reference.
12. FIGMA CHANGE: [`133:1779`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1779) Places list: add the search field and one "Shared · <group>" section; keep Oak Clinic as a shared pinned place; add the pick-a-place sheet opened by "+ Pin" (list and empty state) and the zero-pin Home row; add the Siri phrase field and "Move to shared group" row to the editor frames [`133:1792`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1792) and [`133:4592`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-4592).
13. FIGMA CHANGE: [`123:71`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-71) Prototype hit areas: the `tap:` frames over the Home pills are 44 high (for example [`145:6244`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=145-6244)); make them 48 (visual stays 44). Also (a11y 3): add the note "hit area 48 x 48, visual unchanged" to `chip` [`119:42`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-42), `pill/place` [`121:139`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-139), `pill/add-pin` [`121:152`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-152) and `events/dt-chip` [`133:3078`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3078), and set their prototype `tap:` frames to 48 high (Reminders chips and date chips included).
14. FIGMA CHANGE: [`141:5805`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-5805) Location-off banner: the action opens the OS app settings (label "Open settings"); today it navigates to the in-app Settings root. Reminders denied banner [`132:1109`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1109): action "Open settings" (and "Allow" for not asked).
15. FIGMA CHANGE: [`123:71`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-71) Add a read-only Home detail sheet for a later-today row (title, time range, address, mode and ETA, calendar, Directions) and wire the Later today rows to it.
16. FIGMA CHANGE: [`123:71`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-71) Add an Assisted Care frame set (AC Home with and without the pill, AC on and off Settings page) so the build has a frame; baseline is the old `78:339` and `78:417`.
17. FIGMA CHANGE: [`132:1804`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1804) Calendar picker: checkbox rows show a lock and the text "Read-only" for read-only calendars (V-SET-10); the picker itself needs no default row.
18. FIGMA CHANGE: [`123:71`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-71) Home hero ETA line: change "Live ETA 18 min · updated just now" to "Live ETA 18 min" (iOS, driving) and add the "ETA <n> min" variant (every other platform or mode); remove "· updated just now"; add a "Leave now" hero state and the unknown-ETA state (no chip, no leave-by, "Starts at <time>").
19. FIGMA CHANGE: [`139:5250`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=139-5250) Starting directions: Android variant "Open in Google Maps" without a mock; add the announce-loading state and the "Leave by Now" place variant; make the sheet read the tapped destination.
20. FIGMA CHANGE: [`141:6656`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=141-6656) Discard sheet copy says "this place" while it is used for events and places: make the body neutral or add the event variant; add the "Move to shared group" and "Delete group" confirmation sheets to the Confirmation sheets section.
21. FIGMA CHANGE: [`132:1986`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1986) Appearance: add the "Always show navigation" toggle row below "24-hour time" (subtitle: keeps the navigation pill on screen). Also (a11y 13): draw the off state with the subtitle "Keeps the navigation pill and message actions on screen".
22. FIGMA CHANGE: [`132:1749`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=132-1749) Settings > Calendars: add the "Default for new events" row (value = the chosen calendar's name, or "None"; chevron) between the source rows and "Choose calendars"; add its choice sheet listing checked writable calendars with color dots.
23. FIGMA CHANGE: [`121:219`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=121-219) `hero/next-stop`, states default and updating: change the `eta chip` fill from `color/alpha/on-fill-20` to `scrim` at 20 percent (add variable `color/alpha/scrim-20`); chip text stays `color/accent/on-fill`; check the Earth dark frame [`123:377`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-377) uses the same alpha (VETO-3).
24. FIGMA CHANGE: [`133:3642`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3642) and [`133:5073`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5073): replace the custom date strip and three wheels (nodes `133:5209`, `133:5233`) with a labelled placeholder "Native date and time picker (iOS wheel picker in a sheet, Android Material dialogs)"; make Cancel and Done 48 high (`133:5203`) (VETO-2).
25. FIGMA CHANGE: [`124:1068`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-1068) coach mark: make `tap:Got it` 48 high (was 44) and add the line "You can keep it on screen in Settings."
26. FIGMA CHANGE: [`133:3086`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-3086) (Events editor) and [`133:1792`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-1792) (Places editor): add the word "Required" to the Title, Name and Address labels and show Save in its dimmed state in the empty frames; the same for Create group name [`138:4379`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=138-4379) and Join code [`140:5765`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=140-5765).
27. FIGMA CHANGE: [`119:202`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=119-202) `toast`: add a variant "persistent" with a 48 dp Dismiss (x) button next to the action (shown with a screen reader on or "Always show navigation" on).
28. FIGMA CHANGE: [`123:275`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-275) Home 1.3x: draw the pill taller with the scaled labels (the frame shows the 1.0 pill) and a place pill with a two-line label.
29. FIGMA CHANGE: [`137:4199`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=137-4199) hub and the onboarding frames: add one annotated 2.0-text frame showing the bottom action bar scrolling with the content.
30. FIGMA CHANGE: [`133:5502`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5502) event detail read-only variant (and [`133:5385`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=133-5385)): confirm the dimmed Edit and Delete show the "Read-only calendar" note directly beneath them.
31. FIGMA CHANGE: [`122:118`](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=122-118) Branding card: export SVG masters of the legibility-tuned F1 to `assets/branding/f1-icon-light.svg`, `assets/branding/f1-icon-dark.svg` and `assets/branding/f1-mark.svg` (the mark flat white on transparent, within the centre 66 %).

---

## 14. Open items

### 14.1 PRODUCT DECISION

None, and no vetoes are open: the three accessibility vetoes (pill semantics, native date pickers, hero ETA chip fill) and PD-A1 and PD-A2 are accepted and applied (V-NAV-10, V-NAV-11, V-NAV-28, V-EV-14, V-HOME-6, V-SYS-6, V-DIR-11), and the privacy URL is decided (V-SET-15). Marcus decided every item the first version listed (hero ETA wording, default calendar, Places Save, filter chips, empty pick-a-place sheet, onboarding "Not now", the "Always show navigation" toggle, pending-delete visibility); they are now `DECIDED` rules (V-HOME-5, V-HOME-8, V-SET-10, V-PL-7, V-PL-14, V-ONB-6, V-NAV-12, V-NAV-28, V-SET-21, V-EV-20). Tests for V-SET-10 are not skipped.

### 14.2 Dependencies the builds need (not product decisions)

- A-1: the `/api/nmd/eta` proxy is not deployed; until it is, Android has no ETA, no leave-by and no "Updating travel time…" resolution (V-HOME-7, V-HOME-8, V-DIR-2).
- A-2: a documented status for an invalid join code; until then V-GR-7 maps "not found" only.
- A-3: `DestinationAnnouncer.stop()` and a cancellable `AnnouncedDirections.open` (V-DIR-6, internal, `api-integrator`).
- M-1, M-2, M-3, M-5, M-6 share one drift schema counter (R1 to v6, then R5-1, then the coach-mark flag); M-4 (notes) is cancelled; M-7 to M-10 are state-only.
- Device checks (`docs/design/v2/a11y.md` section 8): items 1 and 2 gate R3. The SDK documents `accessibleNavigation` only for TalkBack and VoiceOver; Switch Control, Switch Access, Voice Control, Voice Access and a hardware keyboard are device checks, and the hidden pill stays reachable regardless (V-NAV-10, V-NAV-11). Item 14 records whether the screen-reader announcement of the destination is heard (V-DIR-11), item 12 the native pickers (V-EV-14).
- New persisted setting `alwaysShowNavigation` (bool, default false) joins the shared drift schema counter with `colorScheme` and `coachMarkSeen`.
- `EtaEstimator` is unchanged: no fetch time is exposed (V-HOME-8); the "updated" age is dropped.
- The F1 app-icon and mark SVG masters are exported from the Figma Branding card (FIGMA CHANGE 31, R9-3). The privacy URL is decided (V-SET-15).
- `PopScope`/back handling and `go_router` land in R3; the native launch screens (iOS and Android) land in R9; `package_info_plus` in R7.

### 14.3 Decision trace (conflicts from `feasibility.md`)

| Conflict | Resolved in |
|---|---|
| C-1 index contract | V-NAV-1, V-NAV-21, Home H-R33 changed |
| C-2 leave by | V-HOME-7, V-EV-7 |
| C-3 shared pins | V-PL-4, V-PL-5, V-HOME-4 |
| C-4 non-owner groups | V-GR-2, V-GR-11 |
| C-5 owner leave | V-GR-13 |
| C-6 scan and join | V-GR-6, V-GR-8, V-GR-18 |
| C-7 end before start | V-EV-13 |
| C-8 Places scope | V-PL-6, V-PL-7, V-PL-10, V-PL-18 |
| C-9 calendar on edit | V-EV-15 |
| C-10 onboarding | V-ONB-1 to V-ONB-9 |
| C-11 mock map | V-DIR-7 |
| C-12 Assisted Care | V-NAV-22, V-NAV-23, V-AC-2 to V-AC-5 |
| C-13 dark `primaryFill` | V-GLB-4, V-HOME-17 |
| C-14 calendar disconnect | V-SET-9 |
| C-15 Android ETA | V-HOME-8, dependency A-1 |

| Decision | Reflected in |
|---|---|
| PD-1 go_router `StatefulShellRoute`; pill hidden on pushed pages | section 2 |
| PD-2 shared pins | V-PL-4 |
| PD-3 role only for non-owners | V-GR-2, V-GR-11 |
| PD-4 prefill + tap Join, viewer choice kept | V-GR-6, V-GR-8 |
| PD-5 silent fix | V-EV-13 |
| PD-6 leave by, hidden without ETA | V-HOME-7, V-EV-7 |
| PD-7 AC one screen, "Show navigation pill", reminder tap opens sheet, Simple display dropped | V-NAV-22, V-NAV-23, V-AC-3 to V-AC-5 |
| PD-8 Join kept, notification step, coach mark fresh only | V-ONB-3, V-ONB-6, V-ONB-9 |
| PD-9 search + shared kept, phrase and move in editor | V-PL-6, V-PL-10, V-PL-18 |
| PD-10 "+ Pin" opens pick-a-place sheet, default map pin | V-HOME-5, V-PL-12 |
| PD-11 delayed delete with Undo, Notes dropped | V-EV-11, V-EV-19, V-EV-20 |
| PD-12 sheet always shows, no mock map, coach mark fresh installs | V-DIR-1, V-DIR-7, V-ONB-9 |
| PD-13 `package_info_plus`, official logos, privacy hidden | V-SET-15, V-SET-16 |
| Review: no all-day toggle, Save disabled until titled, delete group instead, roles shown | V-EV-11, V-EV-12, V-GR-13, V-GR-2 |
