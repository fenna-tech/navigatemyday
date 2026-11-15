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
  String get mapsOpenFailed =>
      'Couldn\'t open Maps. Try again or check that a maps app is installed.';

  @override
  String get placesTitle => 'Places';

  @override
  String get placesAddTooltip => 'Add place';

  @override
  String get placesSearchHint => 'Search saved places';

  @override
  String get placesSearchClear => 'Clear search';

  @override
  String get placesFilterAll => 'All';

  @override
  String get placesFilterPinned => 'Pinned';

  @override
  String get placesFilterPrivate => 'Private';

  @override
  String get placesFilterGroups => 'Groups';

  @override
  String get placesSectionPinned => 'Pinned';

  @override
  String get placesSectionMine => 'My places';

  @override
  String placesSectionShared(String group) {
    return 'Shared · $group';
  }

  @override
  String get placesEmptyTitle => 'No places found';

  @override
  String get placesEmptyBody => 'Try a different filter or add a new place.';

  @override
  String get placesNoneTitle => 'No saved places yet';

  @override
  String get placesNoneBody =>
      'Add the places you go to often, then tap Go for directions.';

  @override
  String get placesLoadFailed => 'Couldn\'t load your places.';

  @override
  String get placesRetry => 'Retry';

  @override
  String get placesGo => 'Go';

  @override
  String placesGoSemantics(String name) {
    return 'Directions to $name';
  }

  @override
  String placesPhraseBadge(String phrase) {
    return '\"$phrase\"';
  }

  @override
  String get placesPinnedSemantics => 'Pinned';

  @override
  String placesSharedSemantics(String group) {
    return 'Shared in $group';
  }

  @override
  String placesMoreActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get placesPinAction => 'Pin to top';

  @override
  String get placesUnpinAction => 'Unpin';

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
  String get placeEditorNameRequired => 'Place name is required';

  @override
  String get placeEditorAddressLabel => 'Address';

  @override
  String get placeEditorAddressHint => 'Address or landmark';

  @override
  String get placeEditorAddressRequired => 'Address is required';

  @override
  String get placeEditorSuggestionsFailed =>
      'Couldn\'t load address suggestions. You can still type an address.';

  @override
  String get placeEditorGoogleAttribution => 'Powered by Google';

  @override
  String get placeEditorPinTitle => 'Pin to top';

  @override
  String get placeEditorPhraseHint => 'Take me to ...';

  @override
  String get placeEditorMoveAction => 'Move to shared group';

  @override
  String get placeEditorMoveTitle => 'Move to shared group';

  @override
  String placeEditorMoveConfirmBody(String group) {
    return 'Move to $group? Everyone in $group will see this place. Pin and voice phrase aren\'t shared.';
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
}
