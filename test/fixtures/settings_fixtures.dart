// Sample data for the Settings, permissions and calendar-catalog tests
// (docs/design/settings/spec.md sections 4 and 6).
//
// The nine sample calendars and the demo selections come from
// `lib/data/fakes/sample_calendars.dart`, so the fixtures and the demo profile
// agree. `fxSettingsOverrides` wires the fakes into a ProviderContainer.
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/fakes/sample_calendars.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// The nine sample calendars (three per provider), as the demo profile has
/// them.
Map<CalendarSource, List<CalendarInfo>> fxCalendarsBySource() =>
    sampleCalendarsBySource;

/// The demo's default selections (S-R40): a primary and one extra per source;
/// the read-only holiday calendars are not extras.
Map<CalendarSource, CalendarChoice> fxDemoChoices() => sampleChoicesBySource;

/// A fresh install on [platform] (S-R2): onboarding not completed, no
/// calendar choices, driving, Maps and calendar source for the platform.
AppSettings fxFreshSettings({
  TargetPlatform platform = TargetPlatform.iOS,
  bool use24HourTime = false,
}) => AppSettings.initial(platform: platform, use24HourTime: use24HourTime);

/// Every persisted field set to a value that differs from the fresh-install
/// default, so a round trip proves each field is stored.
AppSettings fxCustomSettings() => const AppSettings(
  defaultTravelMode: TravelMode.transit,
  mapsApp: MapsAppPreference.googleMaps,
  leaveByReminders: false,
  activeSource: CalendarSource.microsoft,
  choicesBySource: {
    CalendarSource.microsoft: CalendarChoice(
      primaryId: 'ms_calendar',
      extraIds: {'ms_projects', 'ms_holidays'},
    ),
    CalendarSource.google: CalendarChoice(primaryId: 'google_primary'),
  },
  assistedCareEnabled: true,
  simpleDisplay: false,
  showLaterToday: false,
  assistedGroupId: 'group_family_care',
  themePreference: AppThemePreference.dark,
  use24HourTime: true,
  showPageBar: true,
  hasOnboarded: true,
);

/// Overrides for the three settings-related providers. The repository starts
/// as a fresh install unless [settings] or [repository] is given; the catalog
/// is the sample calendars unless [catalog] is given; permissions start
/// granted unless [permissions] is given.
List<Override> fxSettingsOverrides({
  SettingsRepository? repository,
  AppSettings? settings,
  CalendarCatalog? catalog,
  PermissionService? permissions,
}) => [
  settingsRepositoryProvider.overrideWithValue(
    repository ?? FakeSettingsRepository(stored: settings),
  ),
  calendarCatalogProvider.overrideWithValue(catalog ?? FakeCalendarCatalog()),
  permissionServiceProvider.overrideWithValue(
    permissions ?? FakePermissionService(),
  ),
];
