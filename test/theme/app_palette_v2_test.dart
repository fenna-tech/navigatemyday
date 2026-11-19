import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';

// Expected values transcribed from docs/design/redesign/tokens.md section 2.
const _shared = <String, int>{
  'onAccent': 0xFFFFFFFF,
  'scrim': 0xFF000000,
  'shadow': 0xFF000000,
  'badgeBlueLight': 0xFF4A86B8,
  'badgeCyan': 0xFF1F7F8C,
  'badgePurple': 0xFF7E5AA8,
  'brandMicrosoft': 0xFF0078D4,
  'appIconStandard': 0xFF2563EB,
  'appIconMonochrome': 0xFF1E232D,
  'appIconFounders': 0xFFB0663F,
};

// Badge fills differ by mode (tokens.md section 2.1): light unchanged, dark
// lifted to a shared relative luminance of about 0.20.
const _badgesLight = <String, int>{
  'badgeBlue': 0xFF2E6F9E,
  'badgeGreen': 0xFF3F7F4F,
  'badgeAmber': 0xFFB3650F,
  'badgeRed': 0xFFC0453A,
  'badgePink': 0xFFB8507A,
  'badgeIndigo': 0xFF5560A8,
  'badgeSlate': 0xFF5F6B7A,
};

const _badgesDark = <String, int>{
  'badgeBlue': 0xFF4182B2,
  'badgeGreen': 0xFF498958,
  'badgeAmber': 0xFFB76815,
  'badgeRed': 0xFFD05347,
  'badgePink': 0xFFC15982,
  'badgeIndigo': 0xFF6A77C1,
  'badgeSlate': 0xFF707D8C,
};

const _earthLight = <String, int>{
  'background': 0xFFF6EFE6,
  'surface': 0xFFFFFBF6,
  'foreground': 0xFF2B2118,
  'mutedForeground': 0xFF6A5848,
  'border': 0xFFE6DACB,
  'borderStrong': 0xFF8A7766,
  'primary': 0xFF9E502B,
  'primaryFill': 0xFF9E502B,
  'primaryForeground': 0xFFFFF8F0,
  'primarySoft': 0xFFF5E0D2,
  'primarySoftForeground': 0xFF6B3017,
  'success': 0xFF3C7145,
  'warning': 0xFF87570A,
  'warningSoft': 0xFFF7E8C2,
  'error': 0xFFA12E3A,
  'errorForeground': 0xFFFFF8F0,
  'heroButton': 0xFFFFFBF6,
  'heroButtonForeground': 0xFF8F4222,
  'navSurface': 0xFFFFFBF6,
  'navShadow': 0xFF3A2514,
};

const _earthDark = <String, int>{
  'background': 0xFF1B1511,
  'surface': 0xFF261E18,
  'foreground': 0xFFF4EBDF,
  'mutedForeground': 0xFFB8A794,
  'border': 0xFF3B3028,
  'borderStrong': 0xFF7D6C5C,
  'primary': 0xFFE39A74,
  'primaryFill': 0xFFE39A74,
  'primaryForeground': 0xFF1B1511,
  'primarySoft': 0xFF3D261A,
  'primarySoftForeground': 0xFFF2BFA0,
  'success': 0xFFA3D19A,
  'warning': 0xFFE8B64C,
  'warningSoft': 0xFF3A2E14,
  'error': 0xFFEE8B96,
  'errorForeground': 0xFF2A140F,
  'heroButton': 0xFF261E18,
  'heroButtonForeground': 0xFFF2BFA0,
  'navSurface': 0xFF2E251E,
  'navShadow': 0xFF000000,
};

const _forestLight = <String, int>{
  'background': 0xFFF1F0E6,
  'surface': 0xFFFBFAF3,
  'foreground': 0xFF1F2A22,
  'mutedForeground': 0xFF566258,
  'border': 0xFFDCDDCE,
  'borderStrong': 0xFF7C8878,
  'primary': 0xFF1F6B4F,
  'primaryFill': 0xFF1F6B4F,
  'primaryForeground': 0xFFF8FBF4,
  'primarySoft': 0xFFDCEBDD,
  'primarySoftForeground': 0xFF16402F,
  'success': 0xFF5B6B12,
  'warning': 0xFF8A5A0A,
  'warningSoft': 0xFFF5E8C1,
  'error': 0xFFA12E3A,
  'errorForeground': 0xFFFFF8F0,
  'heroButton': 0xFFFBFAF3,
  'heroButtonForeground': 0xFF1A5B42,
  'navSurface': 0xFFFBFAF3,
  'navShadow': 0xFF14241A,
};

const _forestDark = <String, int>{
  'background': 0xFF111A15,
  'surface': 0xFF1A251E,
  'foreground': 0xFFEBF0E4,
  'mutedForeground': 0xFFA5B3A5,
  'border': 0xFF2A382F,
  'borderStrong': 0xFF66796A,
  'primary': 0xFF6CC09D,
  'primaryFill': 0xFF6CC09D,
  'primaryForeground': 0xFF111A15,
  'primarySoft': 0xFF1E3A2C,
  'primarySoftForeground': 0xFFA6DFC4,
  'success': 0xFFB5D86A,
  'warning': 0xFFE8B64C,
  'warningSoft': 0xFF3A3014,
  'error': 0xFFEE8878,
  'errorForeground': 0xFF2A140F,
  'heroButton': 0xFF1A251E,
  'heroButtonForeground': 0xFFA6DFC4,
  'navSurface': 0xFF223027,
  'navShadow': 0xFF000000,
};

const _coastLight = <String, int>{
  'background': 0xFFF3EFE6,
  'surface': 0xFFFDFBF6,
  'foreground': 0xFF1B2A30,
  'mutedForeground': 0xFF506069,
  'border': 0xFFDDDFD8,
  'borderStrong': 0xFF788890,
  'primary': 0xFF1D6B7C,
  'primaryFill': 0xFF1D6B7C,
  'primaryForeground': 0xFFF6FCFD,
  'primarySoft': 0xFFD9EBEE,
  'primarySoftForeground': 0xFF144552,
  'success': 0xFF2F7A44,
  'warning': 0xFF86570A,
  'warningSoft': 0xFFF6E7C2,
  'error': 0xFFB23C2C,
  'errorForeground': 0xFFFFF8F0,
  'heroButton': 0xFFFDFBF6,
  'heroButtonForeground': 0xFF185C6C,
  'navSurface': 0xFFFDFBF6,
  'navShadow': 0xFF10262E,
};

const _coastDark = <String, int>{
  'background': 0xFF101A1E,
  'surface': 0xFF18262B,
  'foreground': 0xFFE8F0F1,
  'mutedForeground': 0xFFA3B4B8,
  'border': 0xFF273A41,
  'borderStrong': 0xFF617B83,
  'primary': 0xFF66C2D2,
  'primaryFill': 0xFF66C2D2,
  'primaryForeground': 0xFF101A1E,
  'primarySoft': 0xFF1B3B44,
  'primarySoftForeground': 0xFFA5DBE5,
  'success': 0xFF7DD095,
  'warning': 0xFFE8B64C,
  'warningSoft': 0xFF3A3014,
  'error': 0xFFF08A76,
  'errorForeground': 0xFF2A140F,
  'heroButton': 0xFF18262B,
  'heroButtonForeground': 0xFFA5DBE5,
  'navSurface': 0xFF203238,
  'navShadow': 0xFF000000,
};

const _duskLight = <String, int>{
  'background': 0xFFF3EFEF,
  'surface': 0xFFFCFAFA,
  'foreground': 0xFF2A2229,
  'mutedForeground': 0xFF62575F,
  'border': 0xFFE2DADC,
  'borderStrong': 0xFF857A82,
  'primary': 0xFF7B4A8C,
  'primaryFill': 0xFF7B4A8C,
  'primaryForeground': 0xFFFCF8FD,
  'primarySoft': 0xFFEBDDF0,
  'primarySoftForeground': 0xFF4F2A5E,
  'success': 0xFF3A7040,
  'warning': 0xFF85580A,
  'warningSoft': 0xFFF5E7C4,
  'error': 0xFFB3303F,
  'errorForeground': 0xFFFFF8F8,
  'heroButton': 0xFFFCFAFA,
  'heroButtonForeground': 0xFF6C3D7C,
  'navSurface': 0xFFFCFAFA,
  'navShadow': 0xFF24142B,
};

const _duskDark = <String, int>{
  'background': 0xFF19151B,
  'surface': 0xFF241E27,
  'foreground': 0xFFF1EBF2,
  'mutedForeground': 0xFFB5A9B8,
  'border': 0xFF39303D,
  'borderStrong': 0xFF756A7A,
  'primary': 0xFFD0A0E0,
  'primaryFill': 0xFFD0A0E0,
  'primaryForeground': 0xFF19151B,
  'primarySoft': 0xFF3A2745,
  'primarySoftForeground': 0xFFE4C6EE,
  'success': 0xFF9ED08A,
  'warning': 0xFFE8B64C,
  'warningSoft': 0xFF3A3014,
  'error': 0xFFF08A98,
  'errorForeground': 0xFF2A1015,
  'heroButton': 0xFF241E27,
  'heroButtonForeground': 0xFFE4C6EE,
  'navSurface': 0xFF2D2531,
  'navShadow': 0xFF000000,
};
final _roles = <String, Color Function(AppPalette)>{
  'background': (p) => p.background,
  'surface': (p) => p.surface,
  'foreground': (p) => p.foreground,
  'mutedForeground': (p) => p.mutedForeground,
  'border': (p) => p.border,
  'borderStrong': (p) => p.borderStrong,
  'primary': (p) => p.primary,
  'primaryFill': (p) => p.primaryFill,
  'primaryForeground': (p) => p.primaryForeground,
  'primarySoft': (p) => p.primarySoft,
  'primarySoftForeground': (p) => p.primarySoftForeground,
  'success': (p) => p.success,
  'warning': (p) => p.warning,
  'warningSoft': (p) => p.warningSoft,
  'error': (p) => p.error,
  'errorForeground': (p) => p.errorForeground,
  'heroButton': (p) => p.heroButton,
  'heroButtonForeground': (p) => p.heroButtonForeground,
  'navSurface': (p) => p.navSurface,
  'navShadow': (p) => p.navShadow,
  'onAccent': (p) => p.onAccent,
  'scrim': (p) => p.scrim,
  'shadow': (p) => p.shadow,
  'badgeBlue': (p) => p.badgeBlue,
  'badgeBlueLight': (p) => p.badgeBlueLight,
  'badgeGreen': (p) => p.badgeGreen,
  'badgeAmber': (p) => p.badgeAmber,
  'badgeCyan': (p) => p.badgeCyan,
  'badgePurple': (p) => p.badgePurple,
  'badgeRed': (p) => p.badgeRed,
  'badgePink': (p) => p.badgePink,
  'badgeIndigo': (p) => p.badgeIndigo,
  'badgeSlate': (p) => p.badgeSlate,
  'brandMicrosoft': (p) => p.brandMicrosoft,
  'appIconStandard': (p) => p.appIconStandard,
  'appIconMonochrome': (p) => p.appIconMonochrome,
  'appIconFounders': (p) => p.appIconFounders,
};

class _Variant {
  const _Variant(this.label, this.scheme, this.brightness, this.expected);
  final String label;
  final AppColorScheme scheme;
  final Brightness brightness;
  final Map<String, int> expected;
  AppPalette get palette => AppPalette.of(scheme, brightness);
}

const _variants = <_Variant>[
  _Variant('earth light', AppColorScheme.earth, Brightness.light, _earthLight),
  _Variant('earth dark', AppColorScheme.earth, Brightness.dark, _earthDark),
  _Variant(
    'forest light',
    AppColorScheme.forest,
    Brightness.light,
    _forestLight,
  ),
  _Variant('forest dark', AppColorScheme.forest, Brightness.dark, _forestDark),
  _Variant('coast light', AppColorScheme.coast, Brightness.light, _coastLight),
  _Variant('coast dark', AppColorScheme.coast, Brightness.dark, _coastDark),
  _Variant('dusk light', AppColorScheme.dusk, Brightness.light, _duskLight),
  _Variant('dusk dark', AppColorScheme.dusk, Brightness.dark, _duskDark),
];

/// WCAG 2.2 relative luminance.
double _luminance(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

/// [fg] (with its alpha) composited over opaque [bg].
Color _over(Color fg, Color bg) => Color.alphaBlend(fg, bg);

// tokens.md section 3 tables: (foreground role, background role, minimum).
const _pairs = <(String, String, double)>[
  ('foreground', 'background', 4.5),
  ('foreground', 'surface', 4.5),
  ('mutedForeground', 'background', 4.5),
  ('mutedForeground', 'surface', 4.5),
  ('foreground', 'primarySoft', 4.5),
  ('mutedForeground', 'primarySoft', 4.5),
  ('primarySoftForeground', 'primarySoft', 4.5),
  ('primarySoftForeground', 'surface', 4.5),
  ('primaryForeground', 'primaryFill', 4.5),
  ('primary', 'surface', 4.5),
  ('primary', 'background', 4.5),
  ('success', 'surface', 4.5),
  ('success', 'background', 4.5),
  ('warning', 'surface', 4.5),
  ('warning', 'warningSoft', 4.5),
  ('error', 'surface', 4.5),
  ('error', 'background', 4.5),
  ('errorForeground', 'error', 4.5),
  ('heroButtonForeground', 'heroButton', 4.5),
  ('mutedForeground', 'navSurface', 4.5),
  ('foreground', 'navSurface', 4.5),
  ('borderStrong', 'surface', 3.0),
  ('borderStrong', 'background', 3.0),
  ('primaryFill', 'surface', 3.0),
  ('primaryFill', 'background', 3.0),
  ('primaryFill', 'navSurface', 3.0),
];

const _badges = <String>[
  'badgeBlue',
  'badgeBlueLight',
  'badgeGreen',
  'badgeAmber',
  'badgeCyan',
  'badgePurple',
  'badgeRed',
  'badgePink',
  'badgeIndigo',
  'badgeSlate',
];

void main() {
  group('v2 palette values (tokens.md section 2)', () {
    test('role table covers all 37 roles', () {
      expect(_roles, hasLength(37));
      expect(_shared.length + _badgesLight.length + _earthLight.length, 37);
    });

    for (final v in _variants) {
      test('${v.label}: every role equals the spec hex', () {
        final p = v.palette;
        final badges = v.brightness == Brightness.dark
            ? _badgesDark
            : _badgesLight;
        final all = {..._shared, ...badges, ...v.expected};
        expect(all.keys.toSet(), _roles.keys.toSet());
        all.forEach((role, hex) {
          expect(
            _roles[role]!(p).toARGB32(),
            hex,
            reason: 'MISMATCH: $role ${v.label}',
          );
        });
      });

      test('${v.label}: shared roles are identical to every other palette', () {
        final p = v.palette;
        _shared.forEach((role, hex) {
          expect(_roles[role]!(p).toARGB32(), hex, reason: role);
        });
      });
    }

    test('AppPalette.light is earthLight and dark is earthDark', () {
      expect(AppPalette.light, same(AppPalette.earthLight));
      expect(AppPalette.dark, same(AppPalette.earthDark));
      expect(
        AppPalette.of(AppColorScheme.earth, Brightness.light),
        AppPalette.earthLight,
      );
      expect(
        AppPalette.of(AppColorScheme.earth, Brightness.dark),
        AppPalette.earthDark,
      );
    });

    test('AppPalette.of returns eight distinct palettes', () {
      final seen = {
        for (final v in _variants) v.palette.primaryFill.toARGB32(),
      };
      expect(seen, hasLength(8));
    });
  });

  group('v2 palette contrast (tokens.md section 3)', () {
    for (final v in _variants) {
      final p = v.palette;
      for (final (fg, bg, min) in _pairs) {
        test('${v.label}: $fg on $bg >= $min', () {
          final ratio = _contrast(_roles[fg]!(p), _roles[bg]!(p));
          expect(ratio, greaterThanOrEqualTo(min), reason: '$fg on $bg');
        });
      }

      for (final badge in _badges) {
        test('${v.label}: onAccent on $badge >= 3.0', () {
          final ratio = _contrast(p.onAccent, _roles[badge]!(p));
          expect(ratio, greaterThanOrEqualTo(3.0), reason: badge);
        });
      }

      for (final backdrop in {
        'black': const Color(0xFF000000),
        'white': const Color(0xFFFFFFFF),
      }.entries) {
        test('${v.label}: nav pill at alpha 0.92 over ${backdrop.key} '
            'keeps mutedForeground >= 4.5 and primaryFill >= 3.0', () {
          final pill = _over(
            p.navSurface.withValues(alpha: 0.92),
            backdrop.value,
          );
          expect(_contrast(p.mutedForeground, pill), greaterThanOrEqualTo(4.5));
          expect(_contrast(p.primaryFill, pill), greaterThanOrEqualTo(3.0));
        });
      }
    }
  });

  group('dark fill model', () {
    for (final v in _variants.where((v) => v.brightness == Brightness.dark)) {
      test(
        '${v.label}: primaryFill is light and primaryForeground is dark',
        () {
          final p = v.palette;
          expect(
            _luminance(p.primaryFill),
            greaterThan(_luminance(p.primaryForeground)),
          );
        },
      );
    }
  });

  group('AppTheme.build', () {
    for (final v in _variants) {
      test('${v.label}: carries brightness, palette extension and mapped '
          'primary colors', () {
        final theme = AppTheme.build(v.scheme, v.brightness);
        final p = v.palette;
        expect(theme.brightness, v.brightness);
        expect(theme.extension<AppPalette>(), p);
        expect(theme.colorScheme.primary, p.primaryFill);
        expect(theme.colorScheme.onPrimary, p.primaryForeground);
      });
    }

    test('AppTheme.light and dark use the Earth palettes', () {
      expect(AppTheme.light.extension<AppPalette>(), AppPalette.earthLight);
      expect(AppTheme.dark.extension<AppPalette>(), AppPalette.earthDark);
    });

    test('text theme leaves fontFamily at the platform default', () {
      // No custom family: bodyMedium matches a plain ThemeData's family
      // (Roboto on the Android/Linux test platform, system font on iOS).
      for (final v in _variants) {
        final t = AppTheme.build(v.scheme, v.brightness).textTheme;
        final plain = ThemeData(
          useMaterial3: true,
          brightness: v.brightness,
        ).textTheme;
        expect(
          t.bodyMedium?.fontFamily,
          plain.bodyMedium?.fontFamily,
          reason: v.label,
        );
      }
    });
  });

  group('type scale', () {
    test('AppFontSize holds the v2 sizes', () {
      expect(
        <double>[
          AppFontSize.caption,
          AppFontSize.footnote,
          AppFontSize.subhead,
          AppFontSize.callout,
          AppFontSize.body,
          AppFontSize.headline,
          AppFontSize.title3,
          AppFontSize.title2,
          AppFontSize.display3,
          AppFontSize.display2,
          AppFontSize.display1,
        ],
        <double>[12, 13, 14, 15, 16, 17, 20, 22, 30, 32, 34],
      );
    });

    test('sectionLabel is 13 semibold, 6% tracking, muted', () {
      final style = AppTextStyles.sectionLabel(AppPalette.earthLight);
      expect(style.fontSize, 13);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.letterSpacing, closeTo(0.78, 1e-9));
      expect(style.color, AppPalette.earthLight.mutedForeground);
    });
  });
}
