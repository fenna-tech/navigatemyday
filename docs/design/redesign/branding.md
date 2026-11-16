# Redesign branding exploration (D1-4)

Concepts, not final. Date: 2026-11-16. Designed in Figma by `canvas-designer`; design only, no app code or assets changed.

## Page

- Figma page "Branding": https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=93-16
- Root frame `branding` (header, then rows Current, Refinements, New directions, Theme variants): https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=93-17
- Every concept row holds: a note frame (idea, pros, cons), the app icon at 1024 in light, dark and tinted, the same icon at 180, 60 and 29 px (light and dark panels), and a horizontal lockup (light and dark). All marks are vector layers (no raster).

## Concepts

Base link: `https://www.figma.com/design/gCyRS7ViJOKR9IUwyQJWIt/NavigateMyDay?node-id=`

| Concept | Row frame | Idea |
|---|---|---|
| Current mark | `93-25` | Legacy founders icon recreated as vectors (colours sampled from the PNGs): cream S-route between two hollow stops on a terracotta gradient. For comparison only. |
| R1 Balanced route | `93-113` | Point-symmetric S curve; ring and route share one stroke weight. Shows the two wordmark treatments (A: Inter Semi Bold single colour; B: "Navigate" Regular + "MyDay" Bold in primary). |
| R2 Filled destination | `93-215` | Hollow origin ring, filled destination dot, thinner route: from here to the next stop. |
| R3 Clock sweep | `94-2` | The route bends into a half dial between two stops, with 12 and 3 o'clock hands for leave-by time. |
| F1 Sunrise with a stop | `95-2` | Half sun on a horizon, a day arc running over it to a filled stop. |
| F2 Route N | `94-209` | An N drawn as one route path: hollow start at the bottom left, filled stop at the top right. |
| F3 Compass dial | `94-305` | A clock-dial ring with four ticks and a compass needle: where to head, and when. |
| F4 Pin with time | `94-434` | Location pin whose hole holds clock hands: where, and when to leave. |
| Theme variants | `96-2` (R2 row `96-6`, F4 row `96-80`) | R2 and F4 at 360 px on Earth, Forest, Coast and Dusk, each light and dark. |

Frames inside each row are named `branding/<concept-id>/icon-<light|dark|tinted>-1024`, `.../icon-<light|dark>-<180|60|29>`, `.../lockup-<light|dark>-<A|B>`, `.../note`.

## Colours (tokens.md role names)

All from Earth in `docs/design/redesign/tokens.md`, unless stated.

| Use | Role | Hex |
|---|---|---|
| Light icon background (gradient) | `primary` / `primaryFill`, derived | `#9E502B`; gradient `#A86240` (mixed 10% white) to `#8B4626` (mixed 12% black) |
| Light icon mark | `primaryForeground` | `#FFF8F0` |
| Dark icon background (gradient) | `surface` dark to `background` dark | `#261E18` to `#1B1511` |
| Dark icon mark | `primary` dark | `#E39A74` |
| Tinted icon | monochrome: black background, white mark (approximation of iOS 18 tinted; the system applies the tint) | `#000000`, `#FFFFFF` |
| Lockup / panel fills (light) | `surface`, `background`, `border` | `#FFFBF6`, `#F6EFE6`, `#E6DACB` |
| Lockup / panel fills (dark) | `background` dark, `foreground` dark | `#1B1511`, `#F4EBDF` |
| Text | `foreground`, `mutedForeground` | `#2B2118`, `#6A5848` |
| Note pros / cons labels | `success`, `error` | `#3C7145`, `#A12E3A` |
| Alternate themes (theme variants only) | `primary` light / `primary` dark / `primaryForeground` / `background` light / `background` dark / `surface` dark | Forest `#1F6B4F` / `#6CC09D` / `#F8FBF4` / `#F1F0E6` / `#111A15` / `#1A251E`; Coast `#1D6B7C` / `#66C2D2` / `#F6FCFD` / `#F3EFE6` / `#101A1E` / `#18262B`; Dusk `#7B4A8C` / `#D0A0E0` / `#FCF8FD` / `#F3EFEF` / `#19151B` / `#241E27` |
| Current mark (legacy, sampled) | n/a | light `#C47E5A` to `#8A4A2C`, mark `#FDF3EA`; dark `#251711` to `#150E0A`, mark `#E8A57F` |

Colours are literal hex fills (no Figma variables on this page). No new tokens proposed.

## Typeface

Inter, Semi Bold for the wordmark "NavigateMyDay" (112 px in the lockups). Treatment B (R1 only) is Inter Regular plus Bold with the "MyDay" part in `primary`. SF Pro cannot be measured in the Figma plugin, so Inter stands in; metrics will differ slightly if the final wordmark uses SF Pro.

## What is approximate

- Squircle mask: Figma rounded rectangle, corner radius 22.37% of the edge with 60% corner smoothing. Close to the iOS icon shape but not Apple's exact curve. 1024 px icons are shown with the mask applied (iOS applies it itself, so shipped artwork is the full square).
- Tinted appearance: black background and white mark. iOS applies its own tint and gradient to a grayscale source, so the real result will differ.
- Dark appearance: dark Earth surface gradient with the dark `primary` mark; iOS 18 dark icons allow this, but exact system treatment is not simulated.
- Light gradient stops are derived from `primary` (see table), not defined tokens.
- Small sizes (180, 60, 29 px) are the same vector scaled, not hinted per size. The 29 px tile also stands in for notification and Settings icon sizes.
- Marks are scaled to a common optical size (about 49% of the icon edge); optical centring is by bounding box, not hand-tuned.
- "Current mark" is traced by eye from the PNG, so curve details differ by a few pixels.
- No research references: `research.md` for this task was not consulted by this pass.

## Designer's picks

1. **R2 Filled destination.** It keeps the existing route-and-stops identity (low migration risk for current users), and the hollow-to-filled pairing gives direction and a clear "next stop" focal point, which the original lacks. It stays legible at 29 px, works in light, dark and tinted, and survives all four themes. Watch the thin route at 29 px.
2. **F4 Pin with time.** The most legible at 29 px (one bold shape) and the clearest "where plus when to leave" message. It is the strongest fresh direction across all four themes. Risk: the pin is a generic maps cue, so it needs the wordmark or colour to stay distinctive.

Runner-up: R1, if the team wants the safest refinement. F1 and R3 are weakest (weather read; no longer an S route and the hands form an "L").

## Open

- Marcus to choose or combine directions; no later screens depend on a mark yet.
- If a concept is picked, the final export needs a real 1024 square (no mask), SF Pro or Inter decision for the wordmark, and a native tinted check on device.
