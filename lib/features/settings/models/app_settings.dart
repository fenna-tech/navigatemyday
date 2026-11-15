import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/permissions/calendar_permission_state.dart';
import 'package:navigatemyday/data/settings/models/app_theme_preference.dart';

// These types moved to `lib/data/` in M7 (the data layer must not import a
// feature). Re-exported so existing imports of this file keep compiling.
export 'package:navigatemyday/data/calendars/models/calendar_choice.dart';
export 'package:navigatemyday/data/calendars/models/calendar_info.dart';
export 'package:navigatemyday/data/calendars/models/calendar_source.dart';
export 'package:navigatemyday/data/maps/maps_app_preference.dart';
export 'package:navigatemyday/data/permissions/calendar_permission_state.dart';
export 'package:navigatemyday/data/settings/models/app_theme_preference.dart';

/// Temporary English labels for the enums that moved to the data layer
/// (M7). The feature rewrite replaces them with localized lookups and deletes
/// these extensions (`docs/design/settings/spec.md` section 7.2).
extension MapsAppPreferenceLabel on MapsAppPreference {
  String get label => switch (this) {
    MapsAppPreference.appleMaps => 'Apple Maps',
    MapsAppPreference.googleMaps => 'Google Maps',
  };
}

extension CalendarSourceLabel on CalendarSource {
  String get label => switch (this) {
    CalendarSource.apple => 'Apple Calendar',
    CalendarSource.google => 'Google Calendar',
    CalendarSource.microsoft => 'Microsoft Outlook',
  };

  String get shortLabel => switch (this) {
    CalendarSource.apple => 'Apple',
    CalendarSource.google => 'Google',
    CalendarSource.microsoft => 'Microsoft',
  };
}

extension AppThemePreferenceLabel on AppThemePreference {
  String get label => switch (this) {
    AppThemePreference.system => 'System',
    AppThemePreference.light => 'Light',
    AppThemePreference.dark => 'Dark',
  };
}

extension CalendarPermissionStateLabel on CalendarPermissionState {
  String get label => switch (this) {
    CalendarPermissionState.fullAccess => 'Full Access',
    CalendarPermissionState.writeOnly => 'Write Only',
    CalendarPermissionState.denied => 'Denied',
    CalendarPermissionState.notDetermined => 'Not Determined',
  };
}
