# R11 Settings polish: type roles (type-designer, 2026-11-19)

Inputs: `spec.md` (option C, R11-R1 to R26, sections 1, 3.2, 4, 9), `flow.md` (target frames), `context.md` section 1 (`AppTextStyles` as built). Figma viewed read-only (file `gCyRS7ViJOKR9IUwyQJWIt`, section `188:8677`). Colors are not chosen here (color-designer); the style helpers take the color as a parameter. The font is the platform system font (SF on iOS); Inter in Figma is the stand-in, as `lib/theme/app_type_scale.dart` already says. No new typeface.

## 1. Roles used

| Role (spec name) | Style | New or existing | Where it appears |
|---|---|---|---|
| row title | `AppTextStyles.rowTitle` (17 / 600) | existing, line height added (section 2) | every root and Calendars row title (`SettingRow` `title`) |
| row value (neutral) | `AppTextStyles.rowValue` (15 / 400) | **NEW** (replaces the inline style at `setting_row.dart:35-38`) | Calendars page "Choose calendars" value ("2 selected"), "Default for new events" value ("Personal"), Calendars root "Checking…" (no glyph) |
| attention value | `AppTextStyles.attentionValue` (15 / 500) | **NEW** | glyph-led values: Calendars root "Needs sign-in" and "Not connected", Reminders root "Notifications off", same rows at 1.3x and in the row-states strip |
| "Accounts" section label | `AppTextStyles.sectionLabel` (13 / 600, 6 % tracking, uppercase by `SettingsSectionLabel`) | existing (reused; `settingsAccountsTitle` goes through it) | Calendars page section labels, including the new "Accounts" |
| Disconnect / Manage button label | `AppTextStyles.buttonLabel` (17 / 600), color set by the button | existing (reused) | "Disconnect Google/Microsoft", "Manage in iOS Settings" (text kind, `AppButton`) |
| busy label "Disconnecting Google…" | `AppTextStyles.buttonLabel` (same role) | existing (reused); spinner is not text | Calendars busy state (spec 3.2) |

Why no other new role: the Reminders "Notifications off" value uses the attention role; "Checking…" uses the neutral row value on purpose (section 2). The sheet body (see section 6) is outside this work order.

## 2. Values

Per role: family, size, line height, weight, letter spacing, features. Line height is unitless; weights are 400 or heavier below 18 pt; no changing numbers appear in these roles, so no `tabular-nums` (Calendars "2 selected" and "Personal" are not counters).

| Role | Family | Size | Line height | Weight | Letter spacing | Features |
|---|---|---|---|---|---|---|
| row title | system | 17 (`AppFontSize.headline`) | 1.2 (new explicit value) | 600 | 0 | none |
| row value (neutral) | system | 15 (`AppFontSize.callout`) | 1.2 | 400 | 0 | none |
| attention value | system | 15 | 1.2 | 500 | 0 | none |
| section label | system | 13 (`footnote`) | 1.0 (new explicit value) | 600 | 0.06 em (0.78 px, as built) | uppercase by widget |
| button label | system | 17 | 1.2 (new explicit value) | 600 | 0 | none |

Reasons, one line each:
- **row title, 600 (not Figma's 500):** the shipped role and the button labels use 600. A 500 title would sit at the same weight as the attention value and lose the hierarchy, so the title stays 600 and Figma moves to it (CONFLICT C1).
- **row value, 400:** neutral values stay quiet. "Checking…" uses this role too, so a transient state does not read as a fault.
- **attention value, 500:** state is carried by glyph and words first; the one-step weight gain makes the state scan without relying on color. 500 is above the 400 floor.
- **line height 1.2 on title, values and button label:** these run one line at normal sizes and at most two lines when stacked or at 2.0. 1.2 is tight but correct for short labels; the 1.4 floor applies to text that wraps to three or more lines, which none of these do. Figma's "normal" for Inter is about 1.2, so the file keeps the same geometry.
- **section label, 1.0:** Figma sets 100 % and the label is one uppercase line, so 1.0 matches the design without a Figma change.
- **section label tracking 6 %:** the project's own scale uses 6 %; the 0.05 em heuristic for uppercase labels is not reported because it breaks the project scale.
- **no `fontFamily`:** unchanged; the system font stays (`app_type_scale.dart`).

Code target (builder work, for the record): `app_theme.dart` `AppTextStyles`: add `rowValue(palette)` (15, 400, `height: 1.2`) and `attentionValue(palette)` (15, 500, `height: 1.2`), both taking the color from the caller; add `height` to `rowTitle` (1.2), `sectionLabel` (1.0) and `buttonLabel` (1.2). `setting_row.dart:35-38` uses `AppTextStyles.rowValue` (or `attentionValue` when the value is an attention value). Adding `height` touches the 13 files that use `rowTitle` and the button label; visible change is the line box only, to be checked in goldens.

NEW TOKEN: `AppTextStyles.rowValue(palette)`: 15 / 400 / 1.2 / 0, muted color from the caller. Replaces the inline `TextStyle` at `setting_row.dart:35-38`.
NEW TOKEN: `AppTextStyles.attentionValue(palette)`: 15 / 500 / 1.2 / 0, color from the caller (color-designer decides the attention color).

## 3. Scaling

Every role is a base size that Flutter scales with `MediaQuery.textScaler`: iOS follows Dynamic Type, Android follows the font scale (`sp`). No role uses a fixed pixel size for its text.

| Role | iOS Dynamic Type base | Android | Behavior at 1.3x | Behavior at 2.0 (spec test point) |
|---|---|---|---|---|
| row title | Headline (17 semibold, exact) | `sp` × font scale | one line until it no longer fits; wraps to 2 lines | wraps; row grows; tile stays 32 dp centered; chevron on the trailing edge |
| row value (neutral) | Subheadline (15 regular, exact) | `sp` | stacks under the title (R11-R11) and wraps | stacks, wraps, no clamp |
| attention value | Subheadline with weight 500 applied | `sp` | stacks under the title; glyph (`AppSizes.iconSm`, fixed) sits with the first line | stacks, wraps, no clamp |
| section label | Footnote (13 semibold applied) | `sp` | one word, one line | one line; a translated label wraps, does not clip |
| button label | Headline (17 semibold, exact) | `sp` | label wraps, button grows | wraps; button grows past 48 dp; no clip at 320 dp width |

Notes:
- The glyph does not scale; it stays `AppSizes.iconSm` and aligns to the first line of text, as the spec's layout (R11-R26) already implies.
- No role uses `rem` (web is not a target) and no role uses a fixed `height` in px.
- The app does not clamp the text scale at the root (checked `lib/app` and `lib/main.dart`; only `nav_pill.dart` clamps its own labels at 2.0). So a user at the largest iOS accessibility size reaches the scale above 2.0. **Not verified** above 2.0; the spec's test point is 2.0 on 320 dp. Check on device before release.
- Stacking is driven by text scale in the builder today (`setting_row.dart:34`, `>= 1.3`). R11-R11 also requires stacking when an inline value would exceed half the text area at scale below 1.3. That rule is not in the code yet (see REQUEST).

## 4. Wrapping and truncation

No text in these roles is truncated. Every role either wraps or stacks, so the full text is always on screen and nothing needs a way back.

| Element | Text | Behavior |
|---|---|---|
| row title | "Calendars", "Reminders", "About & support" and translations | wraps, max 2 lines in practice; no clamp, no ellipsis |
| row value (inline, scale < 1.3) | "Notifications off" (longest English), "Needs sign-in", "Not connected", "2 selected", "Personal", "Checking…" | one line while it fits in half the text area; else stacks under the title and wraps (R11-R11) |
| row value (stacked, scale >= 1.3) | same | stacks, wraps, no ellipsis |
| "Accounts" label | "ACCOUNTS" (uppercased from sentence case) | one line; wraps if translated; no clamp |
| Disconnect / Manage label | "Disconnect Google", "Manage in iOS Settings" | wraps inside a button that grows; minimum 48 dp (R11-R24) |
| busy label | "Disconnecting Google…" (ellipsis U+2026, as the arb string has it) | wraps inside the busy button; spinner stays at the leading edge |

Full text reach: the row's merged semantics label already includes the full value (R11-R12), so screen readers never depend on what is visible. Visible text is never shortened.

Measure: no paragraph text on these screens, so the 60–75 character measure does not apply.

Punctuation: "Checking…" and "Disconnecting Google…" use the ellipsis character; the arb strings already do.

## 5. Figma ↔ code mapping

| Figma text style | Code | Status |
|---|---|---|
| `text/row-title` (new; Figma 17 Inter Medium 500 today, raw) | `AppTextStyles.rowTitle` (17 / 600) | **CONFLICT C1**: weight 500 in Figma vs 600 in code. Decided 600 (section 2). Figma changes to SemiBold 600, line height 120 % |
| `text/row-value` (new; Figma 15 Inter Regular, raw today) | `AppTextStyles.rowValue` (new) | match once the code role lands; line height 120 % in Figma |
| `text/attention-value` (new; Figma 15 Inter Regular, raw today) | `AppTextStyles.attentionValue` (new) | **Change, not conflict**: Figma goes to Medium 500 so it matches the decided role |
| `text/section-label` (exists in the file; 13 Semi Bold, line height 100 %, tracking 6 %) | `AppTextStyles.sectionLabel` (13 / 600 / 0.06 em) | match; code adds `height: 1.0` to match 100 % |
| `text/button-label` (Figma 17 Semi Bold, raw in the buttons; no named style found in the file) | `AppTextStyles.buttonLabel` (17 / 600) | match; canvas-designer creates the style (or confirms it exists) at 120 % |
| `text/annotation` (Figma only, see section 6) | none | **Figma-only**: review tags, not shipped. Not a code mismatch |

Color mapping (for the record, not decided here): Figma `color/text/primary` ↔ `palette.foreground`; `color/text/muted` ↔ `palette.mutedForeground`; `color/status/error` ↔ `palette.error` on the destructive buttons.

## 6. FIGMA CHANGE list (canvas-designer applies; I did not edit)

FIGMA CHANGE: 121:272 (`row/setting` component; also drives the v2 root frames such as `132:879`, see CONFLICT C1) bind the title to `text/row-title` (Inter SemiBold 17, line height 120 %, color text/primary as now); the value slot to `text/row-value` (Inter Regular 15, 120 %, color text/muted as now); the attention variant's value slot to `text/attention-value` (Inter Medium 15, 120 %). Create the three styles in the existing text-style set first.
FIGMA CHANGE: 188:8848 (`root/target`): title `188:9865` → `text/row-title`; value `188:9872` → `text/attention-value`. Other rows inherit from 121:272; no per-instance override.
FIGMA CHANGE: 192:9731 (`root/target-reminders-warning`): title `192:9825` → `text/row-title`; value `192:9821` → `text/attention-value`.
FIGMA CHANGE: 188:8933 (`root/target-dark`): every row title → `text/row-title`; the Calendars and Reminders values (layers named `value` under `attention value`) → `text/attention-value`. Colors are color-designer's; do not change them here.
FIGMA CHANGE: 188:9186 (`root/target@1.3x`): titles, e.g. `188:10060` → `text/row-title`; values, e.g. `188:10061` → `text/attention-value`. Figma cannot scale a style, so these copies keep their scaled sizes (22 and 19.5, i.e. 17 and 15 × 1.3) as the only size override (CONFLICT C2).
FIGMA CHANGE: 192:9831 (`root/target-reminders-warning@1.3x`): same rule as 188:9186, by layer name (not inspected by node id).
FIGMA CHANGE: 188:9874 (`root/calendars-row-states`): titles → `text/row-title`; "Checking…" (inside `188:9891`, no glyph) → `text/row-value`; "Needs sign-in" `192:10006`, "Not connected" `192:10017` and "Notifications off" `192:10042` → `text/attention-value`; Google, Apple, Reminders off and on-allowed rows have no value text to bind.
FIGMA CHANGE: Calendars frames `188:9270`, `188:9349`, `188:9428`, `188:9507`, `188:9586`, `188:9665` (1.3x, scaled sizes as in C2), `188:9744` (1.3x, same): section labels (e.g. `188:9280`, `188:9286`, `188:9438`, `188:9447`) → `text/section-label`; Disconnect/Manage labels (e.g. `188:9282`, `188:9283`, `188:9284`, busy `188:10132`) → `text/button-label`; neutral values ("Personal" in `I188:9445;121:269`, "2 selected" in `I188:9448;121:269`) → `text/row-value`; row titles → `text/row-title`. Binding only; no layout or color change.
FIGMA CHANGE: 188:9823 (`sheet/remove-account`, not inspected by node): sheet title → `text/sheet-title` (existing 20 / 600 role in code) if it is raw; body unchanged (see the follow-up below).
FIGMA CHANGE: review tags `192:10049`, `192:10050`, `192:10051`, `192:10052`, `192:10053`, `192:10054` → `text/annotation` (new Figma-only style: Inter Regular 20, line height 120 %). Figma-only, no app role. Keep their text color as the file has it (color is not decided here).
Not bound (no change): rejected frames `188:8678`, `188:8763`, `188:9018`, `188:9102`, `188:10780`, `188:11013`. They are kept as reference copies, marked rejected; they keep their raw text.

FIGMA CHANGE count: 10 (one of them, 121:272, covers every row instance).

## 7. Conflicts, requests, follow-ups

- **CONFLICT C1 (for PM):** row title weight. Figma draws Inter Medium 500 on every row title; code `rowTitle` is 600. Decided 600 (section 2). Applying the change at component `121:272` also changes the v2 root frames that use it (for example `132:879`), which the spec says not to edit. PM to confirm, or accept that the v2 frames move to 600 too.
- **CONFLICT C2 (for PM, no code effect):** the 1.3x copies carry scaled sizes (22 and 19.5) that a style cannot express. They stay as documented copies; the code scales through `textScaler`.
- **REQUEST ui-layout-engineer:** R11-R11 says an inline value stacks when it exceeds half the text area at scale below 1.3. `setting_row.dart` stacks only at `>= 1.3` today, and the inline `Flexible` has no half-width cap. Add the measured stack rule (LayoutBuilder or a text-painter measure) before the value styles land.
- **Follow-up, not in R11:** the sheet body is an inline 16 / 400 muted `TextStyle` (`lib/ui/sheet_with_actions.dart:82-87`), shared by every sheet. Name it (`body`) in a later pass; not done here.
- **Not verified:** text above scale 2.0 (see section 3); the rendered line box at 1.2 against the goldens; contrast of the attention and value text (color-designer).

## 8. Commit

Only this file. Commit message `docs(design): R11 type roles`, trailers for type-designer and the attribution line from the system reminder.

## 9. Line height at large text scale (R11-9h, decided)

Decision: keep line height 1.2 below text scale 2.0. From 2.0 up, including the 3.0 test point, `rowTitle`, `rowValue`, `attentionValue` and `buttonLabel` use 1.4. Reason: at 3.0 on 320 dp, "Manage in iOS Settings" and "Disconnecting Microsoft…" wrap to three lines, and three wrapped lines at 1.2 sit under the 1.4 floor. The rows and buttons grow (R11-R24) and have no fixed height, so the extra leading costs no clipping. This section overrides the "at most two lines … at 2.0" note in section 2 for scales from 2.0 up; section 2 is otherwise unchanged.

| Scale (`textScaler.scale(1)`) | `rowTitle`, `rowValue`, `attentionValue`, `buttonLabel` | `sectionLabel` |
|---|---|---|
| below 2.0 (1.0, 1.3) | 1.2 (section 2) | 1.0 (section 2) |
| 2.0 and up (2.0, 3.0) | 1.4 | 1.0, unchanged |

Why the switch works with `TextScaler`:
- Flutter applies the scaler to the font size, and `height` multiplies the scaled size. A unitless value therefore scales with the text; the only number that changes here is the multiplier.
- The read is `MediaQuery.textScalerOf(context).scale(1)`, the same read the builder already uses for the 1.3 stack (`setting_row.dart`, `app_banner.dart`, `place_row.dart`).

Why the section label stays at 1.0: it is one uppercase word, at most two lines at 3.0 (fewer than the three-line case that sets the 1.4 floor). Re-check if a translation runs to three lines.

Code target (builder work, for the record): `AppTextStyles` gets one function that returns 1.2 below 2.0 and 1.4 from 2.0, taking the `TextScaler`. `rowTitle`, `rowValue` and `attentionValue` take that value as a parameter, and `buttonLabel` becomes a function like the other roles (it is `const` today). Call sites read the scaler from `MediaQuery`. At scale 1.0 and 1.3 the output is identical to today, so no golden at those scales changes.

Verification: a widget test at scale 2.0 and 3.0 on 320 dp asserts no overflow and no clipped label, and that the 1.4 height is applied. Not verified on device.

FIGMA CHANGE: none. Scale behavior is code only; Figma has no text scaler and the file keeps 120 % as the 1.0 geometry. The 1.3x copies are below 2.0 and need no change. Not a CONFLICT: the 1.4 step is a rule for large scale, like the scaled sizes in C2.
