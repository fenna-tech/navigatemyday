// Sample data for the Settings, permissions and calendar-catalog tests
// (docs/design/settings/spec.md sections 4 and 6).
//
// The nine sample calendars and the demo selections come from
// `lib/data/fakes/sample_calendars.dart`, so the fixtures and the demo profile
// agree. `fxSettingsOverrides` wires the fakes into a ProviderContainer.
import 'dart:async';

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/fakes/sample_calendars.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service_provider.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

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
  autoStartNavigation: true,
  hasOnboarded: true,
);

/// The settings the pre-M7 tests started from: the demo selections, Google
/// as the active source, onboarding completed, iOS defaults (Apple Maps,
/// driving, 12-hour time).
///
/// The Home coach mark (V-ONB-9) counts as seen, so shell tests are not
/// disturbed by it (it holds the nav pill visible and announces); pass
/// `coachMarkSeen: false` to test it.
AppSettings fxDemoSettings({
  CalendarSource activeSource = CalendarSource.google,
  bool hasOnboarded = true,
  bool coachMarkSeen = true,
}) => fxFreshSettings().copyWith(
  activeSource: activeSource,
  choicesBySource: fxDemoChoices(),
  hasOnboarded: hasOnboarded,
  coachMarkSeen: coachMarkSeen,
);

/// A permission status notifier that has its value at once and re-reads on
/// every `changes` event of a [FakePermissionService], synchronously. With it
/// widget and container tests see the statuses without awaiting the async
/// reads of the real notifier (`PermissionStatusNotifier`).
class FxSyncPermissionStatusNotifier extends PermissionStatusNotifier {
  @override
  FutureOr<PermissionStatuses> build() {
    final fake = ref.watch(permissionServiceProvider) as FakePermissionService;
    final subscription = fake.changes.listen(
      (_) => state = AsyncData(_snapshot(fake)),
    );
    ref.onDispose(subscription.cancel);
    return _snapshot(fake);
  }

  static PermissionStatuses _snapshot(FakePermissionService fake) =>
      PermissionStatuses(
        calendar: fake.calendar,
        location: fake.location,
        notifications: fake.notifications,
      );
}

/// Overrides for the settings-related providers. The repository starts as a
/// fresh install unless [settings] or [repository] is given; the catalog is
/// the sample calendars unless [catalog] is given; permissions start granted
/// unless [permissions] is given.
///
/// `initialSettingsProvider` is set to what the repository holds, as
/// `main()` does after loading (S-R6).
///
/// With [syncProviders] (the default) the loaded calendars and the permission
/// statuses are available at once (no loading state), when [catalog] is a
/// `FakeCalendarCatalog` that does not fail and [permissions] is a
/// `FakePermissionService`. Pass `false` to test the real async loading.
List<Override> fxSettingsOverrides({
  SettingsRepository? repository,
  AppSettings? settings,
  CalendarCatalog? catalog,
  PermissionService? permissions,
  bool syncProviders = true,
}) {
  final store = repository ?? FakeSettingsRepository(stored: settings);
  final initial =
      settings ??
      (store is FakeSettingsRepository ? store.stored : null) ??
      store.defaults;
  final fakeCatalog = catalog ?? FakeCalendarCatalog();
  final fakePermissions = permissions ?? FakePermissionService();
  return [
    settingsRepositoryProvider.overrideWithValue(store),
    initialSettingsProvider.overrideWithValue(initial),
    calendarCatalogProvider.overrideWithValue(fakeCatalog),
    permissionServiceProvider.overrideWithValue(fakePermissions),
    if (syncProviders &&
        fakeCatalog is FakeCalendarCatalog &&
        fakeCatalog.failure == null)
      calendarsBySourceProvider.overrideWith((ref) => fakeCatalog.calendars),
    if (syncProviders && fakePermissions is FakePermissionService)
      permissionStatusNotifierProvider.overrideWith(
        FxSyncPermissionStatusNotifier.new,
      ),
  ];
}

/// Lets the async providers behind the settings finish: the calendar catalog
/// and the OS permission statuses. Call after creating the container and
/// after changing a fake permission status.
Future<void> fxSettleSettings(ProviderContainer container) async {
  await container.read(calendarsBySourceProvider.future);
  await container.read(permissionStatusNotifierProvider.future);
  // The re-read after a `changes` event runs a few awaits deep.
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
