# v2: workflow 3 Settings, flow notes

Run: v2 batch A, agent "Settings". Section `3 Settings` (`114:9`, widened to 5800x1160): https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=114-9

Prototype (starting point "3 Settings", Home copy): https://www.figma.com/proto/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=131-807&starting-point-node-id=131-807

Base link for frames: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=<id>` (use `-` for `:` in URLs). Merge this file into `flow.md` in the PM's final pass.

## Frames (storyboard order, left to right)

| # | Frame | Node | Purpose |
|---|---|---|---|
| 1 | `settings/home/default` | `131:807` | Copy of Home (`123:71`). Header gear opens Settings. Flow starting point "3 Settings" |
| 2 | `settings/root/default` | `132:879` | Large title, back chevron, 7 group rows (icon badge, label, current value) |
| 3 | `settings/root/large-text` | `133:2965` | Root at 1.3x text (static) |
| 4 | `settings/navigation/default` | `132:973` | Travel mode (segmented Drive / Transit / Walk / Bike), Maps app (radio rows), Announce destination (toggle) |
| 5 | `settings/reminders/granted` | `132:1037` | Leave-by alerts toggle, Remind me chips (5/10/15/20/30), Notifications row "Allowed" (check icon + text) |
| 6 | `settings/reminders/permission-denied` | `132:1109` | Same, plus a warning banner "Notifications are off / Allow notifications to get reminders / Allow" |
| 7 | `settings/calendars/default` | `132:1749` | Source radio rows (Apple, Google, Microsoft, each with account state), "Choose calendars" row |
| 8 | `settings/calendars/picker` | `132:1804` | Calendar picker: checkbox rows with colour dots (Primary; Family, Work, US Holidays read-only) |
| 9 | `settings/assisted-care/default` | `132:1864` | On state: Assisted Care, Simple display, Show later today toggles; Assisted group row |
| 10 | `settings/assisted-care/off` | `132:1944` | Off state: only the Assisted Care toggle |
| 11 | `settings/appearance/default` | `132:1986` | Four `theme-card` (Earth selected), Light/Dark/System segmented (System), 24-hour toggle |
| 12 | `settings/about/default` | `132:2098` | Replay onboarding, Privacy, Version (1.0.0 (1)) |

Local component (built in this section, below the frames): `settings/row-toggle` `131:798` (see SHARED?).

## Wiring

- Home gear (`tap:gear` over the header gear, 48x48) pushes Settings root (Push left, 0.3 s).
- Root rows push their subpages (Push left): Navigation, Reminders (granted frame), Calendars, Assisted Care (on frame), Appearance, About & support. Root back uses Back (returns to Home when entered from there).
- Subpage back chevrons (transparent `tap:back` 48x48 over the chevron) use Back. Exceptions: both Reminders frames navigate explicitly to the root (Push right), because the Allow jump below would otherwise make Back return to the denied frame.
- Calendars "Choose calendars" row pushes the picker.
- Reminders permission-denied: the banner (Allow) goes to Reminders granted (Dissolve 0.2 s). This stands in for the system notification prompt, which is not drawn here.
- Assisted Care: a transparent `tap:toggle-assisted-care` over the toggle switches between the on and off frames (Dissolve 0.2 s). The sub-rows only exist in the on frame.
- Interactive components: toggles, segmented controls, radio and checkbox rows, chips and theme cards flip or select on click (their own Change to), as built in Components. Selection is not exclusive across a group.
- About: Replay onboarding goes to Onboarding splash `124:618` (existing frame, not edited).
- Large-text frame is static.

## Cross-link stubs (no target yet)

- Groups row on the Settings root: cross-link: Groups hub (final pass). It has no prototype target, and a note sits under the frame.
- About: Privacy has no target (opens the web page in the app).
- Appearance theme cards do not re-theme the screen in the prototype (see Uncertain).

## Designer calls

- Root lists the 7 groups in one stack of `row/setting`, no section headers. Values sit right-aligned (the component's `value` slot) instead of as a second-line subtitle: Navigation "Drive", Reminders "On, 10 min", Calendars "Google", Groups "1 group", Assisted Care "On", Appearance "Earth", About none. Badge colours follow the code (blue, amber, red, blue-light, pink, indigo, slate) via `color/badge/*`. Demo values follow `FakeSettingsRepository.demo` (Google active, Family Care group, 12-hour time, System theme, leave-by on at 10 min).
- Row icons: Phosphor Regular, white (`color/on-accent`) on the badge. Navigation uses navigation-arrow, Assisted Care heart, Calendars calendar-blank, Groups users-three, Appearance palette, About info; picker row calendar-check; Notifications check-circle on a green badge.
- Reminders lead time is a row of 5 chips with a caption "minutes before leave-by" (the arb string is "{minutes} min before leave-by"). A chip row replaces the iOS action sheet from the current app.
- Notification permission: granted shows a status row (icon + "Notifications / Allowed", no caret). Not granted shows the existing warning `banner` (icon + title + message + Allow) as the hint row. Copy "Allow notifications to get reminders" and "Allow" come from `settingsRemindersPermissionHint` and `settingsRemindersPermissionAllow`; the title "Notifications are off" is new.
- Calendars: account state is part of each source row's label ("Apple · Full access", "Google · Connected", "Microsoft · Not connected"), so state is text, not colour. Picker title is "Choose calendars" (the arb title is "Calendar Source"). Calendar colour dots use `color/badge/*` variables, not literal hex.
- Appearance: only what the brief lists (theme picker, mode, 24-hour). Contrast, density, emphasize places, page bar and app icon from the current screen are not shown. The 24-hour subtitle reuses `appearanceTime24Subtitle`.
- Assisted Care: demo default is shown as on in the "default" frame so the sub-rows are visible. "Simple display" and "Show later today" use `color/badge/purple` and `color/badge/green`. `settingsSimpleDisplayTitle` exists in the arb but has no row in the current page.
- Large-text frame: font sizes x1.3 (rounded to 0.5), badges and icons x1.3, rows hug their height. It is not real Dynamic Type.
- On the Home copy the 5 s idle link and the pill tap links were removed. Only the gear is wired. (Cloning a frame also copies its flow starting point; the copied "2 Navigation" entry was renamed "3 Settings".)
- Section widened from 3000 to 5800 so all 12 frames fit in one row. Height unchanged.
- Version string "1.0.0 (1)" is from `pubspec.yaml`.

## SHARED?

- `settings/row-toggle` (`131:798`): a settings row with icon badge, label, optional subtitle and a `toggle` instance (props `label`, `subtitle`, `Show subtitle`; badge colour and icon overridden per instance). No equivalent exists in Components (`row/setting` has a caret and no toggle). Likely useful elsewhere (Place editor "Pin to Home", Event editor). Suggest promoting it to Components.
- Section header style (13 px Inter Semi Bold, uppercase, 6% tracking, `color/text/muted`) is plain text in each frame. A shared `section-label` component or text style is suggested.

## NEW TOKEN?

- None new. Existing: `color/badge/*`, `color/on-accent`, `color/text/*`, `color/surface`, `color/border/default`, `color/background`. Spacing and radius are literals as in earlier runs (row radius 14, gaps 8 and 24, margin 16).

## Uncertain / approximated

- Inter stands in for SF Pro.
- Theme cards and Light/Dark/System do not change the screen's theme in the prototype. A Figma "set variable mode" action could do this but would clash with the components' own Change to; left for a later pass.
- Radio, checkbox, chip and theme-card groups are not exclusive: each control toggles on its own.
- Large-text frame is an approximation (see Designer calls); only the root was requested.
- Root back uses Back, so it returns to Home only when the prototype starts at Home; starting at the root frame directly leaves Back with nothing to return to.
- The Home copy keeps the hero and row component interactions (hero Change to). Hero Directions and the place pills are not wired (Start navigation, a later run).
- Toggle, chip and segmented clicks inside the new `settings/row-toggle` instances rely on the nested `toggle` instance's own Change to. Confirm in prototype mode (Navigation, Reminders and Appearance toggles flip in place).
- Flow starting points: the page currently lists "1 Onboarding", "2 Navigation", "3 Settings". Other parallel agents may add theirs; re-check after the batch.
- Banner `Allow` navigates from the whole banner instance (any tap on the banner), not only the Allow text.

## Decision log

None open.
