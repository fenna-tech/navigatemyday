# R11 Settings polish: layout and behavior spec (ui-layout-engineer, 2026-11-19; finalized on option C)

Inputs: `context.md`, `docs/design/v2/spec.md` section 6 (V-SET-1, V-SET-2, V-SET-8, V-SET-9, S-R17, S-R20, S-R22), Figma `132:879` (root), `133:2965` (root 1.3x), `132:1749` (Calendars), `141:6618` (remove sheet). Figma was viewed only. Tokens are `lib/theme/` names (`AppSpacing`, `AppRadius`, `AppSizes`, `AppStroke`, `AppMotion`). No colors or text styles are chosen here; roles are named for color-designer and type-designer.

## 0. Findings that shape this spec

- **Figma already has the row surface; the app does not.** `132:879` draws every `row/setting` as its own card (fill bound to `color/surface`, hairline stroke bound to `color/border/default`, 56 dp tall, 8 dp apart). `lib/ui/setting_row.dart:74-102` draws no fill or border. context.md section 2 says "no per-row surface in either"; that is wrong for Figma. The contrast problem is therefore a **build drift** first: the fix is to give `SettingRow` the surface the frame already has (section 2).
- **Figma centers the Calendars "Disconnect" and "Manage in iOS Settings" buttons; the app start-aligns them.** The Figma frame also has an "ACCOUNTS" section label the app lacks. This spec follows the app's start alignment and adds the label (section 3).

- **Figma draws the row card radius as a literal 14; the app token is `AppRadius.md` (12).** Decided: 12. Figma follows the app (section 8). No new Figma radius or space variables are created in R11.

## 1. Root values: DECIDED (PD-1 = option C, Marcus and PM, 2026-11-19)

The Settings root shows **titles only**. A value appears on a row only when that row needs attention, and then it always carries a warning glyph (except the transient "Checking…"). Rejected: option A (all previews), option B (state-only previews) and variant C2 (static subtitles); their frames stay in Figma, marked rejected.

| Row | Attention value | When | Glyph | String key |
|---|---|---|---|---|
| Calendars | "Needs sign-in" | active source is Google/Microsoft in `needsReauth` | warning | `settingsAccountNeedsSignIn` (exists) |
| Calendars | "Not connected" | active source is not connected: signed out, not configured, denied, restricted, unavailable (including Apple without access) | warning | `settingsAccountNotConnected` (exists) |
| Calendars | "Checking…" | active source is `connecting` (startup restore or interactive sign-in) | **none**: transient state, not a fault; a warning on every cold start would alarm | `settingsAccountChecking` (exists) |
| Reminders | "Notifications off" | reminders are on (`leaveByReminders`) **and** OS notifications are denied | warning | `settingsRemindersValueNotificationsOff` (**new**) |
| Calendars (connected), Reminders (off, or on and allowed), Navigation, Groups, Assisted Care, Appearance, About & support | none | always | | |

Tapping a row with an attention value does what every row does: pushes its page. Reminders opens the Reminders page, which already has the permission recovery sheet; the row never opens the sheet itself.

Layout of the value (all attention values):
- Inline, end-aligned, before the chevron, `AppSpacing.md` (12) from the title, one line; it may take at most **half** of the text area. A longer value (translation) or text scale >= 1.3 **stacks it under the title** and lets it wrap, no ellipsis (R11-R11). Today only the 1.3x trigger exists (`setting_row.dart:34`). "Notifications off" is the longest English value and is the likeliest to stack at 1.0 on narrow phones; this is expected.
- Glyph: Phosphor `warning` through `AppIcons`, `AppSizes.iconSm`, `AppSpacing.xs` (4) before the text, leading side of the value (mirrors in RTL with the text). Stacked, glyph and text sit together, aligned with the title's leading edge. State never relies on color alone: glyph plus words.
- Rows with no value show the title alone, vertically centered, 56 dp minimum; the chevron stays on the trailing edge so rows with and without values line up.
- The value appears and disappears without animation (a restore finishing must not flicker); the row keeps its 56 dp height when the value is inline, so nothing shifts.
- Text role "row value" (15 pt regular, muted) is built inline at `setting_row.dart:35-38`, outside `AppTextStyles`. REQUEST type-designer: add a named role plus an "attention value" role (section 9).


## 2. Root structure: surface and grouping

Decision: **each row is its own card**, as already drawn in `132:879`. Not one grouped card with dividers: seven same-weight rows 8 dp apart already group by space (better-layout: space first, shapes second, lines last), the app's row component (`SettingRow`, also used twice on the Calendars page) stays a single self-contained widget, and no new divider token is needed. A single grouped card remains possible later; it would need a "first/middle/last" mode in `SettingRow`.

| Part | Layout (tokens) | Color role for color-designer |
|---|---|---|
| Page | 16 dp (`AppSpacing.lg`) side padding, large title, 8 dp (`AppSpacing.sm`) from title block to first row (as today) | page background |
| Row card | full width, `AppSizes.rowSetting` (56) minimum, grows with text; radius `AppRadius.md` (12; decided, Figma's literal 14 is corrected to 12); hairline outline `AppStroke.hairline` drawn inside the radius | "row surface" (Figma `color/surface`), "row outline" (Figma `color/border/default`) |
| Row gap | `AppSpacing.sm` (8) between cards | |
| Padding | `AppSpacing.lg` (16) horizontal, `AppSpacing.md` (12) vertical, as built | |
| Tile | `AppSizes.settingBadge` (32), radius `AppRadius.sm` (8), glyph `AppSizes.iconMd` (20), 12 dp (`AppSpacing.md`) gap to text; centered vertically | "tile fill" (7 badge roles; must read against the **row surface**, not the page), "tile glyph" |
| Value | role "row value" / "attention value"; inline end-aligned, 12 dp before the chevron area; warning glyph where section 1 says | "value text" and "attention" (text and glyph must hold on the row surface, dark and light) |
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
- **Root Calendars row** (R11-R1): reads the new active source and its connection: Apple with access shows no value; Apple without access shows "Not connected" with the warning glyph. If Google was disconnected on Android with no other source, the row shows "Not connected" (R11-R21).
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
| Root | none (settings read before the first frame); Calendars value "Checking…" (no glyph) while the account restore runs; titles only otherwise | none: healthy rows show no value | none | Calendars shows its last known connection | Calendars "Not connected" + glyph when Apple is the source without access; Reminders "Notifications off" + glyph when reminders are on and OS notifications are denied |
| Calendars | source rows show "Checking…" while the account refresh runs | "Calendar sync isn't set up yet" banner (kept) | admin-consent banner (kept); connect failure toast (kept); **Disconnect never errors** | a disconnect completes locally; remote sign-out is skipped silently | Apple restricted banner (kept) |

## 6. Interaction and motion
- Rows: tap pushes the page; pressed overlay only, `AppMotion.fast`, no scale (as built).
- Disconnect: tap, then the confirmation sheet (`SheetWithActions`, destructive, unchanged copy), confirm, busy state until done or the 15 s deadline.
- No gestures added. Reduced motion: no motion is required to understand any state.

## 7. Behavior rules

All rules are DECIDED. R11-R2, R11-R3 (as a preview), R11-R4, R11-R5 and R11-R6 were value previews of rejected options A and B and are removed; their IDs stay unused so test names remain stable. Tests for removed rules are deleted, not skipped.

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R11-R1 | Calendars value is derived from the **active source's connection** and appears only when attention is needed: `needsReauth` shows "Needs sign-in" + warning glyph; `connecting` shows "Checking…" with **no** glyph; every other non-connected state (signed out, not configured, denied, restricted, unavailable) shows "Not connected" + warning glyph; **connected shows no value** (including Apple with access) | offline-restored connected account shows no value; `connecting` resolving to connected removes the value | DECIDED |
| R11-R2 | removed (Navigation value; option A rejected) | | removed |
| R11-R3 | removed ("On, <n> min" Reminders preview; options A, B rejected). Superseded by R11-R25 | | removed |
| R11-R4 | removed (Assisted Care "On"/"Off" preview) | | removed |
| R11-R5 | removed (Groups count preview) | | removed |
| R11-R6 | removed (Appearance preview) | | removed |
| R11-R7 | Root rows show no value unless R11-R1 or R11-R25 applies; Navigation, Groups, Assisted Care, Appearance and About & support never show one, in any state | preview-only strings become unused | DECIDED |
| R11-R8 | Each root row is a card: row surface fill, `AppStroke.hairline` outline, radius `AppRadius.md`, `AppSizes.rowSetting` minimum height, 8 dp (`AppSpacing.sm`) between rows, no dividers; the whole card is one button | applies to the two `SettingRow` uses on the Calendars page too | DECIDED |
| R11-R9 | The tile is 32 dp (`AppSizes.settingBadge`), radius `AppRadius.sm`, glyph 20 dp, 12 dp gap to the text, sits on the row surface (never on the page background) | | DECIDED |
| R11-R10 | The chevron is on the trailing edge of every row, mirrored in RTL, whether or not the row has a value | | DECIDED |
| R11-R11 | The value is inline end-aligned and one line when it fits in half the text area at text scale < 1.3; otherwise it stacks under the title and wraps without truncation | a translated "Needs sign-in" that exceeds half the area stacks at scale 1.0 | DECIDED |
| R11-R12 | A row reads as one button "title, value" (title only when it has no value) with the full value; tile and chevron are excluded from semantics | keeps A11Y-SET-1 | DECIDED |
| R11-R13 | "Disconnect <Source>" shows for Google and Microsoft in every connection state except "Not connected"/not configured, **including `connecting`** (startup restore or interactive sign-in); never for Apple | `needsReauth` after a failed restore keeps the button | DECIDED |
| R11-R14 | Tapping Disconnect opens the existing "Remove calendar account?" destructive sheet; Cancel, scrim, swipe and back do nothing | the same sheet and unchanged copy for `connecting` (decided; no variant body) | DECIDED |
| R11-R15 | After confirm, that source's button is busy: spinner, label "Disconnecting <Source>…", `enabled: false`, still >= 48 dp tall; further taps on it do nothing and open no second sheet | other sources' buttons stay active | DECIDED |
| R11-R16 | Confirming Disconnect while `connecting` cancels the pending sign-in: the source row's connecting spinner stops, a sign-in result that arrives later is ignored, and the source ends "Not connected" | | DECIDED |
| R11-R17 | Disconnect is bounded by a 15 s deadline; when it elapses the remote sign-out is abandoned and the flow completes locally | | DECIDED |
| R11-R18 | Local tokens and cached events for the source are always cleared, whether the remote sign-out succeeds, fails or times out | Events and Home show none of its events afterwards | DECIDED |
| R11-R19 | A remote sign-out failure or timeout is ignored silently: no toast, banner or error text; the source reads "Not connected" | `calendarDisconnectFailed` is no longer shown from this flow | DECIDED |
| R11-R20 | After the flow ends the button disappears, the source row reads "Not connected", focus moves to that source's row and "<Source> disconnected" is announced | | DECIDED |
| R11-R21 | If the disconnected source was the active source, `activeSource` becomes the platform default (Apple on iOS); otherwise it is unchanged. The root Calendars value follows (R11-R1) | Android: disconnecting Google with no other source leaves `activeSource` = Google and the Calendars row "Not connected" + glyph; disconnecting Microsoft moves it to Google | DECIDED |
| R11-R22 | When the fallback is Apple without calendar permission, the existing permission state shows (row state, restricted banner) and no OS permission prompt fires until the user selects Apple | root Calendars value "Not connected" | DECIDED |
| R11-R23 | The Calendars page has an "Accounts" section label above the Disconnect and Manage buttons; buttons are start-aligned at the label's leading edge, >= 48 dp, and the section is hidden when empty | Figma centers them; the app's start alignment wins | DECIDED |
| R11-R24 | At text scale >= 1.3 the Disconnect and Manage labels wrap and the buttons grow; no label truncates or clips at 2.0 on 320 dp | | DECIDED |
| R11-R25 | Reminders shows the value "Notifications off" (new `settingsRemindersValueNotificationsOff`) + warning glyph when `leaveByReminders` is on **and** OS notification permission is denied; in every other case (off, or on and allowed) it shows no value. Tapping opens the Reminders page (permission recovery sheet lives there) | when the user allows notifications in OS settings and returns, the value disappears on resume; permission not yet asked shows no value | DECIDED |
| R11-R26 | The attention glyph accompanies every attention value except "Checking…"; it is `AppSizes.iconSm`, 4 dp (`AppSpacing.xs`) before the text, decorative in semantics (the words carry the state), and mirrors with the text in RTL | | DECIDED |

## 8. FIGMA CHANGE list (canvas-designer finalize; section `R11 Settings polish` `188:8677` on page `114:2`; do not edit `132:879`, `133:2965`, `132:1749` or the D1 mocks)

FIGMA CHANGE: 188:8848 (`root/option-c`) rename `r11-settings-polish/root/target`; make it the R11 target: Calendars row "Not connected" + `ph/warning` glyph (16 dp, 4 dp gap, leading side of the value), all other rows title only.
FIGMA CHANGE: 188:8848 add the Reminders warning state in a copy `r11-settings-polish/root/target-reminders-warning`: Reminders row value "Notifications off" with the same glyph, Calendars healthy (no value).
FIGMA CHANGE: 188:9186 (`root/option-c@1.3x`) rename `.../root/target@1.3x`; add `.../root/target-reminders-warning@1.3x`: value stacked under the title (glyph + text aligned with the title's leading edge), rows grow, tile centered, chevron on the trailing edge.
FIGMA CHANGE: 188:8933 (`root/dark-recommended`) rebuild from the target frame with the file's dark mode (rename `.../root/target-dark`), with the Calendars and Reminders attention rows both visible, for color-designer's contrast pass.
FIGMA CHANGE: 188:9874 (`root/calendars-row-states`) show "Checking…" **without** a glyph and "Needs sign-in" and "Not connected" **with** it; Google connected and Apple with access show no value; add a Reminders row stack: off, on and allowed (no value), on and denied ("Notifications off" + glyph).
FIGMA CHANGE: 188:8678, 188:8763 (options A, B) and their 1.3x copies 188:9018, 188:9102, `decisions/pd-1-value-previews` 188:10780, `decisions/pd-1-start` 188:11013: mark rejected (suffix `-REJECTED` on the frame name, or a "Rejected (PD-1 = C)" tag); keep, do not delete; remove prototype links from the start frame into A and B.
FIGMA CHANGE: root frames `.../root/target`, `.../target-reminders-warning`, `.../target-dark`, `.../target@1.3x` (all row cards, including the detached ones in the 1.3x copies): corner radius 12 on every row card (spec `AppRadius.md`), replacing the literal 14; fill `color/surface`, stroke `color/border/default` 1 dp inside, padding 16 / 12 as drawn. Do not create radius or space variables.
FIGMA CHANGE: Calendars frames (`calendars/default` 188:9270, `connecting` 188:9349, `busy` 188:9428, `after-apple-allowed` 188:9507, `after-apple-no-access` 188:9586, `default@1.3x` 188:9665, `busy@1.3x` 188:9744, `sheet/remove-account` 188:9823): no change, already match this spec; update the Apple restricted row text and banner placeholder only when app-bridge confirms the strings.

## 9. NEW TOKEN / REQUEST
- NEW TOKEN: none. All values map to existing `AppSpacing`, `AppRadius`, `AppSizes`, `AppStroke`. No Figma radius or space variables in R11 (the earlier REQUEST is dropped).
- New strings: `settingsRemindersValueNotificationsOff` ("Notifications off"); from the earlier pass `settingsAccountsTitle`, `settingsDisconnectingSource`, `settingsSourceDisconnected`. Reused existing: `settingsAccountNeedsSignIn`, `settingsAccountNotConnected`, `settingsAccountChecking`. `settingsRemindersValueOn` and any other preview-only keys become unused (removal is the builder's call).
- REQUEST type-designer: a named "row value" role in `AppTextStyles` (today an inline `TextStyle`) and an "attention value" role for the glyph-led values.
- REQUEST color-designer: row surface, row outline, tile fill and glyph against the row surface in dark mode (measure the seven tiles, 3:1 non-text), value text and chevron on the row surface, pressed overlay, "attention" (text and warning glyph on the row surface, both modes; must not read as an error), "destructive text" and "busy indicator on destructive".
- REQUEST a11y-designer: the Disconnect busy semantics (`enabled: false`, label "Disconnecting <Source>"), focus target after completion, the polite announcement wording; the row semantics for attention values ("Reminders, Notifications off", glyph excluded; consider whether `settingsNotificationsOffAnnouncement` is reused) and that "Checking…" is not announced as a warning.
- REQUEST app-bridge (feasibility): disconnect needs a 15 s deadline, a cancel path for a pending sign-in (G1, G2 in context.md), the active-source fallback (G3), an ignore-late-result guard; the source of "OS notifications denied" for the Reminders row (the Reminders page's permission state) and refresh on app resume.

## 10. Open questions
None open. Closed 2026-11-19: Android fallback (R11-R21); Reminders attention when notifications are denied (R11-R25); sheet copy while `connecting` (unchanged, R11-R14); Appearance mode word (moot under option C).
