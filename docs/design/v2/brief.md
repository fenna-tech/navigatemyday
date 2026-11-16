# v2: finalized redesign, design brief

The shared brief for every `canvas-designer` run that builds the Figma page **`v2`** in file `gCyRS7ViJOKR9IUwyQJWIt`. It is written by the PM. Decisions come from Marcus on 2026-11-16 (`docs/tasks.md` → D1). Anything not decided here is the designer's call; log each such call under "Designer calls" in `docs/design/v2/flow.md`.

## Rules for every run
- Work only on the page `v2`. Create it in run 1. Never edit the pages `36:2`, "Current State", "Branding" or "Redesign – Navigation". You may **copy** components out of them.
- Start with `whoami`. If the seat is not Full, if writes fail as read-only, or if you hit a call limit: stop and report. Do not loop.
- iPhone frames are 393×852. Use the Inter font (SF Pro can't be measured in the plugin). Use status-bar and home-indicator components.
- Every colour is bound to the existing `Theme` variable collection (`VariableCollectionId:94:520`, modes Earth/Forest/Coast/Dusk × Light/Dark, from `docs/design/redesign/tokens.md`). Build in **Earth Light**. Do not use literal hex on screens; literal hex is allowed only on the Branding card, for the icons.
- Icons are **Phosphor**: Regular weight by default, Fill for selected or active states. Build them from the official Phosphor SVGs (`@phosphor-icons/core` on npm, or the GitHub repo). Make each icon a component on the v2 Components section, named `ph/<name>` and `ph/<name>-fill`.
- Copy: reuse the current strings in `lib/l10n/app_en.arb` where a screen still exists. New copy should be short, sentence case, and in the app's voice.
- Accessibility: tap targets at least 48×48 (shown at 44 visual inside a 48 hit area if needed). Text contrast as per `tokens.md`. Include a large-text (1.3×) frame where noted. Never rely on colour alone (status = icon + label).
- Content: the demo data and a "now" of Mon 2026-11-16 9:00 AM, as in `docs/design/current-state/flow.md`, for continuity.
- **Interactive elements**: use Figma interactive components (variants plus "Change to" on click or press) for toggles, segmented controls, chips, the pin button, the icon picker selection, radio rows, the theme picker and button pressed states. Wire screens with Navigate/Overlay (sheets, dialogs and toasts as overlays where possible), Back, and "After delay" with Smart Animate where it helps.
- Each finished section: verify it with one `get_screenshot` (check that text renders).
- Repo: append to `docs/design/v2/flow.md` (frame and prototype links per flow, designer calls, uncertain/approximated items). Commit only that file with an explicit path, using the commit message in the run's work order and the trailer `Co-Authored-By: Claude canvas-designer <noreply@anthropic.com>`. Never touch `lib/`, `test/` or `docs/tasks.md`.

## Decided design (Marcus)
- **Navigation:** a floating pill, detached from the edges and above the home indicator, with three items: **Places | Home | Events**. Home is in the middle and is the default and launch destination. Each item has an icon and a label; the selected item uses the Fill icon on `primaryFill` / `primaryForeground`; the surface is `navSurface` with `navShadow`.
  - **Auto-hide:** after about 5 s of no touches the pill fades out (show an "idle" frame of a clean Home). Any tap brings it back, and that same tap still acts on the content.
  - Prototype it: Home → After delay 5 s → Home idle (Smart Animate opacity), and Home idle → on tap → Home.
  - Note on the frame: it never hides with VoiceOver/TalkBack on, uses no fade with Reduce Motion, and never hides while a sheet or the keyboard is open or on pushed pages.
  - Content keeps its bottom padding, so there is no layout jump.
- **Settings:** a **gear icon in the Home header** opens Settings. **Groups** is reached from Settings.
- **Home:** the date header with the gear; a **pinned places row of pills** (icon + name, horizontally scrollable, with a trailing "+ Pin" pill); the **Next stop hero** (event, time, travel mode, live ETA, "Leave by 9:27", primary **Directions** button); a "Later today" list; and an empty state.
- **Places:** a list of saved places (icon, name, address, pin button). "+" creates a place.
- **Place editor:** **name, address** (with autocomplete suggestions), **icon** (a Phosphor icon grid picker), and a "Pin to Home" toggle. Pinning also works from the pin button on each row in the list. Pinned places appear on Home in pin order.
- **Events:** the list grouped by day; "+" creates an event; a row opens the detail sheet (Edit, Delete, Directions, travel mode); an editor for create and edit; delete asks for confirmation in a sheet.
- **Groups:** reached from Settings → Groups.
  - A hub that lists your groups, with Create and Join.
  - Create: name → created → invite (code, QR, Share).
  - Join: enter a code or scan a QR → joined.
  - Group detail: members, shared places and events.
  - Leave: a confirmation sheet, then back to the hub with a toast.
- **Starting navigation:** the hero Directions button, a place pill, or event detail Directions.
  - A short "Starting directions" hand-off sheet shows the destination, mode and ETA, plus an "Announcing: Heading to Dentist…" line when Announce destination is on.
  - Then a **mock map screen**. It's a stylized placeholder, not a real map: a route line, the destination pin, an ETA/arrival card and an End button, labelled "Opens in Apple Maps / Google Maps" per the setting.
  - End → back to Home.
- **Themes:** Earth (default), Forest, Coast and Dusk, each in Light and Dark. Choose them in Settings → Appearance through a theme picker of four swatch cards plus a Light/Dark/System segmented control.
- **Logo:** **F1 "Sunrise with a stop"** (Branding page node `95:2`). Copy it from there.
  - It must read at 29 px. A minimal legibility refinement is allowed (stroke weight, simplified arc); log it.
  - The Earth light icon is the app icon in onboarding and splash.
- **Reminders:** the leave-by reminders toggle plus a "Remind me" lead time (5/10/15/20/30 min). The notification permission is asked when the toggle is turned on.

## Settings structure (PM decision)
The Settings root groups its options into rows. Each row pushes a grouped subpage with a back chevron and a large title:
1. **Navigation:** default travel mode (segmented: Drive / Transit / Walk / Bike), maps app (Apple Maps / Google Maps radio), Announce destination toggle.
2. **Reminders:** Leave-by reminders toggle, Remind me (5/10/15/20/30 min), notification permission state.
3. **Calendars:** source (Apple / Google / Microsoft) with account state, and the calendar picker (checkbox rows with calendar colour dots).
4. **Groups:** opens the Groups hub.
5. **Assisted Care:** enable toggle, simple display, show later today, assisted group.
6. **Appearance:** the theme picker (4 schemes), Light/Dark/System, 24-hour time.
7. **About & support:** Replay onboarding, privacy, version.

## Onboarding (first launch)
Steps:
1. Splash with the F1 icon and the wordmark.
2. Welcome, with three feature cards.
3. Connect a calendar (Apple / Google / Microsoft).
4. Location permission (explain the live travel time; Allow / Not now).
5. Maps app + default travel mode.
6. Theme pick (optional; Earth preselected).

Then Home, with an optional one-time coach mark pointing at the pill ("Tap anywhere to bring it back"). Each step has a progress indicator and Back/Continue. Calendar and location show system-permission prompt mocks as overlays.

## System screens
- **Loading:** a splash/launch loader; Home skeleton (hero and pills shimmer placeholders); Events list skeleton; an inline "Updating travel time…" spinner on the hero; a pull-to-refresh state; a button loading state (Save with spinner).
- **Banners and toasts:**
  - offline banner (warning);
  - calendar sync failed banner (error, with Retry);
  - location off banner (warning, with Settings);
  - "Couldn't open Maps" toast (error);
  - "Place saved" / "Event deleted, Undo" / "Left group" toasts (success or info).
  Show them on top of real screens and as a standalone component sheet with all variants (info, success, warning, error).
- **Confirmation sheets** (sheet only, not the full page):
  - delete event;
  - delete place;
  - unpin place;
  - leave group;
  - remove calendar account;
  - turn off reminders;
  - discard unsaved changes.
  Each has a title, a one-line consequence, a destructive or primary action, and Cancel.

## Branding card
A card frame at the top right of the page: "Palettes & icon". For each of **Earth, Forest, Coast, Dusk**: the palette swatches (primary, primaryFill, background, surface, text, muted, success, warning, error, from `tokens.md`), plus the F1 app icon in **light** and **dark** for that palette, at 180 px and at 60 px. The scheme name and its one-line rationale go underneath.

## Page layout
- A top note: "v2: finalized redesign, 2026-11-16. Built from D1 decisions."
- The Branding card.
- A Components section.
- One labelled row (section) per workflow:
  1. Onboarding
  2. Navigation
  3. Settings
  4. Places
  5. Events
  6. Groups
  7. Start navigation
- Then the System screens rows: Loading, Banners & toasts, Confirmation sheets.
- Prototype flow starting points, one per workflow, named "1 Onboarding" … "7 Start navigation".
