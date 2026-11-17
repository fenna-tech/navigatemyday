# Redesign tokens: Earth default theme plus three alternates

Scope: palette for the redesign (D1-3). Decided by Marcus 2026-11-16: **Earth** is the default; **Forest**, **Coast** and **Dusk** are user-selectable in Settings > Appearance, each in light and dark. Source of truth for role names: `lib/theme/app_palette.dart` (35 roles). No role is renamed or removed. Two roles are proposed (`navSurface`, `navShadow`), for 37 total. Current rules: `docs/design/theme/tokens.md`. All ratios are measured WCAG 2.2 relative-luminance ratios on opaque sRGB hex; OKLCH is `L% C H`.

Figma was not inspected: no Figma file key or variable collection was supplied (and the Figma connector needs authorisation in this session). Section 6 is a proposal for `canvas-designer`; any later mismatch with `lib/theme/` is a `CONFLICT`.

## 0. Summary

- **Earth** is built on the logo: the brand terracotta gradient `#C47E5A` to `#8A4A2C` is oklch 65.8% 0.101 48 to 48.1% 0.097 45, cream mark `#FDF3EA` 97.0% 0.016 65. Earth primary keeps that hue (46) at L 52% so it carries a cream label at 5.5:1 and works as text on cream at 5.1:1.
- **Forest**: pine green (hue 160) on moss-tinted cream. **Coast**: sea-glass teal (hue 215) on sand. **Dusk**: plum (hue 320) on warm grey. All three stay warm-neutral or natural; each keeps cream/sand/warm-grey surfaces so the app family feels related to Earth.
- Every scheme passes all text pairs at 4.5:1 and all UI/border/focus pairs at 3:1 (section 3). Failures found while building were fixed in the palette, not left in (section 3 notes).
- Dark mode is **tinted, never neutral grey**: espresso (Earth), forest-black (Forest), deep sea (Coast), aubergine (Dusk).
- **Dark filled accent changes model** (see CONFLICT 1): in dark the fill is the light accent with a dark label, instead of a dark accent with a white label.

## 1. Roles used

All 35 `AppPalette` roles are mapped. Three groups:

| Group | Roles | Per scheme? |
|---|---|---|
| Scheme roles (18) | `background`, `surface`, `foreground`, `mutedForeground`, `border`, `borderStrong`, `primary`, `primaryFill`, `primaryForeground`, `primarySoft`, `primarySoftForeground`, `success`, `warning`, `warningSoft`, `error`, `errorForeground`, `heroButton`, `heroButtonForeground` | Yes, light and dark |
| Shared roles (17) | `onAccent`, `scrim`, `shadow`, 10 `badge*`, `brandMicrosoft`, `appIconStandard`, `appIconMonochrome`, `appIconFounders` | No: identical across schemes and modes (section 2.1) |
| Navigation roles (2, NEW) | `navSurface`, `navShadow` | Yes, light and dark |

**Proposed new roles** (reason: the navigation options need a floating pill whose fill can be translucent and whose shadow is tinted, and neither exists):

| New role | Used for | Reason it is new |
|---|---|---|
| `navSurface` | Floating nav pill fill (blur tint). Use at alpha 0.92 over a 20 dp blur; ratios in 3.2 assume that | `surface` is also used on cards the pill floats over, so the pill needs its own, slightly lifted value (dark: lighter than `surface`) |
| `navShadow` | Pill shadow colour (alpha at call site, suggest 0.18 light, 0.5 dark; 24 dp blur, 8 dp y) | `shadow` is pure black, which reads grey and heavy on cream; light schemes use a scheme-tinted dark |

Nav item roles reuse existing ones, no further roles: selected item = `primaryFill` pill with `primaryForeground` icon/label; unselected = `mutedForeground`; pill outline (if any) = `border`; focus ring = `primary`.

## 2. Values

### 2.1 Shared roles (same in every scheme and mode)

`onAccent` stays constant white. Note: on `primaryFill` use `primaryForeground`, never `onAccent` (CONFLICT 1). Badge values are **retuned** from `theme/tokens.md` so the Settings and onboarding badges sit in the earth family instead of saturated tech hues; all keep >= 3:1 against `onAccent` (glyphs are icons). Badge values are scheme-independent on purpose: they encode a row's identity (calendar = blue, places = green...) and should not move when the theme changes.

| Role | Hex | White-glyph ratio | Notes |
|---|---|---|---|
| `onAccent` | `#FFFFFF` | - | Constant white. 100.0% 0.000 90 |
| `scrim` | `#000000` | - | Constant black; alpha at call site. 0.0% 0.000 0 |
| `shadow` | `#000000` | - | Constant black; alpha at call site. 0.0% 0.000 0 |
| `badgeBlue` | `#2E6F9E` | 5.41 | CHANGED from `#2563EB`. 52.2% 0.099 243 |
| `badgeBlueLight` | `#4A86B8` | 3.89 | CHANGED from `#3B82F6`. 60.1% 0.099 246 |
| `badgeGreen` | `#3F7F4F` | 4.82 | CHANGED from `#00A770`. 54.1% 0.100 150 |
| `badgeAmber` | `#B3650F` | 4.39 | CHANGED from `#D97706`. 58.4% 0.132 60 |
| `badgeCyan` | `#1F7F8C` | 4.70 | CHANGED from `#00A0BE`. 54.9% 0.086 209 |
| `badgePurple` | `#7E5AA8` | 5.36 | CHANGED from `#8B5CF6`. 53.9% 0.123 304 |
| `badgeRed` | `#C0453A` | 5.06 | CHANGED from `#EF4444`. 55.9% 0.160 28 |
| `badgePink` | `#B8507A` | 4.70 | CHANGED from `#EC4899`. 57.6% 0.141 357 |
| `badgeIndigo` | `#5560A8` | 5.79 | CHANGED from `#6366F1`. 51.4% 0.114 275 |
| `badgeSlate` | `#5F6B7A` | 5.43 | CHANGED from `#64748B`. 52.3% 0.028 254 |
| `brandMicrosoft` | `#0078D4` | 4.53 | Microsoft brand; do not tune. 56.8% 0.167 251 |
| `appIconStandard` | `#2563EB` | - | Unchanged; previews of existing icons. 54.6% 0.215 263 |
| `appIconMonochrome` | `#1E232D` | - | Unchanged; previews of existing icons. 25.6% 0.020 264 |
| `appIconFounders` | `#B0663F` | - | CHANGED from `#D97706`. Mid-point of the real founders icon gradient. 58.6% 0.109 47 |

The only badge below 4.5:1 are `badgeBlueLight` 3.89 and `badgeAmber` 4.39, both fine for 28 dp+ glyph icons (3:1). Do not put 12 sp text on them.

### 2.2 Earth (default)

Cream, sand, stone and bark with a terracotta-clay primary taken from the logo hue. Support colours: moss green success, ochre warning, crimson-brick error (hue 19, not the primary's hue 46, so the error is not mistaken for the accent). Calm and low-glare for a day-planning app. Dark is espresso, not grey.

**Earth (default) Light**

| Role | Hex | Notes |
|---|---|---|
| `background` | `#F6EFE6` | 95.5% 0.014 74. Page backdrop |
| `surface` | `#FFFBF6` | 99.0% 0.008 74. Cards, sheets |
| `foreground` | `#2B2118` | 25.7% 0.022 64. Primary text/icons |
| `mutedForeground` | `#6A5848` | 47.4% 0.034 63. Secondary text, inactive icons |
| `border` | `#E6DACB` | 89.4% 0.024 74. Decorative hairline (exempt 1.4.11) |
| `borderStrong` | `#8A7766` | 58.2% 0.035 64. Input/control outline, focus-adjacent boundaries |
| `primary` | `#9E502B` | 52.0% 0.115 45. Accent text, links, icons, focus ring |
| `primaryFill` | `#9E502B` | 52.0% 0.115 45. Filled buttons, FAB, hero card, selected nav pill |
| `primaryForeground` | `#FFF8F0` | 98.2% 0.013 71. Label/icon on primaryFill |
| `primarySoft` | `#F5E0D2` | 92.0% 0.030 56. Selected/info tint |
| `primarySoftForeground` | `#6B3017` | 38.5% 0.092 42. Text on primarySoft |
| `success` | `#3C7145` | 49.9% 0.090 148. Success text/icon/dot |
| `warning` | `#87570A` | 49.8% 0.104 71. Warning text/icon/dot |
| `warningSoft` | `#F7E8C2` | 93.3% 0.052 89. Warning tint (text on it: warning) |
| `error` | `#A12E3A` | 48.0% 0.150 19. Error text/icon/destructive fill |
| `errorForeground` | `#FFF8F0` | 98.2% 0.013 71. Label on error fill |
| `heroButton` | `#FFFBF6` | 99.0% 0.008 74. Home hero card button fill |
| `heroButtonForeground` | `#8F4222` | 47.3% 0.114 42. Label on heroButton |
| `navSurface` | `#FFFBF6` | 99.0% 0.008 74. NEW. Floating nav pill fill, apply at alpha 0.92 over blur |
| `navShadow` | `#3A2514` | 28.6% 0.042 59. NEW. Nav pill shadow colour, alpha at call site |

**Earth (default) Dark**

| Role | Hex | Notes |
|---|---|---|
| `background` | `#1B1511` | 20.2% 0.013 56. Page backdrop |
| `surface` | `#261E18` | 24.2% 0.017 59. Cards, sheets |
| `foreground` | `#F4EBDF` | 94.4% 0.019 75. Primary text/icons |
| `mutedForeground` | `#B8A794` | 73.8% 0.033 70. Secondary text, inactive icons |
| `border` | `#3B3028` | 31.9% 0.021 58. Decorative hairline (exempt 1.4.11) |
| `borderStrong` | `#7D6C5C` | 54.3% 0.032 65. Input/control outline, focus-adjacent boundaries |
| `primary` | `#E39A74` | 75.0% 0.102 48. Accent text, links, icons, focus ring |
| `primaryFill` | `#E39A74` | 75.0% 0.102 48. Filled buttons, FAB, hero card, selected nav pill |
| `primaryForeground` | `#1B1511` | 20.2% 0.013 56. Label/icon on primaryFill |
| `primarySoft` | `#3D261A` | 29.4% 0.041 48. Selected/info tint |
| `primarySoftForeground` | `#F2BFA0` | 84.2% 0.072 53. Text on primarySoft |
| `success` | `#A3D19A` | 81.4% 0.090 140. Success text/icon/dot |
| `warning` | `#E8B64C` | 80.2% 0.134 83. Warning text/icon/dot |
| `warningSoft` | `#3A2E14` | 30.8% 0.044 85. Warning tint (text on it: warning) |
| `error` | `#EE8B96` | 74.5% 0.121 13. Error text/icon/destructive fill |
| `errorForeground` | `#2A140F` | 22.1% 0.038 34. Label on error fill |
| `heroButton` | `#261E18` | 24.2% 0.017 59. Home hero card button fill |
| `heroButtonForeground` | `#F2BFA0` | 84.2% 0.072 53. Label on heroButton |
| `navSurface` | `#2E251E` | 27.2% 0.019 60. NEW. Floating nav pill fill, apply at alpha 0.92 over blur |
| `navShadow` | `#000000` | 0.0% 0.000 0. NEW. Nav pill shadow colour, alpha at call site |

### 2.3 Forest

Pine green (hue 160) on moss-cream. Success is a yellow-green olive (hue 120) so it is 40 degrees from the accent; error is the same crimson-brick as Earth. Rationale: the most 'natural' alternate; reads as outdoors and trails.

**Forest Light**

| Role | Hex | Notes |
|---|---|---|
| `background` | `#F1F0E6` | 95.3% 0.013 102. Page backdrop |
| `surface` | `#FBFAF3` | 98.4% 0.009 100. Cards, sheets |
| `foreground` | `#1F2A22` | 27.2% 0.021 153. Primary text/icons |
| `mutedForeground` | `#566258` | 48.3% 0.022 150. Secondary text, inactive icons |
| `border` | `#DCDDCE` | 89.3% 0.020 110. Decorative hairline (exempt 1.4.11) |
| `borderStrong` | `#7C8878` | 61.2% 0.028 138. Input/control outline, focus-adjacent boundaries |
| `primary` | `#1F6B4F` | 47.4% 0.087 164. Accent text, links, icons, focus ring |
| `primaryFill` | `#1F6B4F` | 47.4% 0.087 164. Filled buttons, FAB, hero card, selected nav pill |
| `primaryForeground` | `#F8FBF4` | 98.4% 0.010 126. Label/icon on primaryFill |
| `primarySoft` | `#DCEBDD` | 92.5% 0.025 147. Selected/info tint |
| `primarySoftForeground` | `#16402F` | 33.6% 0.056 164. Text on primarySoft |
| `success` | `#5B6B12` | 49.7% 0.110 120. Success text/icon/dot |
| `warning` | `#8A5A0A` | 50.8% 0.105 72. Warning text/icon/dot |
| `warningSoft` | `#F5E8C1` | 93.2% 0.053 92. Warning tint (text on it: warning) |
| `error` | `#A12E3A` | 48.0% 0.150 19. Error text/icon/destructive fill |
| `errorForeground` | `#FFF8F0` | 98.2% 0.013 71. Label on error fill |
| `heroButton` | `#FBFAF3` | 98.4% 0.009 100. Home hero card button fill |
| `heroButtonForeground` | `#1A5B42` | 42.3% 0.078 164. Label on heroButton |
| `navSurface` | `#FBFAF3` | 98.4% 0.009 100. NEW. Floating nav pill fill, apply at alpha 0.92 over blur |
| `navShadow` | `#14241A` | 24.2% 0.029 156. NEW. Nav pill shadow colour, alpha at call site |

**Forest Dark**

| Role | Hex | Notes |
|---|---|---|
| `background` | `#111A15` | 20.7% 0.017 160. Page backdrop |
| `surface` | `#1A251E` | 25.1% 0.020 157. Cards, sheets |
| `foreground` | `#EBF0E4` | 94.8% 0.017 125. Primary text/icons |
| `mutedForeground` | `#A5B3A5` | 75.2% 0.025 145. Secondary text, inactive icons |
| `border` | `#2A382F` | 32.5% 0.024 157. Decorative hairline (exempt 1.4.11) |
| `borderStrong` | `#66796A` | 55.6% 0.032 151. Input/control outline, focus-adjacent boundaries |
| `primary` | `#6CC09D` | 74.5% 0.098 165. Accent text, links, icons, focus ring |
| `primaryFill` | `#6CC09D` | 74.5% 0.098 165. Filled buttons, FAB, hero card, selected nav pill |
| `primaryForeground` | `#111A15` | 20.7% 0.017 160. Label/icon on primaryFill |
| `primarySoft` | `#1E3A2C` | 32.1% 0.043 161. Selected/info tint |
| `primarySoftForeground` | `#A6DFC4` | 85.7% 0.070 164. Text on primarySoft |
| `success` | `#B5D86A` | 83.3% 0.143 124. Success text/icon/dot |
| `warning` | `#E8B64C` | 80.2% 0.134 83. Warning text/icon/dot |
| `warningSoft` | `#3A3014` | 31.3% 0.045 90. Warning tint (text on it: warning) |
| `error` | `#EE8878` | 73.3% 0.128 30. Error text/icon/destructive fill |
| `errorForeground` | `#2A140F` | 22.1% 0.038 34. Label on error fill |
| `heroButton` | `#1A251E` | 25.1% 0.020 157. Home hero card button fill |
| `heroButtonForeground` | `#A6DFC4` | 85.7% 0.070 164. Label on heroButton |
| `navSurface` | `#223027` | 29.3% 0.025 156. NEW. Floating nav pill fill, apply at alpha 0.92 over blur |
| `navShadow` | `#000000` | 0.0% 0.000 0. NEW. Nav pill shadow colour, alpha at call site |

### 2.4 Coast

Sea-glass teal (hue 215) on warm sand. The cool accent on warm neutrals keeps it related to Earth. Success green (hue 150) is far from the teal; error is a coral-brick. Rationale: lighter and airier, good for users who find Earth too warm.

**Coast Light**

| Role | Hex | Notes |
|---|---|---|
| `background` | `#F3EFE6` | 95.3% 0.013 87. Page backdrop |
| `surface` | `#FDFBF6` | 98.8% 0.007 89. Cards, sheets |
| `foreground` | `#1B2A30` | 27.4% 0.023 225. Primary text/icons |
| `mutedForeground` | `#506069` | 47.9% 0.024 233. Secondary text, inactive icons |
| `border` | `#DDDFD8` | 90.0% 0.010 120. Decorative hairline (exempt 1.4.11) |
| `borderStrong` | `#788890` | 61.7% 0.022 229. Input/control outline, focus-adjacent boundaries |
| `primary` | `#1D6B7C` | 49.0% 0.077 216. Accent text, links, icons, focus ring |
| `primaryFill` | `#1D6B7C` | 49.0% 0.077 216. Filled buttons, FAB, hero card, selected nav pill |
| `primaryForeground` | `#F6FCFD` | 98.7% 0.006 209. Label/icon on primaryFill |
| `primarySoft` | `#D9EBEE` | 92.8% 0.020 209. Selected/info tint |
| `primarySoftForeground` | `#144552` | 36.4% 0.056 219. Text on primarySoft |
| `success` | `#2F7A44` | 51.8% 0.112 150. Success text/icon/dot |
| `warning` | `#86570A` | 49.7% 0.103 72. Warning text/icon/dot |
| `warningSoft` | `#F6E7C2` | 93.1% 0.051 89. Warning tint (text on it: warning) |
| `error` | `#B23C2C` | 52.3% 0.156 31. Error text/icon/destructive fill |
| `errorForeground` | `#FFF8F0` | 98.2% 0.013 71. Label on error fill |
| `heroButton` | `#FDFBF6` | 98.8% 0.007 89. Home hero card button fill |
| `heroButtonForeground` | `#185C6C` | 44.1% 0.070 217. Label on heroButton |
| `navSurface` | `#FDFBF6` | 98.8% 0.007 89. NEW. Floating nav pill fill, apply at alpha 0.92 over blur |
| `navShadow` | `#10262E` | 25.4% 0.032 224. NEW. Nav pill shadow colour, alpha at call site |

**Coast Dark**

| Role | Hex | Notes |
|---|---|---|
| `background` | `#101A1E` | 21.0% 0.017 225. Page backdrop |
| `surface` | `#18262B` | 25.8% 0.021 222. Cards, sheets |
| `foreground` | `#E8F0F1` | 94.9% 0.009 206. Primary text/icons |
| `mutedForeground` | `#A3B4B8` | 75.8% 0.020 213. Secondary text, inactive icons |
| `border` | `#273A41` | 33.5% 0.027 223. Decorative hairline (exempt 1.4.11) |
| `borderStrong` | `#617B83` | 56.5% 0.033 219. Input/control outline, focus-adjacent boundaries |
| `primary` | `#66C2D2` | 76.3% 0.090 210. Accent text, links, icons, focus ring |
| `primaryFill` | `#66C2D2` | 76.3% 0.090 210. Filled buttons, FAB, hero card, selected nav pill |
| `primaryForeground` | `#101A1E` | 21.0% 0.017 225. Label/icon on primaryFill |
| `primarySoft` | `#1B3B44` | 33.2% 0.041 218. Selected/info tint |
| `primarySoftForeground` | `#A5DBE5` | 85.7% 0.057 210. Text on primarySoft |
| `success` | `#7DD095` | 78.9% 0.117 152. Success text/icon/dot |
| `warning` | `#E8B64C` | 80.2% 0.134 83. Warning text/icon/dot |
| `warningSoft` | `#3A3014` | 31.3% 0.045 90. Warning tint (text on it: warning) |
| `error` | `#F08A76` | 73.8% 0.129 32. Error text/icon/destructive fill |
| `errorForeground` | `#2A140F` | 22.1% 0.038 34. Label on error fill |
| `heroButton` | `#18262B` | 25.8% 0.021 222. Home hero card button fill |
| `heroButtonForeground` | `#A5DBE5` | 85.7% 0.057 210. Label on heroButton |
| `navSurface` | `#203238` | 30.4% 0.026 221. NEW. Floating nav pill fill, apply at alpha 0.92 over blur |
| `navShadow` | `#000000` | 0.0% 0.000 0. NEW. Nav pill shadow colour, alpha at call site |

### 2.5 Dusk

Plum/mauve (hue 320) on warm grey. Warm-grey (not blue-grey) neutrals keep it in the family. Success is sage, error is a raspberry-brick. Rationale: the evening option; deep aubergine dark mode suits night use.

**Dusk Light**

| Role | Hex | Notes |
|---|---|---|
| `background` | `#F3EFEF` | 95.5% 0.004 17. Page backdrop |
| `surface` | `#FCFAFA` | 98.7% 0.002 17. Cards, sheets |
| `foreground` | `#2A2229` | 26.4% 0.017 330. Primary text/icons |
| `mutedForeground` | `#62575F` | 47.0% 0.019 335. Secondary text, inactive icons |
| `border` | `#E2DADC` | 89.5% 0.009 0. Decorative hairline (exempt 1.4.11) |
| `borderStrong` | `#857A82` | 59.2% 0.018 335. Input/control outline, focus-adjacent boundaries |
| `primary` | `#7B4A8C` | 49.3% 0.115 317. Accent text, links, icons, focus ring |
| `primaryFill` | `#7B4A8C` | 49.3% 0.115 317. Filled buttons, FAB, hero card, selected nav pill |
| `primaryForeground` | `#FCF8FD` | 98.4% 0.008 319. Label/icon on primaryFill |
| `primarySoft` | `#EBDDF0` | 91.4% 0.030 317. Selected/info tint |
| `primarySoftForeground` | `#4F2A5E` | 35.7% 0.096 315. Text on primarySoft |
| `success` | `#3A7040` | 49.5% 0.095 146. Success text/icon/dot |
| `warning` | `#85580A` | 49.8% 0.102 73. Warning text/icon/dot |
| `warningSoft` | `#F5E7C4` | 93.0% 0.048 89. Warning tint (text on it: warning) |
| `error` | `#B3303F` | 51.5% 0.167 19. Error text/icon/destructive fill |
| `errorForeground` | `#FFF8F8` | 98.5% 0.007 17. Label on error fill |
| `heroButton` | `#FCFAFA` | 98.7% 0.002 17. Home hero card button fill |
| `heroButtonForeground` | `#6C3D7C` | 44.4% 0.112 317. Label on heroButton |
| `navSurface` | `#FCFAFA` | 98.7% 0.002 17. NEW. Floating nav pill fill, apply at alpha 0.92 over blur |
| `navShadow` | `#24142B` | 22.4% 0.048 315. NEW. Nav pill shadow colour, alpha at call site |

**Dusk Dark**

| Role | Hex | Notes |
|---|---|---|
| `background` | `#19151B` | 20.3% 0.013 315. Page backdrop |
| `surface` | `#241E27` | 24.6% 0.019 314. Cards, sheets |
| `foreground` | `#F1EBF2` | 94.7% 0.011 321. Primary text/icons |
| `mutedForeground` | `#B5A9B8` | 75.0% 0.025 319. Secondary text, inactive icons |
| `border` | `#39303D` | 32.4% 0.026 315. Decorative hairline (exempt 1.4.11) |
| `borderStrong` | `#756A7A` | 54.0% 0.028 315. Input/control outline, focus-adjacent boundaries |
| `primary` | `#D0A0E0` | 77.2% 0.103 318. Accent text, links, icons, focus ring |
| `primaryFill` | `#D0A0E0` | 77.2% 0.103 318. Filled buttons, FAB, hero card, selected nav pill |
| `primaryForeground` | `#19151B` | 20.3% 0.013 315. Label/icon on primaryFill |
| `primarySoft` | `#3A2745` | 30.9% 0.058 312. Selected/info tint |
| `primarySoftForeground` | `#E4C6EE` | 86.4% 0.063 318. Text on primarySoft |
| `success` | `#9ED08A` | 80.5% 0.109 137. Success text/icon/dot |
| `warning` | `#E8B64C` | 80.2% 0.134 83. Warning text/icon/dot |
| `warningSoft` | `#3A3014` | 31.3% 0.045 90. Warning tint (text on it: warning) |
| `error` | `#F08A98` | 74.6% 0.125 12. Error text/icon/destructive fill |
| `errorForeground` | `#2A1015` | 21.5% 0.044 9. Label on error fill |
| `heroButton` | `#241E27` | 24.6% 0.019 314. Home hero card button fill |
| `heroButtonForeground` | `#E4C6EE` | 86.4% 0.063 318. Label on heroButton |
| `navSurface` | `#2D2531` | 27.9% 0.024 314. NEW. Floating nav pill fill, apply at alpha 0.92 over blur |
| `navShadow` | `#000000` | 0.0% 0.000 0. NEW. Nav pill shadow colour, alpha at call site |

## 3. Contrast (measured)

Thresholds: 4.5 text, 3.0 large text, icons, UI boundaries and focus ring. Every pair below passes in all four schemes, both modes, unless a row says otherwise. `-` = not applicable.

### Earth (default)

| Pair (fg on bg) | Use | Min | Light | Dark | Result |
|---|---|---|---|---|---|
| `foreground` / `background` | Body text on page | 4.5 | 13.80 | 15.32 | PASS |
| `foreground` / `surface` | Body text on card | 4.5 | 15.28 | 13.89 | PASS |
| `mutedForeground` / `background` | Secondary text on page | 4.5 | 5.93 | 7.74 | PASS |
| `mutedForeground` / `surface` | Secondary text on card | 4.5 | 6.57 | 7.02 | PASS |
| `foreground` / `primarySoft` | Text on selected tint | 4.5 | 12.36 | 11.94 | PASS |
| `mutedForeground` / `primarySoft` | Secondary text on selected tint | 4.5 | 5.31 | 6.03 | PASS |
| `primarySoftForeground` / `primarySoft` | Selected label | 4.5 | 8.00 | 8.54 | PASS |
| `primarySoftForeground` / `surface` | Selected label on card | 4.5 | 9.89 | 9.94 | PASS |
| `primaryForeground` / `primaryFill` | Filled button label; nav selected item; hero card text | 4.5 | 5.48 | 7.87 | PASS |
| `primary` / `surface` | Accent text/link on card; focus ring needs 3 | 4.5 | 5.61 | 7.13 | PASS |
| `primary` / `background` | Accent text/link on page; focus ring needs 3 | 4.5 | 5.06 | 7.87 | PASS |
| `success` / `surface` | Success text; as a dot/fill 3 | 4.5 | 5.60 | 9.48 | PASS |
| `success` / `background` | Success text on page | 4.5 | 5.06 | 10.45 | PASS |
| `warning` / `surface` | Warning text; as a dot/fill 3 | 4.5 | 6.00 | 8.76 | PASS |
| `warning` / `warningSoft` | Warning on its tint | 4.5 | 5.08 | 7.10 | PASS |
| `error` / `surface` | Error text; as a dot/fill 3 | 4.5 | 6.87 | 6.84 | PASS |
| `error` / `background` | Error text on page | 4.5 | 6.20 | 7.55 | PASS |
| `errorForeground` / `error` | Label on destructive fill | 4.5 | 6.72 | 7.27 | PASS |
| `heroButtonForeground` / `heroButton` | Home hero button label | 4.5 | 6.86 | 9.94 | PASS |
| `mutedForeground` / `navSurface` | Unselected nav item, opaque pill | 4.5 | 6.57 | 6.43 | PASS |
| `foreground` / `navSurface` | Nav label, opaque pill | 4.5 | 15.28 | 12.72 | PASS |
| `borderStrong` / `surface` | Input outline on card | 3 | 4.15 | 3.26 | PASS |
| `borderStrong` / `background` | Input outline on page | 3 | 3.75 | 3.59 | PASS |
| `primaryFill` / `surface` | Filled control boundary on card | 3 | 5.61 | 7.13 | PASS |
| `primaryFill` / `background` | Filled control boundary on page | 3 | 5.06 | 7.87 | PASS |
| `primaryFill` / `navSurface` | Selected pill inside nav pill | 3 | 5.61 | 6.53 | PASS |
| `border` / `surface` | Decorative hairline | - | 1.34 | 1.28 | n/a, exempt; never an input outline |

### Forest

| Pair (fg on bg) | Use | Min | Light | Dark | Result |
|---|---|---|---|---|---|
| `foreground` / `background` | Body text on page | 4.5 | 12.99 | 15.32 | PASS |
| `foreground` / `surface` | Body text on card | 4.5 | 14.21 | 13.65 | PASS |
| `mutedForeground` / `background` | Secondary text on page | 4.5 | 5.59 | 8.11 | PASS |
| `mutedForeground` / `surface` | Secondary text on card | 4.5 | 6.11 | 7.23 | PASS |
| `foreground` / `primarySoft` | Text on selected tint | 4.5 | 12.01 | 10.68 | PASS |
| `mutedForeground` / `primarySoft` | Secondary text on selected tint | 4.5 | 5.17 | 5.65 | PASS |
| `primarySoftForeground` / `primarySoft` | Selected label | 4.5 | 9.38 | 8.24 | PASS |
| `primarySoftForeground` / `surface` | Selected label on card | 4.5 | 11.10 | 10.53 | PASS |
| `primaryForeground` / `primaryFill` | Filled button label; nav selected item; hero card text | 4.5 | 6.14 | 8.17 | PASS |
| `primary` / `surface` | Accent text/link on card; focus ring needs 3 | 4.5 | 6.13 | 7.28 | PASS |
| `primary` / `background` | Accent text/link on page; focus ring needs 3 | 4.5 | 5.60 | 8.17 | PASS |
| `success` / `surface` | Success text; as a dot/fill 3 | 4.5 | 5.64 | 9.79 | PASS |
| `success` / `background` | Success text on page | 4.5 | 5.16 | 10.99 | PASS |
| `warning` / `surface` | Warning text; as a dot/fill 3 | 4.5 | 5.66 | 8.46 | PASS |
| `warning` / `warningSoft` | Warning on its tint | 4.5 | 4.85 | 6.96 | PASS |
| `error` / `surface` | Error text; as a dot/fill 3 | 4.5 | 6.76 | 6.35 | PASS |
| `error` / `background` | Error text on page | 4.5 | 6.18 | 7.13 | PASS |
| `errorForeground` / `error` | Label on destructive fill | 4.5 | 6.72 | 6.99 | PASS |
| `heroButtonForeground` / `heroButton` | Home hero button label | 4.5 | 7.66 | 10.53 | PASS |
| `mutedForeground` / `navSurface` | Unselected nav item, opaque pill | 4.5 | 6.11 | 6.31 | PASS |
| `foreground` / `navSurface` | Nav label, opaque pill | 4.5 | 14.21 | 11.92 | PASS |
| `borderStrong` / `surface` | Input outline on card | 3 | 3.55 | 3.40 | PASS |
| `borderStrong` / `background` | Input outline on page | 3 | 3.25 | 3.81 | PASS |
| `primaryFill` / `surface` | Filled control boundary on card | 3 | 6.13 | 7.28 | PASS |
| `primaryFill` / `background` | Filled control boundary on page | 3 | 5.60 | 8.17 | PASS |
| `primaryFill` / `navSurface` | Selected pill inside nav pill | 3 | 6.13 | 6.36 | PASS |
| `border` / `surface` | Decorative hairline | - | 1.31 | 1.28 | n/a, exempt; never an input outline |

### Coast

| Pair (fg on bg) | Use | Min | Light | Dark | Result |
|---|---|---|---|---|---|
| `foreground` / `background` | Body text on page | 4.5 | 12.88 | 15.28 | PASS |
| `foreground` / `surface` | Body text on card | 4.5 | 14.30 | 13.45 | PASS |
| `mutedForeground` / `background` | Secondary text on page | 4.5 | 5.69 | 8.23 | PASS |
| `mutedForeground` / `surface` | Secondary text on card | 4.5 | 6.31 | 7.24 | PASS |
| `foreground` / `primarySoft` | Text on selected tint | 4.5 | 12.02 | 10.35 | PASS |
| `mutedForeground` / `primarySoft` | Secondary text on selected tint | 4.5 | 5.30 | 5.57 | PASS |
| `primarySoftForeground` / `primarySoft` | Selected label | 4.5 | 8.52 | 7.90 | PASS |
| `primarySoftForeground` / `surface` | Selected label on card | 4.5 | 10.14 | 10.26 | PASS |
| `primaryForeground` / `primaryFill` | Filled button label; nav selected item; hero card text | 4.5 | 5.88 | 8.59 | PASS |
| `primary` / `surface` | Accent text/link on card; focus ring needs 3 | 4.5 | 5.89 | 7.56 | PASS |
| `primary` / `background` | Accent text/link on page; focus ring needs 3 | 4.5 | 5.31 | 8.59 | PASS |
| `success` / `surface` | Success text; as a dot/fill 3 | 4.5 | 5.09 | 8.39 | PASS |
| `success` / `background` | Success text on page | 4.5 | 4.59 | 9.53 | PASS |
| `warning` / `surface` | Warning text; as a dot/fill 3 | 4.5 | 6.01 | 8.31 | PASS |
| `warning` / `warningSoft` | Warning on its tint | 4.5 | 5.07 | 6.96 | PASS |
| `error` / `surface` | Error text; as a dot/fill 3 | 4.5 | 5.68 | 6.37 | PASS |
| `error` / `background` | Error text on page | 4.5 | 5.12 | 7.24 | PASS |
| `errorForeground` / `error` | Label on destructive fill | 4.5 | 5.58 | 7.14 | PASS |
| `heroButtonForeground` / `heroButton` | Home hero button label | 4.5 | 7.29 | 10.26 | PASS |
| `mutedForeground` / `navSurface` | Unselected nav item, opaque pill | 4.5 | 6.31 | 6.21 | PASS |
| `foreground` / `navSurface` | Nav label, opaque pill | 4.5 | 14.30 | 11.54 | PASS |
| `borderStrong` / `surface` | Input outline on card | 3 | 3.55 | 3.46 | PASS |
| `borderStrong` / `background` | Input outline on page | 3 | 3.20 | 3.93 | PASS |
| `primaryFill` / `surface` | Filled control boundary on card | 3 | 5.89 | 7.56 | PASS |
| `primaryFill` / `background` | Filled control boundary on page | 3 | 5.31 | 8.59 | PASS |
| `primaryFill` / `navSurface` | Selected pill inside nav pill | 3 | 5.89 | 6.48 | PASS |
| `border` / `surface` | Decorative hairline | - | 1.30 | 1.31 | n/a, exempt; never an input outline |

### Dusk

| Pair (fg on bg) | Use | Min | Light | Dark | Result |
|---|---|---|---|---|---|
| `foreground` / `background` | Body text on page | 4.5 | 13.54 | 15.38 | PASS |
| `foreground` / `surface` | Body text on card | 4.5 | 14.86 | 13.88 | PASS |
| `mutedForeground` / `background` | Secondary text on page | 4.5 | 6.04 | 8.01 | PASS |
| `mutedForeground` / `surface` | Secondary text on card | 4.5 | 6.63 | 7.23 | PASS |
| `foreground` / `primarySoft` | Text on selected tint | 4.5 | 11.87 | 11.51 | PASS |
| `mutedForeground` / `primarySoft` | Secondary text on selected tint | 4.5 | 5.29 | 6.00 | PASS |
| `primarySoftForeground` / `primarySoft` | Selected label | 4.5 | 8.84 | 8.75 | PASS |
| `primarySoftForeground` / `surface` | Selected label on card | 4.5 | 11.06 | 10.55 | PASS |
| `primaryForeground` / `primaryFill` | Filled button label; nav selected item; hero card text | 4.5 | 6.24 | 8.40 | PASS |
| `primary` / `surface` | Accent text/link on card; focus ring needs 3 | 4.5 | 6.31 | 7.59 | PASS |
| `primary` / `background` | Accent text/link on page; focus ring needs 3 | 4.5 | 5.75 | 8.40 | PASS |
| `success` / `surface` | Success text; as a dot/fill 3 | 4.5 | 5.65 | 9.18 | PASS |
| `success` / `background` | Success text on page | 4.5 | 5.15 | 10.17 | PASS |
| `warning` / `surface` | Warning text; as a dot/fill 3 | 4.5 | 5.94 | 8.70 | PASS |
| `warning` / `warningSoft` | Warning on its tint | 4.5 | 5.04 | 6.96 | PASS |
| `error` / `surface` | Error text; as a dot/fill 3 | 4.5 | 5.92 | 6.82 | PASS |
| `error` / `background` | Error text on page | 4.5 | 5.39 | 7.55 | PASS |
| `errorForeground` / `error` | Label on destructive fill | 4.5 | 5.87 | 7.43 | PASS |
| `heroButtonForeground` / `heroButton` | Home hero button label | 4.5 | 7.78 | 10.55 | PASS |
| `mutedForeground` / `navSurface` | Unselected nav item, opaque pill | 4.5 | 6.63 | 6.57 | PASS |
| `foreground` / `navSurface` | Nav label, opaque pill | 4.5 | 14.86 | 12.60 | PASS |
| `borderStrong` / `surface` | Input outline on card | 3 | 3.96 | 3.18 | PASS |
| `borderStrong` / `background` | Input outline on page | 3 | 3.61 | 3.52 | PASS |
| `primaryFill` / `surface` | Filled control boundary on card | 3 | 6.31 | 7.59 | PASS |
| `primaryFill` / `background` | Filled control boundary on page | 3 | 5.75 | 8.40 | PASS |
| `primaryFill` / `navSurface` | Selected pill inside nav pill | 3 | 6.31 | 6.89 | PASS |
| `border` / `surface` | Decorative hairline | - | 1.32 | 1.29 | n/a, exempt; never an input outline |

Failures found and fixed while building (none remain):
- Dark `primaryFill` as a dark accent with a cream label measured 2.2 to 2.9:1 against dark `surface`/`navSurface` (fails the 3:1 boundary for a filled control and for the selected nav pill). Fixed by the dark fill model in CONFLICT 1: fill = light accent, label = dark ink (all pairs above).
- Earth primary `#A24D2A` and error `#B03A2E` were only 11 degrees apart in hue (and 0.004 OKLab apart under deuteranopia). Primary moved to `#9E502B` (hue 46, still the logo hue) and light error to `#A12E3A` (hue 19).
- Dark `navSurface` at alpha 0.88 over a white backdrop dropped `mutedForeground` to 4.2:1. Fixed by requiring alpha >= 0.92 (3.2).

### 3.1 Status colours as fills

`success`/`warning`/`error` are used as text, icons and 8 to 10 dp dots. All are >= 4.5 on `surface`/`background` (table above), so dots pass the 3:1 UI rule. For a status as a **filled chip with a label inside**, only `error` has a defined pair (`errorForeground`). For success/warning chips use the tint model instead: `warningSoft` fill with `warning` text (passes), and for success a `primarySoft`-style tint is not defined, so use the dot plus `foreground` text. Do not put `onAccent` text on `success` or `warning`.

### 3.2 Floating nav pill (translucent), worst case

Measured with `navSurface` at alpha 0.92 composited over pure black and pure white, the two extremes any content can produce behind a blur. Unselected = `mutedForeground`; selected pill = `primaryFill` on the composited surface.

| Scheme | Mode | Unselected, worst | Selected pill vs surface, worst | Result |
|---|---|---|---|---|
| Earth | Light | 5.50 (need 4.5) | 4.69 (need 3) | PASS |
| Earth | Dark | 5.05 (need 4.5) | 5.13 (need 3) | PASS |
| Forest | Light | 5.11 (need 4.5) | 5.13 (need 3) | PASS |
| Forest | Dark | 4.90 (need 4.5) | 4.93 (need 3) | PASS |
| Coast | Light | 5.28 (need 4.5) | 4.93 (need 3) | PASS |
| Coast | Dark | 4.87 (need 4.5) | 5.08 (need 3) | PASS |
| Dusk | Light | 5.54 (need 4.5) | 5.28 (need 3) | PASS |
| Dusk | Dark | 5.16 (need 4.5) | 5.41 (need 3) | PASS |

Rule: `navSurface` alpha must be >= 0.92. With Reduce Transparency on, use alpha 1.0 (all pairs in the main tables then apply).

### 3.3 Calendar event colours (`colorValue` from providers)

Event colours are user/provider data, arbitrary hex, and not theme roles. Rules that make them readable on every surface in all 8 modes:
1. **Never use an event colour as text or as the only carrier of meaning.** Titles, times and locations always use `foreground`/`mutedForeground`; the colour is a dot, a 4 dp leading bar, or a tint.
2. **Dot/bar:** draw with a 1 dp `borderStrong` ring (>= 3:1 on `surface` and `background`, table above), so a pale or near-black event colour is still a perceivable boundary. This replaces needing the colour itself to reach 3:1.
3. **Tint:** event tint fill is the event colour at alpha <= 0.12 over `surface`. Worst case measured across the eight RGB cube corners (black, white, pure primaries/secondaries), the lowest ratios are below.
4. **Solid event fill with a label** (for example a week-view block): pick the label as `onAccent` (white) or `scrim` (black) by whichever has the higher ratio against the event colour. Mathematically this is always >= 4.58:1 for any colour, so it needs no per-scheme check.

| Scheme | Mode | `foreground` on 12% tint, worst | `mutedForeground` on 12% tint, worst |
|---|---|---|---|
| Earth | Light | 11.63 | 5.00 |
| Earth | Dark | 9.60 | 4.85 |
| Forest | Light | 10.82 | 4.65 |
| Forest | Dark | 9.43 | 4.99 |
| Coast | Light | 10.89 | 4.81 |
| Coast | Dark | 9.25 | 4.98 |
| Dusk | Light | 11.31 | 5.05 |
| Dusk | Dark | 9.59 | 5.00 |

All >= 4.5 (PASS). At alpha 0.16 `mutedForeground` fell to 4.2 to 4.5 in several schemes, hence the 0.12 cap.

## 4. Colour-vision deficiency

Method: simulated deuteranopia and protanopia (Machado 2009, severity 1.0) on the four semantic colours used as text/icons (`primary`, `success`, `warning`, `error`), then measured the OKLab distance dE between each pair. About 0.04 is the working floor for separable text/icon colours; below ~0.025 two colours are effectively one. The smallest pair per simulation is shown.

| Scheme | Mode | Deuteranopia worst pair (dE) | Protanopia worst pair (dE) | Verdict |
|---|---|---|---|---|
| Earth | Light | 0.021 (error / success) | 0.025 (primary / warning) | Marginal: needs icon + label |
| Earth | Dark | 0.044 (error / primary) | 0.062 (error / primary) | Separable |
| Forest | Light | 0.020 (success / warning) | 0.024 (success / warning) | Weak: relies on icon + label |
| Forest | Dark | 0.035 (success / warning) | 0.070 (success / warning) | Marginal: needs icon + label |
| Coast | Light | 0.033 (error / warning) | 0.040 (error / warning) | Marginal: needs icon + label |
| Coast | Dark | 0.052 (error / success) | 0.082 (success / warning) | Separable |
| Dusk | Light | 0.039 (error / warning) | 0.058 (success / warning) | Marginal: needs icon + label |
| Dusk | Dark | 0.065 (error / success) | 0.072 (success / warning) | Separable |

Reading it:
- **Coast and Dusk** (cool or violet accent, green/red support colours) are the most CVD-robust: the accent separates from every status colour and only the status trio is close.
- **Earth and Forest** (warm accent or green accent beside olive/ochre/brick) collapse toward one yellow-brown under deuteranopia/protanopia. Hue alone does not separate success, warning and error in these two. They are acceptable because the spec rule already forbids colour-only meaning: every status has an icon (check, triangle, octagon) and a text label. Marked "needs icon + label" in the table.
- **Primary stays distinguishable from error in every scheme and mode**: the primary/error pair measures dE >= 0.044 under both simulations (Earth 0.046 light / 0.044 dark, Forest 0.047 / 0.055, Coast 0.121 / 0.130, Dusk 0.125 / 0.101). The weak pairs above are among success, warning and error, or warning against primary in Earth Light (0.025).
- If Marcus wants Earth to pass hue-only, the lever is a cooler success (teal-green); this costs the "moss" feel. See Open question 3.
- Selected state in nav and lists is never colour-only: `primaryFill` pill plus filled icon variant plus label weight.

## 5. States

Derive from roles; no new literals. Same rules as `theme/tokens.md`, restated for the dark model.

| State | Light | Dark |
|---|---|---|
| Hover / pressed (filled) | `primaryFill` with `scrim` overlay at 0.10 (darkens; label ratio rises, min 6.4) | `primaryFill` with `onAccent` overlay at 0.12 (lightens; dark-ink label ratio rises, min 8.7). Do not use `scrim` in dark: it lowers the ratio to 6.4 |
| Pressed (row) | `primarySoft` at alpha 0.3 | same |
| Selected (list, chip) | `primarySoft` fill, `primarySoftForeground` content (>= 7.9), optional 1 dp `primary` border | same |
| Selected (nav) | `primaryFill` pill, `primaryForeground` icon and label | same |
| Focus ring | 2 dp `primary`, 2 dp offset gap of `surface` so it does not merge with a `primaryFill` control; >= 3 vs `surface`/`background` | same |
| Disabled | same role at alpha 0.4; exempt from contrast; add non-colour cue | same |
| Error field | outline `error` + message in `error` + icon | same |
| Hero ETA chip (on the hero card) | fill `scrim` at alpha 0.20, text `primaryForeground` (the v2 Figma variable `color/alpha/scrim-20`). Replaces `color/alpha/on-fill-20` (`#FFF8F033`, cream overlay), which measured 3.70 Earth, 3.99 Forest, 3.87 Coast and 4.01 Dusk in light against the 4.5 minimum. Measured with `scrim` 0.20: light 7.52 Earth, 8.27 Forest, 7.99 Coast, 8.37 Dusk; dark 5.15 to 5.57 (a11y audit, `docs/design/v2/a11y.md` VETO-3). No new `AppPalette` role | same |

## 6. Figma and code mapping

### 6.1 Figma variables (proposal for `canvas-designer`)

- One collection **`Theme`** with **eight modes**: `Earth / Light`, `Earth / Dark`, `Forest / Light`, `Forest / Dark`, `Coast / Light`, `Coast / Dark`, `Dusk / Light`, `Dusk / Dark`. Default mode on every frame = `Earth / Light`; mode-switch a frame to preview others.
- If eight modes is awkward for the plan's mode limit, use two collections: **`Theme`** with modes `Earth`, `Forest`, `Coast`, `Dusk` (the scheme) and **`Appearance`** with modes `Light`, `Dark`, with each variable aliasing a `Palette` primitive. Primitives collection **`Palette`** (hue-named, no roles) holds raw hex; `Theme` variables are aliases. Frames set both modes.
- Variables are shared by all frames; nothing is hard-coded in frames. Shared roles (`onAccent`, badges, brands, app icons, `scrim`, `shadow`) have the same value in every mode.

| Figma variable | `AppPalette` field |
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
| `color/nav/surface` (NEW) | `navSurface` |
| `color/nav/shadow` (NEW) | `navShadow` |
| `color/scrim`, `color/shadow` | `scrim`, `shadow` |
| `color/badge/<hue>` | `badge<Hue>` |
| `color/brand/microsoft` | `brandMicrosoft` |
| `color/app-icon/<name>` | `appIcon<Name>` |

FIGMA CHANGE (for `canvas-designer`): create the collection(s) above with the values in section 2; add the two NEW nav variables; build the nav pill and selected item from `color/nav/surface`, `color/accent/fill`, `color/accent/on-fill`, `color/text/muted`, `color/nav/shadow`.

### 6.2 Code (for the builder; not edited here)

- Add `enum AppThemeId { earth, forest, coast, dusk }` (persisted in app settings; default `earth`).
- Eight constant `AppPalette` instances, named `AppPalette.earthLight`, `earthDark`, `forestLight`, `forestDark`, `coastLight`, `coastDark`, `duskLight`, `duskDark`, each built from the tables in section 2 plus the shared roles in 2.1. Add `navSurface` and `navShadow` fields to `AppPalette` (`copyWith`, `lerp`).
- `AppTheme.light/dark` become `AppTheme.build(AppThemeId id, Brightness b)` that picks the palette and feeds `ColorScheme` exactly as in `theme/tokens.md` section 7: `primaryFill` -> `ColorScheme.primary`, `primaryForeground` -> `onPrimary`. Mapping is unchanged; only values differ.
- The appearance picker shows each scheme as a swatch strip of `background`, `surface`, `primaryFill`, `success`, `warning`, `error` (light or dark per current brightness).

## CONFLICT items for the PM

1. **CONFLICT with `docs/design/theme/tokens.md` (dark `primaryFill`/`primaryForeground`).** Current dark: `primaryFill #2563EB` with white label; `theme/tokens.md` states `onAccent` is equivalent to `primaryForeground` on fills. New dark: `primaryFill` equals the light accent (for example Earth `#E39A74`) with a dark-ink `primaryForeground` (the scheme's dark `background`). Reason: the dark deep-accent model fails the 3:1 filled-control and selected-pill boundary on dark surfaces in all four schemes. Consequence: call sites that use `onAccent` on a `primaryFill` must use `primaryForeground`; the Home hero card on dark becomes a light-peach card with dark text (a visible change). Alternative (PRODUCT DECISION): keep a deep dark fill with cream label and accept that the selected nav pill is identified by its label/icon rather than its fill (WCAG-compliant only if the icon/label meets 3:1, which they do at ~7:1). Recommendation: the new model.
2. **CONFLICT: badges and `appIconFounders` values change** from `theme/tokens.md` (retuned to the earth family; every ratio still >= 3). If badge hues are brand-critical, keep the old values; they also pass.
3. **Hero card text alpha** residual from `theme/tokens.md` still applies; not re-measured here.

## Open questions for Marcus

1. **PRODUCT DECISION:** dark filled accent model (CONFLICT 1): light accent with dark label (recommended) or deep accent with cream label.
2. **PRODUCT DECISION:** are the retuned badge hues (and a terracotta `appIconFounders`) approved, or keep the old vivid set?
3. **PRODUCT DECISION:** Earth/Forest success, warning and error are only separable by icon and label for deuteranopia/protanopia. Accept (every status already has an icon and a label), or cool Earth's success toward teal-green?
4. Should Dusk and Coast get their own hero-card gradients, or is the flat `primaryFill` (current) enough? Not specified here.
5. Is Settings > Appearance expected to also follow system light/dark per scheme (yes, assumed: scheme and brightness are independent choices)?
