import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_palette.dart';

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

  static ThemeData get light {
    const palette = AppPalette.light;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: palette.background,
      colorScheme: ColorScheme.light(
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
      ),
      dividerColor: palette.border,
      pageTransitionsTheme: _pageTransitionsTheme,
      extensions: const <ThemeExtension<dynamic>>[palette],
    );

    return base.copyWith(
      textTheme: _textTheme(
        base.textTheme,
      ).apply(bodyColor: palette.foreground, displayColor: palette.foreground),
    );
  }

  static ThemeData get dark {
    const palette = AppPalette.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: palette.background,
      colorScheme: ColorScheme.dark(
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
      ),
      dividerColor: palette.border,
      pageTransitionsTheme: _pageTransitionsTheme,
      extensions: const <ThemeExtension<dynamic>>[palette],
    );

    return base.copyWith(
      textTheme: _textTheme(
        base.textTheme,
      ).apply(bodyColor: palette.foreground, displayColor: palette.foreground),
    );
  }
}
