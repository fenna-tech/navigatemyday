import 'package:flutter/material.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';

/// App color palette: 37 semantic roles for four schemes (Earth, Forest,
/// Coast, Dusk) in light and dark. Values and contrast ratios are specified in
/// `docs/design/redesign/tokens.md`.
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
    required this.navSurface,
    required this.navShadow,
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

  /// Solid accent fill (buttons, FAB, hero card, selected nav pill). In dark
  /// mode this is the light accent with a dark label: always pair with
  /// [primaryForeground], never [onAccent].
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

  /// Constant white glyph on badge and other saturated fills. Not for
  /// [primaryFill] (use [primaryForeground]).
  final Color onAccent;

  /// Button fill on the Home hero card.
  final Color heroButton;

  /// Label on [heroButton].
  final Color heroButtonForeground;

  /// Floating nav pill fill. Apply at alpha >= 0.92 over a blur (1.0 with
  /// Reduce Transparency).
  final Color navSurface;

  /// Nav pill shadow colour; apply alpha at the call site.
  final Color navShadow;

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

  /// Earth (the default scheme). Prefer the scheme-specific instances in new
  /// code.
  static const AppPalette light = earthLight;

  /// Earth (the default scheme). Prefer the scheme-specific instances in new
  /// code.
  static const AppPalette dark = earthDark;

  /// The palette for [scheme] in [brightness].
  static AppPalette of(AppColorScheme scheme, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    switch (scheme) {
      case AppColorScheme.earth:
        return isDark ? earthDark : earthLight;
      case AppColorScheme.forest:
        return isDark ? forestDark : forestLight;
      case AppColorScheme.coast:
        return isDark ? coastDark : coastLight;
      case AppColorScheme.dusk:
        return isDark ? duskDark : duskLight;
    }
  }

  /// Earth light.
  static const earthLight = AppPalette(
    background: Color(0xFFF6EFE6),
    surface: Color(0xFFFFFBF6),
    foreground: Color(0xFF2B2118),
    mutedForeground: Color(0xFF6A5848),
    border: Color(0xFFE6DACB),
    borderStrong: Color(0xFF8A7766),
    primary: Color(0xFF9E502B),
    primaryFill: Color(0xFF9E502B),
    primaryForeground: Color(0xFFFFF8F0),
    primarySoft: Color(0xFFF5E0D2),
    primarySoftForeground: Color(0xFF6B3017),
    success: Color(0xFF3C7145),
    warning: Color(0xFF87570A),
    warningSoft: Color(0xFFF7E8C2),
    error: Color(0xFFA12E3A),
    errorForeground: Color(0xFFFFF8F0),
    heroButton: Color(0xFFFFFBF6),
    heroButtonForeground: Color(0xFF8F4222),
    navSurface: Color(0xFFFFFBF6),
    navShadow: Color(0xFF3A2514),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF2E6F9E),
    badgeBlueLight: Color(0xFF4A86B8),
    badgeGreen: Color(0xFF3F7F4F),
    badgeAmber: Color(0xFFB3650F),
    badgeCyan: Color(0xFF1F7F8C),
    badgePurple: Color(0xFF7E5AA8),
    badgeRed: Color(0xFFC0453A),
    badgePink: Color(0xFFB8507A),
    badgeIndigo: Color(0xFF5560A8),
    badgeSlate: Color(0xFF5F6B7A),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFB0663F),
  );

  /// Earth dark.
  static const earthDark = AppPalette(
    background: Color(0xFF1B1511),
    surface: Color(0xFF261E18),
    foreground: Color(0xFFF4EBDF),
    mutedForeground: Color(0xFFB8A794),
    border: Color(0xFF3B3028),
    borderStrong: Color(0xFF7D6C5C),
    primary: Color(0xFFE39A74),
    primaryFill: Color(0xFFE39A74),
    primaryForeground: Color(0xFF1B1511),
    primarySoft: Color(0xFF3D261A),
    primarySoftForeground: Color(0xFFF2BFA0),
    success: Color(0xFFA3D19A),
    warning: Color(0xFFE8B64C),
    warningSoft: Color(0xFF3A2E14),
    error: Color(0xFFEE8B96),
    errorForeground: Color(0xFF2A140F),
    heroButton: Color(0xFF261E18),
    heroButtonForeground: Color(0xFFF2BFA0),
    navSurface: Color(0xFF2E251E),
    navShadow: Color(0xFF000000),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF4182B2),
    badgeBlueLight: Color(0xFF4A86B8),
    badgeGreen: Color(0xFF498958),
    badgeAmber: Color(0xFFB76815),
    badgeCyan: Color(0xFF1F7F8C),
    badgePurple: Color(0xFF7E5AA8),
    badgeRed: Color(0xFFD05347),
    badgePink: Color(0xFFC15982),
    badgeIndigo: Color(0xFF6A77C1),
    badgeSlate: Color(0xFF707D8C),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFB0663F),
  );

  /// Forest light.
  static const forestLight = AppPalette(
    background: Color(0xFFF1F0E6),
    surface: Color(0xFFFBFAF3),
    foreground: Color(0xFF1F2A22),
    mutedForeground: Color(0xFF566258),
    border: Color(0xFFDCDDCE),
    borderStrong: Color(0xFF7C8878),
    primary: Color(0xFF1F6B4F),
    primaryFill: Color(0xFF1F6B4F),
    primaryForeground: Color(0xFFF8FBF4),
    primarySoft: Color(0xFFDCEBDD),
    primarySoftForeground: Color(0xFF16402F),
    success: Color(0xFF5B6B12),
    warning: Color(0xFF8A5A0A),
    warningSoft: Color(0xFFF5E8C1),
    error: Color(0xFFA12E3A),
    errorForeground: Color(0xFFFFF8F0),
    heroButton: Color(0xFFFBFAF3),
    heroButtonForeground: Color(0xFF1A5B42),
    navSurface: Color(0xFFFBFAF3),
    navShadow: Color(0xFF14241A),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF2E6F9E),
    badgeBlueLight: Color(0xFF4A86B8),
    badgeGreen: Color(0xFF3F7F4F),
    badgeAmber: Color(0xFFB3650F),
    badgeCyan: Color(0xFF1F7F8C),
    badgePurple: Color(0xFF7E5AA8),
    badgeRed: Color(0xFFC0453A),
    badgePink: Color(0xFFB8507A),
    badgeIndigo: Color(0xFF5560A8),
    badgeSlate: Color(0xFF5F6B7A),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFB0663F),
  );

  /// Forest dark.
  static const forestDark = AppPalette(
    background: Color(0xFF111A15),
    surface: Color(0xFF1A251E),
    foreground: Color(0xFFEBF0E4),
    mutedForeground: Color(0xFFA5B3A5),
    border: Color(0xFF2A382F),
    borderStrong: Color(0xFF66796A),
    primary: Color(0xFF6CC09D),
    primaryFill: Color(0xFF6CC09D),
    primaryForeground: Color(0xFF111A15),
    primarySoft: Color(0xFF1E3A2C),
    primarySoftForeground: Color(0xFFA6DFC4),
    success: Color(0xFFB5D86A),
    warning: Color(0xFFE8B64C),
    warningSoft: Color(0xFF3A3014),
    error: Color(0xFFEE8878),
    errorForeground: Color(0xFF2A140F),
    heroButton: Color(0xFF1A251E),
    heroButtonForeground: Color(0xFFA6DFC4),
    navSurface: Color(0xFF223027),
    navShadow: Color(0xFF000000),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF4182B2),
    badgeBlueLight: Color(0xFF4A86B8),
    badgeGreen: Color(0xFF498958),
    badgeAmber: Color(0xFFB76815),
    badgeCyan: Color(0xFF1F7F8C),
    badgePurple: Color(0xFF7E5AA8),
    badgeRed: Color(0xFFD05347),
    badgePink: Color(0xFFC15982),
    badgeIndigo: Color(0xFF6A77C1),
    badgeSlate: Color(0xFF707D8C),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFB0663F),
  );

  /// Coast light.
  static const coastLight = AppPalette(
    background: Color(0xFFF3EFE6),
    surface: Color(0xFFFDFBF6),
    foreground: Color(0xFF1B2A30),
    mutedForeground: Color(0xFF506069),
    border: Color(0xFFDDDFD8),
    borderStrong: Color(0xFF788890),
    primary: Color(0xFF1D6B7C),
    primaryFill: Color(0xFF1D6B7C),
    primaryForeground: Color(0xFFF6FCFD),
    primarySoft: Color(0xFFD9EBEE),
    primarySoftForeground: Color(0xFF144552),
    success: Color(0xFF2F7A44),
    warning: Color(0xFF86570A),
    warningSoft: Color(0xFFF6E7C2),
    error: Color(0xFFB23C2C),
    errorForeground: Color(0xFFFFF8F0),
    heroButton: Color(0xFFFDFBF6),
    heroButtonForeground: Color(0xFF185C6C),
    navSurface: Color(0xFFFDFBF6),
    navShadow: Color(0xFF10262E),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF2E6F9E),
    badgeBlueLight: Color(0xFF4A86B8),
    badgeGreen: Color(0xFF3F7F4F),
    badgeAmber: Color(0xFFB3650F),
    badgeCyan: Color(0xFF1F7F8C),
    badgePurple: Color(0xFF7E5AA8),
    badgeRed: Color(0xFFC0453A),
    badgePink: Color(0xFFB8507A),
    badgeIndigo: Color(0xFF5560A8),
    badgeSlate: Color(0xFF5F6B7A),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFB0663F),
  );

  /// Coast dark.
  static const coastDark = AppPalette(
    background: Color(0xFF101A1E),
    surface: Color(0xFF18262B),
    foreground: Color(0xFFE8F0F1),
    mutedForeground: Color(0xFFA3B4B8),
    border: Color(0xFF273A41),
    borderStrong: Color(0xFF617B83),
    primary: Color(0xFF66C2D2),
    primaryFill: Color(0xFF66C2D2),
    primaryForeground: Color(0xFF101A1E),
    primarySoft: Color(0xFF1B3B44),
    primarySoftForeground: Color(0xFFA5DBE5),
    success: Color(0xFF7DD095),
    warning: Color(0xFFE8B64C),
    warningSoft: Color(0xFF3A3014),
    error: Color(0xFFF08A76),
    errorForeground: Color(0xFF2A140F),
    heroButton: Color(0xFF18262B),
    heroButtonForeground: Color(0xFFA5DBE5),
    navSurface: Color(0xFF203238),
    navShadow: Color(0xFF000000),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF4182B2),
    badgeBlueLight: Color(0xFF4A86B8),
    badgeGreen: Color(0xFF498958),
    badgeAmber: Color(0xFFB76815),
    badgeCyan: Color(0xFF1F7F8C),
    badgePurple: Color(0xFF7E5AA8),
    badgeRed: Color(0xFFD05347),
    badgePink: Color(0xFFC15982),
    badgeIndigo: Color(0xFF6A77C1),
    badgeSlate: Color(0xFF707D8C),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFB0663F),
  );

  /// Dusk light.
  static const duskLight = AppPalette(
    background: Color(0xFFF3EFEF),
    surface: Color(0xFFFCFAFA),
    foreground: Color(0xFF2A2229),
    mutedForeground: Color(0xFF62575F),
    border: Color(0xFFE2DADC),
    borderStrong: Color(0xFF857A82),
    primary: Color(0xFF7B4A8C),
    primaryFill: Color(0xFF7B4A8C),
    primaryForeground: Color(0xFFFCF8FD),
    primarySoft: Color(0xFFEBDDF0),
    primarySoftForeground: Color(0xFF4F2A5E),
    success: Color(0xFF3A7040),
    warning: Color(0xFF85580A),
    warningSoft: Color(0xFFF5E7C4),
    error: Color(0xFFB3303F),
    errorForeground: Color(0xFFFFF8F8),
    heroButton: Color(0xFFFCFAFA),
    heroButtonForeground: Color(0xFF6C3D7C),
    navSurface: Color(0xFFFCFAFA),
    navShadow: Color(0xFF24142B),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF2E6F9E),
    badgeBlueLight: Color(0xFF4A86B8),
    badgeGreen: Color(0xFF3F7F4F),
    badgeAmber: Color(0xFFB3650F),
    badgeCyan: Color(0xFF1F7F8C),
    badgePurple: Color(0xFF7E5AA8),
    badgeRed: Color(0xFFC0453A),
    badgePink: Color(0xFFB8507A),
    badgeIndigo: Color(0xFF5560A8),
    badgeSlate: Color(0xFF5F6B7A),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFB0663F),
  );

  /// Dusk dark.
  static const duskDark = AppPalette(
    background: Color(0xFF19151B),
    surface: Color(0xFF241E27),
    foreground: Color(0xFFF1EBF2),
    mutedForeground: Color(0xFFB5A9B8),
    border: Color(0xFF39303D),
    borderStrong: Color(0xFF756A7A),
    primary: Color(0xFFD0A0E0),
    primaryFill: Color(0xFFD0A0E0),
    primaryForeground: Color(0xFF19151B),
    primarySoft: Color(0xFF3A2745),
    primarySoftForeground: Color(0xFFE4C6EE),
    success: Color(0xFF9ED08A),
    warning: Color(0xFFE8B64C),
    warningSoft: Color(0xFF3A3014),
    error: Color(0xFFF08A98),
    errorForeground: Color(0xFF2A1015),
    heroButton: Color(0xFF241E27),
    heroButtonForeground: Color(0xFFE4C6EE),
    navSurface: Color(0xFF2D2531),
    navShadow: Color(0xFF000000),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0xFF000000),
    shadow: Color(0xFF000000),
    badgeBlue: Color(0xFF4182B2),
    badgeBlueLight: Color(0xFF4A86B8),
    badgeGreen: Color(0xFF498958),
    badgeAmber: Color(0xFFB76815),
    badgeCyan: Color(0xFF1F7F8C),
    badgePurple: Color(0xFF7E5AA8),
    badgeRed: Color(0xFFD05347),
    badgePink: Color(0xFFC15982),
    badgeIndigo: Color(0xFF6A77C1),
    badgeSlate: Color(0xFF707D8C),
    brandMicrosoft: Color(0xFF0078D4),
    appIconStandard: Color(0xFF2563EB),
    appIconMonochrome: Color(0xFF1E232D),
    appIconFounders: Color(0xFFB0663F),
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
    Color? navSurface,
    Color? navShadow,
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
      navSurface: navSurface ?? this.navSurface,
      navShadow: navShadow ?? this.navShadow,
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
      navSurface: Color.lerp(navSurface, other.navSurface, t)!,
      navShadow: Color.lerp(navShadow, other.navShadow, t)!,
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
