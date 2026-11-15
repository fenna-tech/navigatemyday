import 'package:flutter/material.dart';

/// App color palette: semantic roles for light and dark. Values and contrast
/// ratios are specified in `docs/design/theme/tokens.md`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.foreground,
    required this.mutedForeground,
    required this.border,
    required this.borderStrong,
    required this.primary,
    required this.primaryFill,
    required this.primaryForeground,
    required this.primarySoft,
    required this.primarySoftForeground,
    required this.success,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorForeground,
    required this.onAccent,
    required this.heroButton,
    required this.heroButtonForeground,
    required this.scrim,
    required this.shadow,
    required this.badgeBlue,
    required this.badgeBlueLight,
    required this.badgeGreen,
    required this.badgeAmber,
    required this.badgeCyan,
    required this.badgePurple,
    required this.badgeRed,
    required this.badgePink,
    required this.badgeIndigo,
    required this.badgeSlate,
    required this.brandMicrosoft,
    required this.appIconStandard,
    required this.appIconMonochrome,
    required this.appIconFounders,
  });

  /// Page/scaffold backdrop.
  final Color background;

  /// Cards, sheets, nav bar.
  final Color surface;

  /// Primary text and icons.
  final Color foreground;

  /// Secondary text, captions, inactive icons.
  final Color mutedForeground;

  /// Decorative hairline dividers and card outlines.
  final Color border;

  /// Boundary of an input/control that must be perceivable (>= 3:1).
  final Color borderStrong;

  /// Accent for text, links, icons, focus ring and selected borders.
  final Color primary;

  /// Solid fill behind [primaryForeground].
  final Color primaryFill;

  /// Text/icons on [primaryFill].
  final Color primaryForeground;

  /// Tinted selected/info background.
  final Color primarySoft;

  /// Text/icons on [primarySoft].
  final Color primarySoftForeground;

  /// Success text/icon/indicator.
  final Color success;

  /// Warning text/icon.
  final Color warning;

  /// Warning tinted background.
  final Color warningSoft;

  /// Error text, destructive icon/fill.
  final Color error;

  /// Text/icons on an [error] fill.
  final Color errorForeground;

  /// Glyph/label on any saturated fill; constant white.
  final Color onAccent;

  /// Button fill on the Home hero card.
  final Color heroButton;

  /// Label on [heroButton].
  final Color heroButtonForeground;

  /// Black overlay base; apply alpha at the call site.
  final Color scrim;

  /// Shadow base color; apply alpha at the call site.
  final Color shadow;

  /// Icon badge fill (white glyph).
  final Color badgeBlue;

  /// Icon badge fill (white glyph).
  final Color badgeBlueLight;

  /// Icon badge fill (white glyph).
  final Color badgeGreen;

  /// Icon badge fill (white glyph).
  final Color badgeAmber;

  /// Icon badge fill (white glyph).
  final Color badgeCyan;

  /// Icon badge fill (white glyph).
  final Color badgePurple;

  /// Icon badge fill (white glyph).
  final Color badgeRed;

  /// Icon badge fill (white glyph).
  final Color badgePink;

  /// Icon badge fill (white glyph).
  final Color badgeIndigo;

  /// Icon badge fill (white glyph).
  final Color badgeSlate;

  /// Microsoft provider badge (brand color).
  final Color brandMicrosoft;

  /// App-icon preview swatch (theme-independent).
  final Color appIconStandard;

  /// App-icon preview swatch (theme-independent).
  final Color appIconMonochrome;

  /// App-icon preview swatch (theme-independent).
  final Color appIconFounders;

  static const light = AppPalette(
    background: Color(0xFFF4F5F7),
    surface: Color(0xFFFFFFFF),
    foreground: Color(0xFF232730),
    mutedForeground: Color(0xFF636A78),
    border: Color(0xFFDFE2E8),
    borderStrong: Color(0xFF7A8394),
    primary: Color(0xFF2563EB),
    primaryFill: Color(0xFF2563EB),
    primaryForeground: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFE8EFFD),
    primarySoftForeground: Color(0xFF1D4ED8),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    warningSoft: Color(0xFFFEF3C7),
    error: Color(0xFFD82122),
    errorForeground: Color(0xFFFFFFFF),
    onAccent: Color(0xFFFFFFFF),
    heroButton: Color(0xFFFFFFFF),
    heroButtonForeground: Color(0xFF2563EB),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF2563EB),
    badgeBlueLight: Color(0xFF3B82F6),
    badgeGreen: Color(0xFF00A770),
    badgeAmber: Color(0xFFD97706),
    badgeCyan: Color(0xFF00A0BE),
    badgePurple: Color(0xFF8B5CF6),
    badgeRed: Color(0xFFEF4444),
    badgePink: Color(0xFFEC4899),
    badgeIndigo: Color(0xFF6366F1),
    badgeSlate: Color(0xFF64748B),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFD97706),
  );

  static const dark = AppPalette(
    background: Color(0xFF181C24),
    surface: Color(0xFF222732),
    foreground: Color(0xFFF3F4F6),
    mutedForeground: Color(0xFF9CA3AF),
    border: Color(0xFF363D4D),
    borderStrong: Color(0xFF6C7586),
    primary: Color(0xFF4B93FF),
    primaryFill: Color(0xFF2563EB),
    primaryForeground: Color(0xFFFFFFFF),
    primarySoft: Color(0xFF1E3254),
    primarySoftForeground: Color(0xFF93C5FD),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF3B2E14),
    error: Color(0xFFF87171),
    errorForeground: Color(0xFF181C24),
    onAccent: Color(0xFFFFFFFF),
    heroButton: Color(0xFF222732),
    heroButtonForeground: Color(0xFF93C5FD),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF2563EB),
    badgeBlueLight: Color(0xFF3B82F6),
    badgeGreen: Color(0xFF00A770),
    badgeAmber: Color(0xFFD97706),
    badgeCyan: Color(0xFF00A0BE),
    badgePurple: Color(0xFF8B5CF6),
    badgeRed: Color(0xFFEF4444),
    badgePink: Color(0xFFEC4899),
    badgeIndigo: Color(0xFF6366F1),
    badgeSlate: Color(0xFF64748B),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFD97706),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? foreground,
    Color? mutedForeground,
    Color? border,
    Color? borderStrong,
    Color? primary,
    Color? primaryFill,
    Color? primaryForeground,
    Color? primarySoft,
    Color? primarySoftForeground,
    Color? success,
    Color? warning,
    Color? warningSoft,
    Color? error,
    Color? errorForeground,
    Color? onAccent,
    Color? heroButton,
    Color? heroButtonForeground,
    Color? scrim,
    Color? shadow,
    Color? badgeBlue,
    Color? badgeBlueLight,
    Color? badgeGreen,
    Color? badgeAmber,
    Color? badgeCyan,
    Color? badgePurple,
    Color? badgeRed,
    Color? badgePink,
    Color? badgeIndigo,
    Color? badgeSlate,
    Color? brandMicrosoft,
    Color? appIconStandard,
    Color? appIconMonochrome,
    Color? appIconFounders,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      foreground: foreground ?? this.foreground,
      mutedForeground: mutedForeground ?? this.mutedForeground,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      primary: primary ?? this.primary,
      primaryFill: primaryFill ?? this.primaryFill,
      primaryForeground: primaryForeground ?? this.primaryForeground,
      primarySoft: primarySoft ?? this.primarySoft,
      primarySoftForeground:
          primarySoftForeground ?? this.primarySoftForeground,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      error: error ?? this.error,
      errorForeground: errorForeground ?? this.errorForeground,
      onAccent: onAccent ?? this.onAccent,
      heroButton: heroButton ?? this.heroButton,
      heroButtonForeground: heroButtonForeground ?? this.heroButtonForeground,
      scrim: scrim ?? this.scrim,
      shadow: shadow ?? this.shadow,
      badgeBlue: badgeBlue ?? this.badgeBlue,
      badgeBlueLight: badgeBlueLight ?? this.badgeBlueLight,
      badgeGreen: badgeGreen ?? this.badgeGreen,
      badgeAmber: badgeAmber ?? this.badgeAmber,
      badgeCyan: badgeCyan ?? this.badgeCyan,
      badgePurple: badgePurple ?? this.badgePurple,
      badgeRed: badgeRed ?? this.badgeRed,
      badgePink: badgePink ?? this.badgePink,
      badgeIndigo: badgeIndigo ?? this.badgeIndigo,
      badgeSlate: badgeSlate ?? this.badgeSlate,
      brandMicrosoft: brandMicrosoft ?? this.brandMicrosoft,
      appIconStandard: appIconStandard ?? this.appIconStandard,
      appIconMonochrome: appIconMonochrome ?? this.appIconMonochrome,
      appIconFounders: appIconFounders ?? this.appIconFounders,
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
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryFill: Color.lerp(primaryFill, other.primaryFill, t)!,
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
      errorForeground: Color.lerp(errorForeground, other.errorForeground, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      heroButton: Color.lerp(heroButton, other.heroButton, t)!,
      heroButtonForeground: Color.lerp(
        heroButtonForeground,
        other.heroButtonForeground,
        t,
      )!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      badgeBlue: Color.lerp(badgeBlue, other.badgeBlue, t)!,
      badgeBlueLight: Color.lerp(badgeBlueLight, other.badgeBlueLight, t)!,
      badgeGreen: Color.lerp(badgeGreen, other.badgeGreen, t)!,
      badgeAmber: Color.lerp(badgeAmber, other.badgeAmber, t)!,
      badgeCyan: Color.lerp(badgeCyan, other.badgeCyan, t)!,
      badgePurple: Color.lerp(badgePurple, other.badgePurple, t)!,
      badgeRed: Color.lerp(badgeRed, other.badgeRed, t)!,
      badgePink: Color.lerp(badgePink, other.badgePink, t)!,
      badgeIndigo: Color.lerp(badgeIndigo, other.badgeIndigo, t)!,
      badgeSlate: Color.lerp(badgeSlate, other.badgeSlate, t)!,
      brandMicrosoft: Color.lerp(brandMicrosoft, other.brandMicrosoft, t)!,
      appIconStandard: Color.lerp(appIconStandard, other.appIconStandard, t)!,
      appIconMonochrome: Color.lerp(
        appIconMonochrome,
        other.appIconMonochrome,
        t,
      )!,
      appIconFounders: Color.lerp(appIconFounders, other.appIconFounders, t)!,
    );
  }
}
