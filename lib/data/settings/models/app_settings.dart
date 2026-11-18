import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:navigatemyday/data/calendars/models/calendar_choice.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/data/settings/models/app_theme_preference.dart';
import 'package:navigatemyday/data/settings/models/leave_by_lead_time.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

export 'package:navigatemyday/data/calendars/models/calendar_choice.dart';
export 'package:navigatemyday/data/calendars/models/calendar_source.dart';
export 'package:navigatemyday/data/maps/maps_app_preference.dart';
export 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
export 'package:navigatemyday/data/settings/models/app_theme_preference.dart';
export 'package:navigatemyday/data/settings/models/leave_by_lead_time.dart';

part 'app_settings.freezed.dart';

/// Everything the user can set that survives a restart (Settings spec
/// section 4), plus whether onboarding has been completed.
///
/// Persisted by a `SettingsRepository`. Not here: the calendar catalog (comes
/// from a `CalendarCatalog`) and OS permission status (comes from the
/// `PermissionService`). The preferences Settings Q2 removed
/// (`speakDestination`, `siriIntegrationEnabled`,
/// contrast, density, `emphasizePlaces`, app icon) are deliberately absent.
///
/// `makeCollectionsUnmodifiable: false` because freezed's wrapper emits a
/// `final` constructor parameter that the Dart 3.13 analyzer rejects. Treat
/// [choicesBySource] as read-only; equality is still by content.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class AppSettings with _$AppSettings {
  const AppSettings._();

  const factory AppSettings({
    // Navigation
    @Default(TravelMode.driving) TravelMode defaultTravelMode,
    required MapsAppPreference mapsApp,
    @Default(true) bool leaveByReminders,

    /// Minutes before the leave-by time that the reminder fires; one of
    /// [kLeaveByLeadChoices].
    @Default(kDefaultLeaveByLeadMinutes) int leaveByLeadMinutes,
    @Default(false) bool announceDestination,
    @Default(false) bool autoStartNavigation,

    // Calendars
    required CalendarSource activeSource,

    /// One choice per source; a source with no entry has no choice yet.
    @Default(<CalendarSource, CalendarChoice>{})
    Map<CalendarSource, CalendarChoice> choicesBySource,

    /// The calendar id new events are created in, per source (V-SET-10). May be
    /// stale (unchecked, removed, read-only): read it through
    /// `resolveDefaultCalendarId`. A source with no entry has none stored.
    @Default(<CalendarSource, String>{})
    Map<CalendarSource, String> defaultCalendarIds,

    // Assisted care
    @Default(false) bool assistedCareEnabled,
    @Default(true) bool simpleDisplay,
    @Default(true) bool showLaterToday,
    String? assistedGroupId,

    // Appearance
    @Default(AppThemePreference.system) AppThemePreference themePreference,
    @Default(AppColorScheme.earth) AppColorScheme colorScheme,
    required bool use24HourTime,
    @Default(false) bool showPageBar,
    @Default(false) bool alwaysShowNavigation,

    // Onboarding: false until onboarding is completed (S-R2).
    @Default(false) bool hasOnboarded,

    /// The one-time Home coach mark was shown or skipped (V-ONB-9).
    @Default(false) bool coachMarkSeen,
  }) = _AppSettings;

  /// The settings of a fresh install on [platform] (S-R2, S-R31, Q7, Q15).
  ///
  /// [use24HourTime] is the OS clock format at first launch, and is stored
  /// from then on. Maps and the calendar source follow the platform; no
  /// calendar choices exist and onboarding has not been completed.
  factory AppSettings.initial({
    required TargetPlatform platform,
    required bool use24HourTime,
  }) => AppSettings(
    mapsApp: MapsAppPreference.platformDefault(platform),
    activeSource: CalendarSource.platformDefault(platform),
    use24HourTime: use24HourTime,
  );

  /// The stored default calendar id of [source], or `''` when none is stored.
  /// Not resolved against the catalog: see `resolveDefaultCalendarId`.
  String storedDefaultCalendarId(CalendarSource source) =>
      defaultCalendarIds[source] ?? '';

  /// The choice for [activeSource], or an empty one when none is stored.
  CalendarChoice get activeChoice =>
      choicesBySource[activeSource] ?? const CalendarChoice(primaryId: '');
}
