import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// The application title shown in the OS app switcher.
  ///
  /// In en, this message translates to:
  /// **'NavigateMyDay'**
  String get appTitle;

  /// Title of the Appearance settings page.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// Section header for theme selection; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get appearanceSectionTheme;

  /// Theme option: follow the system setting.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appearanceThemeSystem;

  /// Theme option: light mode.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceThemeLight;

  /// Theme option: dark mode.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceThemeDark;

  /// Section header for contrast and density; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Contrast & density'**
  String get appearanceSectionContrastDensity;

  /// Row label for the contrast preference.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get appearanceContrastLabel;

  /// Contrast option: standard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get appearanceContrastStandard;

  /// Contrast option: high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get appearanceContrastHigh;

  /// Row label for the density preference.
  ///
  /// In en, this message translates to:
  /// **'Density'**
  String get appearanceDensityLabel;

  /// Density option: comfortable.
  ///
  /// In en, this message translates to:
  /// **'Comfortable'**
  String get appearanceDensityComfortable;

  /// Density option: compact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get appearanceDensityCompact;

  /// Section header for display options; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get appearanceSectionDisplay;

  /// Switch title for 24-hour time.
  ///
  /// In en, this message translates to:
  /// **'24-hour time'**
  String get appearanceTime24Title;

  /// Switch subtitle for 24-hour time.
  ///
  /// In en, this message translates to:
  /// **'Display itinerary times in 24h format'**
  String get appearanceTime24Subtitle;

  /// Switch title for emphasizing places.
  ///
  /// In en, this message translates to:
  /// **'Emphasize places'**
  String get appearanceEmphasizePlacesTitle;

  /// Switch subtitle for emphasizing places.
  ///
  /// In en, this message translates to:
  /// **'Highlight pinned places and favorite hubs'**
  String get appearanceEmphasizePlacesSubtitle;

  /// Switch title for showing the page bar.
  ///
  /// In en, this message translates to:
  /// **'Show page bar'**
  String get appearanceShowPageBarTitle;

  /// Switch subtitle for showing the page bar.
  ///
  /// In en, this message translates to:
  /// **'Display floating step scrubber during travel'**
  String get appearanceShowPageBarSubtitle;

  /// Section header for app icon choice; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get appearanceSectionAppIcon;

  /// App icon option: the default icon.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get appearanceIconStandard;

  /// App icon option: monochrome icon.
  ///
  /// In en, this message translates to:
  /// **'Monochrome'**
  String get appearanceIconMonochrome;

  /// App icon option: founders icon.
  ///
  /// In en, this message translates to:
  /// **'Founder\'s'**
  String get appearanceIconFounders;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
