# R11 Settings polish: Figma flow (canvas-designer, 2026-11-19)

Figma file `gCyRS7ViJOKR9IUwyQJWIt`, page `v2`. Section `R11 Settings polish`: [188:8677](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8677). All frames are copies; D1 mocks and existing v2 frames are untouched. Finalized on option C (R11-4, 2026-11-19). Frame names are prefixed `r11-settings-polish/`.

## Storyboard order
1. Targets (option C): root, Reminders warning, dark, 1.3x, Calendars row states.
2. Calendars page: default, connecting, busy, after-microsoft-fallback, after-apple-restricted, after-apple-not-asked, after-apple-allowed, then 1.3x default and busy.
3. Disconnect sheet and fallback sheet.
4. Rejected: options A and B (and 1.3x), PD-1 storyboard and start frame. Kept for reference, not deleted.

## Frames: targets
| Frame | Node | Purpose |
|---|---|---|
| `root/target` | [188:8848](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8848) | Root, option C: titles only; Calendars "Not connected" + warning glyph; row radius 12 |
| `root/target-reminders-warning` | [192:9731](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=192-9731) | Reminders "Notifications off" + glyph, Calendars healthy |
| `root/target-dark` | [188:8933](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8933) | Dark mode, both attention rows (Calendars, Reminders), for color-designer's contrast pass |
| `root/target@1.3x` | [188:9186](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9186) | Target at 1.3x, value stacked under title |
| `root/target-reminders-warning@1.3x` | [192:9831](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=192-9831) | Reminders warning at 1.3x, stacked |
| `root/calendars-row-states` | [188:9874](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9874) | Calendars: Google and Apple (no value), Needs sign-in and Not connected (glyph), Checking… (no glyph); Reminders: off, on and allowed (no value), on and denied (glyph) |
| `calendars/default` | [188:9270](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9270) | Calendars page, Google active; buttons start-aligned, 48 dp |
| `calendars/connecting` | [188:9349](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9349) | Google row 'Checking…', Disconnect Google visible |
| `calendars/busy` | [188:9428](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9428) | Disconnect Google busy: spinner + 'Disconnecting Google…' |
| `calendars/after-microsoft-fallback` | [188:9507](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9507) | Google disconnected while active, Microsoft connected and selected; Manage, then Disconnect Microsoft |
| `calendars/after-apple-restricted` | [188:9586](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9586) | Apple selected, 'Not connected', restricted banner, no Accounts section, Default row disabled with note |
| `calendars/after-apple-not-asked` | [199:10148](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=199-10148) | Apple selected, info banner 'Calendar access hasn't been allowed yet.' + Allow, no Accounts section, Default row disabled |
| `calendars/after-apple-allowed` | [199:10175](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=199-10175) | Apple selected and 'Connected', no banner, Accounts: Manage in iOS Settings only |
| `calendars/default@1.3x` | [188:9665](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9665) | Calendars default at 1.3x, labels wrap, buttons grow |
| `calendars/busy@1.3x` | [188:9744](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9744) | Calendars busy at 1.3x |
| `sheet/disconnect` | [188:9823](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9823) | Disconnect sheet: title 'Disconnect Google?', plain body, confirm 'Disconnect' |
| `sheet/disconnect-fallback` | [199:9869](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=199-9869) | Same with the fallback sentence 'Apple will become your calendar source.' |

## Frames: rejected (Rejected: Marcus chose C, 2026-11-19; kept, names suffixed `-REJECTED`)
| Frame | Node | Purpose |
|---|---|---|
| `root/option-a-REJECTED` | [188:8678](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8678) | Option A, all previews |
| `root/option-b-REJECTED` | [188:8763](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8763) | Option B, state-only previews |
| `root/option-a@1.3x-REJECTED` | [188:9018](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9018) | Option A at 1.3x |
| `root/option-b@1.3x-REJECTED` | [188:9102](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9102) | Option B at 1.3x |
| `decisions/pd-1-value-previews-REJECTED` | [188:10780](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-10780) | PD-1 storyboard A, B, C |
| `decisions/pd-1-start-REJECTED` | [188:11013](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-11013) | Old start frame; links to A and B removed, only C remains |

## Prototype
Start frame for the click-through: [188:11013](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-11013) (`decisions/pd-1-start-REJECTED`, only the link to the target [188:8848](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8848) remains). The options have no return link; use the prototype back action. No separate prototype start was set for the target frames.

## Decided: option C (Marcus, 2026-11-19)
Titles only; a value plus warning glyph appears only when a row needs attention (Calendars "Needs sign-in" / "Not connected"; Reminders "Notifications off"; "Checking…" has no glyph). Targets: [188:8848](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8848), [192:9731](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=192-9731), [188:8933](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-8933) (dark), [188:9186](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=188-9186) (1.3x), [192:9831](https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=192-9831) (Reminders 1.3x).

## Notes from the build
- Row card radius is 12 on all target frames (was a literal 14); no variables created. Fill `color/surface` and stroke `color/border/default` as before.
- Detached for the attention value and glyph: Calendars row in target frames, Reminders rows in the warning frames, the 1.3x rows, and the "Needs sign-in" and "Not connected" rows in the row-states strip. Glyph is the `ph/warning` component at 16 dp, 4 dp gap.
- Rejected tags are plain text nodes (`tag:rejected`) above each rejected frame, default text color, no new style or variable.
- Spinner on the busy button is a plain arc ellipse bound to the error color; no spinner component exists.
- Apple "restricted" row text and the banner message on the Calendars frames are placeholders for app-bridge to confirm.

## Decision log
- 2026-11-19: Disconnect placement and start-alignment decided by Marcus (spec.md section 3).
- 2026-11-19: PD-1 decided: option C (Marcus). A and B rejected, frames kept.

## R11-7 applied (canvas-designer, 2026-11-19)
Type first (`type.md`, 10 items), then color (`tokens.md`, 12 items). Section `188:8677`, page `v2`.

Type:
- Created text styles `text/row-title` (Inter Semi Bold 17), `text/row-value` (Regular 15), `text/attention-value` (Medium 15), `text/button-label` (Semi Bold 17), `text/sheet-title` (Semi Bold 20), `text/annotation` (Regular 20); all line height 120 %. `text/section-label` already existed and was reused unchanged (its line height reads as Auto in the file, not 100 %; left as is).
- Applied to component `121:272` (title `121:268`, value `121:269`), the six target frames, the row-states strip `188:9874`, the seven Calendars frames, the sheet title and the six rejected tags `192:10049` to `192:10054`.
- PM decision C1: the row title is now 600, so the existing v2 root frames that use `121:272` (e.g. `132:879`) also moved from Medium to Semi Bold.
- C2: the 1.3x copies keep their scaled sizes (22, 19.5, 17 for section labels) as the only override.
- Sheet title `I188:9825;141:6523` went from Bold 22 to Semi Bold 20 (style `text/sheet-title`).

Color:
- V1: `color/badge/*` (blue, amber, red, green, pink, indigo, slate) Dark values set to the tokens.md hexes in all four Dark modes (Earth, Forest, Coast, Dusk); Light modes unchanged. The badges had one value in all eight modes, so the four dark modes got the same value.
- V2: `color/status/warning` already existed (Light and Dark per scheme); not created.
- A1 to A5: attention value text and `ph/warning` glyph rebound to `color/status/warning` on `188:8848`, `192:9731`, `188:8933`, `188:9186`, `192:9831` and the strip (24 nodes with the tags). "Checking…" and neutral values stay muted.
- A6, C1, C2, C3: checked, already as specified (chevrons muted, Disconnect labels and busy label and spinners `color/status/error`, "Manage in iOS Settings" accent text, "Accounts" muted, sheet confirm label bound to `color/status/on-error`, left alone). Tile glyph, row fill and stroke were not re-read.
- R1: the six rejected tags `192:10049` to `192:10054` text fill `color/text/muted`. `188:11015` (inside the start frame) not touched.
- Q1: the color collection `Theme` has eight modes: Earth, Forest, Coast and Dusk, each Light and Dark. No mode created.

Skipped: none.

Found, not fixed (layout, ui-layout-engineer):
- `188:9586` (after-apple-no-access): the "Choose calendars" row card is cut off at the bottom; "Default for new events" now wraps beside "Personal" at weight 600, pushing the list down.
- `188:9744` (busy@1.3x): "Disconnecting Google…" `188:10135` is still 17, not scaled to 22 like its neighbours.
- No text clipping at 1.3x on the root frames (Reminders label included), the dark frame or the strip.

R11-7b (canvas-designer): `188:9586` clipped because its `content` frame `188:9587` was fixed at 759 while the body hugs 805; set `188:9587` to hug vertically (the row cards already hug, so the cut-off was the parent). The "Choose calendars" row is fully visible; `188:9744` label `188:10135` set to 22.

R11-8b (canvas-designer, 2026-11-19): applied the 5 a11y FIGMA CHANGE items as locked `annotation: a11y ...` frames (`196:9829`, `196:9831`, `196:9833`, `196:9835`, `196:9837`, `196:9839`, `196:9841`, `196:9843`) placed 20 px below `188:9270`, `188:9428`, `188:9507`, `188:9586`, `188:8848`, `192:9731`, `188:9874`, `188:8933`; Calendars order Manage, Disconnect Google, Disconnect Microsoft; no layout changed.

R11-9c applied (canvas-designer, 2026-11-19): sheet copy and fallback sheet; 188:9507 and 188:9586 rebuilt, two frames added; Default row stacked (4 dp, 68 dp tall) on 188:9270, 188:9349, 188:9428 and the rebuilt frames, 188:9665 and 188:9744 already stacked; row-state text now 'Name · Connected' or 'Name · Not connected' (Apple placeholders replaced also on the 1.3x frames; 'Google · Connected' kept, it equals the code); glyph and chevron 20 dp on 121:272 and detached rows of non-rejected frames; stray 2 dp strong stroke gone (rows rebuilt as instances); `row/radio` set 119:16 got variants `focus=false/true` (focus=true: 2 dp `color/accent/text`; for selected rows it looks the same as selected); Groups tile bound to `color/badge/green` on 188:8848, 188:8933, 188:9186, 192:9731, 192:9831; a11y annotations on the sheets, fallback frames, focus ring (appended to 196:9829).
Side effects: lower rows moved down 360 dp (and the rejected PD-1 frames 560) to clear taller annotations; section resized to 3300x5700.
Skipped: rejected frames (A, B, PD-1) keep 18 dp glyphs and their detached Groups tiles; no screenshot of the sheets or busy@1.3x.

R11-15 applied (canvas-designer, 2026-11-19): N1 focus variants `199:9829` and `199:9833` keep the outer 2 dp `color/accent/text` stroke (rebound on `199:9833`) and gain an inner 2 dp `color/text/primary` ring (`204:9935`, `204:9936`, inset 4 dp from the edge so a 2 dp gap shows); N2 sheets `199:9871` and `188:9825` anchored to the frame bottom (y 530 and 549, Cancel fully visible, tap frames already matched, scrims resized); six feasibility section 9 bridge notes added as locked `annotation: bridge ...` frames (`204:9937` to `204:9953`) below the named frames.
