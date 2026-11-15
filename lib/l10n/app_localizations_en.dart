// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'NavigateMyDay';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceSectionTheme => 'Theme';

  @override
  String get appearanceThemeSystem => 'System';

  @override
  String get appearanceThemeLight => 'Light';

  @override
  String get appearanceThemeDark => 'Dark';

  @override
  String get appearanceSectionContrastDensity => 'Contrast & density';

  @override
  String get appearanceContrastLabel => 'Contrast';

  @override
  String get appearanceContrastStandard => 'Standard';

  @override
  String get appearanceContrastHigh => 'High';

  @override
  String get appearanceDensityLabel => 'Density';

  @override
  String get appearanceDensityComfortable => 'Comfortable';

  @override
  String get appearanceDensityCompact => 'Compact';

  @override
  String get appearanceSectionDisplay => 'Display';

  @override
  String get appearanceTime24Title => '24-hour time';

  @override
  String get appearanceTime24Subtitle =>
      'Display itinerary times in 24h format';

  @override
  String get appearanceEmphasizePlacesTitle => 'Emphasize places';

  @override
  String get appearanceEmphasizePlacesSubtitle =>
      'Highlight pinned places and favorite hubs';

  @override
  String get appearanceShowPageBarTitle => 'Show page bar';

  @override
  String get appearanceShowPageBarSubtitle =>
      'Display floating step scrubber during travel';

  @override
  String get appearanceSectionAppIcon => 'App icon';

  @override
  String get appearanceIconStandard => 'Default';

  @override
  String get appearanceIconMonochrome => 'Monochrome';

  @override
  String get appearanceIconFounders => 'Founder\'s';
}
