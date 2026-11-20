import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_theme.dart';

class _F {
  const _F(this.name, this.get);
  final String name;
  final Color Function(AppPalette) get;
}

final _fields = <_F>[
  _F('background', (p) => p.background),
  _F('surface', (p) => p.surface),
  _F('foreground', (p) => p.foreground),
  _F('mutedForeground', (p) => p.mutedForeground),
  _F('border', (p) => p.border),
  _F('borderStrong', (p) => p.borderStrong),
  _F('primary', (p) => p.primary),
  _F('primaryFill', (p) => p.primaryFill),
  _F('primaryForeground', (p) => p.primaryForeground),
  _F('primarySoft', (p) => p.primarySoft),
  _F('primarySoftForeground', (p) => p.primarySoftForeground),
  _F('success', (p) => p.success),
  _F('warning', (p) => p.warning),
  _F('warningSoft', (p) => p.warningSoft),
  _F('error', (p) => p.error),
  _F('errorForeground', (p) => p.errorForeground),
  _F('onAccent', (p) => p.onAccent),
  _F('heroButton', (p) => p.heroButton),
  _F('heroButtonForeground', (p) => p.heroButtonForeground),
  _F('scrim', (p) => p.scrim),
  _F('shadow', (p) => p.shadow),
  _F('badgeBlue', (p) => p.badgeBlue),
  _F('badgeBlueLight', (p) => p.badgeBlueLight),
  _F('badgeGreen', (p) => p.badgeGreen),
  _F('badgeAmber', (p) => p.badgeAmber),
  _F('badgeCyan', (p) => p.badgeCyan),
  _F('badgePurple', (p) => p.badgePurple),
  _F('badgeRed', (p) => p.badgeRed),
  _F('badgePink', (p) => p.badgePink),
  _F('badgeIndigo', (p) => p.badgeIndigo),
  _F('badgeSlate', (p) => p.badgeSlate),
  _F('brandMicrosoft', (p) => p.brandMicrosoft),
  _F('appIconStandard', (p) => p.appIconStandard),
  _F('appIconMonochrome', (p) => p.appIconMonochrome),
  _F('appIconFounders', (p) => p.appIconFounders),
];

void main() {
  const light = AppPalette.light;
  const dark = AppPalette.dark;

  group('AppPalette', () {
    test('has 35 fields under test', () {
      expect(_fields, hasLength(35));
    });

    test('copyWith with no args equals the original on every field', () {
      final copy = light.copyWith();
      for (final f in _fields) {
        expect(f.get(copy), f.get(light), reason: f.name);
      }
    });

    test('copyWith of one field changes only that field', () {
      const marker = Color(0xFF123456);
      final copies = <String, AppPalette>{
        'background': light.copyWith(background: marker),
        'primaryFill': light.copyWith(primaryFill: marker),
        'badgeSlate': light.copyWith(badgeSlate: marker),
        'appIconFounders': light.copyWith(appIconFounders: marker),
      };
      copies.forEach((changed, copy) {
        for (final f in _fields) {
          if (f.name == changed) {
            expect(f.get(copy), marker, reason: f.name);
          } else {
            expect(f.get(copy), f.get(light), reason: f.name);
          }
        }
      });
    });

    test('lerp returns the endpoints at t=0 and t=1 for all fields', () {
      final at0 = light.lerp(dark, 0);
      final at1 = light.lerp(dark, 1);
      for (final f in _fields) {
        expect(f.get(at0), f.get(light), reason: '\${f.name} t=0');
        expect(f.get(at1), f.get(dark), reason: '\${f.name} t=1');
      }
    });

    test('lerp with a non-palette extension returns this', () {
      expect(light.lerp(null, 0.5), same(light));
    });

    test('dark primaryFill and primary equal the Earth dark spec accent', () {
      // v2 dark fill model: light accent fill, same hue as `primary`.
      expect(dark.primaryFill, const Color(0xFFE39A74));
      expect(dark.primary, const Color(0xFFE39A74));
    });
  });

  group('AppTheme color scheme', () {
    for (final entry in {
      'light': (AppTheme.light, light),
      'dark': (AppTheme.dark, dark),
    }.entries) {
      test('\${entry.key} maps palette roles to ColorScheme', () {
        final (theme, p) = entry.value;
        final cs = theme.colorScheme;
        expect(cs.primary, p.primaryFill);
        expect(cs.outline, p.borderStrong);
        expect(cs.outlineVariant, p.border);
        expect(theme.extension<AppPalette>(), same(p));
      });
    }
  });

  group('AppTheme text theme', () {
    // slot, size, weight
    final expected = <String, (double, FontWeight)>{
      'headlineLarge': (28, FontWeight.w800),
      'headlineMedium': (22, FontWeight.w700),
      'titleLarge': (18, FontWeight.w700),
      'titleMedium': (16, FontWeight.w600),
      'titleSmall': (15, FontWeight.w500),
      'bodyLarge': (16, FontWeight.w400),
      'bodyMedium': (14, FontWeight.w400),
      'bodySmall': (12, FontWeight.w400),
      'labelLarge': (14, FontWeight.w600),
      'labelMedium': (13, FontWeight.w600),
      'labelSmall': (12, FontWeight.w700),
    };

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final t = theme.textTheme;
      final slots = <String, TextStyle?>{
        'headlineLarge': t.headlineLarge,
        'headlineMedium': t.headlineMedium,
        'titleLarge': t.titleLarge,
        'titleMedium': t.titleMedium,
        'titleSmall': t.titleSmall,
        'bodyLarge': t.bodyLarge,
        'bodyMedium': t.bodyMedium,
        'bodySmall': t.bodySmall,
        'labelLarge': t.labelLarge,
        'labelMedium': t.labelMedium,
        'labelSmall': t.labelSmall,
      };
      test('\${theme.brightness.name} slots match spec size and weight', () {
        expected.forEach((slot, spec) {
          expect(slots[slot]!.fontSize, spec.$1, reason: '\$slot size');
          expect(slots[slot]!.fontWeight, spec.$2, reason: '\$slot weight');
        });
      });
    }
  });

  group('AppTextStyles row line height (type.md section 9)', () {
    test('1.2 below text scale 2.0, 1.4 from 2.0 up', () {
      expect(AppTextStyles.rowLineHeight(TextScaler.linear(1.0)), 1.2);
      expect(AppTextStyles.rowLineHeight(TextScaler.linear(1.3)), 1.2);
      expect(AppTextStyles.rowLineHeight(TextScaler.linear(1.99)), 1.2);
      expect(AppTextStyles.rowLineHeight(TextScaler.linear(2.0)), 1.4);
      expect(AppTextStyles.rowLineHeight(TextScaler.linear(3.0)), 1.4);
    });

    test('row value and attention styles carry the given height', () {
      expect(AppTextStyles.rowValue(light).height, 1.2);
      expect(AppTextStyles.rowValue(light).fontWeight, FontWeight.w400);
      expect(AppTextStyles.attentionValue(light).fontWeight, FontWeight.w500);
      expect(AppTextStyles.attentionValue(light, height: 1.4).height, 1.4);
    });
  });
}
