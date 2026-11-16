# Theme tokens (M5): app-wide semantic color roles

Source of truth: `AppPalette` `ThemeExtension` in `lib/theme/app_palette.dart` (35 roles after M5). Baseline before M5: 13 roles in `lib/core/theme/app_theme.dart` plus 66 literal color lines in widgets; the tables below record that baseline. All ratios below are measured WCAG 2.x relative-luminance ratios (sRGB hex, opaque). Existing values are kept unless they fail; every change is marked **CHANGED** or **NEW**.

Naming decision: existing field names are kept (`foreground`, `mutedForeground`, `primary`, ...) to avoid renaming hundreds of call sites in a migration. Aliases (`textPrimary`) are not added.

## 1. Roles used

Legend: CS = Material `ColorScheme` slot it also feeds. EXT = `AppPalette` extension only.

| Role (Dart field) | Meaning | ColorScheme slot / EXT | Status |
|---|---|---|---|
| `background` | Page/scaffold backdrop | `scaffoldBackgroundColor` (not a CS slot) | existing |
| `surface` | Cards, sheets, nav bar | CS `surface` | existing |
| `foreground` | Primary text and icons | CS `onSurface` (+ `textTheme` colors) | existing |
| `mutedForeground` | Secondary text, captions, inactive icons | CS `onSurfaceVariant` | existing |
| `border` | Hairline dividers, card outlines (decorative) | CS `outlineVariant`, `dividerColor` | existing |
| `borderStrong` | Boundary of an input/control that must be perceivable | CS `outline` | **NEW** |
| `primary` | Accent for text, links, icons, focus ring, selected borders on `surface`/`background` | EXT | existing, dark **CHANGED** |
| `primaryFill` | Solid fill behind `primaryForeground` (filled buttons, add FAB, hero card, selected pill) | CS `primary` | **NEW** |
| `primaryForeground` | Text/icons on `primaryFill` | CS `onPrimary` | existing |
| `primarySoft` | Tinted selected/info background | CS `primaryContainer` | existing |
| `primarySoftForeground` | Text/icons on `primarySoft` | CS `onPrimaryContainer` | existing |
| `success` | Success text/icon/indicator | EXT | existing |
| `warning` | Warning text/icon | EXT | existing |
| `warningSoft` | Warning tinted background (text on it: `warning`) | EXT | existing |
| `error` | Error text, destructive icon/fill | CS `error` | existing, light **CHANGED** |
| `errorForeground` | Text/icons on an `error` fill | CS `onError` | **NEW** (replaces `Colors.white` in `onError`) |
| `onAccent` | Glyph/label on any saturated fill (badge, avatar, `primaryFill`); constant white | EXT | **NEW** (replaces `Colors.white`) |
| `heroButton` | Button fill on the Home hero card (light: white, dark: `surface`) | EXT | **NEW** |
| `heroButtonForeground` | Label on `heroButton` | EXT | **NEW** |
| `scrim` | Black overlay for pills/chips on `primaryFill` (alpha applied at the call site) | CS `scrim` | **NEW** (replaces `Colors.black`) |
| `shadow` | Shadow color (alpha at call site) | CS `shadow` | **NEW** (replaces `Colors.black`) |
| `badgeBlue` / `badgeBlueLight` / `badgeGreen` / `badgeAmber` / `badgeCyan` / `badgePurple` / `badgeRed` / `badgePink` / `badgeIndigo` / `badgeSlate` | Fill of a 28-40 px icon badge that carries a white glyph (`onAccent`). Same value in light and dark | EXT | **NEW** (3 values **CHANGED**, see 2) |
| `brandMicrosoft` | Microsoft provider badge (brand color) | EXT | **NEW** |
| `appIconStandard` / `appIconMonochrome` / `appIconFounders` | App-icon preview swatches; theme-independent | EXT | **NEW** |

Role count: 13 existing + 22 new (`primaryFill`, `borderStrong`, `errorForeground`, `onAccent`, `heroButton`, `heroButtonForeground`, `scrim`, `shadow`, `brandMicrosoft`, 10 badges, 3 app icons) = **35 fields**.

Not roles (leave as is): `Colors.transparent` (18 uses; a "no fill" value, not a color decision), alpha applied to roles via `.withValues(alpha:)`.

Out of this file: per-event user colors (`Color(event.colorValue)`, `event_detail_sheet.dart:210`) are data, not theme. No travel-mode (`travelWalk` etc.) colors exist in `lib/` today; none added. If travel modes later get colors, that is a new task.

## 2. Values (NEW or CHANGED)

| Role | Light | Dark | OKLCH (light / dark) | Reason |
|---|---|---|---|---|
| `primary` | `#2563EB` (unchanged) | `#4B93FF` **CHANGED** from `#3B82F6` | l: 54.6% 0.215 263 / d: 67.0% 0.176 258 | In dark, old `#3B82F6` was only 4.07:1 on `surface` as text/icon. Lifted L to clear 4.5 on `surface`. |
| `primaryFill` | `#2563EB` | `#2563EB` | 54.6% 0.215 263 | Old dark `primary` with white label was 3.68:1 (fails 4.5). `#2563EB` with white is 5.17:1. Needed because the code uses `palette.primary` both as text accent and as button fill. |
| `error` | `#D82122` **CHANGED** from `#DC2626` | `#F87171` (unchanged) | 56.7% 0.215 27 / unchanged | Old light error was 4.43:1 on `background` (needs 4.5). |
| `errorForeground` | `#FFFFFF` | `#181C24` | white / 22.6% 0.017 264 | White on dark `#F87171` is ~2.8:1; dark ink is 6.17:1. |
| `borderStrong` | `#7A8394` | `#6C7586` | 60.8% 0.028 263 / 56.1% 0.029 263 | Neutral, same hue as `border`; >=3:1 on its surface (WCAG 1.4.11) for input outlines. |
| `onAccent` | `#FFFFFF` | `#FFFFFF` | white | Glyph on saturated fills; constant. |
| `heroButton` | `#FFFFFF` | `#222732` (= `surface`) | - | Today `Colors.white` / `palette.surface` chosen by `isLight` in `next_stop_hero_card.dart:33`. |
| `heroButtonForeground` | `#2563EB` | `#93C5FD` | - | Today `primary` / `primarySoftForeground` by `isLight` (line 34). |
| `scrim` | `#000000` | `#000000` | - | Alpha stays at call site (0.2 on ETA pill). |
| `shadow` | `#000000` | `#000000` | - | Alpha stays at call site (0.04 in `group_invite_members_sheet.dart:367`). |
| `badgeBlue` | `#2563EB` | same | 54.6% 0.215 263 | Existing literal. |
| `badgeBlueLight` | `#3B82F6` | same | 62.3% 0.188 260 | Existing literal. |
| `badgeGreen` | `#00A770` **CHANGED** from `#10B981` | same | 64.3% 0.143 161 | White on `#10B981` was 2.54:1 (<3:1). |
| `badgeAmber` | `#D97706` **CHANGED** (merges `#F59E0B` and `#D97706`) | same | 66.6% 0.157 58 | White on `#F59E0B` was 2.15:1. `#D97706` already exists and passes (3.19:1); merging removes a near-duplicate (hue 70 vs 58). |
| `badgeCyan` | `#00A0BE` **CHANGED** from `#06B6D4` | same | 65.1% 0.117 217 | White on `#06B6D4` was 2.43:1. |
| `badgePurple` | `#8B5CF6` | same | 60.6% 0.219 293 | Existing. |
| `badgeRed` | `#EF4444` | same | 63.7% 0.208 25 | Existing (distinct from `error` on purpose: badge fill, not text). |
| `badgePink` | `#EC4899` | same | 65.6% 0.212 354 | Existing. |
| `badgeIndigo` | `#6366F1` | same | 58.5% 0.204 277 | Existing. |
| `badgeSlate` | `#64748B` | same | 55.4% 0.041 257 | Existing. |
| `brandMicrosoft` | `#0078D4` | same | 56.8% 0.167 251 | Microsoft brand color; do not tune. |
| `appIconStandard` | `#2563EB` | same | - | Preview of the standard icon. |
| `appIconMonochrome` | `#1E232D` | same | 25.6% 0.020 264 | Preview of the monochrome icon. |
| `appIconFounders` | `#D97706` | same | 66.6% 0.157 58 | Preview of the founders icon. |

Unchanged existing roles (light / dark): `background` `#F4F5F7` / `#181C24`; `surface` `#FFFFFF` / `#222732`; `foreground` `#232730` / `#F3F4F6`; `mutedForeground` `#636A78` / `#9CA3AF`; `border` `#DFE2E8` / `#363D4D`; `primaryForeground` `#FFFFFF` / `#FFFFFF`; `primarySoft` `#E8EFFD` / `#1E3254`; `primarySoftForeground` `#1D4ED8` / `#93C5FD`; `success` `#15803D` / `#4ADE80`; `warning` `#B45309` / `#FBBF24`; `warningSoft` `#FEF3C7` / `#3B2E14`.

## 3. Contrast (measured)

Thresholds: 4.5 text, 3.0 large text / icons / UI. PASS unless noted.

| Pair (fg on bg) | Light | Dark | Result |
|---|---|---|---|
| `foreground` / `background` | 13.71 | 15.51 | PASS |
| `foreground` / `surface` | 14.95 | 13.59 | PASS |
| `foreground` / `primarySoft` | 12.96 | n/a | PASS |
| `mutedForeground` / `background` | 4.98 | 6.72 | PASS |
| `mutedForeground` / `surface` | 5.44 | 5.89 | PASS |
| `mutedForeground` / `primarySoft` | 4.71 | 5.05 | PASS |
| `primaryForeground` / `primaryFill` | 5.17 | 5.17 (new fill) | PASS (old dark `#3B82F6`: 3.68 FAIL, fixed) |
| `primary` / `surface` | 5.17 | 4.93 (new) | PASS (old dark 4.07 FAIL, fixed) |
| `primary` / `background` | 4.74 | 5.62 (new) | PASS |
| `primarySoftForeground` / `primarySoft` | 5.81 | 7.10 | PASS |
| `primarySoftForeground` / `surface` | 6.70 | 8.29 | PASS |
| `success` / `surface` | 5.02 | 8.58 | PASS |
| `success` / `background` | 4.60 | 9.79 | PASS |
| `warning` / `surface` | 5.02 | 8.96 | PASS |
| `warning` / `warningSoft` | 4.51 | 7.93 | PASS (light margin is 0.01; do not lighten either) |
| `error` / `surface` | 5.05 (new `#D82122`) | 5.41 | PASS |
| `error` / `background` | 4.63 (new) | 6.17 | PASS (old light 4.43 FAIL, fixed) |
| `errorForeground` / `error` fill | 5.05 | 6.17 | PASS (old dark white ~2.8 FAIL, fixed) |
| `heroButtonForeground` / `heroButton` | 5.17 | 8.29 | PASS |
| `borderStrong` / `surface` | 3.82 | 3.22 | PASS (>=3) |
| `borderStrong` / `background` | 3.50 | 3.68 | PASS |
| `border` / `surface` | 1.30 | 1.38 | n/a: decorative hairline, exempt from 1.4.11. Never use for an input/control outline; use `borderStrong`. |
| `onAccent` glyph / `badgeBlue` | 5.17 | same | PASS |
| `onAccent` / `badgeBlueLight` | 3.68 | same | PASS (icon) |
| `onAccent` / `badgeGreen` | 3.11 | same | PASS (icon, thin margin) |
| `onAccent` / `badgeAmber` | 3.19 | same | PASS (icon) |
| `onAccent` / `badgeCyan` | 3.10 | same | PASS (icon, thin margin) |
| `onAccent` / `badgePurple` | 4.23 | same | PASS |
| `onAccent` / `badgeRed` | 3.76 | same | PASS |
| `onAccent` / `badgePink` | 3.53 | same | PASS |
| `onAccent` / `badgeIndigo` | 4.47 | same | PASS |
| `onAccent` / `badgeSlate` | 4.76 | same | PASS |
| `onAccent` / `brandMicrosoft` | 4.53 | same | PASS |

Residual failures (call-site, not a palette value):
- **Hero card text at reduced alpha** (`next_stop_hero_card.dart:84,144`): `primaryForeground` at alpha 0.82 on `primaryFill` measures **4.01:1** (FAIL for 11 px overline and caption text). At alpha 0.95 (lines 132) it is 4.82 (PASS). Fix at call site: use alpha >= 0.95 (or solid `primaryForeground`) for text. The gradient end (`primary` at 0.92) was not measured.
- **Role misuse**: `primary` on `primarySoft` measures 4.48 light / 3.48 dark. Text on `primarySoft` must use `primarySoftForeground`, never `primary`.
- Disabled controls (`primary` at alpha 0.4, `groups_hub_page.dart:765`) are exempt from contrast (WCAG 1.4.3 exception for inactive components).
- Not verified: text on `badge*` at alpha 0.12 tints (`onboarding_flow.dart:869`, `event_detail_sheet.dart:210`) and any `.withValues(alpha:)` blend other than the hero ones above; gradient colors.

## 4. Figma <-> code mapping

Figma variables were not checked: no Figma file key or frame link for the theme was supplied in the work order or `docs/design/*/flow.md`. Treat the mapping below as the proposed Figma variable names (Figma variable -> `AppPalette` field); if the file's variables differ, that is a `CONFLICT` for the PM.

| Proposed Figma variable | `AppPalette` field |
|---|---|
| `color/background` | `background` |
| `color/surface` | `surface` |
| `color/text/primary` | `foreground` |
| `color/text/muted` | `mutedForeground` |
| `color/border/default` | `border` |
| `color/border/strong` | `borderStrong` |
| `color/accent/text` | `primary` |
| `color/accent/fill` | `primaryFill` |
| `color/accent/on-fill` | `primaryForeground` |
| `color/accent/soft` | `primarySoft` |
| `color/accent/soft-on` | `primarySoftForeground` |
| `color/status/success`, `warning`, `warning-soft`, `error`, `on-error` | `success`, `warning`, `warningSoft`, `error`, `errorForeground` |
| `color/on-accent` | `onAccent` |
| `color/hero-button`, `color/hero-button-text` | `heroButton`, `heroButtonForeground` |
| `color/scrim`, `color/shadow` | `scrim`, `shadow` |
| `color/badge/<hue>` | `badge<Hue>` |
| `color/brand/microsoft` | `brandMicrosoft` |
| `color/app-icon/<name>` | `appIcon<Name>` |

FIGMA CHANGE (for `canvas-designer`, if these variables are missing): add the NEW and CHANGED variables above in both Light and Dark modes.

## 5. States

Derive from roles; do not add literals.

| State | Rule |
|---|---|
| Pressed (filled button) | `primaryFill` with white overlay 0.12 on dark, black overlay 0.10 on light (use `scrim`/`onAccent`), or Cupertino default opacity 0.7. Label stays `primaryForeground`. |
| Pressed (row/list) | `primarySoft` at alpha 0.3 (current `app_shell.dart:185`). |
| Selected | Background `primarySoft`, label/icon `primarySoftForeground` (>=5.81), optional 1 px `primary` border at 0.3 alpha. |
| Focus ring | 2 px `primary`; >=4.9:1 on `surface` and `background` in both modes (needs >=3). |
| Disabled | Same role at alpha 0.4 (current `groups_hub_page.dart:765`); exempt from contrast. Never convey disabled by color only. |
| Error field | Outline `error`, message text `error`; icon alongside, never color alone. |

## 6. Literal -> role mapping

Matched by value and by use context. "Check" = glyph/surface context was only partly inspected; confirm when migrating.

| Literal | Location(s) (path:line) | Role |
|---|---|---|
| `Colors.white` as glyph/label on a saturated fill | `settings/calendar_picker_page.dart:211`, `settings/settings_page.dart:364`, `settings/appearance_page.dart:472`, `places/places_page.dart:81`, `groups/groups_hub_page.dart:774,781`, `groups/widgets/group_invite_members_sheet.dart:443,451`, `events/widgets/event_detail_sheet.dart:457,465`, `onboarding/onboarding_flow.dart:457,523,768,952` | `onAccent` (on `primaryFill` fills: `primaryForeground` is equivalent) |
| `Colors.white` button fill, light theme only | `home/widgets/next_stop_hero_card.dart:33` | `heroButton` (replace the `isLight` branch) |
| `isLight ? palette.primary : palette.primarySoftForeground` | `home/widgets/next_stop_hero_card.dart:34-36` | `heroButtonForeground` |
| `Colors.black.withValues(alpha: 0.2)` | `home/widgets/next_stop_hero_card.dart:96` | `scrim` @ 0.2 |
| `Colors.black.withValues(alpha: 0.04)` | `groups/widgets/group_invite_members_sheet.dart:367` | `shadow` @ 0.04 |
| `onError: Colors.white` | `lib/core/theme/app_theme.dart:177,204` (baseline; moved to `lib/theme/` in M5) | `errorForeground` |
| `Color(0xFF2563EB)` badge | `settings/settings_page.dart:136`, `onboarding/onboarding_flow.dart:172,280` | `badgeBlue` |
| `Color(0xFF2563EB)` app icon swatch | `settings/appearance_page.dart:312` | `appIconStandard` |
| `Color(0xFF3B82F6)` badge | `settings/settings_page.dart:200,232` | `badgeBlueLight` |
| `Color(0xFF10B981)` | `settings/settings_page.dart:144,240`, `onboarding/onboarding_flow.dart:450` | `badgeGreen` (CHANGED value) |
| `Color(0xFFF59E0B)` | `settings/settings_page.dart:152`, `onboarding/onboarding_flow.dart:179,516` | `badgeAmber` (CHANGED value) |
| `Color(0xFFD97706)` badge | `settings/settings_page.dart:289` | `badgeAmber` |
| `Color(0xFFD97706)` app icon swatch | `settings/appearance_page.dart:333` | `appIconFounders` |
| `Color(0xFF06B6D4)` | `settings/settings_page.dart:160` | `badgeCyan` (CHANGED value) |
| `Color(0xFF8B5CF6)` | `settings/settings_page.dart:168`, `onboarding/onboarding_flow.dart:186` | `badgePurple` |
| `Color(0xFFEF4444)` | `settings/settings_page.dart:184`, `onboarding/onboarding_flow.dart:270` | `badgeRed` |
| `Color(0xFFEC4899)` | `settings/settings_page.dart:223`, `onboarding/onboarding_flow.dart:761` | `badgePink` |
| `Color(0xFF6366F1)` | `settings/settings_page.dart:257` | `badgeIndigo` |
| `Color(0xFF64748B)` | `settings/settings_page.dart:280` | `badgeSlate` |
| `Color(0xFF0078D4)` | `onboarding/onboarding_flow.dart:290` | `brandMicrosoft` |
| `Color(0xFF1E232D)` | `settings/appearance_page.dart:323` | `appIconMonochrome` |
| `CupertinoColors.systemGrey6` | `groups/groups_hub_page.dart:167` | `background` |
| `CupertinoColors.systemGrey4` | `groups/groups_hub_page.dart:170` | `border` (or `borderStrong` if it outlines an input; check) |
| `CupertinoColors.activeBlue` | `groups/groups_hub_page.dart:178` | `primary` |
| `CupertinoColors.systemBackground.resolveFrom(ctx)` | `events/widgets/event_editor_sheet.dart:214` | `surface` |
| `Colors.transparent` | 18 lines in `calendar_picker_page`, `settings_page`, `appearance_page`, `permission_recovery_sheet`, `next_stop_hero_card`, `place_editor_sheet`, `group_invite_members_sheet`, `events_page`, `event_row_card`, `assisted_care_home_page`, `event_detail_sheet`, `onboarding_flow` | Keep `Colors.transparent` (not a role) |

Existing-role migration rule (important): every `palette.primary` that is a **fill under a white/`primaryForeground` label or glyph** must become `palette.primaryFill`; `palette.primary` stays only for text, icons, links, borders and focus. Known fill sites: `places/places_page.dart:80`, `groups/groups_hub_page.dart:770,765` (disabled alpha too), `groups/widgets/group_invite_members_sheet.dart:440`, `home/widgets/next_stop_hero_card.dart` card background and gradient (lines 46-56). The remaining ~100 `palette.primary` call sites need classification during each feature's migration.

## 7. ColorScheme vs extension

Feed `ColorScheme` (so Material/Cupertino widgets pick them up): `surface`, `onSurface`, `onSurfaceVariant`, `outline` (`borderStrong`), `outlineVariant` and `dividerColor` (`border`), `primary` (`primaryFill`), `onPrimary`, `primaryContainer`, `onPrimaryContainer`, `error`, `onError` (`errorForeground`), `scrim`, `shadow`; `background` goes to `scaffoldBackgroundColor`.

`AppPalette` extension only (no Material slot): `primary` (accent text), `success`, `warning`, `warningSoft`, `onAccent`, `heroButton`, `heroButtonForeground`, all `badge*`, `brandMicrosoft`, `appIcon*`.

Note for the builder: `ColorScheme.primary` now receives `primaryFill`, not `AppPalette.primary`. In dark mode they differ (`#2563EB` vs `#4B93FF`).

## Open items

- **PRODUCT DECISION (dark primary)**: Dark accent text/icons lighten from `#3B82F6` to `#4B93FF` and dark filled buttons darken to `#2563EB` (white label). Alternative that keeps `#3B82F6` as the fill: set dark `primaryForeground` to dark ink `#0B1220` (about 5.3:1), which changes every dark button label from white to near-black. Recommendation: the split above.
- **PRODUCT DECISION (badges)**: Badge hues were merged/darkened (`#F59E0B` and `#D97706` are now one amber; green and cyan are deeper). Keep if the badge look is not brand-critical.
- Hero card text alpha (call-site fix, section 3) is not a palette value; assign to the Home slice.
