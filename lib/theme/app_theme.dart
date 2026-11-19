import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/theme/app_palette.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';

export 'package:navigatemyday/theme/app_palette.dart';

/// Convenience extension for reading [AppPalette] directly from [BuildContext].
extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}

/// Helper typography utilities.
abstract final class AppTextStyles {
  /// Returns a copy of [style] with tabular figures enabled for aligned numbers/times.
  static TextStyle tabular(TextStyle style) {
    return style.copyWith(
      fontFeatures: <FontFeature>[
        ...?style.fontFeatures,
        const FontFeature.tabularFigures(),
      ],
    );
  }

  /// v2 `text/section-label`: 13 semibold, 6% tracking, muted. The caller
  /// uppercases the (sentence-case) string.
  static TextStyle sectionLabel(AppPalette palette) => TextStyle(
    fontSize: AppFontSize.footnote,
    fontWeight: FontWeight.w600,
    letterSpacing: AppFontSize.footnote * 0.06,
    height: 1.0,
    color: palette.mutedForeground,
  );

  /// v2 `text/large-title`: 34 bold, foreground.
  static TextStyle largeTitle(AppPalette palette) => TextStyle(
    fontSize: AppFontSize.display1,
    fontWeight: FontWeight.w700,
    color: palette.foreground,
  );

  /// v2 `text/sheet-title`: 20 semibold, foreground.
  static TextStyle sheetTitle(AppPalette palette) => TextStyle(
    fontSize: AppFontSize.title3,
    fontWeight: FontWeight.w600,
    color: palette.foreground,
  );

  /// Line height for row title, value and attention text (type.md section 9):
  /// 1.2 below text scale 2.0, 1.4 from 2.0 up, so wrapped lines at large
  /// scale get more leading.
  static double rowLineHeight(TextScaler scaler) =>
      scaler.scale(1) >= 2.0 ? 1.4 : 1.2;

  /// v2 `text/row-title`: 17 semibold, foreground. [height] comes from
  /// [rowLineHeight].
  static TextStyle rowTitle(AppPalette palette, {double height = 1.2}) =>
      TextStyle(
        fontSize: AppFontSize.headline,
        fontWeight: FontWeight.w600,
        height: height,
        color: palette.foreground,
      );

  /// v2 `text/row-value`: 15 regular, muted. [height] comes from
  /// [rowLineHeight].
  static TextStyle rowValue(AppPalette palette, {double height = 1.2}) =>
      TextStyle(
        fontSize: AppFontSize.callout,
        fontWeight: FontWeight.w400,
        height: height,
        color: palette.mutedForeground,
      );

  /// v2 `text/attention-value`: 15 medium, warning color. [height] comes from
  /// [rowLineHeight].
  static TextStyle attentionValue(AppPalette palette, {double height = 1.2}) =>
      TextStyle(
        fontSize: AppFontSize.callout,
        fontWeight: FontWeight.w500,
        height: height,
        color: palette.warning,
      );

  /// v2 `text/button-label`: 17 semibold. Color is set by the button.
  static const TextStyle buttonLabel = TextStyle(
    fontSize: AppFontSize.headline,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );
}

/// NavigateMyDay theme definitions for Light and Dark modes.
abstract final class AppTheme {
  static const PageTransitionsTheme _pageTransitionsTheme =
      PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        },
      );

  /// Type scale from `docs/design/theme/spec.md` section 4. Colors are applied
  /// by the caller; `display*` slots and `headlineSmall` keep Material defaults.
  static TextTheme _textTheme(TextTheme base) {
    return base.copyWith(
      headlineLarge: base.headlineLarge?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        height: 1.2,
        letterSpacing: -0.5,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.4,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.3,
        letterSpacing: -0.3,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.35,
        letterSpacing: 0,
      ),
      titleSmall: base.titleSmall?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.35,
        letterSpacing: 0,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.4,
        letterSpacing: 0,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        letterSpacing: 0,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.35,
        letterSpacing: 0,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: 0,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: 0,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.3,
        letterSpacing: 0.8,
      ),
    );
  }

  static ThemeData get light => build(AppColorScheme.earth, Brightness.light);

  static ThemeData get dark => build(AppColorScheme.earth, Brightness.dark);

  /// Builds the theme for [scheme] in [brightness].
  static ThemeData build(AppColorScheme scheme, Brightness brightness) {
    final palette = AppPalette.of(scheme, brightness);
    final isDark = brightness == Brightness.dark;
    final colors = isDark
        ? ColorScheme.dark(
            primary: palette.primaryFill,
            onPrimary: palette.primaryForeground,
            primaryContainer: palette.primarySoft,
            onPrimaryContainer: palette.primarySoftForeground,
            surface: palette.surface,
            onSurface: palette.foreground,
            onSurfaceVariant: palette.mutedForeground,
            outline: palette.borderStrong,
            outlineVariant: palette.border,
            error: palette.error,
            onError: palette.errorForeground,
            scrim: palette.scrim,
            shadow: palette.shadow,
          )
        : ColorScheme.light(
            primary: palette.primaryFill,
            onPrimary: palette.primaryForeground,
            primaryContainer: palette.primarySoft,
            onPrimaryContainer: palette.primarySoftForeground,
            surface: palette.surface,
            onSurface: palette.foreground,
            onSurfaceVariant: palette.mutedForeground,
            outline: palette.borderStrong,
            outlineVariant: palette.border,
            error: palette.error,
            onError: palette.errorForeground,
            scrim: palette.scrim,
            shadow: palette.shadow,
          );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: palette.background,
      colorScheme: colors,
      dividerColor: palette.border,
      pageTransitionsTheme: _pageTransitionsTheme,
      extensions: <ThemeExtension<dynamic>>[palette],
    );

    return base.copyWith(
      textTheme: _textTheme(
        base.textTheme,
      ).apply(bodyColor: palette.foreground, displayColor: palette.foreground),
    );
  }
}
