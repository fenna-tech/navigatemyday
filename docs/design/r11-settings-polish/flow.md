# R11 Settings polish: Figma flow (canvas-designer, 2026-11-19)

Figma file `gCyRS7ViJOKR9IUwyQJWIt`, page `v2`. Section `R11 Settings polish`: [188:8677](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8677). All frames are copies; D1 mocks and existing v2 frames are untouched. Frame names are prefixed `r11-settings-polish/`.

## Storyboard order
1. PD-1 root options (A, B, C, then dark-recommended and the Calendars row states).
2. Root at 1.3x for each option.
3. Calendars page: default, connecting, busy, after-apple-allowed, after-apple-no-access, then 1.3x default and busy.
4. Remove-account sheet.
5. PD-1 storyboard and start frame.

## Frames
| Frame | Node | Purpose |
|---|---|---|
| `root/option-a` | [188:8678](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8678) | Root, option A (all previews, fixed) |
| `root/option-b` | [188:8763](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8763) | Root, option B (state-only previews, recommended) |
| `root/option-c` | [188:8848](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8848) | Root, option C (attention only; Calendars row detached to add warning glyph) |
| `root/dark-recommended` | [188:8933](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8933) | Option B in Earth / Dark, for color-designer's contrast pass |
| `root/calendars-row-states` | [188:9874](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9874) | Calendars row: Google, Needs sign-in, Checking…, Not connected, Apple |
| `root/option-a@1.3x` | [188:9018](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9018) | Option A at 1.3x, value stacked under title (rows detached) |
| `root/option-b@1.3x` | [188:9102](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9102) | Option B at 1.3x |
| `root/option-c@1.3x` | [188:9186](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9186) | Option C at 1.3x |
| `calendars/default` | [188:9270](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9270) | Calendars page, Google active; buttons start-aligned, 48 dp |
| `calendars/connecting` | [188:9349](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9349) | Google row 'Checking…', Disconnect Google visible |
| `calendars/busy` | [188:9428](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9428) | Disconnect Google busy: spinner + 'Disconnecting Google…' |
| `calendars/after-apple-allowed` | [188:9507](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9507) | Apple active with full access; Google 'Not connected', its button gone |
| `calendars/after-apple-no-access` | [188:9586](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9586) | Apple active, access restricted, 'Calendar access is restricted' banner |
| `calendars/default@1.3x` | [188:9665](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9665) | Calendars default at 1.3x, labels wrap, buttons grow |
| `calendars/busy@1.3x` | [188:9744](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9744) | Calendars busy at 1.3x |
| `sheet/remove-account` | [188:9823](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9823) | Remove calendar account sheet, copy of 141:6618, unchanged |
| `decisions/pd-1-start` | [188:11013](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-11013) | Prototype start: links to option A, B, C frames |
| `decisions/pd-1-value-previews` | [188:10780](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-10780) | PD-1 storyboard: A, B, C side by side, light and 1.3x |

## Prototype
Start frame: [188:11013](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-11013) (`decisions/pd-1-start`). Tap a row to open option A, B or C. The options have no return link; use the prototype back action. The page's flow starting points were not changed (Figma rejected the update); open the start frame directly.

## DECISION NEEDED: PD-1 value previews
Storyboard (A, B, C side by side, light and 1.3x): [188:10780](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-10780)

- Option A, keep all previews with fixes: [188:8678](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8678) (1.3x [188:9018](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9018)). Every row shows its value; Navigation reads "Drive"; Groups hidden while loading.
- Option B, only previews that carry state (recommended): [188:8763](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8763) (1.3x [188:9102](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9102)). Reminders, Calendars, Assisted Care only.
- Option C, titles only, values on attention: [188:8848](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8848) (1.3x [188:9186](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9186)). Only Calendars, when unhealthy, with a warning glyph.

## Notes from the build
- Bindings found on the root rows (`132:909` and siblings): fill `color/surface`, stroke `color/border/default`. Radius is a literal 14 (not 12, not bound), horizontal padding 16 and vertical 0 (56 dp height is fixed), gap 12, row gap 8: none bound. The file has no `radius/*` or `space/*` variables (local and library search both empty). REQUEST ui-layout-engineer: NEW TOKEN? `radius/md` (12 per spec; Figma shows 14, decide) and `space/lg`, `space/md`, `space/sm`; bind after they exist.
- The Calendars page already has an "Accounts" label (mixed case like "Source", "New events"); kept as is.
- Rows and buttons in the 1.3x copies and the option C Calendars row are detached from their components so values can stack and the warning glyph can be added.
- Spinner on the busy button is a plain arc ellipse bound to the error color; no spinner component exists.
- "Needs sign-in" appears only in `calendars-row-states`; Apple 'restricted' row text ("Apple · Access restricted") and the banner message are placeholders for app-bridge to confirm.

## Decision log
- 2026-11-19: PD-1 open. Disconnect placement and start-alignment decided by Marcus (spec.md section 3).
