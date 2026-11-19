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

  /// Accessibility label for the color scheme picker on the Appearance page.
  ///
  /// In en, this message translates to:
  /// **'Color scheme'**
  String get appearanceColorSchemeLabel;

  /// Color scheme option: Earth (default, terracotta).
  ///
  /// In en, this message translates to:
  /// **'Earth'**
  String get appearanceColorSchemeEarth;

  /// Color scheme option: Forest (pine green).
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get appearanceColorSchemeForest;

  /// Color scheme option: Coast (sea-glass teal).
  ///
  /// In en, this message translates to:
  /// **'Coast'**
  String get appearanceColorSchemeCoast;

  /// Color scheme option: Dusk (plum).
  ///
  /// In en, this message translates to:
  /// **'Dusk'**
  String get appearanceColorSchemeDusk;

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
  /// **'Show navigation pill'**
  String get appearanceShowPageBarTitle;

  /// Switch subtitle for showing the page bar.
  ///
  /// In en, this message translates to:
  /// **'Shows Places and Events in Assisted Care'**
  String get appearanceShowPageBarSubtitle;

  /// Switch title for keeping the navigation pill and message actions always on screen.
  ///
  /// In en, this message translates to:
  /// **'Always show navigation'**
  String get appearanceAlwaysShowNavigationTitle;

  /// Switch subtitle for always showing the navigation pill and message actions.
  ///
  /// In en, this message translates to:
  /// **'Keeps the navigation pill and message actions on screen'**
  String get appearanceAlwaysShowNavigationSubtitle;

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

  /// Tooltip and accessibility label of the 48 dp back chevron on pushed pages (Settings).
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBackTooltip;

  /// SnackBar shown when no maps app could be opened.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open Maps. Try again or check that a maps app is installed.'**
  String get mapsOpenFailed;

  /// Bottom navigation tab label: the Next Up home tab.
  ///
  /// In en, this message translates to:
  /// **'Next Up'**
  String get navTabNextUp;

  /// Bottom navigation tab label: the Events tab.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get navTabEvents;

  /// Nav pill item label: the Places branch.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get navPillPlaces;

  /// Nav pill item label: the Home branch.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navPillHome;

  /// Nav pill item label: the Events branch.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get navPillEvents;

  /// Screen reader label of a nav pill item. The selected state is announced separately.
  ///
  /// In en, this message translates to:
  /// **'{name}, tab {index} of {count}'**
  String navPillItemSemantics(String name, int index, int count);

  /// Title of the Places page.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get placesTitle;

  /// Empty-state button that opens the place editor.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get placesAddAPlace;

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

  /// Persistent accessible label of the Places search field; the hint is only the placeholder.
  ///
  /// In en, this message translates to:
  /// **'Search places'**
  String get placesSearchLabel;

  /// Semantic label of the clear button in the Places search field.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get placesSearchClear;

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

  /// Title of the empty state when the user has no places at all.
  ///
  /// In en, this message translates to:
  /// **'No saved places yet'**
  String get placesNoneTitle;

  /// Body of the empty state when the user has no places at all.
  ///
  /// In en, this message translates to:
  /// **'Save the places you go to often and pin them to Home.'**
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

  /// Toast shown after pinning a place to Home.
  ///
  /// In en, this message translates to:
  /// **'Pinned to Home'**
  String get placesPinnedToast;

  /// Toast shown after a place is saved.
  ///
  /// In en, this message translates to:
  /// **'Place saved'**
  String get placesSavedToast;

  /// Title of the confirmation dialog for unpinning a place from Home.
  ///
  /// In en, this message translates to:
  /// **'Unpin from Home?'**
  String get placesUnpinTitle;

  /// Body of the unpin confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'{name} will no longer show on your Home screen.'**
  String placesUnpinBody(String name);

  /// Confirm button of the unpin dialog.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get placesUnpinConfirm;

  /// Marker on a place row the user cannot edit.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get placesRowReadOnly;

  /// Title of the empty state when a search matches nothing.
  ///
  /// In en, this message translates to:
  /// **'No places found'**
  String get placesNoMatchTitle;

  /// Body of the empty state when a search matches nothing.
  ///
  /// In en, this message translates to:
  /// **'Try a different search.'**
  String get placesNoMatchBody;

  /// Count of places matching the search.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No places found} =1{1 place} other{{count} places}}'**
  String placesSearchResults(int count);

  /// Action that reloads the places list.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get placesRefreshAction;

  /// Spoken status while the places list reloads.
  ///
  /// In en, this message translates to:
  /// **'Refreshing'**
  String get placesRefreshing;

  /// Spoken status after the places list reloads.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get placesRefreshed;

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
  /// **'Pin to Home'**
  String get placeEditorPinTitle;

  /// Subtitle of the pin switch in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Shows on your Home screen'**
  String get placeEditorPinSubtitle;

  /// Label of the icon picker in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get placeEditorIconLabel;

  /// Spoken hint on the selected icon cell to clear it.
  ///
  /// In en, this message translates to:
  /// **'Double tap to clear and use the map pin'**
  String get placeEditorIconClearHint;

  /// Spoken status after the icon is cleared.
  ///
  /// In en, this message translates to:
  /// **'No icon, using the map pin'**
  String get placeEditorIconCleared;

  /// Hint under the save button when name and address are missing.
  ///
  /// In en, this message translates to:
  /// **'Add a name and an address to save'**
  String get placeEditorSaveHintBoth;

  /// Hint under the save button when the name is missing.
  ///
  /// In en, this message translates to:
  /// **'Add a name to save'**
  String get placeEditorSaveHintName;

  /// Hint under the save button when the address is missing.
  ///
  /// In en, this message translates to:
  /// **'Add an address to save'**
  String get placeEditorSaveHintAddress;

  /// Spoken status while the place is being saved.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get placeEditorSaving;

  /// Spoken hint for the voice phrase field.
  ///
  /// In en, this message translates to:
  /// **'Say Take me to followed by this phrase'**
  String get placeEditorPhraseSemanticsHint;

  /// Spoken label of the address suggestions list.
  ///
  /// In en, this message translates to:
  /// **'Address suggestions'**
  String get placeEditorSuggestionsLabel;

  /// Number of address suggestions shown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 suggestion} other{{count} suggestions}}'**
  String placeEditorSuggestionsCount(int count);

  /// Title of the discard confirmation in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get placeEditorDiscardTitle;

  /// Destructive button that discards unsaved place edits.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get placeEditorDiscardAction;

  /// Button that dismisses the discard confirmation.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get placeEditorKeepEditing;

  /// Label of the Siri phrase field in the place editor.
  ///
  /// In en, this message translates to:
  /// **'Siri phrase'**
  String get placeEditorPhraseLabel;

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
  /// **'Move to {group}? Everyone in {group} will see this place. Voice phrase and category aren\'t shared.'**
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

  /// Settings switch row: open Maps straight into turn-by-turn guidance.
  ///
  /// In en, this message translates to:
  /// **'Auto-start navigation'**
  String get settingsAutoStartNavigation;

  /// Subtitle of the auto-start navigation switch row.
  ///
  /// In en, this message translates to:
  /// **'Start directions right away when Maps supports it'**
  String get settingsAutoStartNavigationSubtitle;

  /// Settings switch row: speak the destination before Maps opens.
  ///
  /// In en, this message translates to:
  /// **'Announce destination'**
  String get settingsAnnounceDestination;

  /// Subtitle of the announce destination switch row.
  ///
  /// In en, this message translates to:
  /// **'Say where you\'re going before Maps opens'**
  String get settingsAnnounceDestinationSubtitle;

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

  /// Settings row: which shared group Assisted Care shows.
  ///
  /// In en, this message translates to:
  /// **'Assisted group'**
  String get settingsAssistedGroupTitle;

  /// Assisted group value and first sheet option: no group chosen.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get settingsAssistedGroupNone;

  /// Title of the assisted group action sheet.
  ///
  /// In en, this message translates to:
  /// **'Assisted group'**
  String get settingsAssistedGroupSheetTitle;

  /// Message of the assisted group action sheet.
  ///
  /// In en, this message translates to:
  /// **'Choose whose events and places this screen shows'**
  String get settingsAssistedGroupSheetMessage;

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

  /// Step counter at the top of onboarding.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStepLabel(int current, int total);

  /// Tooltip and accessibility label of the onboarding back button.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBackTooltip;

  /// Headline of onboarding step 1.
  ///
  /// In en, this message translates to:
  /// **'Know when to leave'**
  String get onboardingWelcomeTitle;

  /// Summary under the headline of onboarding step 1.
  ///
  /// In en, this message translates to:
  /// **'Your daily itinerary companion. See your day at a glance and arrive on time.'**
  String get onboardingWelcomeSummary;

  /// Title of the calendar feature card on onboarding step 1.
  ///
  /// In en, this message translates to:
  /// **'Apple, Google, or Outlook'**
  String get onboardingFeatureCalendarTitle;

  /// Body of the calendar feature card on onboarding step 1.
  ///
  /// In en, this message translates to:
  /// **'Choose the calendar provider you use.'**
  String get onboardingFeatureCalendarBody;

  /// Title of the reminders feature card on onboarding step 1.
  ///
  /// In en, this message translates to:
  /// **'Smart leave-by reminders'**
  String get onboardingFeatureRemindersTitle;

  /// Body of the reminders feature card on onboarding step 1.
  ///
  /// In en, this message translates to:
  /// **'Set leave-by reminders so you head out in good time.'**
  String get onboardingFeatureRemindersBody;

  /// Title of the groups feature card on onboarding step 1.
  ///
  /// In en, this message translates to:
  /// **'Shared groups & Assisted Care'**
  String get onboardingFeatureGroupsTitle;

  /// Body of the groups feature card on onboarding step 1.
  ///
  /// In en, this message translates to:
  /// **'Share itineraries with family, friends, or caregivers.'**
  String get onboardingFeatureGroupsBody;

  /// Primary button that goes to the next onboarding step.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingContinue;

  /// Button on onboarding step 1 that finishes onboarding and opens the Groups screen.
  ///
  /// In en, this message translates to:
  /// **'Join a shared group'**
  String get onboardingJoinGroup;

  /// Primary button on the last onboarding step.
  ///
  /// In en, this message translates to:
  /// **'Finish setup'**
  String get onboardingFinish;

  /// Headline of onboarding step 2.
  ///
  /// In en, this message translates to:
  /// **'Connect Your Calendar'**
  String get onboardingCalendarTitle;

  /// Summary under the headline of onboarding step 2.
  ///
  /// In en, this message translates to:
  /// **'Select the calendar provider you use. You can change it later in Settings.'**
  String get onboardingCalendarSummary;

  /// Calendar provider card title.
  ///
  /// In en, this message translates to:
  /// **'Apple Calendar'**
  String get onboardingCalendarApple;

  /// Calendar provider card subtitle.
  ///
  /// In en, this message translates to:
  /// **'iCloud & iOS system calendars'**
  String get onboardingCalendarAppleSubtitle;

  /// Calendar provider card title.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar'**
  String get onboardingCalendarGoogle;

  /// Calendar provider card subtitle.
  ///
  /// In en, this message translates to:
  /// **'Google Workspace & personal accounts'**
  String get onboardingCalendarGoogleSubtitle;

  /// Calendar provider card title.
  ///
  /// In en, this message translates to:
  /// **'Microsoft Outlook'**
  String get onboardingCalendarMicrosoft;

  /// Calendar provider card subtitle.
  ///
  /// In en, this message translates to:
  /// **'Exchange & Office 365 work accounts'**
  String get onboardingCalendarMicrosoftSubtitle;

  /// Debug-only button on onboarding step 2 that opens the permission recovery sheet.
  ///
  /// In en, this message translates to:
  /// **'Preview .writeOnly recovery'**
  String get onboardingPreviewRecovery;

  /// Headline of onboarding step 3.
  ///
  /// In en, this message translates to:
  /// **'Location & Leave-By Alerts'**
  String get onboardingPermissionsTitle;

  /// Summary under the headline of onboarding step 3.
  ///
  /// In en, this message translates to:
  /// **'Allow location and notifications to get leave-by alerts. Both are optional.'**
  String get onboardingPermissionsSummary;

  /// Title of the note card on onboarding step 3.
  ///
  /// In en, this message translates to:
  /// **'You stay in control'**
  String get onboardingPermissionsNoteTitle;

  /// Body of the note card on onboarding step 3.
  ///
  /// In en, this message translates to:
  /// **'You can change these permissions at any time in your device settings.'**
  String get onboardingPermissionsNoteBody;

  /// Title of the location permission switch.
  ///
  /// In en, this message translates to:
  /// **'Allow Location'**
  String get onboardingLocationTitle;

  /// Subtitle of the location permission switch.
  ///
  /// In en, this message translates to:
  /// **'Used to plan your trips'**
  String get onboardingLocationSubtitle;

  /// Title of the notifications permission switch.
  ///
  /// In en, this message translates to:
  /// **'Allow Leave-By Alerts'**
  String get onboardingAlertsTitle;

  /// Subtitle of the notifications permission switch.
  ///
  /// In en, this message translates to:
  /// **'Reminds you before it is time to leave'**
  String get onboardingAlertsSubtitle;

  /// Headline of onboarding step 4.
  ///
  /// In en, this message translates to:
  /// **'Maps & Mode'**
  String get onboardingMapsTitle;

  /// Summary under the headline of onboarding step 4.
  ///
  /// In en, this message translates to:
  /// **'Choose your default maps app and travel mode.'**
  String get onboardingMapsSummary;

  /// Section header on onboarding step 4; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Preferred maps app'**
  String get onboardingSectionMapsApp;

  /// Section header on onboarding step 4; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Default travel mode'**
  String get onboardingSectionTravelMode;

  /// Section header on onboarding step 4; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Assisted care'**
  String get onboardingSectionAssistedCare;

  /// Title of the Assisted Care switch on onboarding step 4.
  ///
  /// In en, this message translates to:
  /// **'Assisted Care Mode'**
  String get onboardingAssistedCareTitle;

  /// Subtitle of the Assisted Care switch on onboarding step 4.
  ///
  /// In en, this message translates to:
  /// **'Simplified view for family caregivers'**
  String get onboardingAssistedCareSubtitle;

  /// Headline of the permission recovery sheet.
  ///
  /// In en, this message translates to:
  /// **'Allow full calendar access'**
  String get permissionRecoveryTitle;

  /// Description in the warning card of the permission recovery sheet.
  ///
  /// In en, this message translates to:
  /// **'NavigateMyDay needs full calendar access to show your upcoming events and plan when to leave.'**
  String get permissionRecoveryDescription;

  /// Section header of the recovery steps; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'How to restore access'**
  String get permissionRecoveryHeader;

  /// Recovery step 1 on iOS.
  ///
  /// In en, this message translates to:
  /// **'1. Open iOS Settings'**
  String get permissionRecoveryIosStep1Title;

  /// Recovery step 1 detail on iOS.
  ///
  /// In en, this message translates to:
  /// **'Navigate to the main Settings app on your iOS device.'**
  String get permissionRecoveryIosStep1Body;

  /// Recovery step 2 on iOS.
  ///
  /// In en, this message translates to:
  /// **'2. Tap NavigateMyDay > Calendars'**
  String get permissionRecoveryIosStep2Title;

  /// Recovery step 2 detail on iOS.
  ///
  /// In en, this message translates to:
  /// **'Find NavigateMyDay in the app list and open Calendars.'**
  String get permissionRecoveryIosStep2Body;

  /// Recovery step 3 on iOS.
  ///
  /// In en, this message translates to:
  /// **'3. Select Full Access'**
  String get permissionRecoveryIosStep3Title;

  /// Recovery step 3 detail on iOS.
  ///
  /// In en, this message translates to:
  /// **'Change permissions from None or Write Only to Full Access.'**
  String get permissionRecoveryIosStep3Body;

  /// Button that opens the iOS Settings page of this app.
  ///
  /// In en, this message translates to:
  /// **'Open iOS Settings'**
  String get permissionRecoveryIosOpenSettings;

  /// Recovery step 1 on Android.
  ///
  /// In en, this message translates to:
  /// **'1. Open Settings'**
  String get permissionRecoveryAndroidStep1Title;

  /// Recovery step 1 detail on Android.
  ///
  /// In en, this message translates to:
  /// **'Open the Settings app on your device.'**
  String get permissionRecoveryAndroidStep1Body;

  /// Recovery step 2 on Android.
  ///
  /// In en, this message translates to:
  /// **'2. Tap Apps > NavigateMyDay'**
  String get permissionRecoveryAndroidStep2Title;

  /// Recovery step 2 detail on Android.
  ///
  /// In en, this message translates to:
  /// **'Find NavigateMyDay in the app list and open it.'**
  String get permissionRecoveryAndroidStep2Body;

  /// Recovery step 3 on Android.
  ///
  /// In en, this message translates to:
  /// **'3. Tap Permissions > Calendar'**
  String get permissionRecoveryAndroidStep3Title;

  /// Recovery step 3 detail on Android.
  ///
  /// In en, this message translates to:
  /// **'Allow calendar access for NavigateMyDay.'**
  String get permissionRecoveryAndroidStep3Body;

  /// Button that opens the Android settings page of this app.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get permissionRecoveryAndroidOpenSettings;

  /// Debug-only button that grants calendar access on the demo permission service.
  ///
  /// In en, this message translates to:
  /// **'Grant Full Access (Preview)'**
  String get permissionRecoveryGrantPreview;

  /// Assisted Care page heading.
  ///
  /// In en, this message translates to:
  /// **'Your next stop'**
  String get assistedCareHeading;

  /// Tooltip of the gear on the Assisted Care page.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get assistedCareSettingsTooltip;

  /// Tooltip of the back button on the Settings page opened from Assisted Care.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get assistedCareBackTooltip;

  /// Hero button that opens directions to the next stop.
  ///
  /// In en, this message translates to:
  /// **'Take me there'**
  String get assistedCareTakeMeThere;

  /// Hero overline for a stop that has not started; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Starts at {time}'**
  String assistedCareStartsAt(String time);

  /// Hero overline for a stop in progress; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Started {time}'**
  String assistedCareStartedAt(String time);

  /// Hero metadata line: time range and address.
  ///
  /// In en, this message translates to:
  /// **'{range} · {address}'**
  String assistedCareHeroMeta(String range, String address);

  /// Hero title when there are no stops.
  ///
  /// In en, this message translates to:
  /// **'You\'re all clear today'**
  String get assistedCareAllClearTitle;

  /// Hero body when there are no stops.
  ///
  /// In en, this message translates to:
  /// **'Tap any saved place below for directions.'**
  String get assistedCareAllClearBody;

  /// Heading of the later stops card; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Later today'**
  String get assistedCareLaterToday;

  /// Later today row: start time and title.
  ///
  /// In en, this message translates to:
  /// **'{time} · {title}'**
  String assistedCareLaterRow(String time, String title);

  /// Heading of the Quick Places when they are the private places; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Saved places'**
  String get assistedCareSavedPlaces;

  /// Heading of the Quick Places when they are the assisted group places; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'{group} places'**
  String assistedCareGroupPlaces(String group);

  /// Shown inline in the event editor when saving the event to the calendar failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the event. Check your connection and try again.'**
  String get eventSaveFailed;

  /// Shown inline in the event editor when the calendar does not allow changes.
  ///
  /// In en, this message translates to:
  /// **'This calendar is read-only.'**
  String get eventReadOnly;

  /// Shown in the event detail sheet when deleting an event from the calendar failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the event. Try again.'**
  String get eventDeleteFailed;

  /// Heading of the account section of the calendar source picker; shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get calendarAccountSection;

  /// Button that signs in to a calendar provider. The provider is its short name, for example Google or Microsoft.
  ///
  /// In en, this message translates to:
  /// **'Connect {provider}'**
  String calendarConnect(String provider);

  /// Label of the disabled connect button while the sign-in is in progress.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get calendarConnecting;

  /// SnackBar shown when signing in to a calendar provider failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect. Check your connection and try again.'**
  String get calendarConnectFailed;

  /// Button that signs out of a calendar provider; also the confirm action of its dialog.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get calendarDisconnect;

  /// Title of the confirmation dialog for disconnecting a calendar provider.
  ///
  /// In en, this message translates to:
  /// **'Disconnect {provider}?'**
  String calendarDisconnectConfirmTitle(String provider);

  /// Body of the confirmation dialog for disconnecting a calendar provider.
  ///
  /// In en, this message translates to:
  /// **'Events from this account will be removed from NavigateMyDay. Nothing is deleted from your calendar.'**
  String get calendarDisconnectConfirmBody;

  /// Body of the disconnect confirmation when the account is the active calendar source and another source takes over; fallback is the display name of the new source (Microsoft, Google or Apple).
  ///
  /// In en, this message translates to:
  /// **'Events from this account will be removed from NavigateMyDay. Nothing is deleted from your calendar. {fallback} will become your calendar source.'**
  String calendarDisconnectConfirmBodyFallback(String fallback);

  /// SnackBar shown when signing out of a calendar provider failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t disconnect. Try again.'**
  String get calendarDisconnectFailed;

  /// Explains why a calendar provider needs the user to sign in again.
  ///
  /// In en, this message translates to:
  /// **'Your {provider} sign-in expired.'**
  String calendarNeedsReauth(String provider);

  /// Button that signs in again after the session of a calendar provider expired.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get calendarSignInAgain;

  /// Shown when a Microsoft work or school account cannot sign in until an administrator approves the app.
  ///
  /// In en, this message translates to:
  /// **'Your organization needs to approve NavigateMyDay. Ask your IT admin.'**
  String get calendarAdminConsent;

  /// Button that opens the iOS Settings page of the app, where Apple Calendar access is managed.
  ///
  /// In en, this message translates to:
  /// **'Manage in iOS Settings'**
  String get calendarManageInSettings;

  /// Button that asks iOS for access to the Apple Calendar.
  ///
  /// In en, this message translates to:
  /// **'Allow calendar access'**
  String get calendarAllowAccess;

  /// One-line notice above the events list when the last refresh failed because the device is offline. Tapping it tries again.
  ///
  /// In en, this message translates to:
  /// **'Offline · Last updated {time}'**
  String eventsLastUpdated(String time);

  /// One-line notice above the events list when offline and no refresh has succeeded yet. Tapping it tries again.
  ///
  /// In en, this message translates to:
  /// **'Offline · Showing saved events'**
  String get eventsOffline;

  /// Sentence spoken before the maps app opens when the destination has a name that differs from its address.
  ///
  /// In en, this message translates to:
  /// **'Heading to {name}, at {address}.'**
  String announceDestinationNamed(String name, String address);

  /// Sentence spoken before the maps app opens when the destination has no name, or its name equals the address.
  ///
  /// In en, this message translates to:
  /// **'Heading to {address}.'**
  String announceDestinationAddressOnly(String address);

  /// Sentence spoken before the maps app opens for a saved place: its name only, never the address.
  ///
  /// In en, this message translates to:
  /// **'Heading to {name}.'**
  String announcePlaceName(String name);

  /// Sentence spoken before the maps app opens for an event whose location is raw coordinates; area is the reverse-geocoded short address.
  ///
  /// In en, this message translates to:
  /// **'Heading to {title}. In the area of: {area}.'**
  String announceEventArea(String title, String area);

  /// Sentence spoken before the maps app opens for an event whose coordinate location could not be turned into an address.
  ///
  /// In en, this message translates to:
  /// **'Heading to {title}.'**
  String announceTitleOnly(String title);

  /// Title of the sheet that scans a group invite QR code.
  ///
  /// In en, this message translates to:
  /// **'Scan invite QR code'**
  String get qrScanTitle;

  /// Hint under the camera preview in the invite QR scanner.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR code on the group\'s invite screen.'**
  String get qrScanHint;

  /// Inline message when a scanned QR code is not a group invite.
  ///
  /// In en, this message translates to:
  /// **'This QR code isn\'t a NavigateMyDay invite.'**
  String get qrScanNotInvite;

  /// Button in the QR scanner that closes it and focuses the join code field.
  ///
  /// In en, this message translates to:
  /// **'Enter code instead'**
  String get qrScanEnterCode;

  /// Button that closes the QR scanner without a result.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get qrScanCancel;

  /// Label of the torch button in the QR scanner while the flashlight is off.
  ///
  /// In en, this message translates to:
  /// **'Turn on flashlight'**
  String get qrScanTorchOn;

  /// Label of the torch button in the QR scanner while the flashlight is on.
  ///
  /// In en, this message translates to:
  /// **'Turn off flashlight'**
  String get qrScanTorchOff;

  /// Heading in the QR scanner when camera permission is denied.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off'**
  String get qrScanPermissionDenied;

  /// Explanation in the QR scanner when camera permission is denied.
  ///
  /// In en, this message translates to:
  /// **'To scan invite codes, allow camera access for NavigateMyDay in Settings. You can also enter the code by hand.'**
  String get qrScanPermissionDeniedBody;

  /// Message in the QR scanner when the camera cannot start for a reason other than permission.
  ///
  /// In en, this message translates to:
  /// **'The camera isn\'t available right now. Enter the code by hand instead.'**
  String get qrScanCameraUnavailable;

  /// Subject line of the system share sheet when sharing a group invite.
  ///
  /// In en, this message translates to:
  /// **'Join {groupName} on NavigateMyDay'**
  String inviteShareSubject(String groupName);

  /// Snackbar shown when the system share sheet fails to open from the group invite sheet.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the share sheet. Use Copy link instead.'**
  String get inviteShareFailed;

  /// Message shared from the group invite sheet; url is the https invite link.
  ///
  /// In en, this message translates to:
  /// **'Join my group \"{groupName}\" on NavigateMyDay: {url}'**
  String inviteShareText(String groupName, String url);

  /// Screen reader label of the invite QR code in the group invite sheet.
  ///
  /// In en, this message translates to:
  /// **'QR code to join {groupName}'**
  String inviteQrSemantics(String groupName);

  /// Title of the leave-by local notification; leadMinutes is how long until the leave-by time, eventTitle is the event name.
  ///
  /// In en, this message translates to:
  /// **'Leave in {leadMinutes} min for {eventTitle}'**
  String reminderTitle(int leadMinutes, String eventTitle);

  /// Body of the leave-by local notification; travelMinutes is the estimated trip time, location is the event location.
  ///
  /// In en, this message translates to:
  /// **'{travelMinutes} min trip to {location}'**
  String reminderBody(int travelMinutes, String location);

  /// Settings row label: how long before the leave-by time the reminder fires.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get settingsLeaveByLeadLabel;

  /// Value of the lead time row; minutes is the chosen lead time.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before leave-by'**
  String settingsLeaveByLeadValue(int minutes);

  /// Title of the lead time picker sheet.
  ///
  /// In en, this message translates to:
  /// **'Remind me before leave-by'**
  String get settingsLeaveByLeadPickerTitle;

  /// Hint under the leave-by switch when notifications are not allowed.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications to get reminders'**
  String get settingsRemindersPermissionHint;

  /// Button in the hint that asks for notification permission.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get settingsRemindersPermissionAllow;

  /// Headline of the permission recovery sheet for notifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get permissionRecoveryNotificationsTitle;

  /// Description in the warning card of the notifications recovery sheet.
  ///
  /// In en, this message translates to:
  /// **'NavigateMyDay needs notifications to remind you when it is time to leave.'**
  String get permissionRecoveryNotificationsDescription;

  /// Notifications recovery step 2 on iOS.
  ///
  /// In en, this message translates to:
  /// **'2. Tap NavigateMyDay > Notifications'**
  String get permissionRecoveryIosNotificationsStep2Title;

  /// Notifications recovery step 2 detail on iOS.
  ///
  /// In en, this message translates to:
  /// **'Find NavigateMyDay in the app list and open Notifications.'**
  String get permissionRecoveryIosNotificationsStep2Body;

  /// Notifications recovery step 3 on iOS.
  ///
  /// In en, this message translates to:
  /// **'3. Turn on Allow Notifications'**
  String get permissionRecoveryIosNotificationsStep3Title;

  /// Notifications recovery step 3 detail on iOS.
  ///
  /// In en, this message translates to:
  /// **'Switch on Allow Notifications to get leave-by reminders.'**
  String get permissionRecoveryIosNotificationsStep3Body;

  /// Notifications recovery step 3 on Android.
  ///
  /// In en, this message translates to:
  /// **'3. Tap Permissions > Notifications'**
  String get permissionRecoveryAndroidNotificationsStep3Title;

  /// Notifications recovery step 3 detail on Android.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications for NavigateMyDay.'**
  String get permissionRecoveryAndroidNotificationsStep3Body;

  /// Permission empty state title when calendar access was never asked.
  ///
  /// In en, this message translates to:
  /// **'Allow calendar access'**
  String get eventsPermissionNotDeterminedTitle;

  /// Permission empty state body when calendar access was never asked.
  ///
  /// In en, this message translates to:
  /// **'NavigateMyDay needs your calendar to show upcoming events.'**
  String get eventsPermissionNotDeterminedBody;

  /// Permission empty state action when calendar access was never asked.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get eventsPermissionAllow;

  /// Permission empty state text for write-only calendar access.
  ///
  /// In en, this message translates to:
  /// **'Write-only calendar access. Cannot read upcoming events.'**
  String get eventsPermissionWriteOnly;

  /// Permission empty state text when calendar access was denied.
  ///
  /// In en, this message translates to:
  /// **'Calendar access denied. Tap Fix to enable access.'**
  String get eventsPermissionDenied;

  /// Permission empty state action for write-only or denied access.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get eventsPermissionFix;

  /// Title of the delete event confirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete event?'**
  String get eventsDeleteConfirmTitle;

  /// Body of the delete event confirmation for the event titled {title}.
  ///
  /// In en, this message translates to:
  /// **'This removes \"{title}\" from your calendar.'**
  String eventsDeleteConfirmBody(String title);

  /// Hero overline of the Next Up card, with the travel mode label; the whole text is shown uppercased.
  ///
  /// In en, this message translates to:
  /// **'Next stop · {mode}'**
  String homeHeroOverline(String mode);

  /// Hero headline for a stop that has not started yet.
  ///
  /// In en, this message translates to:
  /// **'Starts at {time}'**
  String homeStartsAt(String time);

  /// Hero headline for a stop already in progress.
  ///
  /// In en, this message translates to:
  /// **'Started {time}'**
  String homeStartedAt(String time);

  /// Hero ETA pill, minutes to the stop.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String homeEtaPill(int minutes);

  /// Directions button on the hero card and the detail sheet.
  ///
  /// In en, this message translates to:
  /// **'Start directions'**
  String get homeStartDirections;

  /// Detail sheet compass row: travel mode label and ETA in minutes.
  ///
  /// In en, this message translates to:
  /// **'{mode} · {minutes} min ETA'**
  String homeDetailModeEta(String mode, int minutes);

  /// Next Up empty state title.
  ///
  /// In en, this message translates to:
  /// **'You\'re all clear for today'**
  String get homeEmptyTitle;

  /// Next Up empty state body.
  ///
  /// In en, this message translates to:
  /// **'No remaining stops with addresses on today\'s schedule.'**
  String get homeEmptyBody;

  /// Next Up empty state button that opens the Events tab.
  ///
  /// In en, this message translates to:
  /// **'View Events'**
  String get homeViewEvents;

  /// Next Up empty state button that opens the Places tab.
  ///
  /// In en, this message translates to:
  /// **'Saved Places'**
  String get homeSavedPlaces;

  /// Home header eyebrow above the date.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get homeHeaderEyebrow;

  /// Screen reader label for the Home header; date is the full spoken date.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String homeHeaderDateSemantics(String date);

  /// Events list: label of the add-event action.
  ///
  /// In en, this message translates to:
  /// **'Add event'**
  String get eventsAddEventLabel;

  /// Events list: shown while events are refreshing.
  ///
  /// In en, this message translates to:
  /// **'Updating events…'**
  String get eventsRefreshing;

  /// Events list: manual refresh action.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get eventsRefreshAction;

  /// Screen reader announcement when a refresh starts.
  ///
  /// In en, this message translates to:
  /// **'Updating events'**
  String get eventsRefreshingAnnouncement;

  /// Screen reader announcement when a refresh finishes.
  ///
  /// In en, this message translates to:
  /// **'Events updated'**
  String get eventsRefreshedAnnouncement;

  /// Screen reader label while events load.
  ///
  /// In en, this message translates to:
  /// **'Loading events'**
  String get eventsLoadingLabel;

  /// Events list: undo action in the delete snackbar.
  ///
  /// In en, this message translates to:
  /// **'Undo delete'**
  String get eventsUndoDeleteAction;

  /// Events list: calendar sync needs the user to sign in again.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to keep your calendar up to date.'**
  String get eventsSyncNeedsReauth;

  /// Events list: calendar sync blocked until an admin consents.
  ///
  /// In en, this message translates to:
  /// **'Your organization\'s admin needs to approve calendar access.'**
  String get eventsSyncAdminConsent;

  /// Events list: calendar sync failed because access was denied.
  ///
  /// In en, this message translates to:
  /// **'Calendar access was denied. Try again later.'**
  String get eventsSyncDenied;

  /// Events list: calendar sync failed; cached events are shown.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update events. Showing saved events.'**
  String get eventsSyncFailed;

  /// Events list: retry calendar sync action.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get eventsSyncRetry;

  /// Screen reader announcement when the device goes offline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Showing saved data.'**
  String get eventsOfflineAnnouncement;

  /// Screen reader announcement when the device comes back online.
  ///
  /// In en, this message translates to:
  /// **'Back online'**
  String get eventsOnlineAnnouncement;

  /// Event row: travel mode phrase for driving. Appended after a duration, e.g. '12 min by car'.
  ///
  /// In en, this message translates to:
  /// **'by car'**
  String get eventModeByDrive;

  /// Event row: travel mode phrase for transit.
  ///
  /// In en, this message translates to:
  /// **'by transit'**
  String get eventModeByTransit;

  /// Event row: travel mode phrase for walking.
  ///
  /// In en, this message translates to:
  /// **'on foot'**
  String get eventModeByWalk;

  /// Event row: travel mode phrase for cycling.
  ///
  /// In en, this message translates to:
  /// **'by bike'**
  String get eventModeByBike;

  /// Event row: short travel time, in minutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String eventEtaMinutesShort(int minutes);

  /// Screen reader travel time, e.g. '12 minutes by car'. modePhrase is one of the eventMode* strings.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes {modePhrase}'**
  String eventEtaSpoken(int minutes, String modePhrase);

  /// Event row: badge marking an event from a shared group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get eventRowGroupBadge;

  /// Screen reader travel summary with a leave-by time. eta is the output of eventEtaSpoken.
  ///
  /// In en, this message translates to:
  /// **'{eta}, leave by {time}'**
  String eventTravelLeaveBySpoken(String eta, String time);

  /// Screen reader travel summary when it is time to leave. eta is the output of eventEtaSpoken.
  ///
  /// In en, this message translates to:
  /// **'{eta}, leave now'**
  String eventTravelLeaveNowSpoken(String eta);

  /// Event detail sheet: heading of the per-event travel mode picker.
  ///
  /// In en, this message translates to:
  /// **'Travel mode for this event'**
  String get eventDetailModeTitle;

  /// Event detail sheet: explains the default travel mode. mode is the default mode phrase.
  ///
  /// In en, this message translates to:
  /// **'Default is {mode}. Pick another mode to override it here.'**
  String eventDetailModeCaption(String mode);

  /// Event detail sheet: clears the per-event travel mode override.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get eventDetailResetMode;

  /// Event detail sheet: note that the event's calendar cannot be edited.
  ///
  /// In en, this message translates to:
  /// **'Read-only calendar'**
  String get eventDetailReadOnlyNote;

  /// Event detail sheet: hint shown when the event has no location.
  ///
  /// In en, this message translates to:
  /// **'Add a location to get directions'**
  String get eventDetailNoLocationHint;

  /// Screen reader announcement when the open event is removed.
  ///
  /// In en, this message translates to:
  /// **'This event was removed'**
  String get eventDetailRemovedAnnouncement;

  /// Delete event confirmation: destructive confirm button.
  ///
  /// In en, this message translates to:
  /// **'Delete event'**
  String get eventsDeleteConfirmAction;

  /// Toast shown after an event is deleted.
  ///
  /// In en, this message translates to:
  /// **'Event deleted'**
  String get eventDeletedToast;

  /// Screen reader announcement after an event is deleted.
  ///
  /// In en, this message translates to:
  /// **'Event deleted. Undo is available.'**
  String get eventDeletedAnnouncement;

  /// Snackbar action to restore a deleted event.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get eventUndoAction;

  /// Screen reader announcement after a deleted event is restored.
  ///
  /// In en, this message translates to:
  /// **'{title} restored'**
  String eventRestoredAnnouncement(String title);

  /// Event editor: title when creating an event.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get eventEditorNewTitle;

  /// Event editor: title when editing an event.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get eventEditorEditTitle;

  /// Event editor: title field label.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get eventEditorTitleLabel;

  /// Event editor: location field label.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get eventEditorLocationLabel;

  /// Event editor: start row label.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get eventEditorStartsLabel;

  /// Event editor: end row label.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get eventEditorEndsLabel;

  /// Event editor: calendar row label.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get eventEditorCalendarLabel;

  /// Event editor: travel mode row label.
  ///
  /// In en, this message translates to:
  /// **'Travel mode'**
  String get eventEditorTravelModeLabel;

  /// Event editor: hint shown when Save is disabled because the title is empty.
  ///
  /// In en, this message translates to:
  /// **'Add a title to save'**
  String get eventEditorSaveHint;

  /// Screen reader label for the start date control.
  ///
  /// In en, this message translates to:
  /// **'Start date, {date}'**
  String eventEditorStartDateLabel(String date);

  /// Screen reader label for the start time control.
  ///
  /// In en, this message translates to:
  /// **'Start time, {time}'**
  String eventEditorStartTimeLabel(String time);

  /// Screen reader label for the end date control.
  ///
  /// In en, this message translates to:
  /// **'End date, {date}'**
  String eventEditorEndDateLabel(String date);

  /// Screen reader label for the end time control.
  ///
  /// In en, this message translates to:
  /// **'End time, {time}'**
  String eventEditorEndTimeLabel(String time);

  /// Screen reader label for the calendar row.
  ///
  /// In en, this message translates to:
  /// **'Calendar, {name}'**
  String eventEditorCalendarSpoken(String name);

  /// Event editor: dismiss button on the date and time pickers.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get eventPickerDone;

  /// Event editor: shown when saving fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save this event. Try again.'**
  String get eventEditorSaveError;

  /// Toast shown after an event is added.
  ///
  /// In en, this message translates to:
  /// **'Event added'**
  String get eventAddedToast;

  /// Event editor: title of the discard confirmation.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get eventEditorDiscardTitle;

  /// Event editor: body of the discard confirmation.
  ///
  /// In en, this message translates to:
  /// **'Your changes to this event will be lost.'**
  String get eventEditorDiscardBody;

  /// Event editor: destructive discard button.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get eventEditorDiscardAction;

  /// Event editor: cancel button of the discard confirmation.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get eventEditorKeepEditing;

  /// Events list: title shown when there are no upcoming events.
  ///
  /// In en, this message translates to:
  /// **'No events scheduled'**
  String get eventsEmptyTitle;

  /// Events list: body text shown when there are no upcoming events.
  ///
  /// In en, this message translates to:
  /// **'Your upcoming appointments for the next 30 days will appear here.'**
  String get eventsEmptyBody;

  /// Events list: label for an all-day event instead of a time.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get eventsAllDay;

  /// Events list: day header for today.
  ///
  /// In en, this message translates to:
  /// **'Today · {date}'**
  String eventsDayToday(String date);

  /// Events list: day header for tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow · {date}'**
  String eventsDayTomorrow(String date);

  /// Travel mode label: driving.
  ///
  /// In en, this message translates to:
  /// **'Drive'**
  String get eventModeDrive;

  /// Travel mode label: public transit.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get eventModeTransit;

  /// Travel mode label: walking.
  ///
  /// In en, this message translates to:
  /// **'Walk'**
  String get eventModeWalk;

  /// Travel mode label: cycling.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get eventModeBike;

  /// Event detail: edit button.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get eventDetailEdit;

  /// Event detail: delete button.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get eventDetailDelete;

  /// Event detail: button that opens directions to the event location.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get eventDetailDirections;

  /// Event editor: hint text of the title field.
  ///
  /// In en, this message translates to:
  /// **'Event title'**
  String get eventEditorTitleHint;

  /// Event editor: hint text of the location field.
  ///
  /// In en, this message translates to:
  /// **'Add a location'**
  String get eventEditorLocationHint;

  /// Event editor: label for the primary calendar choice.
  ///
  /// In en, this message translates to:
  /// **'Primary calendar'**
  String get eventEditorPrimaryCalendar;

  /// Hero line telling when to leave.
  ///
  /// In en, this message translates to:
  /// **'Leave by {time}'**
  String homeLeaveBy(String time);

  /// Hero line when it is time to leave.
  ///
  /// In en, this message translates to:
  /// **'Leave now'**
  String get homeLeaveNow;

  /// Hero ETA chip with live traffic.
  ///
  /// In en, this message translates to:
  /// **'Live ETA {minutes} min'**
  String homeEtaLive(int minutes);

  /// Hero ETA chip without live traffic.
  ///
  /// In en, this message translates to:
  /// **'ETA {minutes} min'**
  String homeEtaPlain(int minutes);

  /// Spoken label for the live ETA chip.
  ///
  /// In en, this message translates to:
  /// **'Live ETA {minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String homeEtaLiveSpoken(int minutes);

  /// Spoken label for the plain ETA chip.
  ///
  /// In en, this message translates to:
  /// **'ETA {minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String homeEtaPlainSpoken(int minutes);

  /// Spoken duration in minutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String homeEtaMinutesSpoken(int minutes);

  /// Spoken hero overline with the travel mode.
  ///
  /// In en, this message translates to:
  /// **'Next stop, {mode}'**
  String homeHeroOverlineSpoken(String mode);

  /// Visible text while the ETA refreshes.
  ///
  /// In en, this message translates to:
  /// **'Updating travel time…'**
  String get homeEtaUpdating;

  /// Spoken label while the ETA refreshes.
  ///
  /// In en, this message translates to:
  /// **'Updating travel time'**
  String get homeEtaUpdatingLabel;

  /// Directions button label.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get homeDirections;

  /// Spoken directions button label for a stop.
  ///
  /// In en, this message translates to:
  /// **'Directions to {title}'**
  String homeDirectionsTo(String title);

  /// Heading of the later stops list.
  ///
  /// In en, this message translates to:
  /// **'Later today'**
  String get homeLaterTodayHeading;

  /// Later row subtitle: start time and location.
  ///
  /// In en, this message translates to:
  /// **'{time} · {location}'**
  String homeLaterSubtitle(String time, String location);

  /// Screen reader announcement when the next stop changes.
  ///
  /// In en, this message translates to:
  /// **'Next stop: {title}'**
  String homeNextStopAnnouncement(String title);

  /// Title of Home's offline banner.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get homeOfflineBannerTitle;

  /// Offline banner body text on Home.
  ///
  /// In en, this message translates to:
  /// **'Showing saved events and places.'**
  String get homeOfflineBanner;

  /// Home banner title when events could not be loaded for another reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your calendar'**
  String get homeCalendarFailedTitle;

  /// Home banner text under homeCalendarFailedTitle; the action is eventsSyncRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get homeCalendarFailed;

  /// Title of Home's location-off banner.
  ///
  /// In en, this message translates to:
  /// **'Location is off'**
  String get homeLocationOffBannerTitle;

  /// Location-off banner body text on Home.
  ///
  /// In en, this message translates to:
  /// **'Turn it on for live travel time.'**
  String get homeLocationOffBanner;

  /// Banner action that opens system settings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get homeOpenSettings;

  /// One-time notice when a group disappears.
  ///
  /// In en, this message translates to:
  /// **'You\'re no longer in \"{name}\".'**
  String groupsRemovedNotice(String name);

  /// Friendly copy for an offline failure.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get groupsFailureOffline;

  /// Friendly copy for a timeout failure.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond. Try again.'**
  String get groupsFailureTimeout;

  /// Friendly copy for an unauthorized failure.
  ///
  /// In en, this message translates to:
  /// **'You no longer have access to this group.'**
  String get groupsFailureUnauthorized;

  /// Friendly copy for a forbidden failure.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to do that.'**
  String get groupsFailureForbidden;

  /// Friendly copy for a not-found failure.
  ///
  /// In en, this message translates to:
  /// **'This group or item no longer exists.'**
  String get groupsFailureNotFound;

  /// Friendly copy for a conflict failure.
  ///
  /// In en, this message translates to:
  /// **'This was changed somewhere else. Refresh and try again.'**
  String get groupsFailureConflict;

  /// Friendly copy for a gone failure.
  ///
  /// In en, this message translates to:
  /// **'Your groups are out of date. Pull down to refresh.'**
  String get groupsFailureGone;

  /// Friendly copy for a bad request failure.
  ///
  /// In en, this message translates to:
  /// **'Something about that didn\'t look right. Check it and try again.'**
  String get groupsFailureBadRequest;

  /// Friendly copy for server, invalid response, unknown, signed-out, reauth, not-configured and cancelled failures.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our end. Try again in a moment.'**
  String get groupsFailureGeneric;

  /// Friendly copy for a secure storage failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read secure storage on this device.'**
  String get groupsFailureStorage;

  /// Groups screen title.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groupsTitle;

  /// Action to start creating a group.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get groupsCreateGroup;

  /// Action to start joining a group.
  ///
  /// In en, this message translates to:
  /// **'Join group'**
  String get groupsJoinGroup;

  /// Empty state title on the Groups screen.
  ///
  /// In en, this message translates to:
  /// **'No shared groups yet'**
  String get groupsEmptyTitle;

  /// Empty state body on the Groups screen.
  ///
  /// In en, this message translates to:
  /// **'Create a group to share places and events, or join one with an invite code.'**
  String get groupsEmptyBody;

  /// Semantics label while groups load.
  ///
  /// In en, this message translates to:
  /// **'Loading groups'**
  String get groupsLoading;

  /// Title of the groups sync failure state.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sync groups'**
  String get groupsSyncFailedTitle;

  /// Retry button.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get groupsRetry;

  /// Refresh action.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get groupsRefresh;

  /// Member count with plural.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String groupsMemberCount(int count);

  /// Semantics label for a group row.
  ///
  /// In en, this message translates to:
  /// **'{name}, {role}'**
  String groupsRowSemantics(String name, String role);

  /// Semantics label for a group row with member count.
  ///
  /// In en, this message translates to:
  /// **'{name}, {role}, {members}'**
  String groupsRowSemanticsWithMembers(
    String name,
    String role,
    String members,
  );

  /// Title of the create group sheet.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupsCreateTitle;

  /// Label of the group name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get groupsNameLabel;

  /// Create button.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get groupsCreateAction;

  /// Hint on the disabled Create button.
  ///
  /// In en, this message translates to:
  /// **'Add a name to create the group'**
  String get groupsCreateDisabledHint;

  /// Cancel button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get groupsCancel;

  /// Title shown after a group is created.
  ///
  /// In en, this message translates to:
  /// **'Group created'**
  String get groupsCreatedTitle;

  /// Body shown after a group is created.
  ///
  /// In en, this message translates to:
  /// **'Share this code or link so others can join {name}.'**
  String groupsCreatedBody(String name);

  /// Title of the invite sheet.
  ///
  /// In en, this message translates to:
  /// **'Invite to {name}'**
  String groupsInviteTitle(String name);

  /// Semantics label of the invite QR code.
  ///
  /// In en, this message translates to:
  /// **'Invite QR code for {name}'**
  String groupsInviteQrLabel(String name);

  /// Label for the invite code.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get groupsInviteCodeLabel;

  /// Label for the invite link.
  ///
  /// In en, this message translates to:
  /// **'Invite link'**
  String get groupsInviteLinkLabel;

  /// Share button.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get groupsShare;

  /// Copy button.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get groupsCopy;

  /// Toast after copying the invite link.
  ///
  /// In en, this message translates to:
  /// **'Invite link copied'**
  String get groupsInviteLinkCopied;

  /// Done button.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get groupsDone;

  /// Action to rotate the join code.
  ///
  /// In en, this message translates to:
  /// **'Rotate join code'**
  String get groupsRotateCode;

  /// Title of the rotate confirmation.
  ///
  /// In en, this message translates to:
  /// **'Rotate the join code?'**
  String get groupsRotateCodeTitle;

  /// Body of the rotate confirmation.
  ///
  /// In en, this message translates to:
  /// **'The old code and link stop working. People already in the group stay in it.'**
  String get groupsRotateCodeBody;

  /// Confirm button for rotating the code.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get groupsRotateCodeAction;

  /// Toast after rotating the code.
  ///
  /// In en, this message translates to:
  /// **'Join code rotated'**
  String get groupsCodeRotated;

  /// Title of the join sheet.
  ///
  /// In en, this message translates to:
  /// **'Join a group'**
  String get groupsJoinTitle;

  /// Label of the join as viewer toggle.
  ///
  /// In en, this message translates to:
  /// **'Join as viewer'**
  String get groupsJoinAsViewer;

  /// Hint for the join as viewer toggle.
  ///
  /// In en, this message translates to:
  /// **'You can view but not edit'**
  String get groupsJoinAsViewerHint;

  /// Action to scan an invite QR code.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get groupsScanQr;

  /// Join button.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get groupsJoinAction;

  /// Hint on the disabled Join button.
  ///
  /// In en, this message translates to:
  /// **'Enter the invite code, at least 4 characters'**
  String get groupsJoinDisabledHint;

  /// Error when the invite code is not found.
  ///
  /// In en, this message translates to:
  /// **'Code not found'**
  String get groupsCodeNotFound;

  /// Announcement when a scanned or linked code is prefilled.
  ///
  /// In en, this message translates to:
  /// **'Invite code {code} filled in. Choose Join to continue.'**
  String groupsCodePrefilled(String code);

  /// Announcement when an invite code is found.
  ///
  /// In en, this message translates to:
  /// **'Invite code found'**
  String get groupsCodeFound;

  /// Title shown after joining a group.
  ///
  /// In en, this message translates to:
  /// **'Joined {name}'**
  String groupsJoinedTitle(String name);

  /// Button to open the joined group.
  ///
  /// In en, this message translates to:
  /// **'View group'**
  String get groupsViewGroup;

  /// Semantics label of the scanner viewfinder.
  ///
  /// In en, this message translates to:
  /// **'Camera viewfinder. Point at the invite QR code.'**
  String get groupsScanViewfinder;

  /// Shows the user's role in a group.
  ///
  /// In en, this message translates to:
  /// **'Your role: {role}'**
  String groupsYourRole(String role);

  /// Members section title.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get groupsMembers;

  /// Semantics label while members load.
  ///
  /// In en, this message translates to:
  /// **'Loading members'**
  String get groupsLoadingMembers;

  /// Error when members fail to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load members'**
  String get groupsMembersFailed;

  /// Member row name for the current user.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String groupsMemberYou(String name);

  /// Semantics label for a member row.
  ///
  /// In en, this message translates to:
  /// **'{name}, {role}'**
  String groupsMemberRowSemantics(String name, String role);

  /// Hint for removing a member.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get groupsRemoveMemberHint;

  /// Title of the remove member confirmation.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String groupsRemoveMemberTitle(String name);

  /// Body of the remove member confirmation.
  ///
  /// In en, this message translates to:
  /// **'They lose access to this group\'s places and events.'**
  String get groupsRemoveMemberBody;

  /// Confirm button for removing a member.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get groupsRemoveMemberAction;

  /// Toast after removing a member.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String groupsMemberRemoved(String name);

  /// Invite button.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get groupsInvite;

  /// Shared places section title.
  ///
  /// In en, this message translates to:
  /// **'Shared places'**
  String get groupsSharedPlaces;

  /// Shared events section title.
  ///
  /// In en, this message translates to:
  /// **'Shared events'**
  String get groupsSharedEvents;

  /// Empty state for shared places.
  ///
  /// In en, this message translates to:
  /// **'No shared places yet'**
  String get groupsNoSharedPlaces;

  /// Empty state for shared events.
  ///
  /// In en, this message translates to:
  /// **'No shared events yet'**
  String get groupsNoSharedEvents;

  /// Action to leave a group.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get groupsLeaveGroup;

  /// Title of the leave confirmation.
  ///
  /// In en, this message translates to:
  /// **'Leave {name}?'**
  String groupsLeaveTitle(String name);

  /// Body of the leave confirmation.
  ///
  /// In en, this message translates to:
  /// **'You stop seeing its places and events. You can join again with a new invite.'**
  String get groupsLeaveBody;

  /// Confirm button for leaving.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get groupsLeaveAction;

  /// Toast after leaving a group.
  ///
  /// In en, this message translates to:
  /// **'Left group'**
  String get groupsLeftToast;

  /// Action to delete a group.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get groupsDeleteGroup;

  /// Title of the delete confirmation for owners.
  ///
  /// In en, this message translates to:
  /// **'Delete the group instead?'**
  String get groupsDeleteTitle;

  /// Body of the delete confirmation.
  ///
  /// In en, this message translates to:
  /// **'Owners can\'t leave a group. Deleting it removes its events and places for everyone.'**
  String get groupsDeleteBody;

  /// Confirm button for deleting a group.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get groupsDeleteAction;

  /// Toast after deleting a group.
  ///
  /// In en, this message translates to:
  /// **'Group deleted'**
  String get groupsDeletedToast;

  /// Notice when the user is removed from a group.
  ///
  /// In en, this message translates to:
  /// **'Removed from {name}'**
  String groupsRemovedFrom(String name);

  /// Notice when a group was deleted.
  ///
  /// In en, this message translates to:
  /// **'{name} was deleted'**
  String groupsWasDeleted(String name);

  /// Polite skeleton label.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get uiLoading;

  /// Button that dismisses a toast or banner.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get uiDismiss;

  /// Visible marker for a required field.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get uiRequired;

  /// Spoken label of a required field.
  ///
  /// In en, this message translates to:
  /// **'{label}, required'**
  String uiRequiredLabel(String label);

  /// Announcement when a field hits its maximum length.
  ///
  /// In en, this message translates to:
  /// **'Character limit reached'**
  String get uiCharacterLimitReached;

  /// Label for read-only state.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get uiReadOnly;

  /// Step progress label.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String uiStepProgress(int step, int total);

  /// Role label: owner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get uiRoleOwner;

  /// Role label: editor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get uiRoleEditor;

  /// Role label: viewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get uiRoleViewer;

  /// Semantic label for the clear-text button.
  ///
  /// In en, this message translates to:
  /// **'Clear text'**
  String get uiClearText;

  /// Semantic label for the back button.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get uiBack;

  /// Semantic label for the info banner or toast icon.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get uiStatusInfo;

  /// Semantic label for the success banner or toast icon.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get uiStatusSuccess;

  /// Semantic label for the warning banner or toast icon.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get uiStatusWarning;

  /// Semantic label for the error banner or toast icon.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get uiStatusError;

  /// Semantic label for pinning a place to Home.
  ///
  /// In en, this message translates to:
  /// **'Pin {place} to Home'**
  String uiPinToHome(String place);

  /// Pin action label.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get uiAddPin;

  /// Flashlight toggle label.
  ///
  /// In en, this message translates to:
  /// **'Flashlight'**
  String get uiFlashlight;

  /// Place picker icon name: house.
  ///
  /// In en, this message translates to:
  /// **'House'**
  String get uiPlaceIconHouse;

  /// Place picker icon name: briefcase.
  ///
  /// In en, this message translates to:
  /// **'Briefcase'**
  String get uiPlaceIconBriefcase;

  /// Place picker icon name: graduation cap.
  ///
  /// In en, this message translates to:
  /// **'Graduation cap'**
  String get uiPlaceIconGraduationCap;

  /// Place picker icon name: barbell.
  ///
  /// In en, this message translates to:
  /// **'Barbell'**
  String get uiPlaceIconBarbell;

  /// Place picker icon name: coffee.
  ///
  /// In en, this message translates to:
  /// **'Coffee'**
  String get uiPlaceIconCoffee;

  /// Place picker icon name: first aid.
  ///
  /// In en, this message translates to:
  /// **'First aid'**
  String get uiPlaceIconFirstAid;

  /// Place picker icon name: shopping cart.
  ///
  /// In en, this message translates to:
  /// **'Shopping cart'**
  String get uiPlaceIconShoppingCart;

  /// Place picker icon name: tree.
  ///
  /// In en, this message translates to:
  /// **'Tree'**
  String get uiPlaceIconTree;

  /// Place picker icon name: airplane.
  ///
  /// In en, this message translates to:
  /// **'Airplane'**
  String get uiPlaceIconAirplane;

  /// Place picker icon name: fork and knife.
  ///
  /// In en, this message translates to:
  /// **'Fork and knife'**
  String get uiPlaceIconForkKnife;

  /// Place picker icon name: heart.
  ///
  /// In en, this message translates to:
  /// **'Heart'**
  String get uiPlaceIconHeart;

  /// Place picker icon name: star.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get uiPlaceIconStar;

  /// Place picker icon name: church.
  ///
  /// In en, this message translates to:
  /// **'Church'**
  String get uiPlaceIconChurch;

  /// Place picker icon name: open book.
  ///
  /// In en, this message translates to:
  /// **'Open book'**
  String get uiPlaceIconBookOpen;

  /// Place picker icon name: baby.
  ///
  /// In en, this message translates to:
  /// **'Baby'**
  String get uiPlaceIconBaby;

  /// Place picker icon name: dog.
  ///
  /// In en, this message translates to:
  /// **'Dog'**
  String get uiPlaceIconDog;

  /// Spoken label of a pinned place pill on Home; tapping it starts directions.
  ///
  /// In en, this message translates to:
  /// **'{name}, directions'**
  String homePinnedPillSemantics(String name);

  /// Spoken label of the + Pin pill on Home.
  ///
  /// In en, this message translates to:
  /// **'Pin a place to Home'**
  String get homePinAddSemantics;

  /// Title of the sheet that lists places to pin to Home.
  ///
  /// In en, this message translates to:
  /// **'Pin a place'**
  String get homePinSheetTitle;

  /// Heading of the pin sheet when every place is already pinned or none exist.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to pin'**
  String get homePinEmptyTitle;

  /// Line under the heading of the pin sheet when there is nothing to pin.
  ///
  /// In en, this message translates to:
  /// **'Add a place to pin it to Home.'**
  String get homePinEmptyBody;

  /// Spoken label of a place row in the pin sheet.
  ///
  /// In en, this message translates to:
  /// **'{name}, {address}'**
  String homePinRowSemantics(String name, String address);

  /// Settings root row and subpage large title: navigation settings.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get settingsRowNavigation;

  /// Settings root row and subpage large title: leave-by reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsRowReminders;

  /// Settings root row and subpage large title: calendar source and calendars.
  ///
  /// In en, this message translates to:
  /// **'Calendars'**
  String get settingsRowCalendars;

  /// Settings root row title: opens the groups hub.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get settingsRowGroups;

  /// Settings root row and subpage large title: Assisted Care.
  ///
  /// In en, this message translates to:
  /// **'Assisted Care'**
  String get settingsRowAssistedCare;

  /// Settings root row and subpage large title: appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsRowAppearance;

  /// Settings root row and subpage large title: about and support.
  ///
  /// In en, this message translates to:
  /// **'About & support'**
  String get settingsRowAbout;

  /// Settings root row value for an enabled feature.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsValueOn;

  /// Settings root row value for a disabled feature.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsValueOff;

  /// Settings root Reminders row value when leave-by alerts are on; minutes is the lead time.
  ///
  /// In en, this message translates to:
  /// **'On, {minutes} min'**
  String settingsRemindersValueOn(int minutes);

  /// Settings root Reminders row attention value (with a warning glyph) when leave-by alerts are on but OS notification permission is denied.
  ///
  /// In en, this message translates to:
  /// **'Notifications off'**
  String get settingsRemindersValueNotificationsOff;

  /// Settings root Groups row value; count is the number of groups.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No groups} =1{1 group} other{{count} groups}}'**
  String settingsGroupsCount(int count);

  /// Screen reader label of a settings root row.
  ///
  /// In en, this message translates to:
  /// **'{title}, {value}'**
  String settingsRowSemanticLabel(String title, String value);

  /// Section label above the travel mode segmented control.
  ///
  /// In en, this message translates to:
  /// **'Default travel mode'**
  String get settingsDefaultTravelModeSection;

  /// Short travel mode segment label: driving.
  ///
  /// In en, this message translates to:
  /// **'Drive'**
  String get settingsTravelSegmentDrive;

  /// Short travel mode segment label: public transit.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get settingsTravelSegmentTransit;

  /// Short travel mode segment label: walking.
  ///
  /// In en, this message translates to:
  /// **'Walk'**
  String get settingsTravelSegmentWalk;

  /// Short travel mode segment label: cycling.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get settingsTravelSegmentBike;

  /// Visible label of a leave-by lead time chip; minutes is the lead time.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String settingsLeadChip(int minutes);

  /// Screen reader label of a lead time chip; minutes is the lead time.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes before leave-by'**
  String settingsLeadChipSemantic(int minutes);

  /// Screen reader hint on the lead time chips while leave-by alerts are off.
  ///
  /// In en, this message translates to:
  /// **'Turn on leave-by alerts to change this'**
  String get settingsLeadChipsDisabledHint;

  /// Title of the notification permission status row on the Reminders page.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotificationsRowTitle;

  /// Value of the notification status row when permission is granted.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get settingsNotificationsAllowed;

  /// Warning banner on the Reminders page when notification permission is denied; paired with an Open settings action.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. Turn them on in Settings to get leave-by alerts.'**
  String get settingsNotificationsDeniedBanner;

  /// Banner on the Reminders page when notification permission has not been asked; paired with an Allow action.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications to get leave-by alerts'**
  String get settingsNotificationsNotAskedBanner;

  /// Polite screen reader announcement after the user allows notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications allowed'**
  String get settingsNotificationsAllowedAnnouncement;

  /// Polite screen reader announcement after the user does not allow notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get settingsNotificationsOffAnnouncement;

  /// Title of the confirmation sheet shown when turning off leave-by alerts.
  ///
  /// In en, this message translates to:
  /// **'Turn off reminders?'**
  String get settingsTurnOffRemindersTitle;

  /// Body of the turn off reminders confirmation sheet.
  ///
  /// In en, this message translates to:
  /// **'You won\'t get leave-by alerts, and any scheduled reminders will be cancelled.'**
  String get settingsTurnOffRemindersBody;

  /// Confirm button of the turn off reminders sheet.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get settingsTurnOffRemindersConfirm;

  /// Calendar source row text when the account is not connected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get settingsAccountNotConnected;

  /// Calendar source row text when the account needs to sign in again.
  ///
  /// In en, this message translates to:
  /// **'Needs sign-in'**
  String get settingsAccountNeedsSignIn;

  /// Calendar source row text while the account state is being refreshed.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get settingsAccountChecking;

  /// Calendars row state for a connected calendar whose account name is not known yet (e.g. restored offline).
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get settingsAccountConnected;

  /// Screen reader label of a calendar source row; state is the account label or connection state.
  ///
  /// In en, this message translates to:
  /// **'{source}, {state}'**
  String settingsSourceRowSemantic(String source, String state);

  /// Calendars page row: the calendar new events are added to.
  ///
  /// In en, this message translates to:
  /// **'Default for new events'**
  String get settingsDefaultCalendarTitle;

  /// Value of the default calendar row when no default is set.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get settingsDefaultCalendarNone;

  /// Note under the disabled default calendar row when no checked calendar is writable.
  ///
  /// In en, this message translates to:
  /// **'Check a calendar you can edit to choose a default'**
  String get settingsDefaultCalendarDisabledNote;

  /// Calendars page row: opens the calendar picker.
  ///
  /// In en, this message translates to:
  /// **'Choose calendars'**
  String get settingsChooseCalendarsTitle;

  /// Value of the Choose calendars row; count is the number of checked calendars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None selected} other{{count} selected}}'**
  String settingsChooseCalendarsValue(int count);

  /// Screen reader label of a calendar picker row.
  ///
  /// In en, this message translates to:
  /// **'{calendar}, {account}'**
  String settingsCalendarRowSemantic(String calendar, String account);

  /// Text button that removes a calendar account; source is the provider name.
  ///
  /// In en, this message translates to:
  /// **'Disconnect {source}'**
  String settingsDisconnectSource(String source);

  /// Section label above the calendar account rows on the Calendars settings page; the widget uppercases it for display.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get settingsAccountsTitle;

  /// Busy label of the Disconnect button while a calendar account is being disconnected; also the polite screen reader announcement without the ellipsis.
  ///
  /// In en, this message translates to:
  /// **'Disconnecting {source}…'**
  String settingsDisconnectingSource(String source);

  /// Polite screen reader announcement after a calendar account is disconnected when it was not the active source.
  ///
  /// In en, this message translates to:
  /// **'{source} disconnected'**
  String settingsSourceDisconnected(String source);

  /// Polite screen reader announcement after the active calendar source was disconnected and another source took over; source is the disconnected account, fallback the new active source.
  ///
  /// In en, this message translates to:
  /// **'{source} disconnected. {fallback} is now your calendar source.'**
  String settingsSourceDisconnectedFallback(String source, String fallback);

  /// Text button that opens the iOS settings for Apple calendar access.
  ///
  /// In en, this message translates to:
  /// **'Manage in iOS Settings'**
  String get settingsManageInIosSettings;

  /// Banner on the Calendars page when Apple calendar access is restricted.
  ///
  /// In en, this message translates to:
  /// **'Calendar access is restricted'**
  String get settingsCalendarAccessRestricted;

  /// Title of the remove calendar account confirmation sheet.
  ///
  /// In en, this message translates to:
  /// **'Remove calendar account?'**
  String get settingsRemoveAccountTitle;

  /// Body of the remove calendar account sheet; source is the provider name.
  ///
  /// In en, this message translates to:
  /// **'Events from {source} will disappear from NavigateMyDay. Nothing is deleted from your calendar.'**
  String settingsRemoveAccountBody(String source);

  /// Confirm button of the remove calendar account sheet.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsRemoveAccountConfirm;

  /// Polite screen reader announcement after the Assisted Care toggle is switched on.
  ///
  /// In en, this message translates to:
  /// **'Show later today, Show navigation pill and Assisted group are now available'**
  String get settingsAssistedCareRowsAvailableAnnouncement;

  /// Polite screen reader announcement after the Assisted Care toggle is switched on when there are no groups (no Assisted group row).
  ///
  /// In en, this message translates to:
  /// **'Show later today and Show navigation pill are now available'**
  String get settingsAssistedCareRowsAvailableNoGroupAnnouncement;

  /// Section label above the color theme cards.
  ///
  /// In en, this message translates to:
  /// **'Color theme'**
  String get settingsColorThemeSection;

  /// Section label above the Light, Dark, System segmented control.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get settingsModeSection;

  /// Screen reader label of a color theme card.
  ///
  /// In en, this message translates to:
  /// **'{scheme}, {description}'**
  String settingsThemeCardSemantic(String scheme, String description);

  /// Description read for the default color theme card.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get settingsThemeDescriptionDefault;

  /// About page row: opens the privacy page in the browser.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// About page static row; version is the app version, build is the build number.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ({build})'**
  String settingsVersion(String version, String build);

  /// Screen reader label of the About version row.
  ///
  /// In en, this message translates to:
  /// **'Version {version}, build {build}'**
  String settingsVersionSemantic(String version, String build);

  /// About page section label for debug rows (dev and demo only).
  ///
  /// In en, this message translates to:
  /// **'Debug'**
  String get settingsDebugSection;

  /// Onboarding welcome screen title.
  ///
  /// In en, this message translates to:
  /// **'Welcome to NavigateMyDay'**
  String get onbWelcomeTitle;

  /// Onboarding welcome screen body.
  ///
  /// In en, this message translates to:
  /// **'Your day\'s stops, travel times and directions in one place.'**
  String get onbWelcomeBody;

  /// Welcome feature row title: next stop.
  ///
  /// In en, this message translates to:
  /// **'See what\'s next'**
  String get onbFeatureNextTitle;

  /// Welcome feature row body: next stop.
  ///
  /// In en, this message translates to:
  /// **'Your next stop and when to leave, at a glance.'**
  String get onbFeatureNextBody;

  /// Welcome feature row title: places.
  ///
  /// In en, this message translates to:
  /// **'Save your places'**
  String get onbFeaturePlacesTitle;

  /// Welcome feature row body: places.
  ///
  /// In en, this message translates to:
  /// **'Pin the places you go to most.'**
  String get onbFeaturePlacesBody;

  /// Welcome feature row title: groups.
  ///
  /// In en, this message translates to:
  /// **'Plan together'**
  String get onbFeatureGroupsTitle;

  /// Welcome feature row body: groups.
  ///
  /// In en, this message translates to:
  /// **'Share places and events with family or carers.'**
  String get onbFeatureGroupsBody;

  /// Onboarding calendar step title.
  ///
  /// In en, this message translates to:
  /// **'Connect a calendar'**
  String get onbCalendarTitle;

  /// Onboarding calendar step body.
  ///
  /// In en, this message translates to:
  /// **'NavigateMyDay reads your events to plan your day. You can change this later in Settings.'**
  String get onbCalendarBody;

  /// Screen reader label for the calendar source option group.
  ///
  /// In en, this message translates to:
  /// **'Calendar source'**
  String get onbCalendarGroupLabel;

  /// Error shown when connecting a calendar source fails; source is the provider name.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect {source}. Try again or skip.'**
  String onbCalendarConnectError(String source);

  /// Onboarding location step title.
  ///
  /// In en, this message translates to:
  /// **'Live travel time'**
  String get onbLocationTitle;

  /// Onboarding location step body.
  ///
  /// In en, this message translates to:
  /// **'Allow location so NavigateMyDay can show how long the trip takes and when to leave.'**
  String get onbLocationBody;

  /// Button that requests location permission during onboarding.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get onbAllowLocation;

  /// Onboarding notifications step title.
  ///
  /// In en, this message translates to:
  /// **'Leave-by alerts'**
  String get onbNotificationsTitle;

  /// Onboarding notifications step body.
  ///
  /// In en, this message translates to:
  /// **'Get a reminder when it\'s time to leave for your next stop.'**
  String get onbNotificationsBody;

  /// Button that requests notification permission during onboarding.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get onbAllowNotifications;

  /// Onboarding maps step title.
  ///
  /// In en, this message translates to:
  /// **'Getting there'**
  String get onbMapsTitle;

  /// Onboarding maps step body.
  ///
  /// In en, this message translates to:
  /// **'Choose your maps app and how you usually travel.'**
  String get onbMapsBody;

  /// Label for the maps app option group in onboarding.
  ///
  /// In en, this message translates to:
  /// **'Maps app'**
  String get onbMapsAppLabel;

  /// Label for the travel mode option group in onboarding.
  ///
  /// In en, this message translates to:
  /// **'Default travel mode'**
  String get onbTravelModeLabel;

  /// Onboarding theme step title.
  ///
  /// In en, this message translates to:
  /// **'Choose a look'**
  String get onbThemeTitle;

  /// Onboarding theme step body.
  ///
  /// In en, this message translates to:
  /// **'You can change this any time in Settings.'**
  String get onbThemeBody;

  /// Label for the light/dark/system mode option group in onboarding.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get onbThemeModeLabel;

  /// Final onboarding button.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get onbFinish;

  /// Text button on the onboarding calendar step that moves on without connecting a calendar.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onbSkip;

  /// Text button on the onboarding location and notifications steps that moves on without asking for the permission.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get onbNotNow;

  /// Screen reader announcement when an onboarding step appears.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}: {heading}'**
  String onbStepAnnouncement(int step, int total, String heading);

  /// Screen reader label of the splash logo.
  ///
  /// In en, this message translates to:
  /// **'NavigateMyDay'**
  String get onbSplashLabel;

  /// Coach mark title shown after the navigation bar first hides.
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere to bring it back'**
  String get coachMarkTitle;

  /// Coach mark hint text.
  ///
  /// In en, this message translates to:
  /// **'You can keep it on screen in Settings.'**
  String get coachMarkHint;

  /// Coach mark dismiss button.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get coachMarkGotIt;

  /// Screen reader announcement when the coach mark appears.
  ///
  /// In en, this message translates to:
  /// **'The navigation bar hides when you\'re not using it. Tap anywhere to bring it back.'**
  String get coachMarkAnnouncement;

  /// Title of the Starting directions sheet.
  ///
  /// In en, this message translates to:
  /// **'Starting directions'**
  String get directionsSheetTitle;

  /// Button that opens the route in the chosen maps app.
  ///
  /// In en, this message translates to:
  /// **'Open in {app}'**
  String directionsOpenIn(String app);

  /// Label above the travel mode value in the Starting directions sheet.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get directionsModeLabel;

  /// Label above the estimated travel time in the Starting directions sheet.
  ///
  /// In en, this message translates to:
  /// **'ETA'**
  String get directionsEtaLabel;

  /// Estimated travel time in minutes, shown in the Starting directions sheet.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String directionsEtaMinutes(int minutes);

  /// Label above the suggested departure time in the Starting directions sheet.
  ///
  /// In en, this message translates to:
  /// **'Leave by'**
  String get directionsLeaveByLabel;

  /// Departure time value when the user should leave now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get directionsLeaveByNow;

  /// Hand-off screen status line showing the spoken direction sentence being announced.
  ///
  /// In en, this message translates to:
  /// **'Announcing: {sentence}'**
  String directionsAnnouncing(String sentence);

  /// Hand-off screen status while the direction announcement is being prepared.
  ///
  /// In en, this message translates to:
  /// **'Preparing announcement'**
  String get directionsPreparingAnnouncement;

  /// Hand-off screen status while the maps app is being opened.
  ///
  /// In en, this message translates to:
  /// **'Opening {app}…'**
  String directionsOpening(String app);

  /// Screen reader announcement when the maps app is being opened. Spoken form, no ellipsis.
  ///
  /// In en, this message translates to:
  /// **'Opening {app}'**
  String directionsOpeningAnnouncement(String app);

  /// Shown in place of the ETA while the travel time is being recalculated.
  ///
  /// In en, this message translates to:
  /// **'ETA updating'**
  String get directionsEtaUpdating;

  /// Screen reader label for the destination in the Starting directions sheet.
  ///
  /// In en, this message translates to:
  /// **'{title}, {address}'**
  String directionsDestinationSemantics(String title, String address);

  /// Screen reader label for the travel mode value.
  ///
  /// In en, this message translates to:
  /// **'Mode {mode}'**
  String directionsModeSemantics(String mode);

  /// Screen reader label for the estimated travel time.
  ///
  /// In en, this message translates to:
  /// **'ETA {minutes} minutes'**
  String directionsEtaSemantics(int minutes);

  /// Screen reader label for the suggested departure time.
  ///
  /// In en, this message translates to:
  /// **'Leave by {time}'**
  String directionsLeaveBySemantics(String time);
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
