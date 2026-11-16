# Theme tokens: spacing, radius, typography (M5)

Scope: whole app. Derived from literal usage in `lib/` (grep of `EdgeInsets` 196 lines, `SizedBox(height|width)` 243, `Radius.circular` 144, `fontSize` 235). Colors are out of scope (`tokens.md`, `color-designer`). Figma: no frames; this is a code-side token spec. Tokens must later match Figma variables (`AGENTS.md` -> Design context); any mismatch is a `CONFLICT`.

## 1. Files and naming (decided)

| File | Contents |
|---|---|
| `lib/theme/app_spacing.dart` | `abstract final class AppSpacing` with `static const double` values |
| `lib/theme/app_radius.dart` | `abstract final class AppRadius` with `static const double` values (+ `BorderRadius` helpers optional) |
| `lib/theme/app_theme.dart` | Moves from `lib/core/theme/app_theme.dart`; adds `textTheme` (section 4) to `AppTheme.light/dark`. `AppPalette`, `AppPaletteContext`, `AppTextStyles.tabular` stay as they are |

Widgets never write raw numbers for padding, gaps or radius; they use these tokens. Directional padding uses `EdgeInsetsDirectional` (see section 5).

## 2. Spacing scale: `AppSpacing` (9 tokens, 4-pt based)

| Token | Value | Use |
|---|---|---|
| `xxs` | 2 | Title-to-subtitle gap inside one text block |
| `xs` | 4 | Tight icon/label gaps, section-header inset |
| `sm` | 8 | Gap between related items in a group, compact control padding |
| `md` | 12 | Row/control inner padding, gap between sibling controls |
| `lg` | 16 | Page margin, card padding, row horizontal padding, divider indent |
| `xl` | 20 | Wide page margin, large sheet padding |
| `xxl` | 24 | Gap between groups/sections (>= 2x the in-group gap, per `better-layout`) |
| `xxxl` | 32 | Page bottom padding, empty-state gutters |
| `huge` | 48 | Empty/hero vertical padding |

Structure rules: in-group gap `sm`/`md`, between groups `xxl` (24 >= 2 x 12). One nesting step = one token step. Component heights (44 switch, 48 min tap target, 52 icon preview) are sizes, not spacing; they stay literal until the size tokens below exist.

Added in M5: `AppSizes.minTapTarget = 48` (`lib/theme/app_sizes.dart`), `AppStroke.hairline = 1` and `AppStroke.selected = 2` (`lib/theme/app_stroke.dart`), `AppMotion.fast = 150 ms` (`lib/theme/app_motion.dart`). Widgets use these names; no new literals.

## 3. Radius scale: `AppRadius` (6 tokens)

| Token | Value | Use |
|---|---|---|
| `xs` | 4 | Tiny chips, thin bars' corners |
| `sm` | 8 | Small buttons, tags |
| `md` | 12 | Inner tiles, icon previews, inputs |
| `lg` | 16 | Cards, grouped lists, InkWell splash radius (must equal the card it sits on) |
| `xl` | 20 | Large cards, sheets' top corners |
| `pill` | 999 | Progress bars, stadium shapes, dots |

Nesting: outer radius = inner radius + padding (+ border) while padding <= 24 (`better-ui`). Example: card `lg` 16 with `sm`/`md` padding around a `md` tile is acceptable; where padding is `lg`, the inner element uses `sm` or `xs`. Shape and ripple of one control share one token.

## 4. Typography: `ThemeData.textTheme` in `lib/theme/app_theme.dart`

Built with `TextStyle(fontSize, fontWeight, height, letterSpacing)` for the default platform family; colors remain applied by the existing `.apply(bodyColor, displayColor)` (do not set color here). `height` is a unitless multiplier so line height scales with text. Sizes are logical px, scaled by `MediaQuery.textScaler`; never clamp the scaler below 2.0 and never wrap text in a fixed-height box (see section 5). `display*` slots and `headlineSmall` stay at Material defaults (unused today).

| Slot | Size | Weight | Line height | Letter spacing | Replaces literal sizes (count) / use |
|---|---|---|---|---|---|
| `headlineLarge` | 28 | 800 | 1.2 | -0.5 | 28 (5), 26 (4). Hero/page titles |
| `headlineMedium` | 22 | 700 | 1.25 | -0.4 | 22 (3), 20 (3). Large section titles |
| `titleLarge` | 18 | 700 | 1.3 | -0.3 | 18 (7), 17 (6). App bar titles |
| `titleMedium` | 16 | 600 | 1.35 | 0 | 16 (30 lines, mostly w600/w700). Card titles |
| `titleSmall` | 15 | 500 | 1.35 | 0 | 15 (50). Row titles, primary row text |
| `bodyLarge` | 16 | 400 | 1.4 | 0 | Long-form body copy |
| `bodyMedium` | 14 | 400 | 1.4 | 0 | 14 (38, regular). Default body |
| `bodySmall` | 12 | 400 | 1.35 | 0 | 12 (regular, 46 total with the w600/w700 uses below). Subtitles, helper text |
| `labelLarge` | 14 | 600 | 1.3 | 0 | 14 (w600). Buttons, emphasized values |
| `labelMedium` | 13 | 600 | 1.3 | 0 | 13 (38), 12 w600 segmented labels. Chips, segmented controls, small buttons |
| `labelSmall` | 12 | 700 | 1.3 | 0.8 | 12 w700 ls 0.8 (15): section overlines, always uppercase; 11 (2), 10 (2) captions round up to this |

Weight variants (selected state etc.) use `style.copyWith(fontWeight: ...)`, not new slots. Tabular figures: keep `AppTextStyles.tabular(theme.textTheme.xxx)`.

Slots used: 11 of 15. Letter-spacing values off-scale (-0.2, -0.6, 0.3, 0.6, 2, 4): round to the slot's value; 2 and 4 (one use each, spaced digits/codes) stay literal as a `copyWith(letterSpacing:)` with a comment.

## 5. Responsive rules

- Compact width (<= 600 dp) is the only layout today. Page margin `lg`; on expanded widths (> 600 dp) constrain content to max 640 dp, centered, keep margin `lg`. No new breakpoints are introduced by the token change.
- Text scaling to 200 %: rows use `minHeight` (never fixed `height`) and let text wrap; titles may wrap to 2 lines before truncating, with a path to the full value. Existing `SizedBox(height: 44/48)` around text rows is a finding to fix when each feature is migrated.
- Long/translated strings: label containers `Expanded` or `Flexible` with `minWidth: 0`; German-length (+40 %) one-word buttons must wrap or ellipsize, never overflow.
- RTL: replace `EdgeInsets.only(left/right)` and `symmetric` asymmetries with `EdgeInsetsDirectional.only(start/end)`; `Alignment`/`CrossAxisAlignment.start` stays logical. Chevrons mirror, check marks and the compass do not.

## 6. Literal -> token table (spacing and gap literals, `EdgeInsets` + `SizedBox`)

Counts are numeric occurrences across `lib/` (EdgeInsets args + SizedBox height/width).

| Literal | Count | Token | Note |
|---|---|---|---|
| 8 | 84 | `sm` | exact |
| 16 | 74 | `lg` | exact |
| 12 | 61 | `md` | exact |
| 10 | 38 | `md` | tie, rounds up (+2) |
| 14 | 36 | `lg` | tie, rounds up (+2); row padding 14 -> 16 |
| 4 | 33 | `xs` | exact |
| 24 | 33 | `xxl` | exact |
| 6 | 29 | `sm` | tie, rounds up (+2) |
| 20 | 25 | `xl` | exact |
| 2 | 17 | `xxs` | exact |
| 18 | 4 | `xl` | nearest (+2) |
| 32 | 4 | `xxxl` | exact |
| 36 | 2 | `xxxl` | nearest (-4) |
| 48 | 1 | `huge` | exact |
| 2.5 | 1 | `xxs` | nearest |
| 28/30/44 (SizedBox) | 3 | stay literal | sizes, not gaps; review per feature |

Rounding rules for off-scale values: (1) nearest token; (2) ties round up, which keeps tap areas and breathing room (10 -> `md`, 14 -> `lg`, 6 -> `sm`); (3) values within a 1-3 dp range that are intentional optical nudges (icon-side `-2`) stay literal with a comment; (4) a value > 4 dp from any token stays literal and is reported to the PM.

Radius literals (`Radius.circular`, 144 lines): 14 (32) -> `lg`; 12 (31) -> `md`; 16 (25) -> `lg`; 10 (14) -> `md`; 20 (13) -> `xl`; 8 (6) -> `sm`; 2 (6) -> `pill` when it is a bar/dot, else `xs`; 6 (3) -> `sm`; 18 (3) -> `xl`; 4 (2) -> `xs`; 2.5 (2) -> `pill`; 7 -> `sm`; 22 -> `xl`; 13 -> `md`.

Font literals: map by size and weight per section 4; sizes 12 (46) and 13 (38) split by weight; 15 (50) -> `titleSmall`; 14 (38) -> `bodyMedium` (w400) or `labelLarge` (w600); 16 (30) -> `titleMedium`.

## 7. Reference screen: `lib/features/settings/appearance_page.dart`

Visual change accepted by the rounding: card radius 14 -> 16, row padding 14/10 -> 16/12, section header inset becomes directional.

### Literals -> tokens

| Line | Literal | Becomes |
|---|---|---|
| 28-33 | `fontSize 18, w700, ls -0.3` | `textTheme.titleLarge` |
| 38, 184-188, 273-277, 286-290 | `height: 1, thickness: 1` | stay (AppStroke.hairline NEW TOKEN) |
| 187, 276, 289 | `indent: 14` | `AppSpacing.lg` (use `Divider` `indent` directional: `indent` already directional in Flutter) |
| 45 | `EdgeInsets.symmetric(horizontal: 16, vertical: 16)` | `EdgeInsets.all(AppSpacing.lg)` |
| 50 | `EdgeInsets.all(12)` | `EdgeInsets.all(AppSpacing.md)` |
| 53, 118, 261 | `BorderRadius.circular(14)` | `BorderRadius.circular(AppRadius.lg)` |
| 64-67, 77-80, 90-93 | `symmetric(horizontal: 8, vertical: 10)` | `symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md)` |
| 70-73, 83-86, 96-99 | `fontSize 13, w600` | `textTheme.labelMedium` |
| 111, 254, 302 | `SizedBox(height: 24)` | `SizedBox(height: AppSpacing.xxl)` |
| 124-127, 191-194, 377 | `symmetric(horizontal: 14, vertical: 10)` | `symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md)` |
| 132-136, 199-203, 386-390 | `fontSize 15, w500` | `textTheme.titleSmall` |
| 149-152, 162-165, 216-219, 229-232 | `symmetric(horizontal: 10, vertical: 6)` | `symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm)` |
| 155-158, 168-171, 222-225, 235-238 | `fontSize 12, w600` | `textTheme.labelMedium` (13) |
| 317, 328 | `SizedBox(width: 12)` | `SizedBox(width: AppSpacing.md)` |
| 350 | `EdgeInsets.only(left: 4, bottom: 8)` | `EdgeInsetsDirectional.only(start: AppSpacing.xs, bottom: AppSpacing.sm)` |
| 353-359 | `fontSize 12, w700, ls 0.8` | `AppTextStyles.tabular(textTheme.labelSmall)` |
| 375 | `minHeight: 48` | `AppSizes.minTapTarget` (added M5) |
| 392 | `SizedBox(height: 2)` | `SizedBox(height: AppSpacing.xxs)` |
| 395-398 | `fontSize 12` | `textTheme.bodySmall` |
| 404 | `SizedBox(height: 44)` (switch) | stays (size); must be `minHeight`-safe at 200 % |
| 439, 445 | `BorderRadius.circular(16)` | `AppRadius.lg` (ripple + card share it) |
| 441 | `Duration(milliseconds: 150)` | `AppMotion.fast` (added M5) |
| 442 | `symmetric(vertical: 14, horizontal: 8)` | `symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.sm)` |
| 448 | `width: 2` / `1` | `AppStroke.selected` / `AppStroke.hairline` (added M5) |
| 455-456 | `52 x 52` | stays (size) |
| 459 | `BorderRadius.circular(13)` | `AppRadius.md` |
| 463-464 | `blurRadius 8, offset (0,3)` | stays (elevation tokens out of scope) |
| 471 | icon `size: 28` | stays (icon size) |
| 476 | `SizedBox(height: 10)` | `AppSpacing.md` |
| 479-483 | `fontSize 13, w700/w500` | `textTheme.labelMedium.copyWith(fontWeight: isSelected ? w700 : w500)` |
| 486 | `SizedBox(height: 6)` | `AppSpacing.sm` |
| 488-492 | icon `size: 16` | stays |
| 312, 323, 333 | `Color(0xFF...)`, 472 `Colors.white` | out of scope (colors) |

### User-facing strings -> l10n keys (`lib/l10n/app_en.arb`)

| Line | Text | Key |
|---|---|---|
| 27 | `Appearance` | `appearanceTitle` |
| 48 | `THEME` | `appearanceSectionTheme` (store `Theme`; widget applies `toUpperCase()`) |
| 69 | `System` | `appearanceThemeSystem` |
| 82 | `Light` | `appearanceThemeLight` |
| 95 | `Dark` | `appearanceThemeDark` |
| 114 | `CONTRAST & DENSITY` | `appearanceSectionContrastDensity` (store `Contrast & density`) |
| 131 | `Contrast` | `appearanceContrastLabel` |
| 154 | `Standard` | `appearanceContrastStandard` |
| 167 | `High` | `appearanceContrastHigh` |
| 198 | `Density` | `appearanceDensityLabel` |
| 221 | `Comfortable` | `appearanceDensityComfortable` |
| 234 | `Compact` | `appearanceDensityCompact` |
| 257 | `DISPLAY` | `appearanceSectionDisplay` (store `Display`) |
| 268 | `24-hour time` | `appearanceTime24Title` |
| 269 | `Display itinerary times in 24h format` | `appearanceTime24Subtitle` |
| 281 | `Emphasize places` | `appearanceEmphasizePlacesTitle` |
| 282 | `Highlight pinned places and favorite hubs` | `appearanceEmphasizePlacesSubtitle` |
| 294 | `Show page bar` | `appearanceShowPageBarTitle` |
| 295 | `Display floating step scrubber during travel` | `appearanceShowPageBarSubtitle` |
| 305 | `APP ICON` | `appearanceSectionAppIcon` (store `App icon`) |
| 478 (enum `app_settings.dart:60`) | `Default` | `appearanceIconStandard` |
| 478 (enum `app_settings.dart:61`) | `Monochrome` | `appearanceIconMonochrome` |
| 478 (enum `app_settings.dart:62`) | `Founder's` | `appearanceIconFounders` |

`AppIconOption.label` becomes a localized lookup (switch on the enum in the widget), not a stored `String`.

## 8. States

Token change only; no screen gains or loses a state. Appearance has no loading/empty/error/offline/permission states (local settings). Selected app icon card: border 2 + `primary` + bold label + filled check (static cues beyond color).

## 9. Interaction and motion

Unchanged. Existing `150 ms` selection animation stays; reduced-motion handling is a later pass (`a11y-designer`).

## 10. Behavior rules

| ID | Rule | Edge cases | Status |
|---|---|---|---|
| R1 | `AppSpacing` exposes exactly xxs 2, xs 4, sm 8, md 12, lg 16, xl 20, xxl 24, xxxl 32, huge 48 as `static const double` | | DECIDED |
| R2 | `AppRadius` exposes exactly xs 4, sm 8, md 12, lg 16, xl 20, pill 999 | | DECIDED |
| R3 | `AppTheme.light`/`dark` set `textTheme` slots per section 4 (size, weight, height, letterSpacing); color comes from palette | Same values in both modes | DECIDED |
| R4 | Text sizes scale with `TextScaler` up to 2.0; no clamp, no fixed-height text container | Rows use `minHeight` | DECIDED |
| R5 | Widgets use tokens, not numeric literals, for padding, gaps and radius (sizes, strokes, shadows excepted) | Off-scale literals round per section 6 | DECIDED |
| R6 | Left/right padding in migrated widgets uses `EdgeInsetsDirectional` | | DECIDED |
| R7 | Card/row radius 14 -> `lg` 16 and row padding 14/10 -> 16/12 app-wide | Slightly larger cards and rows; no layout break expected | DECIDED (Marcus 2026-11-15) (recommended: accept) |

## 11. Token counts

Spacing 9, radius 6, text slots 11 (of 15 Material slots), size/stroke/motion tokens 4 (`AppSizes.minTapTarget`, `AppStroke.hairline`, `AppStroke.selected`, `AppMotion.fast`), all added in M5.

## 12. Decisions log (Marcus, 2026-11-15)

Folded in from the former `docs/design/theme/questions.md` (deleted with the Gemini-era docs cleanup).

- Dark accent split ACCEPTED: `primary` `#4B93FF` for text, `primaryFill` `#2563EB` with a white label.
- Badge darkening and amber merge ACCEPTED.
- R7 ACCEPTED: card/row radius 14 -> 16, row padding 14/10 -> 16/12 (see section 10).
- Size, stroke and motion tokens (`AppSizes.minTapTarget` 48, `AppStroke.hairline`/`selected` 1/2, `AppMotion.fast` 150 ms) added in M5, not in a follow-up.
- Section headers: stored in sentence case in `lib/l10n/app_en.arb`; the widget uppercases them.
