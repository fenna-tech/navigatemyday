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

  /// Shared button label: dismiss without changes.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Shared button label: save changes.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// Shared button label: confirm a deletion.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Confirm button when moving a place to a group.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get commonMove;

  /// Shared button label: close a read-only sheet.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// SnackBar shown when no maps app could be opened.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open Maps. Try again or check that a maps app is installed.'**
  String get mapsOpenFailed;

  /// Title of the Places page.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get placesTitle;

  /// Semantic label of the add-place button on the Places page.
  ///
  /// In en, this message translates to:
  /// **'Add place'**
  String get placesAddTooltip;

  /// Hint of the Places search field.
  ///
  /// In en, this message translates to:
  /// **'Search saved places'**
  String get placesSearchHint;

  /// Semantic label of the clear button in the Places search field.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get placesSearchClear;

  /// Places filter chip: every place.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get placesFilterAll;

  /// Places filter chip: pinned places only.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get placesFilterPinned;

  /// Places filter chip: private (not shared) places.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get placesFilterPrivate;

  /// Places filter chip: places shared with groups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get placesFilterGroups;

  /// Places section header; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get placesSectionPinned;

  /// Places section header; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'My places'**
  String get placesSectionMine;

  /// Places section header for a group; the whole text is shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Shared · {group}'**
  String placesSectionShared(String group);

  /// Title of the empty state when search or filter hides every place.
  ///
  /// In en, this message translates to:
  /// **'No places found'**
  String get placesEmptyTitle;

  /// Body of the empty state when search or filter hides every place.
  ///
  /// In en, this message translates to:
  /// **'Try a different filter or add a new place.'**
  String get placesEmptyBody;

  /// Title of the empty state when the user has no places at all.
  ///
  /// In en, this message translates to:
  /// **'No saved places yet'**
  String get placesNoneTitle;

  /// Body of the empty state when the user has no places at all.
  ///
  /// In en, this message translates to:
  /// **'Add the places you go to often, then tap Go for directions.'**
  String get placesNoneBody;

  /// Message of the inline error card when the places could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your places.'**
  String get placesLoadFailed;

  /// Button that retries loading the places.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get placesRetry;

  /// Label of the pill that opens directions to a place.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get placesGo;

  /// Semantic label of the Go pill.
  ///
  /// In en, this message translates to:
  /// **'Directions to {name}'**
  String placesGoSemantics(String name);

  /// Voice phrase badge on a place row; the quotes are part of the text.
  ///
  /// In en, this message translates to:
  /// **'\"{phrase}\"'**
  String placesPhraseBadge(String phrase);

  /// Semantic label for a pinned place row.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get placesPinnedSemantics;

  /// Semantic label for a shared place row.
  ///
  /// In en, this message translates to:
  /// **'Shared in {group}'**
  String placesSharedSemantics(String group);

  /// Semantic label of the overflow menu on a place row.
  ///
  /// In en, this message translates to:
  /// **'More actions for {name}'**
  String placesMoreActions(String name);

  /// Row menu item: pin a place.
  ///
  /// In en, this message translates to:
  /// **'Pin to top'**
  String get placesPinAction;

  /// Row menu item: unpin a place.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get placesUnpinAction;

  /// Error shown when the user may not change a shared place.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to change this place.'**
  String get placesForbidden;

  /// Error shown when saving a place failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save this place. Try again.'**
  String get placesSaveFailed;

  /// Error shown when deleting a place failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete this place. Try again.'**
  String get placesDeleteFailed;

  /// Error shown when moving a place to a group failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t move this place. Try again.'**
  String get placesMoveFailed;

  /// Shown when a place was moved to a group but its private copy could not be deleted.
  ///
  /// In en, this message translates to:
  /// **'Moved to the group, but the private copy is still on this device.'**
  String get placesMovedCopyRemains;

  /// Error shown when pinning or unpinning a place failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the pin. Try again.'**
  String get placesPinFailed;

  /// Title of the place editor when adding.
  ///
  /// In en, this message translates to:
  /// **'Add place'**
  String get placeEditorTitleAdd;

  /// Title of the place editor when editing.
  ///
  /// In en, this message translates to:
  /// **'Edit place'**
  String get placeEditorTitleEdit;

  /// Title of the place editor for a viewer (read-only).
  ///
  /// In en, this message translates to:
  /// **'Place details'**
  String get placeEditorReadOnlyTitle;

  /// Label of the name field in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get placeEditorNameLabel;

  /// Hint of the name field in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get placeEditorNameHint;

  /// Error under the name field when it is empty.
  ///
  /// In en, this message translates to:
  /// **'Place name is required'**
  String get placeEditorNameRequired;

  /// Label of the address field in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get placeEditorAddressLabel;

  /// Hint of the address field in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Address or landmark'**
  String get placeEditorAddressHint;

  /// Error under the address field when it is empty.
  ///
  /// In en, this message translates to:
  /// **'Address is required'**
  String get placeEditorAddressRequired;

  /// Inline line under the address field when autocomplete failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load address suggestions. You can still type an address.'**
  String get placeEditorSuggestionsFailed;

  /// Attribution shown with Google address suggestions.
  ///
  /// In en, this message translates to:
  /// **'Powered by Google'**
  String get placeEditorGoogleAttribution;

  /// Title of the pin switch in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Pin to top'**
  String get placeEditorPinTitle;

  /// Hint of the voice phrase field in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Take me to ...'**
  String get placeEditorPhraseHint;

  /// Button that moves a private place into a group.
  ///
  /// In en, this message translates to:
  /// **'Move to shared group'**
  String get placeEditorMoveAction;

  /// Title of the group chooser sheet.
  ///
  /// In en, this message translates to:
  /// **'Move to shared group'**
  String get placeEditorMoveTitle;

  /// Body of the confirmation dialog when moving a place to a group.
  ///
  /// In en, this message translates to:
  /// **'Move to {group}? Everyone in {group} will see this place. Pin and voice phrase aren\'t shared.'**
  String placeEditorMoveConfirmBody(String group);

  /// Button that deletes a place.
  ///
  /// In en, this message translates to:
  /// **'Delete place'**
  String get placeEditorDeleteAction;

  /// Title of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete this place?'**
  String get placeEditorDeleteTitle;

  /// Body of the delete confirmation dialog for a private place.
  ///
  /// In en, this message translates to:
  /// **'This place will be removed from your saved places. This can\'t be undone.'**
  String get placeEditorDeleteBody;

  /// Body of the delete confirmation dialog for a shared place.
  ///
  /// In en, this message translates to:
  /// **'This removes it for everyone in {group}. This can\'t be undone.'**
  String placeEditorDeleteSharedBody(String group);

  /// Title of the Settings screen.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings section header; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get settingsSectionNavigation;

  /// Settings section header; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Calendars & groups'**
  String get settingsSectionCalendarsGroups;

  /// Settings section header; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Assisted care'**
  String get settingsSectionAssistedCare;

  /// Settings section header; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// Settings section header; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Support & setup'**
  String get settingsSectionSupport;

  /// Settings row: default travel mode.
  ///
  /// In en, this message translates to:
  /// **'Travel mode'**
  String get settingsTravelModeTitle;

  /// Settings row: which maps app opens directions.
  ///
  /// In en, this message translates to:
  /// **'Maps app'**
  String get settingsMapsAppTitle;

  /// Settings switch row: leave-by reminders.
  ///
  /// In en, this message translates to:
  /// **'Leave-by alerts'**
  String get settingsLeaveByTitle;

  /// Settings row: which calendar provider is active.
  ///
  /// In en, this message translates to:
  /// **'Calendar source'**
  String get settingsCalendarSourceTitle;

  /// Settings row: opens the shared groups hub.
  ///
  /// In en, this message translates to:
  /// **'Shared groups'**
  String get settingsSharedGroupsTitle;

  /// Subtitle of the Shared groups row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active group} other{{count} active groups}}'**
  String settingsGroupsActive(int count);

  /// Settings switch row: Assisted Care mode.
  ///
  /// In en, this message translates to:
  /// **'Assisted Care'**
  String get settingsAssistedCareTitle;

  /// Settings switch row shown when Assisted Care is on.
  ///
  /// In en, this message translates to:
  /// **'Simple display'**
  String get settingsSimpleDisplayTitle;

  /// Settings switch row shown when Assisted Care is on.
  ///
  /// In en, this message translates to:
  /// **'Show later today'**
  String get settingsShowLaterTodayTitle;

  /// Settings row: show the onboarding flow again.
  ///
  /// In en, this message translates to:
  /// **'Replay onboarding'**
  String get settingsReplayOnboardingTitle;

  /// Debug-only Settings row that opens the permission recovery sheet.
  ///
  /// In en, this message translates to:
  /// **'Permission recovery preview'**
  String get settingsPermissionPreviewTitle;

  /// Title of the travel mode action sheet.
  ///
  /// In en, this message translates to:
  /// **'Default Travel Mode'**
  String get settingsTravelModeSheetTitle;

  /// Message of the travel mode action sheet.
  ///
  /// In en, this message translates to:
  /// **'Choose your primary transportation method'**
  String get settingsTravelModeSheetMessage;

  /// Title of the maps app action sheet.
  ///
  /// In en, this message translates to:
  /// **'Maps Application'**
  String get settingsMapsSheetTitle;

  /// Message of the maps app action sheet.
  ///
  /// In en, this message translates to:
  /// **'Select which app launches when starting directions'**
  String get settingsMapsSheetMessage;

  /// Travel mode name.
  ///
  /// In en, this message translates to:
  /// **'Driving'**
  String get settingsTravelModeDriving;

  /// Travel mode name.
  ///
  /// In en, this message translates to:
  /// **'Walking'**
  String get settingsTravelModeWalking;

  /// Travel mode name.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get settingsTravelModeTransit;

  /// Travel mode name.
  ///
  /// In en, this message translates to:
  /// **'Cycling'**
  String get settingsTravelModeCycling;

  /// Maps app name.
  ///
  /// In en, this message translates to:
  /// **'Apple Maps'**
  String get settingsMapsAppleMaps;

  /// Maps app name.
  ///
  /// In en, this message translates to:
  /// **'Google Maps'**
  String get settingsMapsGoogleMaps;

  /// Title of the calendar source picker.
  ///
  /// In en, this message translates to:
  /// **'Calendar Source'**
  String get calendarPickerTitle;

  /// Short calendar source name.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get calendarPickerSourceApple;

  /// Short calendar source name.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get calendarPickerSourceGoogle;

  /// Short calendar source name.
  ///
  /// In en, this message translates to:
  /// **'Microsoft'**
  String get calendarPickerSourceMicrosoft;

  /// Banner shown when the active source has no calendars.
  ///
  /// In en, this message translates to:
  /// **'Calendar sync isn\'t set up yet'**
  String get calendarPickerNotSetUp;

  /// Banner when calendar access is write-only or denied.
  ///
  /// In en, this message translates to:
  /// **'Calendar access is restricted ({state}).'**
  String calendarPickerRestricted(String state);

  /// Button on the restricted-access banner; opens the recovery sheet.
  ///
  /// In en, this message translates to:
  /// **'Fix access'**
  String get calendarPickerFixAccess;

  /// Banner when calendar permission has not been asked.
  ///
  /// In en, this message translates to:
  /// **'Calendar access hasn\'t been allowed yet.'**
  String get calendarPickerNotAllowed;

  /// Button on the not-allowed banner; asks for calendar access.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get calendarPickerAllow;

  /// Calendar permission state.
  ///
  /// In en, this message translates to:
  /// **'Full Access'**
  String get calendarPickerPermissionFullAccess;

  /// Calendar permission state.
  ///
  /// In en, this message translates to:
  /// **'Write Only'**
  String get calendarPickerPermissionWriteOnly;

  /// Calendar permission state.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get calendarPickerPermissionDenied;

  /// Calendar permission state.
  ///
  /// In en, this message translates to:
  /// **'Not Determined'**
  String get calendarPickerPermissionNotDetermined;

  /// Section header; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Primary calendar'**
  String get calendarPickerSectionPrimary;

  /// Section header; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Extra calendars'**
  String get calendarPickerSectionExtra;

  /// Empty state of the extra calendars list.
  ///
  /// In en, this message translates to:
  /// **'No additional calendars available.'**
  String get calendarPickerNoExtras;

  /// Accessibility label of the lock icon on a read-only calendar.
  ///
  /// In en, this message translates to:
  /// **'Read-only calendar'**
  String get calendarPickerReadOnly;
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
