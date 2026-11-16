# Redesign navigation: storyboard and decisions (D1-5)

STATUS: built and wired. Three clickable options on one Figma page, a Theme variable collection, a swatch frame and a decision frame. No option is chosen yet (see "Decisions").

Inputs: `research.md` (3 recommended options), `context.md` (NC-1 to NC-16, PRODUCT DECISION list), `tokens.md` (Earth default plus Forest, Coast, Dusk; `navSurface`, `navShadow`), `docs/design/current-state/flow.md` (demo data: Mon 2026-11-16, 9:00 AM). Marcus's decision for D1: navigation is a floating bar or no bar.

- Figma file: https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay
- Page "Redesign – Navigation" (`94:519`): https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=94-519
- Other pages (`0:1`, `36:2`, "Current State" `70:2`) were not modified. The Current State components (icons, StatusBar, HomeIndicator) are used as instances and recoloured per mode; the originals are untouched.
- Frames are 393x852 (iPhone), Earth light unless the name says dark. Font: Inter.

## Prototype links (4 flow starting points)

Open in prototype mode; every frame is clickable. Instant transitions; sheets are separate frames over a dimmed copy of their parent.

| Start | Node | Link |
|---|---|---|
| Compare options (click a phone to open that option) | `107:752` | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=107-752&starting-point-node-id=107-752 |
| Option A – Floating pill | `99:22` | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=99-22&starting-point-node-id=99-22 |
| Option B – Today feed | `102:251` | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=102-251&starting-point-node-id=102-251 |
| Option C – Hub | `103:520` | https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=103-520&starting-point-node-id=103-520 |

148 NAVIGATE interactions, no unresolved targets. Tap targets are layers named `tap:*`.

## Decision frame (top of the page)

`Decision/Navigation options` (`107:752`): https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=107-752

The three roots side by side with a one-line summary each, prototype links, and the "Decision needed" box (see "Decisions" below).

## Option A – Floating pill (section `99:21`)

Labelled 3-tab pill (Next Up, Events, Places), detached from the edges, content scrolls under it. Settings and Groups behind the header avatar (sheet). No separate action circle; Events and Places keep their inline "+".

Section: https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=99-21

| Frame | Node | Purpose |
|---|---|---|
| `A/NextUp/root` | `99:22` | Root (flow start). Hero, Later today, pill, avatar |
| `A/Events/list` | `99:89` | Events tab |
| `A/Events/scrolled-bottom` | `99:202` | NC-12: last row clears the pill by 16 dp |
| `A/Events/detail-sheet` | `99:317` | Event detail sheet; scrim covers the pill (NC-14) |
| `A/Places/list` | `99:433` | Places tab |
| `A/AvatarSheet` | `99:541` | Avatar sheet: Settings, Shared groups |
| `A/Settings/main` | `99:617` | Settings, pushed (pill hidden) |
| `A/Groups/hub` | `99:717` | Groups entry, pushed |
| `A/NextUp/large-text` | `99:761` | Root at 1.3x text (NC-10) |
| `A/Nav/text-scale-compare` | `99:828` | Pill at 1.0x, 1.3x, 2.0x (NC-10) |
| `A/NextUp/dark` | `99:892` | Earth dark root |
| `A/Note` | `106:752` | NC mapping, PRODUCT DECISION answers, Android back, pros and cons, Mobbin links |

Prototype: pill tabs switch Next Up / Events / Places; avatar opens the sheet; sheet rows open Settings or Groups; event rows open the detail sheet; scrim and Close return; back chevrons return (Settings to root, Groups to Settings).

## Option B – Today feed (section `102:250`)

No bar. One scroll: date header, hero with travel time and leave-by, Later today, Places chips, Groups; each with "See all ›" pushing the full screen. Settings from the header gear; floating "+ Event" and Settings row at the bottom.

Section: https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=102-250

| Frame | Node | Purpose |
|---|---|---|
| `B/Today/feed` | `102:251` | Root (flow start) |
| `B/Today/feed-scrolled-bottom` | `102:362` | NC-12 on the feed: Groups card clears the floating row |
| `B/Events/list` | `102:475` | Events, pushed from "Later today · See all ›" |
| `B/Events/scrolled-bottom` | `102:577` | NC-12: Events scrolled to the end (no overlay) |
| `B/Events/detail-sheet` | `102:681` | Event detail sheet |
| `B/Places/list` | `102:788` | Places, pushed |
| `B/Settings/main` | `102:885` | Settings, pushed from the gear or the floating button |
| `B/Groups/hub` | `102:985` | Groups entry, pushed |
| `B/Today/large-text` | `102:1029` | Feed at 1.3x text |
| `B/Nav/text-scale-compare` | `102:1140` | Floating row at 1.0x, 1.3x, 2.0x (stacks at 1.6x and above) |
| `B/Today/dark` | `102:1192` | Earth dark root |
| `B/Note` | `106:786` | Notes |

Prototype: See all, chips and the group card push their screens; gear and floating Settings open Settings; every pushed screen has a back chevron to the feed; event rows open the detail sheet.

## Option C – Hub (section `103:519`)

No bar. Hero card with one primary action (Directions), then a 2x2 grid of labelled live tiles: Events (next event), Places (count), Groups (count), Settings. Each tile pushes its section; back returns to the hub.

Section: https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=103-519

| Frame | Node | Purpose |
|---|---|---|
| `C/Hub/root` | `103:520` | Root (flow start) |
| `C/Events/list` | `103:602` | Events, pushed from its tile |
| `C/Events/scrolled-bottom` | `103:704` | NC-12: Events scrolled to the end (no overlay) |
| `C/Events/detail-sheet` | `103:808` | Event detail sheet |
| `C/Places/list` | `103:915` | Places, pushed |
| `C/Settings/main` | `103:1012` | Settings, pushed |
| `C/Groups/hub` | `103:1112` | Groups entry, pushed |
| `C/Hub/large-text` | `103:1156` | Hub at 1.3x text (2 columns) |
| `C/Hub/large-text-1.6x` | `103:1238` | Hub at 1.6x text (1 column) |
| `C/Hub/dark` | `103:1322` | Earth dark root |
| `C/Note` | `106:820` | Notes |

Prototype: four tiles push their sections; back chevrons return to the hub; event rows open the detail sheet.

## Theme variables and swatches

- Collection `Theme` (id `VariableCollectionId:94:520`, Local variables panel of the file). One collection with 8 modes (the file's plan allowed them, so the two-collection fallback in tokens.md 6.1 was not needed): `Earth / Light`, `Earth / Dark`, `Forest / Light`, `Forest / Dark`, `Coast / Light`, `Coast / Dark`, `Dusk / Light`, `Dusk / Dark`.
- 43 COLOR variables: the 20 scheme roles (`color/background`, `color/surface`, `color/text/*`, `color/border/*`, `color/accent/*`, `color/status/*`, `color/hero-button*`, `color/nav/surface`, `color/nav/shadow`), the 17 shared roles (`color/on-accent`, `color/scrim`, `color/shadow`, `color/badge/*`, `color/brand/microsoft`, `color/app-icon/*`) with the same value in every mode, and 6 derived alpha variables (see "NEW TOKEN?"). Values are exactly the tables in `tokens.md` section 2.
- Every option frame is bound to these variables and has `Earth / Light` (or `Earth / Dark`) set as its explicit mode; changing a frame's mode re-themes it. The only unbound colours are the calendar event colour bars (user data, `tokens.md` 3.3), annotation text outside the screens, and the hero drop shadow.
- `Theme/Swatches` (`107:956`): https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=107-956 . 4 schemes x light and dark, each cell a sample card (hero, later row, status colours) plus Option A's floating pill. Option A was used because it is the only option with the `navSurface` pill, which stresses the new roles.

## Decisions

Open (Marcus), also listed in the Figma decision frame:

1. DECISION NEEDED: which option, A, B or C.
2. DECISION NEEDED: Settings placement: avatar sheet (A, 2 taps), header gear plus floating button (B; redundant, keep one), tile (C, 1 tap), or a 4th tab in the pill (A variant).
3. DECISION NEEDED: colour schemes. Earth is the default (decided). Which of Forest, Coast, Dusk stay as alternates in Settings > Appearance.
4. PRODUCT DECISION (tokens.md CONFLICT 1): dark `primaryFill` model. Light accent with a dark label (recommended; every dark frame uses it) or deep accent with a cream label.
5. PRODUCT DECISION (tokens.md CONFLICT 2): badge retune. Approve the earth-family badge hues and terracotta founders icon, or keep the old vivid set. The Settings frames use the retuned values.
6. PRODUCT DECISION (tokens.md open question 3): Earth status colours under deuteranopia and protanopia. Accept (icon and label always present) or cool Earth's success toward teal-green.

Open from context.md section 8 (answered per option in each Note frame, not decided): fate of "Show page bar"; section state policy (NC-9); selected section after a cold start; reminder tap in Assisted Care no-bar mode; whether Events and Places stay reachable in Assisted Care no-bar mode; whether the control shows on pushed pages (all three frames hide it, as today); routing target.

Decided: Earth is the default theme; navigation is a floating bar or no bar (D1, Marcus).

## NEW TOKEN?

- `color/alpha/nav-surface-92`, `color/alpha/on-fill-20`, `color/alpha/on-fill-16`, `color/alpha/scrim-54`, `color/alpha/background-92`, `color/alpha/nav-shadow`: derived variables, not in `tokens.md`. Reason: bound Figma paints cannot carry a separate opacity in this runtime, so the alpha is baked into the variable (same RGB as the base role). They stand for the alpha rules already in `tokens.md` (nav pill 0.92; shadow 0.18 light and 0.5 dark) plus the hero chip, scrim and collapsed top bar. In code these are call-site alphas on existing roles, not new roles.
- `navSurface` and `navShadow` come from `tokens.md` (proposed roles); only Option A and the Settings button in Option B use them.

## Uncertain / approximated

- Font: Inter stands in for SF Pro (SF Pro cannot be measured in the plugin). Text is slightly wider than on device.
- Large text is approximated by scaling font sizes (1.3x, 1.6x, 2.0x) and icons (capped at 1.6x), not real Dynamic Type. The 1.6x hub hero title was set to 36 pt so it fits on one line.
- Event data beyond Tuesday (Pharmacy pickup, Book club, Eye exam, Dinner with Sam) is invented, only so the Events list is long enough to scroll. Everything else is the Current State demo data.
- "Scrolled to bottom" frames are simulated by offsetting the content; they are not real scroll states.
- Background blur (20) and the 0.92 alpha are set on the pill, but the blur does not render in exports; content seen through the pill is the alpha only. Reduce Transparency (alpha 1.0) is not drawn.
- Hero: the current gradient is a flat `primaryFill`; hero caption text is full opacity (no 0.9 alpha). In dark mode the hero is a light-peach card with dark text (tokens.md CONFLICT 1).
- Calendar event colours are hard-coded hex (#2563EB, #0F9D8A, #7C4DFF) as data; the 1 dp `borderStrong` ring from tokens.md 3.3 is not drawn.
- The avatar is drawn at 40 dp inside a 48 dp hit area; the 48 dp is not a separate visible layer.
- Settings, Groups, Places and Events screens are the same across options, rebuilt from the Current State frames (Settings trimmed to three sections; Groups hub simplified; Events and Places rows simplified). "Appearance" shows the value "Earth" but there is no scheme-picker frame.
- Prototype back: A8 Groups returns to Settings even when it was opened from the avatar sheet (in the app, back would return to the tab). The "+" buttons, "+ Event", Edit and Start directions have no target frame (editor and Maps are out of scope).
- Android back, keyboard, snackbar and cold-start behaviour are described in the Note frames, not drawn.
- The "Compare" clones and the sheet frames (A4, A6, B4, C4) are copies of their parent frames; changing a parent does not update them.
- Mobbin links in the Note frames have the tracking parameters removed.
- Written while another canvas-designer run (D1-4) built the Branding page; nothing here depends on it.
