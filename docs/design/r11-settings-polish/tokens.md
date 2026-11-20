# R11 Settings polish: color roles and contrast (color-designer, 2026-11-19)

Scope: colors of the Settings root (`132:879` / option C targets), the Calendars page and its remove sheet. Inputs: `context.md`, `spec.md` (sections 1 to 3, 7, 8, 9), `flow.md`, `lib/theme/app_palette.dart`, Figma `gCyRS7ViJOKR9IUwyQJWIt` (viewed only, variables read with `get_variable_defs`).

Method: every ratio is a WCAG 2.x relative-luminance ratio on opaque sRGB hex, computed by script (`scratchpad/r11/measure.py`, `final.py`). Translucent overlays are composited first. OKLCH is `L% C H` (Ottosson OKLab). Thresholds: text 4.5:1, icons and non-text 3:1.

## 0. Summary

- **Attention** (Calendars "Needs sign-in" / "Not connected", Reminders "Notifications off") uses the existing `warning` role (ochre), with the warning glyph. It is not the accent (`primary`, terracotta, as Figma binds it today) and not `error` (crimson). Hue distance from `error` is 40 to 70 degrees in every scheme and mode.
- **One value changes: the seven root tile fills in dark mode.** Tiles sit on the dark row card (`surface`), and 4 of 32 tile-on-card pairs failed 3:1 (2.68 to 2.83 measured before the change; Coast dark was worst). Dark tile fills are lifted to a shared relative luminance of about 0.20. Light values stay as they are. Badge roles stay identical across the four schemes within a mode.
- **Worst measured after the change**: text 4.52:1 (attention text on the pressed card, Forest light); icon glyph on tile 4.15:1 (dark); tile on card 3.70:1 (Coast dark, non-text). No pair fails.
- **NEW TOKEN: none.** No new code role and no new Figma collection. One Figma variable (`color/status/warning`) must exist; see section 4.

## 1. Roles used

Every role below is an existing `AppPalette` field, so nothing is NEW in code.

| Role on the Settings root / Calendars | Palette field | Figma variable | Note |
|---|---|---|---|
| Page backdrop, large title backdrop | `background` | `color/background` | |
| Row card fill | `surface` | `color/surface` | Each row is its own card (spec 2) |
| Row card outline (hairline) | `border` | `color/border/default` | Decorative hairline |
| Row title | `foreground` | `color/text/primary` | |
| Row value (no attention), "Checking…" text, section label "Accounts", chevron | `mutedForeground` | `color/text/muted` | "Checking…" has no glyph |
| Attention value text and warning glyph ("Needs sign-in", "Not connected", "Notifications off") | `warning` | `color/status/warning` (create if absent) | Changed binding; Figma binds it to `color/text/muted` or `color/accent/text` today |
| Tile fill, Navigation | `badgeBlue` | `color/badge/blue` | Dark value changes (section 2) |
| Tile fill, Reminders | `badgeAmber` | `color/badge/amber` | Dark value changes |
| Tile fill, Calendars | `badgeRed` | `color/badge/red` | Dark value changes |
| Tile fill, Groups | `badgeGreen` | `color/badge/green` | Dark value changes; not in the frames read, bind where present |
| Tile fill, Assisted Care | `badgePink` | `color/badge/pink` | Dark value changes |
| Tile fill, Appearance | `badgeIndigo` | `color/badge/indigo` | Dark value changes |
| Tile fill, About and support | `badgeSlate` | `color/badge/slate` | Dark value changes |
| Tile glyph (icon on any tile) | `onAccent` | `color/on-accent` | Constant white |
| Chevron | `mutedForeground` | `color/text/muted` | Icon, 3:1 |
| Pressed overlay on a row | `scrim` at 0.10 (light), `onAccent` at 0.12 (dark) | none (code only) | Existing `appPressedOverlay()` and `AppOpacity.pressedLight/pressedDark`; Figma has no pressed frame |
| Disconnect label (destructive text) | `error` | `color/status/error` | Existing role (spec 3.1) |
| Busy label "Disconnecting <Source>…" and spinner | `error` | `color/status/error` | Label keeps full emphasis, no dimming |
| "Manage in iOS Settings" | `primary` | `color/accent/text` | Text button; accent is the link color |
| Focus ring | `primary` | `color/accent/text` | Measured on the card in section 3 |

Not used by R11 (listed so nobody reaches for them): `primaryFill`, `primarySoft`, `heroButton`, `navSurface`, `warningSoft`, `errorForeground`.

## 2. Values

### 2.1 Changed: badge fills in dark mode

Badges are shared across schemes (encode the row's identity), so the change is made once per mode, in the dark block of all four schemes. Light values are unchanged: they already pass 4.19:1 on every light card.

| Role | Light (unchanged) | Dark before | Dark after | Dark after OKLCH | Dark after rel. lum | White glyph on it |
|---|---|---|---|---|---|---|
| `badgeBlue` | `#2E6F9E` · 52.2% 0.099 243 | `#2E6F9E` | `#4182B2` | 58.5% 0.099 243 | 0.2030 | 4.15 |
| `badgeAmber` | `#B3650F` · 58.4% 0.132 60 | `#B3650F` | `#B76815` | 59.5% 0.133 60 | 0.2002 | 4.20 |
| `badgeRed` | `#C0453A` · 55.9% 0.160 28 | `#C0453A` | `#D05347` | 60.4% 0.161 28 | 0.2005 | 4.19 |
| `badgeGreen` | `#3F7F4F` · 54.1% 0.100 150 | `#3F7F4F` | `#498958` | 57.4% 0.100 150 | 0.2001 | 4.20 |
| `badgePink` | `#B8507A` · 57.6% 0.141 357 | `#B8507A` | `#C15982` | 60.4% 0.140 357 | 0.2009 | 4.18 |
| `badgeIndigo` | `#5560A8` · 51.4% 0.114 275 | `#5560A8` | `#6A77C1` | 59.1% 0.114 275 | 0.2011 | 4.18 |
| `badgeSlate` | `#5F6B7A` · 52.3% 0.028 254 | `#5F6B7A` | `#707D8C` | 58.4% 0.028 252 | 0.2001 | 4.20 |

Reason: the dark card is near-black (surface relative luminance 0.014 to 0.018), so a tile needs relative luminance of at least about 0.20 to hold 3:1 against it. Lifting the lightness (same hue, same chroma) keeps the white glyph at 4.15:1 or better. The lift is the least change that passes both.

Not changed: `badgeBlueLight` (Assisted Care only, dark `#4A86B8`, 3.99:1 on the dark card, 3.89:1 with white glyph) passes 3:1 and is not on the root. `badgeCyan` and `badgePurple` are not used in `lib/` (no change; purple is 3.06:1 on dark card if it is ever used).

Code (for the builder, `lib/theme/app_palette.dart`): in `earthDark`, `forestDark`, `coastDark`, `duskDark` set `badgeBlue`, `badgeAmber`, `badgeRed`, `badgeGreen`, `badgePink`, `badgeIndigo`, `badgeSlate` to the "Dark after" values. Every light block and `badgeBlueLight` stay as they are. Other callers that use these badges (About, place editor, Assisted Care) get the same lighter tile in dark; white glyph stays at 4.15:1 or better.

### 2.2 Unchanged, used as the attention and destructive roles

| Role | Earth L / D | Forest L / D | Coast L / D | Dusk L / D |
|---|---|---|---|---|
| `warning` (attention) | `#87570A` 49.8% 0.104 71 / `#E8B64C` 80.2% 0.134 83 | `#8A5A0A` 50.8% 0.105 72 / `#E8B64C` 80.2% 0.134 83 | `#86570A` 49.7% 0.103 72 / `#E8B64C` 80.2% 0.134 83 | `#85580A` 49.8% 0.102 73 / `#E8B64C` 80.2% 0.134 83 |
| `error` (destructive) | `#A12E3A` 48.0% 0.150 19 / `#EE8B96` 74.5% 0.121 13 | `#A12E3A` 48.0% 0.150 19 / `#EE8878` 73.3% 0.128 30 | `#B23C2C` 52.3% 0.156 31 / `#F08A76` 73.8% 0.129 32 | `#B3303F` 51.5% 0.167 19 / `#F08A98` 74.6% 0.125 12 |

Attention is `warning` in every scheme and mode, and it always comes with a glyph and words, so it never depends on color alone. It does not read as an error: the hue differs from `error` by 40 to 70 degrees, and the Disconnect label is text on the page background, not an attention marker.

### 2.3 Hue overlap accepted (one color, one meaning)

- Light: the Reminders tile (`badgeAmber`, hue 60) is 11 to 13 degrees from the light `warning` (hue 71 to 73), and the Calendars tile (`badgeRed`, hue 28) is 3 to 9 degrees from light `error` (hue 19 to 31). Both are inside the 15 degree rule.
- Decision: accepted, not changed. Tiles are fixed identity colors with a title beside them. Attention always carries a glyph and words. Destructive is a text label on the page, never on a tile. Recorded here so design-reviewer can challenge it (LOW).
- Measured light hue gaps (Earth light, OKLCH hue from the hex values): Reminders tile `badgeAmber` `#B3650F` at 59.8 degrees against `warning` `#87570A` at 71.1 degrees, gap 11.3 degrees; Calendars tile `badgeRed` `#C0453A` at 28.4 degrees against `error` `#A12E3A` at 19.2 degrees, gap 9.2 degrees.
- Conditions for accepting the overlap (design-reviewer, review.md finding 6; the acceptance holds only while all three hold):
  1. Tiles never encode state.
  2. `warning` and `error` are never used as tile fills.
  3. The overlap is revisited if a tile is ever recolored to carry status.

## 3. Contrast

Measured after the change (all eight scheme × mode combinations; L = light, D = dark; card = `surface`, pressed = card with its overlay). "Req" is the threshold; every row passes.

| Pair (foreground on actual background) | Req | Earth L | Earth D | Forest L | Forest D | Coast L | Coast D | Dusk L | Dusk D |
|---|---|---|---|---|---|---|---|---|---|
| Title `foreground` on card `surface` | 4.5 | 15.28 | 13.89 | 14.21 | 13.65 | 14.30 | 13.45 | 14.86 | 13.88 |
| Row value and "Checking…" `mutedForeground` on card | 4.5 | 6.57 | 7.02 | 6.11 | 7.23 | 6.31 | 7.24 | 6.63 | 7.23 |
| Attention value `warning` on card | 4.5 | 6.00 | 8.76 | 5.66 | 8.46 | 6.01 | 8.31 | 5.94 | 8.70 |
| Warning glyph `warning` on card | 3 | 6.00 | 8.76 | 5.66 | 8.46 | 6.01 | 8.31 | 5.94 | 8.70 |
| Chevron `mutedForeground` on card | 3 | 6.57 | 7.02 | 6.11 | 7.23 | 6.31 | 7.24 | 6.63 | 7.23 |
| Glyph `onAccent` on tile (worst of 7) | 3 | 4.39 | 4.15 | 4.39 | 4.15 | 4.39 | 4.15 | 4.39 | 4.15 |
| Tile (worst of 7) on card | 3 | 4.26 | 3.90 | 4.19 | 3.77 | 4.24 | 3.70 | 4.22 | 3.88 |
| Title on pressed card (overlay) | 4.5 | 12.21 | 9.60 | 11.35 | 9.43 | 11.42 | 9.25 | 11.86 | 9.59 |
| Row value and "Checking…" on pressed card | 4.5 | 5.25 | 4.85 | 4.88 | 4.99 | 5.04 | 4.98 | 5.29 | 5.00 |
| Attention text on pressed card | 4.5 | 4.79 | 6.06 | 4.52 | 5.84 | 4.80 | 5.72 | 4.75 | 6.02 |
| Disconnect label `error` on `background` | 4.5 | 6.20 | 7.55 | 6.18 | 7.13 | 5.12 | 7.24 | 5.39 | 7.55 |
| Busy spinner `error` on `background` | 3 | 6.20 | 7.55 | 6.18 | 7.13 | 5.12 | 7.24 | 5.39 | 7.55 |
| "Manage in iOS Settings" `primary` on `background` | 4.5 | 5.06 | 7.87 | 5.60 | 8.17 | 5.31 | 8.59 | 5.75 | 8.40 |
| "Accounts" label `mutedForeground` on `background` | 4.5 | 5.93 | 7.74 | 5.59 | 8.11 | 5.69 | 8.23 | 6.04 | 8.01 |
| Large title `foreground` on `background` | 4.5 | 13.80 | 15.32 | 12.99 | 15.32 | 12.88 | 15.28 | 13.54 | 15.38 |
| Focus ring `primary` on card | 3 | 5.61 | 7.13 | 6.13 | 7.28 | 5.89 | 7.56 | 6.31 | 7.59 |
| Tile (worst of 7) on `background` (info) | info | 3.85 | 4.30 | 3.83 | 4.23 | 3.82 | 4.21 | 3.85 | 4.29 |
| Card `surface` on `background` (info, decorative) | info | 1.11 | 1.10 | 1.09 | 1.12 | 1.11 | 1.14 | 1.10 | 1.11 |
| Row hairline `border` on card (info, decorative) | info | 1.34 | 1.28 | 1.31 | 1.28 | 1.30 | 1.31 | 1.32 | 1.29 |

Notes:
- **Before the change**, the only failing pairs were tile on card in dark mode: Earth D 2.83 (Appearance), Forest D 2.73 (Appearance), Coast D 2.68 (Appearance), Dusk D 2.81 (Appearance). On the page background the same dark tiles measured 3.05 to 3.12 before the change, so they passed 3:1 there; the card is the failing surface.
- The white glyph on `badgeAmber` in light (4.39) is 3:1 icon territory. It is not text, so it is not a 4.5:1 fail.
- Tiles are treated as graphical objects (1.4.11): the tile is the icon's container, so its edge against the card is required to hold 3:1.
- Card on background (1.09 to 1.14) and the hairline (1.28 to 1.34) are not required to pass: the row title identifies the button, and the hairline is decorative. They are reported, not failed.

## 4. Figma ↔ code mapping

| Figma variable | Palette field | Status |
|---|---|---|
| `color/background` | `background` | Matches (Earth L/D checked) |
| `color/surface` | `surface` | Matches |
| `color/text/primary` | `foreground` | Matches |
| `color/text/muted` | `mutedForeground` | Matches |
| `color/border/default` | `border` | Matches |
| `color/border/strong` | `borderStrong` | Matches |
| `color/accent/text` | `primary` | Matches |
| `color/accent/fill` | `primaryFill` | Matches |
| `color/accent/soft` | `primarySoft` | Matches |
| `color/accent/soft-on` | `primarySoftForeground` | Matches |
| `color/status/error` | `error` | Matches |
| `color/status/warning` | `warning` | Variable not seen in any frame read; must exist (create if absent) |
| `color/on-accent` | `onAccent` | Matches |
| `color/badge/blue`, `blue-light`, `amber`, `red`, `pink`, `indigo`, `slate` | `badgeBlue`, `badgeBlueLight`, `badgeAmber`, `badgeRed`, `badgePink`, `badgeIndigo`, `badgeSlate` | Light matches; **Dark mode values in Figma are still the light hex: CONFLICT until section 5 item V1 is applied** |
| `color/badge/green` | `badgeGreen` | Not in the frames read; check it exists and has the dark value |
| (no variable) | `scrim`/`onAccent` at alpha (pressed overlay) | Code only, no Figma variable needed |

CONFLICT 1 (attention binding): Figma binds the attention value text on `188:9869` to `color/text/muted`, and the root frames `188:8848` and `192:9731` carry `color/accent/text` where the attention role must be `warning`. The spec's attention role is `warning`. Resolved by FIGMA CHANGE A1 and A2.

CONFLICT 2 (dark badges): Figma dark mode for `color/badge/*` is the light hex (read on `188:8933`). The code dark values in section 2.1 differ. Resolved by FIGMA CHANGE V1.

CONFLICT 3 (scheme modes): The Figma values read are the Earth values. The connector read does not show whether Forest, Coast and Dusk exist as modes in the color collection. Figma-side check requested (section 6, Q1). The code has all four schemes. Not verified.

## 5. FIGMA CHANGE items (canvas-designer applies; the PM sends them as one work order)

Variables (color collection `gCyRS7ViJOKR9IUwyQJWIt`, existing collection only, no new collection):
- FIGMA CHANGE: variables `color/badge/blue`, `color/badge/amber`, `color/badge/red`, `color/badge/green`, `color/badge/pink`, `color/badge/indigo`, `color/badge/slate` · set the Dark mode value to `#4182B2`, `#B76815`, `#D05347`, `#498958`, `#C15982`, `#6A77C1`, `#707D8C`. Light values unchanged. (V1)
- FIGMA CHANGE: variable `color/status/warning` · create in the existing collection if absent; Light `#87570A`, Dark `#E8B64C` (Earth values, matching `lib/theme/app_palette.dart`). (V2)

Target frames (color bindings only; layout, text and radius are other agents' items):
- FIGMA CHANGE: `188:8848` (`root/target`) · attention value text `188:9872` ("value", currently `color/text/muted`) → `color/status/warning`; warning glyph `188:9870` (`ph/warning`) → `color/status/warning`; any other node in the row set bound to `color/accent/text` that carries the attention text or glyph → `color/status/warning`. Keep `188:9869` frame fills as is. (A1)
- FIGMA CHANGE: `192:9731` (`root/target-reminders-warning`) · Reminders value text and `ph/warning` glyph → `color/status/warning` (currently `color/accent/text`). (A2)
- FIGMA CHANGE: `188:8933` (`root/target-dark`) · same bindings as A1 and A2 in dark mode; tiles pick up V1 automatically. Verify the dark row cards and both attention rows. (A3)
- FIGMA CHANGE: `188:9186` (`root/target@1.3x`) and `192:9831` (`root/target-reminders-warning@1.3x`) · same as A1 and A2 on the stacked value and glyph. (A4)
- FIGMA CHANGE: `188:9874` (`root/calendars-row-states`) · "Needs sign-in" and "Not connected" text and glyph → `color/status/warning`; "Checking…" text stays `color/text/muted` with no glyph; "Notifications off" (Reminders) text and glyph → `color/status/warning`; on/allowed rows stay `color/text/muted`. (A5)
- FIGMA CHANGE: `188:8848`, `192:9731`, `188:8933`, `188:9186`, `192:9831` · chevrons `ph/caret-right` (e.g. `188:9867`) → `color/text/muted`; tile glyph (e.g. `188:9864`) → `color/on-accent`; row fill `color/surface`; stroke `color/border/default`. Confirm, no change expected. (A6)

Calendars frames `188:9270` (default), `188:9349` (connecting), `188:9428` (busy), `188:9507` (after-apple-allowed), `188:9586` (after-apple-no-access), `188:9665` (default@1.3x), `188:9744` (busy@1.3x), `188:9823` (sheet/remove-account):
- FIGMA CHANGE: all Calendars frames · Disconnect label(s) → `color/status/error`; busy label "Disconnecting …" → `color/status/error`; busy spinner (arc) → `color/status/error` (already bound in `188:9428`). If any Disconnect label is bound to `color/badge/red`, rebind it to `color/status/error`. (C1)
- FIGMA CHANGE: all Calendars frames · "Manage in iOS Settings" → `color/accent/text`; "Accounts" section label → `color/text/muted`. (C2)
- FIGMA CHANGE: `188:9823` (`sheet/remove-account`) · verify the destructive confirm label. If bound to `color/on-accent`, leave it: contrast is 7.3:1 on `error`. Do not change the sheet otherwise. (C3)

Rejected labels:
- FIGMA CHANGE: all `tag:rejected` text nodes (above `188:8678`, `188:8763`, `188:9018`, `188:9102`, `188:10780`, `188:11013`) · text fill `color/text/muted` (currently default). (R1)

Pressed state: no Figma frame. No change. Code only (section 1).

Count: 2 variable changes (V1, V2), 6 target-frame items (A1 to A6), 3 Calendars items (C1 to C3), 1 rejected-label item (R1). 12 items.

## 6. States

| State | Where | Color | Measured |
|---|---|---|---|
| Hover | Not applicable (touch) | none | |
| Pressed (row) | Settings root rows, Calendars radio and button rows | `scrim` 10% light, `onAccent` 12% dark over the card (`appPressedOverlay`) | Title 9.25 to 12.21, muted 4.85 to 5.29, attention 4.52 to 6.06 |
| Disabled (busy button) | Calendars, Disconnect busy | Label stays `error` at full emphasis; spinner `error`; `enabled: false` in semantics; no dimming (spec 3.2) | Error on background 5.12 to 7.55; spinner 3:1 passes |
| Focus ring | All rows and buttons | `primary` | 5.61 to 7.59 on card |
| Selected | Calendars radio (unchanged) | `primarySoft` / `primarySoftForeground` as today; not touched by R11 | Not re-measured here (outside R11's changes) |
| Attention | Root and Reminders | `warning` text and glyph | 5.66 to 8.76 on card |
| Checking (transient) | Calendars row | `mutedForeground` text, no glyph | 6.11 to 7.24 on card |

## 7. Open items

- Q1 (canvas-designer): confirm whether the Figma color collection has Forest, Coast and Dusk modes, and their values for `color/status/warning` and the badge dark values. Until confirmed, the scheme-specific values rest on `lib/theme/app_palette.dart` only.
- Q2 (design-reviewer, LOW): the hue overlap in section 2.3 (Calendars tile vs destructive, Reminders tile vs attention in light). Accepted here; challenge if you disagree.
- No `PRODUCT DECISION` items: the palette direction is unchanged and the attention color follows the existing `warning` role.

Commit: docs(design) only, with this file.
