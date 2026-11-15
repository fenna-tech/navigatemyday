import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/permissions/calendar_permission_state.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

// These types moved to `lib/data/` in M7 (the data layer must not import a
// feature). Re-exported so existing imports of this file keep compiling.
export 'package:navigatemyday/data/calendars/models/calendar_choice.dart';
export 'package:navigatemyday/data/calendars/models/calendar_info.dart';
export 'package:navigatemyday/data/calendars/models/calendar_source.dart';
export 'package:navigatemyday/data/maps/maps_app_preference.dart';
export 'package:navigatemyday/data/permissions/calendar_permission_state.dart';
export 'package:navigatemyday/data/settings/models/app_theme_preference.dart';

/// Localized names of the Settings enums (spec section 7.2).
extension SettingsLabels on AppLocalizations {
  String travelModeLabel(TravelMode mode) => switch (mode) {
    TravelMode.driving => settingsTravelModeDriving,
    TravelMode.walking => settingsTravelModeWalking,
    TravelMode.transit => settingsTravelModeTransit,
    TravelMode.cycling => settingsTravelModeCycling,
  };

  String mapsAppLabel(MapsAppPreference app) => switch (app) {
    MapsAppPreference.appleMaps => settingsMapsAppleMaps,
    MapsAppPreference.googleMaps => settingsMapsGoogleMaps,
  };

  String calendarSourceShortLabel(CalendarSource source) => switch (source) {
    CalendarSource.apple => calendarPickerSourceApple,
    CalendarSource.google => calendarPickerSourceGoogle,
    CalendarSource.microsoft => calendarPickerSourceMicrosoft,
  };

  String calendarPermissionLabel(CalendarPermissionState state) =>
      switch (state) {
        CalendarPermissionState.fullAccess =>
          calendarPickerPermissionFullAccess,
        CalendarPermissionState.writeOnly => calendarPickerPermissionWriteOnly,
        CalendarPermissionState.denied => calendarPickerPermissionDenied,
        CalendarPermissionState.notDetermined =>
          calendarPickerPermissionNotDetermined,
      };
}

/// Temporary English label still read by `events_page.dart` (outside the
/// Settings slice). Delete it when Events switches to
/// [SettingsLabels.calendarSourceShortLabel].
extension CalendarSourceLabel on CalendarSource {
  String get shortLabel => switch (this) {
    CalendarSource.apple => 'Apple',
    CalendarSource.google => 'Google',
    CalendarSource.microsoft => 'Microsoft',
  };
}
