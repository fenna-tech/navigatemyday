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
  String get appearanceColorSchemeLabel => 'Color scheme';

  @override
  String get appearanceColorSchemeEarth => 'Earth';

  @override
  String get appearanceColorSchemeForest => 'Forest';

  @override
  String get appearanceColorSchemeCoast => 'Coast';

  @override
  String get appearanceColorSchemeDusk => 'Dusk';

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
  String get appearanceShowPageBarTitle => 'Show navigation pill';

  @override
  String get appearanceShowPageBarSubtitle =>
      'Shows Places and Events in Assisted Care';

  @override
  String get appearanceAlwaysShowNavigationTitle => 'Always show navigation';

  @override
  String get appearanceAlwaysShowNavigationSubtitle =>
      'Keeps the navigation pill and message actions on screen';

  @override
  String get appearanceSectionAppIcon => 'App icon';

  @override
  String get appearanceIconStandard => 'Default';

  @override
  String get appearanceIconMonochrome => 'Monochrome';

  @override
  String get appearanceIconFounders => 'Founder\'s';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonMove => 'Move';

  @override
  String get commonClose => 'Close';

  @override
  String get commonBackTooltip => 'Back';

  @override
  String get mapsOpenFailed =>
      'Couldn\'t open Maps. Try again or check that a maps app is installed.';

  @override
  String get navTabNextUp => 'Next Up';

  @override
  String get navTabEvents => 'Events';

  @override
  String get navPillPlaces => 'Places';

  @override
  String get navPillHome => 'Home';

  @override
  String get navPillEvents => 'Events';

  @override
  String navPillItemSemantics(String name, int index, int count) {
    return '$name, tab $index of $count';
  }

  @override
  String get placesTitle => 'Places';

  @override
  String get placesAddAPlace => 'Add a place';

  @override
  String get placesAddTooltip => 'Add place';

  @override
  String get placesSearchHint => 'Search saved places';

  @override
  String get placesSearchLabel => 'Search places';

  @override
  String get placesSearchClear => 'Clear search';

  @override
  String get placesSectionMine => 'My places';

  @override
  String placesSectionShared(String group) {
    return 'Shared · $group';
  }

  @override
  String get placesNoneTitle => 'No saved places yet';

  @override
  String get placesNoneBody =>
      'Save the places you go to often and pin them to Home.';

  @override
  String get placesLoadFailed => 'Couldn\'t load your places.';

  @override
  String get placesRetry => 'Retry';

  @override
  String get placesForbidden =>
      'You don\'t have permission to change this place.';

  @override
  String get placesSaveFailed => 'Couldn\'t save this place. Try again.';

  @override
  String get placesDeleteFailed => 'Couldn\'t delete this place. Try again.';

  @override
  String get placesMoveFailed => 'Couldn\'t move this place. Try again.';

  @override
  String get placesMovedCopyRemains =>
      'Moved to the group, but the private copy is still on this device.';

  @override
  String get placesPinFailed => 'Couldn\'t update the pin. Try again.';

  @override
  String get placesPinnedToast => 'Pinned to Home';

  @override
  String get placesSavedToast => 'Place saved';

  @override
  String get placesUnpinTitle => 'Unpin from Home?';

  @override
  String placesUnpinBody(String name) {
    return '$name will no longer show on your Home screen.';
  }

  @override
  String get placesUnpinConfirm => 'Unpin';

  @override
  String get placesRowReadOnly => 'Read-only';

  @override
  String get placesNoMatchTitle => 'No places found';

  @override
  String get placesNoMatchBody => 'Try a different search.';

  @override
  String placesSearchResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
      zero: 'No places found',
    );
    return '$_temp0';
  }

  @override
  String get placesRefreshAction => 'Refresh';

  @override
  String get placesRefreshing => 'Refreshing';

  @override
  String get placesRefreshed => 'Updated';

  @override
  String get placeEditorTitleAdd => 'Add place';

  @override
  String get placeEditorTitleEdit => 'Edit place';

  @override
  String get placeEditorReadOnlyTitle => 'Place details';

  @override
  String get placeEditorNameLabel => 'Place name';

  @override
  String get placeEditorNameHint => 'Required';

  @override
  String get placeEditorAddressLabel => 'Address';

  @override
  String get placeEditorAddressHint => 'Address or landmark';

  @override
  String get placeEditorSuggestionsFailed =>
      'Couldn\'t load address suggestions. You can still type an address.';

  @override
  String get placeEditorGoogleAttribution => 'Powered by Google';

  @override
  String get placeEditorPinTitle => 'Pin to Home';

  @override
  String get placeEditorPinSubtitle => 'Shows on your Home screen';

  @override
  String get placeEditorIconLabel => 'Icon';

  @override
  String get placeEditorIconClearHint =>
      'Double tap to clear and use the map pin';

  @override
  String get placeEditorIconCleared => 'No icon, using the map pin';

  @override
  String get placeEditorSaveHintBoth => 'Add a name and an address to save';

  @override
  String get placeEditorSaveHintName => 'Add a name to save';

  @override
  String get placeEditorSaveHintAddress => 'Add an address to save';

  @override
  String get placeEditorSaving => 'Saving';

  @override
  String get placeEditorPhraseSemanticsHint =>
      'Say Take me to followed by this phrase';

  @override
  String get placeEditorSuggestionsLabel => 'Address suggestions';

  @override
  String placeEditorSuggestionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suggestions',
      one: '1 suggestion',
    );
    return '$_temp0';
  }

  @override
  String get placeEditorDiscardTitle => 'Discard changes?';

  @override
  String get placeEditorDiscardAction => 'Discard';

  @override
  String get placeEditorKeepEditing => 'Keep editing';

  @override
  String get placeEditorPhraseLabel => 'Siri phrase';

  @override
  String get placeEditorPhraseHint => 'Take me to ...';

  @override
  String get placeEditorMoveAction => 'Move to shared group';

  @override
  String get placeEditorMoveTitle => 'Move to shared group';

  @override
  String placeEditorMoveConfirmBody(String group) {
    return 'Move to $group? Everyone in $group will see this place. Voice phrase and category aren\'t shared.';
  }

  @override
  String get placeEditorDeleteAction => 'Delete place';

  @override
  String get placeEditorDeleteTitle => 'Delete this place?';

  @override
  String get placeEditorDeleteBody =>
      'This place will be removed from your saved places. This can\'t be undone.';

  @override
  String placeEditorDeleteSharedBody(String group) {
    return 'This removes it for everyone in $group. This can\'t be undone.';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionNavigation => 'Navigation';

  @override
  String get settingsSectionCalendarsGroups => 'Calendars & groups';

  @override
  String get settingsSectionAssistedCare => 'Assisted care';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsSectionSupport => 'Support & setup';

  @override
  String get settingsTravelModeTitle => 'Travel mode';

  @override
  String get settingsMapsAppTitle => 'Maps app';

  @override
  String get settingsLeaveByTitle => 'Leave-by alerts';

  @override
  String get settingsAutoStartNavigation => 'Auto-start navigation';

  @override
  String get settingsAutoStartNavigationSubtitle =>
      'Start directions right away when Maps supports it';

  @override
  String get settingsAnnounceDestination => 'Announce destination';

  @override
  String get settingsAnnounceDestinationSubtitle =>
      'Say where you\'re going before Maps opens';

  @override
  String get settingsCalendarSourceTitle => 'Calendar source';

  @override
  String get settingsSharedGroupsTitle => 'Shared groups';

  @override
  String settingsGroupsActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active groups',
      one: '1 active group',
    );
    return '$_temp0';
  }

  @override
  String get settingsAssistedCareTitle => 'Assisted Care';

  @override
  String get settingsSimpleDisplayTitle => 'Simple display';

  @override
  String get settingsShowLaterTodayTitle => 'Show later today';

  @override
  String get settingsAssistedGroupTitle => 'Assisted group';

  @override
  String get settingsAssistedGroupNone => 'None';

  @override
  String get settingsAssistedGroupSheetTitle => 'Assisted group';

  @override
  String get settingsAssistedGroupSheetMessage =>
      'Choose whose events and places this screen shows';

  @override
  String get settingsReplayOnboardingTitle => 'Replay onboarding';

  @override
  String get settingsPermissionPreviewTitle => 'Permission recovery preview';

  @override
  String get settingsTravelModeSheetTitle => 'Default Travel Mode';

  @override
  String get settingsTravelModeSheetMessage =>
      'Choose your primary transportation method';

  @override
  String get settingsMapsSheetTitle => 'Maps Application';

  @override
  String get settingsMapsSheetMessage =>
      'Select which app launches when starting directions';

  @override
  String get settingsTravelModeDriving => 'Driving';

  @override
  String get settingsTravelModeWalking => 'Walking';

  @override
  String get settingsTravelModeTransit => 'Transit';

  @override
  String get settingsTravelModeCycling => 'Cycling';

  @override
  String get settingsMapsAppleMaps => 'Apple Maps';

  @override
  String get settingsMapsGoogleMaps => 'Google Maps';

  @override
  String get calendarPickerTitle => 'Calendar Source';

  @override
  String get calendarPickerSourceApple => 'Apple';

  @override
  String get calendarPickerSourceGoogle => 'Google';

  @override
  String get calendarPickerSourceMicrosoft => 'Microsoft';

  @override
  String get calendarPickerNotSetUp => 'Calendar sync isn\'t set up yet';

  @override
  String calendarPickerRestricted(String state) {
    return 'Calendar access is restricted ($state).';
  }

  @override
  String get calendarPickerFixAccess => 'Fix access';

  @override
  String get calendarPickerNotAllowed =>
      'Calendar access hasn\'t been allowed yet.';

  @override
  String get calendarPickerAllow => 'Allow';

  @override
  String get calendarPickerPermissionFullAccess => 'Full Access';

  @override
  String get calendarPickerPermissionWriteOnly => 'Write Only';

  @override
  String get calendarPickerPermissionDenied => 'Denied';

  @override
  String get calendarPickerPermissionNotDetermined => 'Not Determined';

  @override
  String get calendarPickerSectionPrimary => 'Primary calendar';

  @override
  String get calendarPickerSectionExtra => 'Extra calendars';

  @override
  String get calendarPickerNoExtras => 'No additional calendars available.';

  @override
  String get calendarPickerReadOnly => 'Read-only calendar';

  @override
  String onboardingStepLabel(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onboardingBackTooltip => 'Back';

  @override
  String get onboardingWelcomeTitle => 'Know when to leave';

  @override
  String get onboardingWelcomeSummary =>
      'Your daily itinerary companion. See your day at a glance and arrive on time.';

  @override
  String get onboardingFeatureCalendarTitle => 'Apple, Google, or Outlook';

  @override
  String get onboardingFeatureCalendarBody =>
      'Choose the calendar provider you use.';

  @override
  String get onboardingFeatureRemindersTitle => 'Smart leave-by reminders';

  @override
  String get onboardingFeatureRemindersBody =>
      'Set leave-by reminders so you head out in good time.';

  @override
  String get onboardingFeatureGroupsTitle => 'Shared groups & Assisted Care';

  @override
  String get onboardingFeatureGroupsBody =>
      'Share itineraries with family, friends, or caregivers.';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingJoinGroup => 'Join a shared group';

  @override
  String get onboardingFinish => 'Finish setup';

  @override
  String get onboardingCalendarTitle => 'Connect Your Calendar';

  @override
  String get onboardingCalendarSummary =>
      'Select the calendar provider you use. You can change it later in Settings.';

  @override
  String get onboardingCalendarApple => 'Apple Calendar';

  @override
  String get onboardingCalendarAppleSubtitle => 'iCloud & iOS system calendars';

  @override
  String get onboardingCalendarGoogle => 'Google Calendar';

  @override
  String get onboardingCalendarGoogleSubtitle =>
      'Google Workspace & personal accounts';

  @override
  String get onboardingCalendarMicrosoft => 'Microsoft Outlook';

  @override
  String get onboardingCalendarMicrosoftSubtitle =>
      'Exchange & Office 365 work accounts';

  @override
  String get onboardingPreviewRecovery => 'Preview .writeOnly recovery';

  @override
  String get onboardingPermissionsTitle => 'Location & Leave-By Alerts';

  @override
  String get onboardingPermissionsSummary =>
      'Allow location and notifications to get leave-by alerts. Both are optional.';

  @override
  String get onboardingPermissionsNoteTitle => 'You stay in control';

  @override
  String get onboardingPermissionsNoteBody =>
      'You can change these permissions at any time in your device settings.';

  @override
  String get onboardingLocationTitle => 'Allow Location';

  @override
  String get onboardingLocationSubtitle => 'Used to plan your trips';

  @override
  String get onboardingAlertsTitle => 'Allow Leave-By Alerts';

  @override
  String get onboardingAlertsSubtitle =>
      'Reminds you before it is time to leave';

  @override
  String get onboardingMapsTitle => 'Maps & Mode';

  @override
  String get onboardingMapsSummary =>
      'Choose your default maps app and travel mode.';

  @override
  String get onboardingSectionMapsApp => 'Preferred maps app';

  @override
  String get onboardingSectionTravelMode => 'Default travel mode';

  @override
  String get onboardingSectionAssistedCare => 'Assisted care';

  @override
  String get onboardingAssistedCareTitle => 'Assisted Care Mode';

  @override
  String get onboardingAssistedCareSubtitle =>
      'Simplified view for family caregivers';

  @override
  String get permissionRecoveryTitle => 'Allow full calendar access';

  @override
  String get permissionRecoveryDescription =>
      'NavigateMyDay needs full calendar access to show your upcoming events and plan when to leave.';

  @override
  String get permissionRecoveryHeader => 'How to restore access';

  @override
  String get permissionRecoveryIosStep1Title => '1. Open iOS Settings';

  @override
  String get permissionRecoveryIosStep1Body =>
      'Navigate to the main Settings app on your iOS device.';

  @override
  String get permissionRecoveryIosStep2Title =>
      '2. Tap NavigateMyDay > Calendars';

  @override
  String get permissionRecoveryIosStep2Body =>
      'Find NavigateMyDay in the app list and open Calendars.';

  @override
  String get permissionRecoveryIosStep3Title => '3. Select Full Access';

  @override
  String get permissionRecoveryIosStep3Body =>
      'Change permissions from None or Write Only to Full Access.';

  @override
  String get permissionRecoveryIosOpenSettings => 'Open iOS Settings';

  @override
  String get permissionRecoveryAndroidStep1Title => '1. Open Settings';

  @override
  String get permissionRecoveryAndroidStep1Body =>
      'Open the Settings app on your device.';

  @override
  String get permissionRecoveryAndroidStep2Title =>
      '2. Tap Apps > NavigateMyDay';

  @override
  String get permissionRecoveryAndroidStep2Body =>
      'Find NavigateMyDay in the app list and open it.';

  @override
  String get permissionRecoveryAndroidStep3Title =>
      '3. Tap Permissions > Calendar';

  @override
  String get permissionRecoveryAndroidStep3Body =>
      'Allow calendar access for NavigateMyDay.';

  @override
  String get permissionRecoveryAndroidOpenSettings => 'Open Settings';

  @override
  String get permissionRecoveryGrantPreview => 'Grant Full Access (Preview)';

  @override
  String get assistedCareHeading => 'Your next stop';

  @override
  String get assistedCareSettingsTooltip => 'Open settings';

  @override
  String get assistedCareBackTooltip => 'Back';

  @override
  String get assistedCareTakeMeThere => 'Take me there';

  @override
  String assistedCareStartsAt(String time) {
    return 'Starts at $time';
  }

  @override
  String assistedCareStartedAt(String time) {
    return 'Started $time';
  }

  @override
  String assistedCareHeroMeta(String range, String address) {
    return '$range · $address';
  }

  @override
  String get assistedCareAllClearTitle => 'You\'re all clear today';

  @override
  String get assistedCareAllClearBody =>
      'Tap any saved place below for directions.';

  @override
  String get assistedCareLaterToday => 'Later today';

  @override
  String assistedCareLaterRow(String time, String title) {
    return '$time · $title';
  }

  @override
  String get assistedCareSavedPlaces => 'Saved places';

  @override
  String assistedCareGroupPlaces(String group) {
    return '$group places';
  }

  @override
  String get eventSaveFailed =>
      'Couldn\'t save the event. Check your connection and try again.';

  @override
  String get eventReadOnly => 'This calendar is read-only.';

  @override
  String get eventDeleteFailed => 'Couldn\'t delete the event. Try again.';

  @override
  String get calendarAccountSection => 'Account';

  @override
  String calendarConnect(String provider) {
    return 'Connect $provider';
  }

  @override
  String get calendarConnecting => 'Connecting…';

  @override
  String get calendarConnectFailed =>
      'Couldn\'t connect. Check your connection and try again.';

  @override
  String get calendarDisconnect => 'Disconnect';

  @override
  String calendarDisconnectConfirmTitle(String provider) {
    return 'Disconnect $provider?';
  }

  @override
  String get calendarDisconnectConfirmBody =>
      'Events from this account will be removed from NavigateMyDay. Nothing is deleted from your calendar.';

  @override
  String calendarDisconnectConfirmBodyFallback(String fallback) {
    return 'Events from this account will be removed from NavigateMyDay. Nothing is deleted from your calendar. $fallback will become your calendar source.';
  }

  @override
  String get calendarDisconnectFailed => 'Couldn\'t disconnect. Try again.';

  @override
  String calendarNeedsReauth(String provider) {
    return 'Your $provider sign-in expired.';
  }

  @override
  String get calendarSignInAgain => 'Sign in again';

  @override
  String get calendarAdminConsent =>
      'Your organization needs to approve NavigateMyDay. Ask your IT admin.';

  @override
  String get calendarManageInSettings => 'Manage in iOS Settings';

  @override
  String get calendarAllowAccess => 'Allow calendar access';

  @override
  String eventsLastUpdated(String time) {
    return 'Offline · Last updated $time';
  }

  @override
  String get eventsOffline => 'Offline · Showing saved events';

  @override
  String announceDestinationNamed(String name, String address) {
    return 'Heading to $name, at $address.';
  }

  @override
  String announceDestinationAddressOnly(String address) {
    return 'Heading to $address.';
  }

  @override
  String announcePlaceName(String name) {
    return 'Heading to $name.';
  }

  @override
  String announceEventArea(String title, String area) {
    return 'Heading to $title. In the area of: $area.';
  }

  @override
  String announceTitleOnly(String title) {
    return 'Heading to $title.';
  }

  @override
  String get qrScanTitle => 'Scan invite QR code';

  @override
  String get qrScanHint =>
      'Point the camera at the QR code on the group\'s invite screen.';

  @override
  String get qrScanNotInvite => 'This QR code isn\'t a NavigateMyDay invite.';

  @override
  String get qrScanEnterCode => 'Enter code instead';

  @override
  String get qrScanCancel => 'Cancel';

  @override
  String get qrScanTorchOn => 'Turn on flashlight';

  @override
  String get qrScanTorchOff => 'Turn off flashlight';

  @override
  String get qrScanPermissionDenied => 'Camera access is off';

  @override
  String get qrScanPermissionDeniedBody =>
      'To scan invite codes, allow camera access for NavigateMyDay in Settings. You can also enter the code by hand.';

  @override
  String get qrScanCameraUnavailable =>
      'The camera isn\'t available right now. Enter the code by hand instead.';

  @override
  String inviteShareSubject(String groupName) {
    return 'Join $groupName on NavigateMyDay';
  }

  @override
  String get inviteShareFailed =>
      'Couldn\'t open the share sheet. Use Copy link instead.';

  @override
  String inviteShareText(String groupName, String url) {
    return 'Join my group \"$groupName\" on NavigateMyDay: $url';
  }

  @override
  String inviteQrSemantics(String groupName) {
    return 'QR code to join $groupName';
  }

  @override
  String reminderTitle(int leadMinutes, String eventTitle) {
    return 'Leave in $leadMinutes min for $eventTitle';
  }

  @override
  String reminderBody(int travelMinutes, String location) {
    return '$travelMinutes min trip to $location';
  }

  @override
  String get settingsLeaveByLeadLabel => 'Remind me';

  @override
  String settingsLeaveByLeadValue(int minutes) {
    return '$minutes min before leave-by';
  }

  @override
  String get settingsLeaveByLeadPickerTitle => 'Remind me before leave-by';

  @override
  String get settingsRemindersPermissionHint =>
      'Allow notifications to get reminders';

  @override
  String get settingsRemindersPermissionAllow => 'Allow';

  @override
  String get permissionRecoveryNotificationsTitle => 'Allow notifications';

  @override
  String get permissionRecoveryNotificationsDescription =>
      'NavigateMyDay needs notifications to remind you when it is time to leave.';

  @override
  String get permissionRecoveryIosNotificationsStep2Title =>
      '2. Tap NavigateMyDay > Notifications';

  @override
  String get permissionRecoveryIosNotificationsStep2Body =>
      'Find NavigateMyDay in the app list and open Notifications.';

  @override
  String get permissionRecoveryIosNotificationsStep3Title =>
      '3. Turn on Allow Notifications';

  @override
  String get permissionRecoveryIosNotificationsStep3Body =>
      'Switch on Allow Notifications to get leave-by reminders.';

  @override
  String get permissionRecoveryAndroidNotificationsStep3Title =>
      '3. Tap Permissions > Notifications';

  @override
  String get permissionRecoveryAndroidNotificationsStep3Body =>
      'Allow notifications for NavigateMyDay.';

  @override
  String get eventsPermissionNotDeterminedTitle => 'Allow calendar access';

  @override
  String get eventsPermissionNotDeterminedBody =>
      'NavigateMyDay needs your calendar to show upcoming events.';

  @override
  String get eventsPermissionAllow => 'Allow';

  @override
  String get eventsPermissionWriteOnly =>
      'Write-only calendar access. Cannot read upcoming events.';

  @override
  String get eventsPermissionDenied =>
      'Calendar access denied. Tap Fix to enable access.';

  @override
  String get eventsPermissionFix => 'Fix';

  @override
  String get eventsDeleteConfirmTitle => 'Delete event?';

  @override
  String eventsDeleteConfirmBody(String title) {
    return 'This removes \"$title\" from your calendar.';
  }

  @override
  String homeHeroOverline(String mode) {
    return 'Next stop · $mode';
  }

  @override
  String homeStartsAt(String time) {
    return 'Starts at $time';
  }

  @override
  String homeStartedAt(String time) {
    return 'Started $time';
  }

  @override
  String homeEtaPill(int minutes) {
    return '$minutes min';
  }

  @override
  String get homeStartDirections => 'Start directions';

  @override
  String homeDetailModeEta(String mode, int minutes) {
    return '$mode · $minutes min ETA';
  }

  @override
  String get homeEmptyTitle => 'You\'re all clear for today';

  @override
  String get homeEmptyBody =>
      'No remaining stops with addresses on today\'s schedule.';

  @override
  String get homeViewEvents => 'View Events';

  @override
  String get homeSavedPlaces => 'Saved Places';

  @override
  String get homeHeaderEyebrow => 'Today';

  @override
  String homeHeaderDateSemantics(String date) {
    return 'Today, $date';
  }

  @override
  String get eventsAddEventLabel => 'Add event';

  @override
  String get eventsRefreshing => 'Updating events…';

  @override
  String get eventsRefreshAction => 'Refresh';

  @override
  String get eventsRefreshingAnnouncement => 'Updating events';

  @override
  String get eventsRefreshedAnnouncement => 'Events updated';

  @override
  String get eventsLoadingLabel => 'Loading events';

  @override
  String get eventsUndoDeleteAction => 'Undo delete';

  @override
  String get eventsSyncNeedsReauth =>
      'Sign in again to keep your calendar up to date.';

  @override
  String get eventsSyncAdminConsent =>
      'Your organization\'s admin needs to approve calendar access.';

  @override
  String get eventsSyncDenied => 'Calendar access was denied. Try again later.';

  @override
  String get eventsSyncFailed =>
      'Couldn\'t update events. Showing saved events.';

  @override
  String get eventsSyncRetry => 'Retry';

  @override
  String get eventsOfflineAnnouncement =>
      'You are offline. Showing saved data.';

  @override
  String get eventsOnlineAnnouncement => 'Back online';

  @override
  String get eventModeByDrive => 'by car';

  @override
  String get eventModeByTransit => 'by transit';

  @override
  String get eventModeByWalk => 'on foot';

  @override
  String get eventModeByBike => 'by bike';

  @override
  String eventEtaMinutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String eventEtaSpoken(int minutes, String modePhrase) {
    return '$minutes minutes $modePhrase';
  }

  @override
  String get eventRowGroupBadge => 'Group';

  @override
  String eventTravelLeaveBySpoken(String eta, String time) {
    return '$eta, leave by $time';
  }

  @override
  String eventTravelLeaveNowSpoken(String eta) {
    return '$eta, leave now';
  }

  @override
  String get eventDetailModeTitle => 'Travel mode for this event';

  @override
  String eventDetailModeCaption(String mode) {
    return 'Default is $mode. Pick another mode to override it here.';
  }

  @override
  String get eventDetailResetMode => 'Reset to default';

  @override
  String get eventDetailReadOnlyNote => 'Read-only calendar';

  @override
  String get eventDetailNoLocationHint => 'Add a location to get directions';

  @override
  String get eventDetailRemovedAnnouncement => 'This event was removed';

  @override
  String get eventsDeleteConfirmAction => 'Delete event';

  @override
  String get eventDeletedToast => 'Event deleted';

  @override
  String get eventDeletedAnnouncement => 'Event deleted. Undo is available.';

  @override
  String get eventUndoAction => 'Undo';

  @override
  String eventRestoredAnnouncement(String title) {
    return '$title restored';
  }

  @override
  String get eventEditorNewTitle => 'New event';

  @override
  String get eventEditorEditTitle => 'Edit event';

  @override
  String get eventEditorTitleLabel => 'Title';

  @override
  String get eventEditorLocationLabel => 'Location';

  @override
  String get eventEditorStartsLabel => 'Starts';

  @override
  String get eventEditorEndsLabel => 'Ends';

  @override
  String get eventEditorCalendarLabel => 'Calendar';

  @override
  String get eventEditorTravelModeLabel => 'Travel mode';

  @override
  String get eventEditorSaveHint => 'Add a title to save';

  @override
  String eventEditorStartDateLabel(String date) {
    return 'Start date, $date';
  }

  @override
  String eventEditorStartTimeLabel(String time) {
    return 'Start time, $time';
  }

  @override
  String eventEditorEndDateLabel(String date) {
    return 'End date, $date';
  }

  @override
  String eventEditorEndTimeLabel(String time) {
    return 'End time, $time';
  }

  @override
  String eventEditorCalendarSpoken(String name) {
    return 'Calendar, $name';
  }

  @override
  String get eventPickerDone => 'Done';

  @override
  String get eventEditorSaveError => 'Couldn\'t save this event. Try again.';

  @override
  String get eventAddedToast => 'Event added';

  @override
  String get eventEditorDiscardTitle => 'Discard changes?';

  @override
  String get eventEditorDiscardBody =>
      'Your changes to this event will be lost.';

  @override
  String get eventEditorDiscardAction => 'Discard';

  @override
  String get eventEditorKeepEditing => 'Keep editing';

  @override
  String get eventsEmptyTitle => 'No events scheduled';

  @override
  String get eventsEmptyBody =>
      'Your upcoming appointments for the next 30 days will appear here.';

  @override
  String get eventsAllDay => 'All day';

  @override
  String eventsDayToday(String date) {
    return 'Today · $date';
  }

  @override
  String eventsDayTomorrow(String date) {
    return 'Tomorrow · $date';
  }

  @override
  String get eventModeDrive => 'Drive';

  @override
  String get eventModeTransit => 'Transit';

  @override
  String get eventModeWalk => 'Walk';

  @override
  String get eventModeBike => 'Bike';

  @override
  String get eventDetailEdit => 'Edit';

  @override
  String get eventDetailDelete => 'Delete';

  @override
  String get eventDetailDirections => 'Directions';

  @override
  String get eventEditorTitleHint => 'Event title';

  @override
  String get eventEditorLocationHint => 'Add a location';

  @override
  String get eventEditorPrimaryCalendar => 'Primary calendar';

  @override
  String homeLeaveBy(String time) {
    return 'Leave by $time';
  }

  @override
  String get homeLeaveNow => 'Leave now';

  @override
  String homeEtaLive(int minutes) {
    return 'Live ETA $minutes min';
  }

  @override
  String homeEtaPlain(int minutes) {
    return 'ETA $minutes min';
  }

  @override
  String homeEtaLiveSpoken(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'Live ETA $_temp0';
  }

  @override
  String homeEtaPlainSpoken(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'ETA $_temp0';
  }

  @override
  String homeEtaMinutesSpoken(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String homeHeroOverlineSpoken(String mode) {
    return 'Next stop, $mode';
  }

  @override
  String get homeEtaUpdating => 'Updating travel time…';

  @override
  String get homeEtaUpdatingLabel => 'Updating travel time';

  @override
  String get homeDirections => 'Directions';

  @override
  String homeDirectionsTo(String title) {
    return 'Directions to $title';
  }

  @override
  String get homeLaterTodayHeading => 'Later today';

  @override
  String homeLaterSubtitle(String time, String location) {
    return '$time · $location';
  }

  @override
  String homeNextStopAnnouncement(String title) {
    return 'Next stop: $title';
  }

  @override
  String get homeOfflineBannerTitle => 'You\'re offline';

  @override
  String get homeOfflineBanner => 'Showing saved events and places.';

  @override
  String get homeCalendarFailedTitle => 'Couldn\'t load your calendar';

  @override
  String get homeCalendarFailed => 'Try again in a moment.';

  @override
  String get homeLocationOffBannerTitle => 'Location is off';

  @override
  String get homeLocationOffBanner => 'Turn it on for live travel time.';

  @override
  String get homeOpenSettings => 'Open settings';

  @override
  String groupsRemovedNotice(String name) {
    return 'You\'re no longer in \"$name\".';
  }

  @override
  String get groupsFailureOffline =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get groupsFailureTimeout =>
      'The server took too long to respond. Try again.';

  @override
  String get groupsFailureUnauthorized =>
      'You no longer have access to this group.';

  @override
  String get groupsFailureForbidden => 'You don\'t have permission to do that.';

  @override
  String get groupsFailureNotFound => 'This group or item no longer exists.';

  @override
  String get groupsFailureConflict =>
      'This was changed somewhere else. Refresh and try again.';

  @override
  String get groupsFailureGone =>
      'Your groups are out of date. Pull down to refresh.';

  @override
  String get groupsFailureBadRequest =>
      'Something about that didn\'t look right. Check it and try again.';

  @override
  String get groupsFailureGeneric =>
      'Something went wrong on our end. Try again in a moment.';

  @override
  String get groupsFailureStorage =>
      'Couldn\'t read secure storage on this device.';

  @override
  String get groupsTitle => 'Groups';

  @override
  String get groupsCreateGroup => 'Create group';

  @override
  String get groupsJoinGroup => 'Join group';

  @override
  String get groupsEmptyTitle => 'No shared groups yet';

  @override
  String get groupsEmptyBody =>
      'Create a group to share places and events, or join one with an invite code.';

  @override
  String get groupsLoading => 'Loading groups';

  @override
  String get groupsSyncFailedTitle => 'Couldn\'t sync groups';

  @override
  String get groupsRetry => 'Retry';

  @override
  String get groupsRefresh => 'Refresh';

  @override
  String groupsMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String groupsRowSemantics(String name, String role) {
    return '$name, $role';
  }

  @override
  String groupsRowSemanticsWithMembers(
    String name,
    String role,
    String members,
  ) {
    return '$name, $role, $members';
  }

  @override
  String get groupsCreateTitle => 'New group';

  @override
  String get groupsNameLabel => 'Name';

  @override
  String get groupsCreateAction => 'Create';

  @override
  String get groupsCreateDisabledHint => 'Add a name to create the group';

  @override
  String get groupsCancel => 'Cancel';

  @override
  String get groupsCreatedTitle => 'Group created';

  @override
  String groupsCreatedBody(String name) {
    return 'Share this code or link so others can join $name.';
  }

  @override
  String groupsInviteTitle(String name) {
    return 'Invite to $name';
  }

  @override
  String groupsInviteQrLabel(String name) {
    return 'Invite QR code for $name';
  }

  @override
  String get groupsInviteCodeLabel => 'Invite code';

  @override
  String get groupsInviteLinkLabel => 'Invite link';

  @override
  String get groupsShare => 'Share';

  @override
  String get groupsCopy => 'Copy';

  @override
  String get groupsInviteLinkCopied => 'Invite link copied';

  @override
  String get groupsDone => 'Done';

  @override
  String get groupsRotateCode => 'Rotate join code';

  @override
  String get groupsRotateCodeTitle => 'Rotate the join code?';

  @override
  String get groupsRotateCodeBody =>
      'The old code and link stop working. People already in the group stay in it.';

  @override
  String get groupsRotateCodeAction => 'Rotate';

  @override
  String get groupsCodeRotated => 'Join code rotated';

  @override
  String get groupsJoinTitle => 'Join a group';

  @override
  String get groupsJoinAsViewer => 'Join as viewer';

  @override
  String get groupsJoinAsViewerHint => 'You can view but not edit';

  @override
  String get groupsScanQr => 'Scan QR code';

  @override
  String get groupsJoinAction => 'Join';

  @override
  String get groupsJoinDisabledHint =>
      'Enter the invite code, at least 4 characters';

  @override
  String get groupsCodeNotFound => 'Code not found';

  @override
  String groupsCodePrefilled(String code) {
    return 'Invite code $code filled in. Choose Join to continue.';
  }

  @override
  String get groupsCodeFound => 'Invite code found';

  @override
  String groupsJoinedTitle(String name) {
    return 'Joined $name';
  }

  @override
  String get groupsViewGroup => 'View group';

  @override
  String get groupsScanViewfinder =>
      'Camera viewfinder. Point at the invite QR code.';

  @override
  String groupsYourRole(String role) {
    return 'Your role: $role';
  }

  @override
  String get groupsMembers => 'Members';

  @override
  String get groupsLoadingMembers => 'Loading members';

  @override
  String get groupsMembersFailed => 'Couldn\'t load members';

  @override
  String groupsMemberYou(String name) {
    return '$name (you)';
  }

  @override
  String groupsMemberRowSemantics(String name, String role) {
    return '$name, $role';
  }

  @override
  String get groupsRemoveMemberHint => 'Remove from group';

  @override
  String groupsRemoveMemberTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get groupsRemoveMemberBody =>
      'They lose access to this group\'s places and events.';

  @override
  String get groupsRemoveMemberAction => 'Remove';

  @override
  String groupsMemberRemoved(String name) {
    return 'Removed $name';
  }

  @override
  String get groupsInvite => 'Invite';

  @override
  String get groupsSharedPlaces => 'Shared places';

  @override
  String get groupsSharedEvents => 'Shared events';

  @override
  String get groupsNoSharedPlaces => 'No shared places yet';

  @override
  String get groupsNoSharedEvents => 'No shared events yet';

  @override
  String get groupsLeaveGroup => 'Leave group';

  @override
  String groupsLeaveTitle(String name) {
    return 'Leave $name?';
  }

  @override
  String get groupsLeaveBody =>
      'You stop seeing its places and events. You can join again with a new invite.';

  @override
  String get groupsLeaveAction => 'Leave';

  @override
  String get groupsLeftToast => 'Left group';

  @override
  String get groupsDeleteGroup => 'Delete group';

  @override
  String get groupsDeleteTitle => 'Delete the group instead?';

  @override
  String get groupsDeleteBody =>
      'Owners can\'t leave a group. Deleting it removes its events and places for everyone.';

  @override
  String get groupsDeleteAction => 'Delete group';

  @override
  String get groupsDeletedToast => 'Group deleted';

  @override
  String groupsRemovedFrom(String name) {
    return 'Removed from $name';
  }

  @override
  String groupsWasDeleted(String name) {
    return '$name was deleted';
  }

  @override
  String get uiLoading => 'Loading';

  @override
  String get uiDismiss => 'Dismiss';

  @override
  String get uiRequired => 'Required';

  @override
  String uiRequiredLabel(String label) {
    return '$label, required';
  }

  @override
  String get uiCharacterLimitReached => 'Character limit reached';

  @override
  String get uiReadOnly => 'Read-only';

  @override
  String uiStepProgress(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get uiRoleOwner => 'Owner';

  @override
  String get uiRoleEditor => 'Editor';

  @override
  String get uiRoleViewer => 'Viewer';

  @override
  String get uiClearText => 'Clear text';

  @override
  String get uiBack => 'Back';

  @override
  String get uiStatusInfo => 'Info';

  @override
  String get uiStatusSuccess => 'Success';

  @override
  String get uiStatusWarning => 'Warning';

  @override
  String get uiStatusError => 'Error';

  @override
  String uiPinToHome(String place) {
    return 'Pin $place to Home';
  }

  @override
  String get uiAddPin => 'Pin';

  @override
  String get uiFlashlight => 'Flashlight';

  @override
  String get uiPlaceIconHouse => 'House';

  @override
  String get uiPlaceIconBriefcase => 'Briefcase';

  @override
  String get uiPlaceIconGraduationCap => 'Graduation cap';

  @override
  String get uiPlaceIconBarbell => 'Barbell';

  @override
  String get uiPlaceIconCoffee => 'Coffee';

  @override
  String get uiPlaceIconFirstAid => 'First aid';

  @override
  String get uiPlaceIconShoppingCart => 'Shopping cart';

  @override
  String get uiPlaceIconTree => 'Tree';

  @override
  String get uiPlaceIconAirplane => 'Airplane';

  @override
  String get uiPlaceIconForkKnife => 'Fork and knife';

  @override
  String get uiPlaceIconHeart => 'Heart';

  @override
  String get uiPlaceIconStar => 'Star';

  @override
  String get uiPlaceIconChurch => 'Church';

  @override
  String get uiPlaceIconBookOpen => 'Open book';

  @override
  String get uiPlaceIconBaby => 'Baby';

  @override
  String get uiPlaceIconDog => 'Dog';

  @override
  String homePinnedPillSemantics(String name) {
    return '$name, directions';
  }

  @override
  String get homePinAddSemantics => 'Pin a place to Home';

  @override
  String get homePinSheetTitle => 'Pin a place';

  @override
  String get homePinEmptyTitle => 'Nothing left to pin';

  @override
  String get homePinEmptyBody => 'Add a place to pin it to Home.';

  @override
  String homePinRowSemantics(String name, String address) {
    return '$name, $address';
  }

  @override
  String get settingsRowNavigation => 'Navigation';

  @override
  String get settingsRowReminders => 'Reminders';

  @override
  String get settingsRowCalendars => 'Calendars';

  @override
  String get settingsRowGroups => 'Groups';

  @override
  String get settingsRowAssistedCare => 'Assisted Care';

  @override
  String get settingsRowAppearance => 'Appearance';

  @override
  String get settingsRowAbout => 'About & support';

  @override
  String get settingsValueOn => 'On';

  @override
  String get settingsValueOff => 'Off';

  @override
  String settingsRemindersValueOn(int minutes) {
    return 'On, $minutes min';
  }

  @override
  String get settingsRemindersValueNotificationsOff => 'Notifications off';

  @override
  String settingsGroupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
      zero: 'No groups',
    );
    return '$_temp0';
  }

  @override
  String settingsRowSemanticLabel(String title, String value) {
    return '$title, $value';
  }

  @override
  String get settingsDefaultTravelModeSection => 'Default travel mode';

  @override
  String get settingsTravelSegmentDrive => 'Drive';

  @override
  String get settingsTravelSegmentTransit => 'Transit';

  @override
  String get settingsTravelSegmentWalk => 'Walk';

  @override
  String get settingsTravelSegmentBike => 'Bike';

  @override
  String settingsLeadChip(int minutes) {
    return '$minutes min';
  }

  @override
  String settingsLeadChipSemantic(int minutes) {
    return '$minutes minutes before leave-by';
  }

  @override
  String get settingsLeadChipsDisabledHint =>
      'Turn on leave-by alerts to change this';

  @override
  String get settingsNotificationsRowTitle => 'Notifications';

  @override
  String get settingsNotificationsAllowed => 'Allowed';

  @override
  String get settingsNotificationsDeniedBanner =>
      'Notifications are off. Turn them on in Settings to get leave-by alerts.';

  @override
  String get settingsNotificationsNotAskedBanner =>
      'Allow notifications to get leave-by alerts';

  @override
  String get settingsNotificationsAllowedAnnouncement =>
      'Notifications allowed';

  @override
  String get settingsNotificationsOffAnnouncement => 'Notifications are off';

  @override
  String get settingsTurnOffRemindersTitle => 'Turn off reminders?';

  @override
  String get settingsTurnOffRemindersBody =>
      'You won\'t get leave-by alerts, and any scheduled reminders will be cancelled.';

  @override
  String get settingsTurnOffRemindersConfirm => 'Turn off';

  @override
  String get settingsAccountNotConnected => 'Not connected';

  @override
  String get settingsAccountNeedsSignIn => 'Needs sign-in';

  @override
  String get settingsAccountChecking => 'Checking…';

  @override
  String get settingsAccountConnected => 'Connected';

  @override
  String settingsSourceRowSemantic(String source, String state) {
    return '$source, $state';
  }

  @override
  String get settingsDefaultCalendarTitle => 'Default for new events';

  @override
  String get settingsDefaultCalendarNone => 'None';

  @override
  String get settingsDefaultCalendarDisabledNote =>
      'Check a calendar you can edit to choose a default';

  @override
  String get settingsChooseCalendarsTitle => 'Choose calendars';

  @override
  String settingsChooseCalendarsValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      zero: 'None selected',
    );
    return '$_temp0';
  }

  @override
  String settingsCalendarRowSemantic(String calendar, String account) {
    return '$calendar, $account';
  }

  @override
  String settingsDisconnectSource(String source) {
    return 'Disconnect $source';
  }

  @override
  String get settingsAccountsTitle => 'Accounts';

  @override
  String settingsDisconnectingSource(String source) {
    return 'Disconnecting $source…';
  }

  @override
  String settingsSourceDisconnected(String source) {
    return '$source disconnected';
  }

  @override
  String settingsSourceDisconnectedFallback(String source, String fallback) {
    return '$source disconnected. $fallback is now your calendar source.';
  }

  @override
  String get settingsManageInIosSettings => 'Manage in iOS Settings';

  @override
  String get settingsCalendarAccessRestricted =>
      'Calendar access is restricted';

  @override
  String get settingsRemoveAccountTitle => 'Remove calendar account?';

  @override
  String settingsRemoveAccountBody(String source) {
    return 'Events from $source will disappear from NavigateMyDay. Nothing is deleted from your calendar.';
  }

  @override
  String get settingsRemoveAccountConfirm => 'Remove';

  @override
  String get settingsAssistedCareRowsAvailableAnnouncement =>
      'Show later today, Show navigation pill and Assisted group are now available';

  @override
  String get settingsAssistedCareRowsAvailableNoGroupAnnouncement =>
      'Show later today and Show navigation pill are now available';

  @override
  String get settingsColorThemeSection => 'Color theme';

  @override
  String get settingsModeSection => 'Mode';

  @override
  String settingsThemeCardSemantic(String scheme, String description) {
    return '$scheme, $description';
  }

  @override
  String get settingsThemeDescriptionDefault => 'Default';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String settingsVersion(String version, String build) {
    return 'Version $version ($build)';
  }

  @override
  String settingsVersionSemantic(String version, String build) {
    return 'Version $version, build $build';
  }

  @override
  String get settingsDebugSection => 'Debug';

  @override
  String get onbWelcomeTitle => 'Welcome to NavigateMyDay';

  @override
  String get onbWelcomeBody =>
      'Your day\'s stops, travel times and directions in one place.';

  @override
  String get onbFeatureNextTitle => 'See what\'s next';

  @override
  String get onbFeatureNextBody =>
      'Your next stop and when to leave, at a glance.';

  @override
  String get onbFeaturePlacesTitle => 'Save your places';

  @override
  String get onbFeaturePlacesBody => 'Pin the places you go to most.';

  @override
  String get onbFeatureGroupsTitle => 'Plan together';

  @override
  String get onbFeatureGroupsBody =>
      'Share places and events with family or carers.';

  @override
  String get onbCalendarTitle => 'Connect a calendar';

  @override
  String get onbCalendarBody =>
      'NavigateMyDay reads your events to plan your day. You can change this later in Settings.';

  @override
  String get onbCalendarGroupLabel => 'Calendar source';

  @override
  String onbCalendarConnectError(String source) {
    return 'Couldn\'t connect $source. Try again or skip.';
  }

  @override
  String get onbLocationTitle => 'Live travel time';

  @override
  String get onbLocationBody =>
      'Allow location so NavigateMyDay can show how long the trip takes and when to leave.';

  @override
  String get onbAllowLocation => 'Allow location';

  @override
  String get onbNotificationsTitle => 'Leave-by alerts';

  @override
  String get onbNotificationsBody =>
      'Get a reminder when it\'s time to leave for your next stop.';

  @override
  String get onbAllowNotifications => 'Allow notifications';

  @override
  String get onbMapsTitle => 'Getting there';

  @override
  String get onbMapsBody => 'Choose your maps app and how you usually travel.';

  @override
  String get onbMapsAppLabel => 'Maps app';

  @override
  String get onbTravelModeLabel => 'Default travel mode';

  @override
  String get onbThemeTitle => 'Choose a look';

  @override
  String get onbThemeBody => 'You can change this any time in Settings.';

  @override
  String get onbThemeModeLabel => 'Mode';

  @override
  String get onbFinish => 'Finish';

  @override
  String get onbSkip => 'Skip';

  @override
  String get onbNotNow => 'Not now';

  @override
  String onbStepAnnouncement(int step, int total, String heading) {
    return 'Step $step of $total: $heading';
  }

  @override
  String get onbSplashLabel => 'NavigateMyDay';

  @override
  String get coachMarkTitle => 'Tap anywhere to bring it back';

  @override
  String get coachMarkHint => 'You can keep it on screen in Settings.';

  @override
  String get coachMarkGotIt => 'Got it';

  @override
  String get coachMarkAnnouncement =>
      'The navigation bar hides when you\'re not using it. Tap anywhere to bring it back.';

  @override
  String get directionsSheetTitle => 'Starting directions';

  @override
  String directionsOpenIn(String app) {
    return 'Open in $app';
  }

  @override
  String get directionsModeLabel => 'Mode';

  @override
  String get directionsEtaLabel => 'ETA';

  @override
  String directionsEtaMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get directionsLeaveByLabel => 'Leave by';

  @override
  String get directionsLeaveByNow => 'Now';

  @override
  String directionsAnnouncing(String sentence) {
    return 'Announcing: $sentence';
  }

  @override
  String get directionsPreparingAnnouncement => 'Preparing announcement';

  @override
  String directionsOpening(String app) {
    return 'Opening $app…';
  }

  @override
  String directionsOpeningAnnouncement(String app) {
    return 'Opening $app';
  }

  @override
  String get directionsEtaUpdating => 'ETA updating';

  @override
  String directionsDestinationSemantics(String title, String address) {
    return '$title, $address';
  }

  @override
  String directionsModeSemantics(String mode) {
    return 'Mode $mode';
  }

  @override
  String directionsEtaSemantics(int minutes) {
    return 'ETA $minutes minutes';
  }

  @override
  String directionsLeaveBySemantics(String time) {
    return 'Leave by $time';
  }
}
