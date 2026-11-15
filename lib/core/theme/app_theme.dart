import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// App color palette matching NavigateMyDay's iOS-inspired design system.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.foreground,
    required this.mutedForeground,
    required this.border,
    required this.primary,
    required this.primaryForeground,
    required this.primarySoft,
    required this.primarySoftForeground,
    required this.success,
    required this.warning,
    required this.warningSoft,
    required this.error,
  });

  final Color background;
  final Color surface;
  final Color foreground;
  final Color mutedForeground;
  final Color border;
  final Color primary;
  final Color primaryForeground;
  final Color primarySoft;
  final Color primarySoftForeground;
  final Color success;
  final Color warning;
  final Color warningSoft;
  final Color error;

  static const light = AppPalette(
    background: Color(0xFFF4F5F7),
    surface: Color(0xFFFFFFFF),
    foreground: Color(0xFF232730),
    mutedForeground: Color(0xFF636A78),
    border: Color(0xFFDFE2E8),
    primary: Color(0xFF2563EB),
    primaryForeground: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFE8EFFD),
    primarySoftForeground: Color(0xFF1D4ED8),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    warningSoft: Color(0xFFFEF3C7),
    error: Color(0xFFDC2626),
  );

  static const dark = AppPalette(
    background: Color(0xFF181C24),
    surface: Color(0xFF222732),
    foreground: Color(0xFFF3F4F6),
    mutedForeground: Color(0xFF9CA3AF),
    border: Color(0xFF363D4D),
    primary: Color(0xFF3B82F6),
    primaryForeground: Color(0xFFFFFFFF),
    primarySoft: Color(0xFF1E3254),
    primarySoftForeground: Color(0xFF93C5FD),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF3B2E14),
    error: Color(0xFFF87171),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? foreground,
    Color? mutedForeground,
    Color? border,
    Color? primary,
    Color? primaryForeground,
    Color? primarySoft,
    Color? primarySoftForeground,
    Color? success,
    Color? warning,
    Color? warningSoft,
    Color? error,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      foreground: foreground ?? this.foreground,
      mutedForeground: mutedForeground ?? this.mutedForeground,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      primaryForeground: primaryForeground ?? this.primaryForeground,
      primarySoft: primarySoft ?? this.primarySoft,
      primarySoftForeground:
          primarySoftForeground ?? this.primarySoftForeground,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      error: error ?? this.error,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) {
      return this;
    }
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      foreground: Color.lerp(foreground, other.foreground, t)!,
      mutedForeground: Color.lerp(mutedForeground, other.mutedForeground, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryForeground: Color.lerp(
        primaryForeground,
        other.primaryForeground,
        t,
      )!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      primarySoftForeground: Color.lerp(
        primarySoftForeground,
        other.primarySoftForeground,
        t,
      )!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      error: Color.lerp(error, other.error, t)!,
    );
  }
}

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

  static ThemeData get light {
    const palette = AppPalette.light;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: palette.background,
      colorScheme: ColorScheme.light(
        primary: palette.primary,
        onPrimary: palette.primaryForeground,
        surface: palette.surface,
        onSurface: palette.foreground,
        error: palette.error,
        onError: Colors.white,
      ),
      dividerColor: palette.border,
      pageTransitionsTheme: _pageTransitionsTheme,
      extensions: const <ThemeExtension<dynamic>>[palette],
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: palette.foreground,
        displayColor: palette.foreground,
      ),
    );
  }

  static ThemeData get dark {
    const palette = AppPalette.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: palette.background,
      colorScheme: ColorScheme.dark(
        primary: palette.primary,
        onPrimary: palette.primaryForeground,
        surface: palette.surface,
        onSurface: palette.foreground,
        error: palette.error,
        onError: Colors.white,
      ),
      dividerColor: palette.border,
      pageTransitionsTheme: _pageTransitionsTheme,
      extensions: const <ThemeExtension<dynamic>>[palette],
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: palette.foreground,
        displayColor: palette.foreground,
      ),
    );
  }
}
