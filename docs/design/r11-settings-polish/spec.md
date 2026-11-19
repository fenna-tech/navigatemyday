# R11 Settings polish: layout and behavior spec (ui-layout-engineer, 2026-11-19)

Inputs: `context.md`, `docs/design/v2/spec.md` section 6 (V-SET-1, V-SET-2, V-SET-8, V-SET-9, S-R17, S-R20, S-R22), Figma `132:879` (root), `133:2965` (root 1.3x), `132:1749` (Calendars), `141:6618` (remove sheet). Figma was viewed only. Tokens are `lib/theme/` names (`AppSpacing`, `AppRadius`, `AppSizes`, `AppStroke`, `AppMotion`). No colors or text styles are chosen here; roles are named for color-designer and type-designer.

## 0. Findings that shape this spec

- **Figma already has the row surface; the app does not.** `132:879` draws every `row/setting` as its own card (fill bound to `color/surface`, hairline stroke bound to `color/border/default`, 56 dp tall, 8 dp apart). `lib/ui/setting_row.dart:74-102` draws no fill or border. context.md section 2 says "no per-row surface in either"; that is wrong for Figma. The contrast problem is therefore a **build drift** first: the fix is to give `SettingRow` the surface the frame already has (section 2).
- **Figma and code disagree on the Navigation preview**: the frame shows "Drive", the app shows "Driving".
- **Figma centers the Calendars "Disconnect" and "Manage in iOS Settings" buttons; the app start-aligns them.** The Figma frame also has an "ACCOUNTS" section label the app lacks. This spec follows the app's start alignment and adds the label (section 3).

## 1. Value previews: DECISION NEEDED (PD-1)

All options keep the same row order (V-SET-1) and the same row anatomy; only the value text differs. In every option the **Calendars value is connection-aware** (R11-R1), which fixes the case where the row reads "Google" while Google is signed out.

Layout common to A, B and C:
- Value sits **inline, end-aligned, before the chevron**, 12 dp (`AppSpacing.md`) from the title, one line. It may take at most **half** of the text area; a longer value (translation, long source name) or text scale >= 1.3 **stacks it under the title** and lets it wrap, no ellipsis (R11-R11). Today only the 1.3x trigger exists (`setting_row.dart:34`).
- Rows with no value show the title alone, vertically centered, same 56 dp minimum; the chevron stays on the trailing edge so rows with and without values line up.
- Text role "row value" (15 pt regular, muted): `setting_row.dart:35-38` builds it inline, outside `AppTextStyles`. REQUEST type-designer: add a named role.

### Option A: keep all previews, with fixes

| Row | Preview | Source |
|---|---|---|
| Navigation | "Drive" / "Transit" / "Walk" / "Bike" (same labels as the Navigation page segmented control, not "Driving") | `defaultTravelMode` |
| Reminders | "On, 10 min" / "Off" | `leaveByReminders`, `leaveByLeadMinutes` |
| Calendars | active source label when connected; "Needs sign-in"; "Checking…"; "Not connected" | `activeSource` + `calendarAccountsProvider` connection |
| Groups | "No groups" / "1 group" / "N groups"; **hidden while groups load** (today it reads "No groups" until loaded) | `groupsNotifierProvider` |
| Assisted Care | "On" / "Off" | `assistedCareEnabled` |
| Appearance | "Earth · Dark", scheme and mode ("Light", "Dark", "System") | `colorScheme`, `themePreference` |
| About & support | none | |

- Wrap: longest value "Earth · System" (about 100 dp) fits inline at 393 dp; stacks at >= 1.3.
- Pros: every row answers "what is this set to" without opening; Appearance finally reflects mode.
- Cons: five of seven values are settings the user chose themselves and rarely changes (Navigation, Appearance, Groups); the list reads as a table of data, more text to scan, more strings to translate and keep in sync; Appearance gets longer.

### Option B: keep only previews that carry state worth scanning (recommended)

| Row | Preview | Source |
|---|---|---|
| Navigation | none | |
| Reminders | "On, 10 min" / "Off" | as A |
| Calendars | as A (connection-aware) | as A |
| Groups | none | |
| Assisted Care | "On" / "Off" | as A |
| Appearance | none (the page's theme cards show it) | |
| About & support | none | |

- Wrap: values are short ("On, 10 min", "Needs sign-in", "Not connected"); same inline/stack rule.
- Pros: the three values are the ones that change behavior of the app (alerts firing, events appearing, care mode); they remain scannable and a "Not connected" or "Off" stands out because it is no longer one of seven; fewer strings and no stale-value risk on rows the user rarely opens.
- Cons: Groups loses its count (it also read "No groups" while loading); the right edge is uneven (three values, four empty), so rows without values look slightly emptier.

### Option C: titles only, values only when attention is needed

| Row | Preview | Source |
|---|---|---|
| Calendars | only when not healthy: "Needs sign-in", "Checking…", "Not connected"; with a leading warning glyph (`AppSizes.iconSm`, 4 dp `AppSpacing.xs` gap) so state never relies on color alone; **connected shows no value** | as A |
| All other rows | none | |

- C2 variant (not built unless asked): add one static subtitle line under each title ("Travel mode and maps app", "Leave-by alerts", ...). Cons: repeats the title, raises every row to about 72 dp, adds 7 strings, carries no state.
- Pros: calmest list; a value is a signal, never noise; least text to translate.
- Cons: "On/Off" settings are no longer visible at a glance; a user cannot see which calendar source is active without opening the page.

**Recommendation: B.** Matches Marcus's own example set, keeps the state that matters, drops values that duplicate the page one tap away. A is the fallback if scanning every setting matters; C if the list should be as quiet as possible.

## 2. Root structure: surface and grouping (applies to every option)

Decision: **each row is its own card**, as already drawn in `132:879`. Not one grouped card with dividers: seven same-weight rows 8 dp apart already group by space (better-layout: space first, shapes second, lines last), the app's row component (`SettingRow`, also used twice on the Calendars page) stays a single self-contained widget, and no new divider token is needed. A single grouped card remains possible later; it would need a "first/middle/last" mode in `SettingRow`.

| Part | Layout (tokens) | Color role for color-designer |
|---|---|---|
| Page | 16 dp (`AppSpacing.lg`) side padding, large title, 8 dp (`AppSpacing.sm`) from title block to first row (as today) | page background |
| Row card | full width, `AppSizes.rowSetting` (56) minimum, grows with text; radius `AppRadius.md` (12; confirm the radius read from component `121:272` and bind to the variable); hairline outline `AppStroke.hairline` drawn inside the radius | "row surface" (Figma `color/surface`), "row outline" (Figma `color/border/default`) |
| Row gap | `AppSpacing.sm` (8) between cards | |
| Padding | `AppSpacing.lg` (16) horizontal, `AppSpacing.md` (12) vertical, as built | |
| Tile | `AppSizes.settingBadge` (32), radius `AppRadius.sm` (8), glyph `AppSizes.iconMd` (20), 12 dp (`AppSpacing.md`) gap to text; centered vertically | "tile fill" (7 badge roles; must read against the **row surface**, not the page), "tile glyph" |
| Value | role "row value"; inline end-aligned, 12 dp before the chevron area | "value text" (must hold on row surface, dark and light) |
| Chevron | `AppIcons.chevronForward`, `AppSizes.iconMd`, 4 dp (`AppSpacing.xs`) from the value; mirrors in RTL | "chevron" (muted) |
| Press | pressed overlay clipped to the card radius, ring drawn inside (`ringInside`), no scale | "pressed overlay" |
| Dividers | none | |

Contrast hand-off: tile fills are identical in all schemes and modes (context.md section 1); dark mode puts them on a dark surface at about 3.1 to 4.1:1. Surface vs page background, tile vs surface and value text vs surface are color-designer's to measure; layout allows a per-mode `badge*` or a 1 `AppStroke.hairline` tile outline if the measurement demands it.

## 3. Calendars page: Disconnect (decided by Marcus 2026-11-19)

Frame links: Calendars `132:1749`, sheet `141:6618` (unchanged). Page order stays: source radio rows, **Accounts** section, "Default for new events", "Choose calendars" (the existing page puts the buttons last; the Figma frame puts them under the sources; this spec follows the Figma order).

### 3.1 Placement
- Section label "Accounts" (`SettingsSectionLabel`, new `settingsAccountsTitle`; the label exists in Figma only), `AppSpacing.xxl` (24) above it, matching the other section gaps.
- Under it, in source order: one **"Disconnect <Source>"** destructive text button per Google/Microsoft source that is not "Not connected" (R11-R13), then, on iOS, "Manage in iOS Settings" (Apple).
- Buttons **start-aligned**: label text begins at the section label's leading edge (button inner padding `AppSpacing.md`, outer `AppSpacing.xs`; as built), 48 dp minimum height and width (`AppSizes.minTapTarget`), no gap between buttons (each already 48 dp apart). At text scale >= 1.3 the label wraps, never truncates, and the button grows.
- The section is hidden when it would be empty (no removable source and not iOS).
- Role names: "destructive text" (existing `error`), "busy indicator on destructive".

### 3.2 States of one Disconnect button
| State | What the user sees | Can do |
|---|---|---|
| Idle | "Disconnect Google" | tap, opens the "Remove calendar account?" sheet (also in `connecting`; for a pending sign-in the confirm cancels it) |
| Busy | spinner (`AppSizes.spinner`, 20 dp) at the leading edge, 8 dp (`AppSpacing.sm`) gap, label "Disconnecting Google…" (new `settingsDisconnectingSource`); the button keeps 48 dp height; no dimming (label stays at full emphasis, the spinner and the changed text carry the state); semantics `enabled: false`, label "Disconnecting Google" | nothing; taps are ignored and no second sheet opens |
| Done | the button is gone; the source row reads "Not connected" | |

Swap idle to busy and busy to gone use `AppMotion.fast` opacity cross-fade with `AppMotion.exit`/`AppMotion.standard`; with reduced motion the swap is instant and the spinner is a static arc (the label already carries the state). The radio-row state text and the radio selection change without animation (V-GLB-2 spirit). Other sources' buttons stay enabled during one source's busy state.

### 3.3 Post-disconnect page and root row
- If the disconnected source was the **active** source, `activeSource` switches to the platform default: **Apple on iOS**. The radio selection moves to the Apple row. If the disconnected source was not active, the active source is unchanged.
- **Apple without calendar permission**: the Apple row shows its existing state (no OS prompt fires by itself); the existing banners apply (restricted: "Calendar access is restricted" + "Fix access"). Home and Events show their existing permission/empty states. Selecting Apple again still starts the OS prompt as today (V-SET-8).
- **Root Calendars row** (R11-R1): reads the new active source and its connection: Apple with access shows "Apple" (A, B; none in C); Apple without access shows "Not connected".
- Focus and announcement: after the busy state ends, focus moves to the disconnected source's radio row (not to the vanished button); a polite announcement "<Source> disconnected" (new `settingsSourceDisconnected`) fires, with "Apple is now the calendar source" appended when the active source changed (REQUEST a11y-designer to confirm the wording and focus target).
- No toast, banner or error of any kind in any outcome (R11-R19).

## 4. Responsive, scaling, RTL
- Compact width 393 dp is the reference (361 dp rows); expanded widths cap at `AppSizes.contentMaxWidth` (640) as in the existing shell.
- Text scale 1.3 to 2.0: title wraps, value stacks under the title (R11-R11), the card grows, the tile stays 32 dp centered vertically, chevron stays at the trailing edge; Disconnect labels wrap and the button grows. At 2.0 on 320 dp nothing clips or scrolls horizontally.
- Long and translated values: value text is never truncated when stacked; inline it ellipsizes only if the stack rule failed to trigger, which cannot happen (R11-R11). The full value is always in the row's semantics label.
- RTL: tile leading (right), chevron trailing (left) and mirrored, value text trailing-aligned, Disconnect buttons start-aligned (right edge).

## 5. States of the root and Calendars page
| Screen | Loading | Empty | Error | Offline | Permission denied |
|---|---|---|---|---|---|
| Root | none (settings read before the first frame); Groups value hidden (A only) until groups load | Groups "No groups" (A) | none | Calendars shows its last known connection | Calendars "Not connected" when Apple is the source without access |
| Calendars | source rows show "Checking…" while the account refresh runs | "Calendar sync isn't set up yet" banner (kept) | admin-consent banner (kept); connect failure toast (kept); **Disconnect never errors** | a disconnect completes locally; remote sign-out is skipped silently | Apple restricted banner (kept) |

## 6. Interaction and motion
- Rows: tap pushes the page; pressed overlay only, `AppMotion.fast`, no scale (as built).
- Disconnect: tap, then the confirmation sheet (`SheetWithActions`, destructive, unchanged copy), confirm, busy state until done or the 15 s deadline.
- No gestures added. Reduced motion: no motion is required to understand any state.

## 7. Behavior rules

Preview rules carry their option in brackets and stay `PRODUCT DECISION` until Marcus picks; their tests are skipped with that question. Disconnect and layout rules are DECIDED.

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R11-R1 | Calendars value is derived from the **active source's connection**: connected shows the source label ("Apple", "Google", "Microsoft"); `needsReauth` shows "Needs sign-in"; `connecting` shows "Checking…"; every other state (signed out, not configured, denied, restricted, unavailable) shows "Not connected". [A, B: all four. C: only the last three, connected shows no value] | Apple with access reads "Apple"; offline-restored connected account still reads the label | PRODUCT DECISION (option) |
| R11-R2 | [A] Navigation value is the Navigation page label: "Drive", "Transit", "Walk" or "Bike" | replaces "Driving" and "Walking" | PRODUCT DECISION (option) |
| R11-R3 | [A, B] Reminders value is "On, <n> min" when `leaveByReminders` is on, else "Off" | n from `leaveByLeadMinutes` | PRODUCT DECISION (option) |
| R11-R4 | [A, B] Assisted Care value is "On" or "Off" | | PRODUCT DECISION (option) |
| R11-R5 | [A] Groups value is "No groups", "1 group" or "N groups", and is not shown while groups are still loading | load failure shows no value | PRODUCT DECISION (option) |
| R11-R6 | [A] Appearance value is "<scheme> · <mode>" with mode Light, Dark or System | the mode word is the stored preference, not the resolved brightness | PRODUCT DECISION (option) |
| R11-R7 | Rows not listed for the chosen option show no value; About & support never shows one. [B: Navigation, Groups, Appearance, About none. C: everything except Calendars attention states] | | PRODUCT DECISION (option) |
| R11-R8 | Each root row is a card: row surface fill, `AppStroke.hairline` outline, radius `AppRadius.md`, `AppSizes.rowSetting` minimum height, 8 dp (`AppSpacing.sm`) between rows, no dividers; the whole card is one button | applies to the two `SettingRow` uses on the Calendars page too | DECIDED |
| R11-R9 | The tile is 32 dp (`AppSizes.settingBadge`), radius `AppRadius.sm`, glyph 20 dp, 12 dp gap to the text, sits on the row surface (never on the page background) | | DECIDED |
| R11-R10 | The chevron is on the trailing edge of every row, mirrored in RTL, whether or not the row has a value | | DECIDED |
| R11-R11 | The value is inline end-aligned and one line when it fits in half the text area at text scale < 1.3; otherwise it stacks under the title and wraps without truncation | a translated "Needs sign-in" that exceeds half the area stacks at scale 1.0 | DECIDED |
| R11-R12 | A row reads as one button "title, value" (title only when it has no value) with the full value; tile and chevron are excluded from semantics | keeps A11Y-SET-1 | DECIDED |
| R11-R13 | "Disconnect <Source>" shows for Google and Microsoft in every connection state except "Not connected"/not configured, **including `connecting`** (startup restore or interactive sign-in); never for Apple | `needsReauth` after a failed restore keeps the button | DECIDED |
| R11-R14 | Tapping Disconnect opens the existing "Remove calendar account?" destructive sheet; Cancel, scrim, swipe and back do nothing | the same sheet for `connecting` | DECIDED |
| R11-R15 | After confirm, that source's button is busy: spinner, label "Disconnecting <Source>…", `enabled: false`, still >= 48 dp tall; further taps on it do nothing and open no second sheet | other sources' buttons stay active | DECIDED |
| R11-R16 | Confirming Disconnect while `connecting` cancels the pending sign-in: the source row's connecting spinner stops, a sign-in result that arrives later is ignored, and the source ends "Not connected" | | DECIDED |
| R11-R17 | Disconnect is bounded by a 15 s deadline; when it elapses the remote sign-out is abandoned and the flow completes locally | | DECIDED |
| R11-R18 | Local tokens and cached events for the source are always cleared, whether the remote sign-out succeeds, fails or times out | Events and Home show none of its events afterwards | DECIDED |
| R11-R19 | A remote sign-out failure or timeout is ignored silently: no toast, banner or error text; the source reads "Not connected" | `calendarDisconnectFailed` is no longer shown from this flow | DECIDED |
| R11-R20 | After the flow ends the button disappears, the source row reads "Not connected", focus moves to that source's row and "<Source> disconnected" is announced | | DECIDED |
| R11-R21 | If the disconnected source was the active source, `activeSource` becomes the platform default (Apple on iOS); otherwise it is unchanged. The root Calendars value follows (R11-R1) | Android default (Google) when Google itself is disconnected | DECIDED (iOS); PRODUCT DECISION (Android) |
| R11-R22 | When the fallback is Apple without calendar permission, the existing permission state shows (row state, restricted banner) and no OS permission prompt fires until the user selects Apple | root Calendars value "Not connected" | DECIDED |
| R11-R23 | The Calendars page has an "Accounts" section label above the Disconnect and Manage buttons; buttons are start-aligned at the label's leading edge, >= 48 dp, and the section is hidden when empty | Figma centers them; the app's start alignment wins | DECIDED |
| R11-R24 | At text scale >= 1.3 the Disconnect and Manage labels wrap and the buttons grow; no label truncates or clips at 2.0 on 320 dp | | DECIDED |

## 8. FIGMA CHANGE list (canvas-designer; new section `R11 Settings polish` on page `114:2`, copies only; do not edit `132:879`, `133:2965`, `132:1749` or the D1 mocks)

FIGMA CHANGE: 114:2 create section "R11 Settings polish" holding the frames below; names follow `r11-settings-polish/<screen>/<state>`.
FIGMA CHANGE: 132:879 copy as `r11-settings-polish/root/option-a`; set values Navigation "Drive", Reminders "On, 10 min", Calendars "Google", Groups "1 group", Assisted Care "On", Appearance "Earth · Dark", About none.
FIGMA CHANGE: 132:879 copy as `r11-settings-polish/root/option-b`; set values only on Reminders "On, 10 min", Calendars "Google", Assisted Care "On"; remove the value text on Navigation, Groups, Appearance, About (rows keep 56 dp and the chevron position).
FIGMA CHANGE: 132:879 copy as `r11-settings-polish/root/option-c`; remove every value; Calendars shows the attention state "Not connected" with a 16 dp warning glyph (`ph/warning`) and 4 dp gap before it (use this row to show the attention treatment); all other rows title only.
FIGMA CHANGE: 133:2965 copy as `.../root/option-a@1.3x`, `option-b@1.3x`, `option-c@1.3x` with the same values per option; value stacked under the title, rows grow, tile centered, chevron on the trailing edge.
FIGMA CHANGE: 132:909 (and sibling rows) in the three root copies: confirm the row card radius variable is `radius/md` (12) and bind it; fill `color/surface`, stroke `color/border/default` 1 dp inside; no dividers; padding 16 / 12 bound to `space/lg`, `space/md`; row gap `space/sm`. Report the radius actually found if it differs.
FIGMA CHANGE: 132:879 copy as `r11-settings-polish/root/dark-recommended`: option B with the file's dark mode applied, for color-designer's contrast pass; and `.../root/calendars-row-states`: a stack of the Calendars row in five states (Google; Needs sign-in; Checking…; Not connected; Apple) at 361 x 56.
FIGMA CHANGE: 132:1749 copy as `r11-settings-polish/calendars/default` (Google active and connected, Microsoft connected): add the section label "ACCOUNTS" above the buttons if absent, left-align "Manage in iOS Settings", "Disconnect Google", "Disconnect Microsoft" so their text starts at the section label's leading edge (16 dp), each 48 dp tall, no extra gap.
FIGMA CHANGE: `r11-settings-polish/calendars/default` copy as `.../calendars/connecting`: Google row state text "Checking…", Disconnect Google visible, all else as default.
FIGMA CHANGE: `r11-settings-polish/calendars/default` copy as `.../calendars/busy`: the Disconnect Google button shows a 20 dp spinner, 8 dp gap, label "Disconnecting Google…" (error-text role), button still 48 dp; other buttons idle.
FIGMA CHANGE: `r11-settings-polish/calendars/default` copy as `.../calendars/after-apple-allowed` (Apple selected and "Full access", Google "Not connected", only "Disconnect Microsoft" and "Manage in iOS Settings" remain) and `.../calendars/after-apple-no-access` (Apple selected, Apple row at its existing no-access state, "Calendar access is restricted" banner when restricted, no OS prompt shown).
FIGMA CHANGE: `.../calendars/default`, `.../busy` copies at 1.3x text scale (`.../calendars/default@1.3x`, `.../calendars/busy@1.3x`): labels wrap, buttons grow, no clipping.
FIGMA CHANGE: 141:6618 reuse as is in the section (instance copy `.../sheet/remove-account`); no layout change.

## 9. NEW TOKEN / REQUEST
- NEW TOKEN: none (all values map to existing `AppSpacing`, `AppRadius`, `AppSizes`, `AppStroke`).
- REQUEST type-designer: a named "row value" text role in `AppTextStyles` (today an inline `TextStyle`); an "attention value" treatment for option C if chosen.
- REQUEST color-designer: row surface, row outline, tile fill and glyph against the row surface in dark mode (measure the seven tiles, 3:1 non-text), value text and chevron on the row surface, pressed overlay, "destructive text" and "busy indicator on destructive", attention value for option C.
- REQUEST a11y-designer: the Disconnect busy semantics (`enabled: false`, label "Disconnecting <Source>"), focus target after completion, and the polite announcement wording (new strings `settingsDisconnectingSource`, `settingsSourceDisconnected`, `settingsAccountsTitle`).
- REQUEST app-bridge (feasibility): disconnect needs a 15 s deadline, a cancel path for a pending sign-in (G1, G2 in context.md), the active-source fallback (G3), and an ignore-late-result guard; Navigation page label reuse for R11-R2.

## 10. Open questions
- [layout] Android fallback: Google is the platform default there; when Google itself is disconnected the active source stays Google ("Not connected"), when Microsoft is disconnected it moves to Google. Confirm.
- [layout] Option C: should Reminders also show an attention value when notifications are denied while the toggle is on? Not specified for any option.
- [layout] Confirmation sheet copy while `connecting` ("Events from Google will disappear...") fits poorly for a pending sign-in; keep the same sheet (decided) or give it a variant body.
- [layout] Appearance preview (A) uses the stored mode word "System", not the resolved light/dark; confirm.
