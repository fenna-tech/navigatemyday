# v2: finalized redesign, flow and Figma map

STATUS: run 1 of 4 done (page, components, branding card, workflow 1 Onboarding, workflow 2 Navigation). Runs 2 to 4 fill the remaining workflow and system rows. Brief: `docs/design/v2/brief.md`.

Base link: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=` (node ids below use `:`; in URLs use `-`). Prototype base: `https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>&starting-point-node-id=<id>`.

## Page and sections

- Page `v2` (`114:2`): https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-2
- Top note `v2/note` (`114:3`). Built in Earth Light; every frame has an explicit `Theme` mode set (Earth / Light, or Earth / Dark for the dark Home).
- Branding card `branding/card` (`122:118`), top right of the page: https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=122-118

| Section | Node | State |
|---|---|---|
| Components | `114:6` | built |
| 1 Onboarding | `114:7` | built |
| 2 Navigation | `114:8` | built |
| 3 Settings | `114:9` | placeholder |
| 4 Places | `114:11` | placeholder |
| 5 Events | `114:13` | placeholder |
| 6 Groups | `114:15` | placeholder |
| 7 Start navigation | `114:17` | placeholder |
| System: Loading | `114:19` | placeholder |
| System: Banners & toasts | `114:21` | placeholder |
| System: Confirmation sheets | `114:23` | placeholder |

## Components (section `114:6`)

All are real components or component sets, colours bound to `Theme` variables, Inter. Text content is exposed as component text properties; icons that vary use INSTANCE_SWAP. Reuse them with `createInstance()` and `setProperties`.

| Name | Node | Variants / properties |
|---|---|---|
| `ph/<name>` and `ph/<name>-fill` (146 components, 73 icons) | groups `114:318` (Regular), `114:319` (Fill); e.g. `ph/house` `114:320` | 24 px, vector fills bound to `color/text/primary`, constraints SCALE (resize instances freely). Override the vector fills on an instance to recolour. Set: house, map-pin, calendar-blank, gear-six, users-three, plus, magnifying-glass, push-pin, car, bus, person-simple-walk, bicycle, clock, navigation-arrow, caret-left, caret-right, caret-down, x, check, trash, pencil-simple, share-network, qr-code, warning, warning-circle, info, check-circle, wifi-slash, arrow-clockwise, bell, sun, moon, palette, user-circle, sign-out, briefcase, graduation-cap, barbell, coffee, first-aid, shopping-cart, tree, airplane, fork-knife, heart, star, church, book-open, baby, dog, plus calendar-check, google-logo, apple-logo, microsoft-outlook-logo, map-trifold, lock-simple, shield-check, arrow-counter-clockwise, scan, copy, user-plus, flag-checkered, speaker-high, x-circle, dots-three, path, arrow-right, sparkle, bell-ringing, hand-tap, list-bullets, device-mobile-camera, hand-waving |
| `sys/StatusBar` / `sys/HomeIndicator` | `117:14` / `117:28` | copies of the Current State ones, colours bound to `color/text/primary` |
| `nav/pill` | `121:105` | `selected` = Places / Home / Events, `state` = visible / hidden (hidden = opacity 0) |
| `home/header` | `121:114` | text prop `date`; gear button 48x48 |
| `pill/place` | `121:139` | `state` default / pressed, `pinned` false / true; props `Label`, `icon` (swap). Press the default variant to see pressed |
| `pill/add-pin` | `121:152` | `state` default / pressed |
| `btn/pin` | `121:164` | `pinned` false / true, click toggles |
| `hero/next-stop` | `121:219` | `state` default / updating / empty; props `Overline`, `Headline`, `Event`, `Meta`, `ETA`. Click default to preview updating (returns after 2 s) |
| `row/event` | `121:236` | `state` default / pressed; props `Title`, `Subtitle` |
| `row/place` | `121:254` | `state` default / pressed; props `Name`, `Address`, `icon`; holds a `btn/pin` instance |
| `row/setting` | `121:272` | props `label`, `value`; badge fill and icon changeable |
| `btn` | `117:88` | `kind` primary / secondary / destructive / text x `state` default / pressed / loading / disabled; prop `Label`. Press default to see pressed |
| `toggle` | `117:101` | `on` false / true, click flips |
| `segmented/4` | `117:144` | `sel` 1 to 4 (Drive / Transit / Walk / Bike), click selects |
| `segmented/3` | `117:181` | `sel` 1 to 3 (Light / Dark / System), click selects |
| `row/radio` | `119:16` | `selected` false / true; prop `Label` |
| `row/checkbox` | `119:31` | `checked` false / true; prop `Label`; calendar colour dot |
| `chip` | `119:42` | `selected` false / true; prop `Label` |
| `field` | `119:70` | `state` empty / focused / filled / error; props `Label`, `Value`, `Helper`. Click empty, then focused |
| `theme-card` | `124:609` | `scheme` Earth / Forest / Coast / Dusk x `selected`; swatch strip uses that scheme's Theme mode |
| `progress` | `119:108` | `step` 1 to 5 |
| `nav/large-title` | `119:129` | `back` false / true; props `Title`, `Show action` |
| `sheet/container` | `119:136` | grabber, 28 px top radius, 34 px bottom inset; props `title`, `body` |
| `banner` | `119:173` | `kind` info / success / warning / error; props `Title`, `Message`, `Action`, `Show action` |
| `toast` | `119:202` | `kind` info / success / warning / error; props `Message`, `Action`, `Show action` |
| `skeleton` | `119:217` | `kind` line / pill / circle / hero / row (static, no shimmer) |

Component group frames: Buttons and controls `117:2`, Navigation and Home `117:5`, System and structure `117:8`, Feedback `117:11`; icon grids `114:318`, `114:319`.

## Branding card (`122:118`)

Four columns (Earth `122:123`, Forest `122:197`, Coast `122:271`, Dusk `122:345`): nine swatches (primary, primaryFill, background, surface, text, muted, success, warning, error; Theme variables resolved in that column's mode, hex from `tokens.md`), the one-line rationale, and F1 icons in light and dark at 180 and 60 px (`branding/<scheme>/<light|dark>/<180|60>`).

F1 legibility: checked at 60 px (on the card) and at 29 px (temporary test, removed). At 29 px the 1.0x strokes were thin; 1.3x and 1.5x were compared and 1.4x chosen. Refinement: the horizon line and the day arc strokes are 1.4x heavier (1024 px source: horizon 36.3 to 50.8, arc 33.0 to 46.2). Sun and stop shapes unchanged. Applied to all 16 icons on the card. The source frames on the Branding page (`95:2`) were not touched.

## Workflow 1: Onboarding (section `114:7`)

Prototype (starting point "1 Onboarding", splash): https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=124-618&starting-point-node-id=124-618

| # | Frame | Node | Purpose |
|---|---|---|---|
| 1 | `onboarding/splash/default` | `124:618` | F1 Earth light icon and wordmark. After delay 1.5 s goes to Welcome |
| 2 | `onboarding/welcome/default` | `124:644` | Three feature cards, progress 1 of 5, Continue |
| 3 | `onboarding/calendar/default` | `124:699` | Apple / Google / Microsoft rows, progress 2, Back, Continue, Skip for now |
| 3a | `onboarding/calendar/permission-prompt` | `124:764` | Calendar system prompt as an overlay. Allow Full Access goes to Location, Don't Allow closes the overlay |
| 4 | `onboarding/location/default` | `124:776` | Explains live travel time, progress 3. Allow location opens the prompt, Not now skips |
| 4a | `onboarding/location/permission-prompt` | `124:815` | Location system prompt as an overlay (Allow While Using App, Allow Once, Don't Allow) |
| 5 | `onboarding/maps-mode/default` | `124:829` | Maps radio rows (interactive) and travel-mode segmented control, progress 4 |
| 6 | `onboarding/theme/default` | `124:884` | Four theme cards (Earth preselected, interactive) and Light/Dark/System, progress 5 |
| 7 | `onboarding/home/coach-mark` | `124:969` | Home with the one-time coach mark ("Tap anywhere to bring it back"). Got it goes to Navigation Home |

Back chevrons use the Back action. Calendar row Apple opens the overlay; Google and Microsoft rows go straight to Location (their sign-in sheets are not drawn).

## Workflow 2: Navigation (section `114:8`)

Prototype (starting point "2 Navigation", Home): https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=123-71&starting-point-node-id=123-71

| Frame | Node | Purpose |
|---|---|---|
| `navigation/home/default` | `123:71` | Home: date + gear, pinned place pills (Home, Gym, Pharmacy, Oak Clinic, + Pin), Next stop hero (Leave by 9:27, 18 min, Directions), Later today, floating pill. After delay 5 s goes to idle (Smart Animate) |
| `navigation/home/idle` | `123:173` | Same Home, pill hidden (opacity 0). Tap goes back to Home (Smart Animate). Behaviour note beside the frame (`123:646`) |
| `navigation/home/large-text` | `123:275` | Home at 1.3x text (static) |
| `navigation/home/earth-dark` | `123:377` | Home in Earth / Dark |
| `navigation/places/default` | `123:479` | Places list (icon badge, name, address, interactive pin button), "+" in the large-title bar |
| `navigation/events/default` | `123:578` | Events grouped by day (Today, Tomorrow), "+" in the bar |

Wiring: transparent `tap:pill-<Places|Home|Events>` frames sit over each pill instance and navigate between Home, Places and Events (dissolve 0.2 s). Home to idle uses After delay 5 and Smart Animate; idle to Home uses On click and Smart Animate. Large-text and dark Home frames are static. Gear, hero Directions, place pills and "+" have no target yet (Settings, Start navigation, Places, Events editors come in later runs).

Pill behaviour note (also on the idle frame): never hides with VoiceOver/TalkBack on, no fade with Reduce Motion, never hides while a sheet or the keyboard is open or on pushed pages, content keeps its bottom padding.

## Designer calls

- Icon import: all 146 Phosphor SVGs were uploaded as one sheet SVG, then split into components, ungrouped to a single vector each (groups cannot carry SCALE constraints).
- `pill/place` `pinned=true` shows a small pin mark (for list contexts); Home pills use `pinned=false` because every pill on Home is pinned.
- Pills on Home: Home, Gym, Pharmacy, Oak Clinic, then `+ Pin`. The row is full-bleed and clipped so the fourth pill hints at scrolling.
- The pill's tap areas are separate transparent frames over the instance (instance sub-layers are not reliable prototype sources). The in-component pill has no Change-to.
- Secondary button = surface fill with `borderStrong` outline and accent label. Loading = spinner icon plus label; disabled = whole button at opacity 0.4.
- Pressed (filled kinds) = `color/scrim` overlay at 10%; row/pill/secondary/text pressed = `primarySoft`.
- Toast and banner colouring: info uses `primarySoft`; success and error use `surface` with a status-coloured outline (no soft status tokens exist, except `warningSoft` for warning). Always icon plus text.
- Overlay prompts are full 393x852 frames with their own scrim (`color/alpha/scrim-54`), so the canvas reads as dimmed and the overlay covers the screen. System-alert buttons use the accent colour instead of iOS blue.
- Welcome has no Back (first step). Each other step has a Back chevron top left and the 5-dot progress control.
- Added a `theme-card` component set (not in the work order's list) because onboarding step 6 needs it; the Settings Appearance picker in a later run reuses it.
- Coach mark is a dark bubble with a tail above the pill. It overlaps the second Later today row, as a tooltip would.
- Hero in Earth / Dark is the light-peach card with dark text (tokens.md CONFLICT 1 recommendation).
- Place icon picker set (16 icons) and the picker cell component were not built this run; the icons exist.

## NEW TOKEN?

- Type scale: no text styles exist; sizes used directly: 34 / 32 / 30 / 22 / 20 / 17 / 16 / 15 / 14 / 13 / 12 (Inter Regular, Medium, Semi Bold, Bold). Proposal: create text styles later.
- Spacing and radius: no variables exist; literals used (radius 8, 10, 14, 16, 22, 24, 28, 40; gaps 4 to 24; 16 screen margin).
- Pressed overlay: `color/scrim` at 10% is a node opacity; dark mode should use `onAccent` at 12% (tokens.md section 5). Not modelled per mode.
- Toast shadow reuses `color/alpha/nav-shadow` (0.18); a dedicated toast shadow is not defined.

## Uncertain / approximated

- Inter stands in for SF Pro.
- Large text (1.3x) is font sizes and icons scaled, not real Dynamic Type; the hero and rows reflow, and content runs under the pill as it would when scrolling.
- After delay values (1.5 s splash, 5 s idle, 2 s hero updating) are entered in seconds through the Plugin API; confirm in the prototype that the 5 s idle delay reads as 5 s (not 5 ms or 5000 s).
- "On press" (while pressing) is used for pressed states; verify the revert on release in prototype mode.
- Overlay position and background options are read-only in the Plugin API; the overlay frames rely on Figma's defaults (centre, own scrim). Check "Calendar" and "Location" overlays in prototype mode.
- "That same tap still acts on the content" (idle to Home) cannot be modelled: the tap only restores Home.
- Pill blur (20) is not rendered; the 0.92 alpha variable is used. Reduce Transparency (alpha 1.0) not drawn.
- Skeletons are static (no shimmer).
- Dark-mode checks: the dark Home was inspected visually only; component sets themselves are in Earth Light.
- Exclusive selection (radio rows, theme cards, chips) is not modelled; each control toggles on its own.
- The Apple/Google/Microsoft icons are Phosphor glyphs, not the official brand marks.
- `figma.currentPage.flowStartingPoints` set to "1 Onboarding" (`124:618`) and "2 Navigation" (`123:71`).

## Open for later runs

- 3 Settings: root, seven subpages (Navigation, Reminders, Calendars, Groups, Assisted Care, Appearance, About), theme picker page using `theme-card`, reminders permission flow.
- 4 Places: editor with autocomplete and the icon picker (16 place icons; picker cell component still to build), pin flow, delete.
- 5 Events: detail sheet, editor, delete confirmation.
- 6 Groups: hub, create, join, detail, leave.
- 7 Start navigation: hand-off sheet and mock map screen; wire Home Directions, place pills and event detail Directions.
- System: loading (splash loader, Home skeleton, Events skeleton, pull-to-refresh, button loading), banners and toasts on real screens plus component sheet, seven confirmation sheets.
- Starting points "3 Settings" to "7 Start navigation"; wire the Home gear to Settings and the Places/Events "+" buttons.
- Large-text frames for other screens as needed; accessibility pass of these frames.

## Decision log

None open. Decided in the brief: floating pill Places | Home | Events, F1 logo, four themes, Settings via the Home gear.
