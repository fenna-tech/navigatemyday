// Fixtures and harness for the Home (Next Up) tests (docs/design/home/spec.md).
//
// Every Home test runs at `eventsFixtureNow` (Sunday 2026-11-15, 09:00 local)
// unless it passes its own `now`. Events are built with `fixtureEvent` (timed
// events stored as UTC, as the app does).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/fakes/fake_destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';
import 'package:navigatemyday/features/home/widgets/home_refresher.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';

import 'events_fixtures.dart';
import 'places_fixtures.dart';
import 'settings_fixtures.dart';
import '../support/calendar_test_overrides.dart';
import '../support/override_utils.dart';

/// Clock whose time a test moves by hand (timer, resume, midnight tests).
class MutableClock implements Clock {
  MutableClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

/// A timed event with an address, by default on the Google primary calendar.
///
/// [startsAt] and [endsAt] are local times (usually `fixtureDay(0, h, m)`).
CalendarEvent homeEvent(
  String id, {
  String? title,
  String? location,
  required DateTime startsAt,
  required DateTime endsAt,
  bool isAllDay = false,
  String calendarId = 'google_primary',
  String calendarName = 'Primary',
  bool isWritable = true,
  String? groupName,
  TravelMode? travelModeOverride,
  double? latitude,
  double? longitude,
}) => fixtureEvent(
  id: id,
  title: title ?? id,
  location: location ?? '$id Street',
  startsAt: startsAt,
  endsAt: endsAt,
  isAllDay: isAllDay,
  calendarId: calendarId,
  calendarName: calendarName,
  isWritable: isWritable,
  groupName: groupName,
  travelModeOverride: travelModeOverride,
  latitude: latitude,
  longitude: longitude,
);

/// Today (relative to [eventsFixtureNow]) at [hour]:[minute] local, with a
/// duration of [minutes] (default 45).
CalendarEvent todayStop(
  String id,
  int hour,
  int minute, {
  int minutes = 45,
  String? title,
  String? location,
  String calendarId = 'google_primary',
  String calendarName = 'Primary',
  String? groupName,
  TravelMode? travelModeOverride,
  double? latitude,
  double? longitude,
}) {
  final start = fixtureDay(0, hour, minute);
  return homeEvent(
    id,
    title: title,
    location: location,
    startsAt: start,
    endsAt: start.add(Duration(minutes: minutes)),
    calendarId: calendarId,
    calendarName: calendarName,
    groupName: groupName,
    travelModeOverride: travelModeOverride,
    latitude: latitude,
    longitude: longitude,
  );
}

/// Dentist 09:45 to 10:30, Pharmacy 11:00 to 11:30, Dinner 18:30 to 20:00
/// (today, with addresses; relative to [eventsFixtureNow] 09:00).
List<CalendarEvent> threeStopsToday() => [
  todayStop(
    'dentist',
    9,
    45,
    title: 'Dentist Appointment',
    location: '123 Main St, Suite 400',
    calendarName: 'Personal',
  ),
  todayStop(
    'pharmacy',
    11,
    0,
    minutes: 30,
    title: 'Pharmacy Pickup',
    location: '450 Oak Ave',
  ),
  todayStop(
    'dinner',
    18,
    30,
    minutes: 90,
    title: 'Dinner with Alex',
    location: '78 Market St',
  ),
];

/// Provider harness for Home: events, clock, ETA estimator, Maps launcher and
/// settings are all fakes. Keeps `eventsProvider` and `homeStopsProvider`
/// alive, as `AppShell` and the page do.
class HomeHarness {
  HomeHarness({
    List<CalendarEvent> events = const [],
    DateTime? now,
    MutableClock? clock,
    EtaEstimator? eta,
    FakeMapsLauncher? maps,
    MapsLauncher? launcher,
    void Function(SettingsNotifier settings)? configure,
    CalendarPermissionState calendarPermission =
        CalendarPermissionState.fullAccess,
    CalendarSource activeSource = CalendarSource.google,
    CalendarConnection connection = CalendarConnection.connected,
    FakePlacesRepository? places,
    FakeGroupsRepository? groups,
    AddressSearch? search,
    FakeDestinationAnnouncer? announcer,
    FakeAddressGeocoder? geocoder,
    FakeNotificationScheduler? scheduler,
    List<Override> overrides = const [],
  }) : clock = clock ?? MutableClock(now ?? eventsFixtureNow),
       scheduler = scheduler ?? FakeNotificationScheduler(),
       maps = maps ?? FakeMapsLauncher(),
       announcer = announcer ?? FakeDestinationAnnouncer(),
       geocoder = geocoder ?? FakeAddressGeocoder() {
    permissions = FakePermissionService(calendar: calendarPermission);
    // Calendar events come from the sync repository (group events from the
    // local list). Access follows the active source: Apple the OS permission
    // above, Google and Microsoft the account's [connection].
    calendar = fxCalendar(
      events: events,
      accounts: {
        for (final source in CalendarSource.values)
          source: fxStatus(
            source,
            source == activeSource ? connection : CalendarConnection.connected,
          ),
      },
    );
    container = ProviderContainer(
      overrides: dedupeOverrides([
        // The four legacy sample places, a fake address search and an empty
        // Groups repository (Places, Events and Assisted Care read them).
        ...fxPlacesOverrides(
          places: places,
          search: search,
          groups: groups ?? FakeGroupsRepository.empty(),
          announcer: this.announcer,
          geocoder: this.geocoder,
        ),
        ...fxSettingsOverrides(
          settings: fxDemoSettings(activeSource: activeSource),
          permissions: permissions,
        ),
        ...calendar.overrides,
        clockProvider.overrideWithValue(this.clock),
        etaEstimatorProvider.overrideWithValue(
          eta ?? const FixedEtaEstimator(),
        ),
        mapsLauncherProvider.overrideWithValue(launcher ?? this.maps),
        // AppShell starts the leave-by reminders; never a real plugin.
        notificationSchedulerProvider.overrideWithValue(this.scheduler),
        ...overrides,
      ]),
      retry: noProviderRetry,
    );
    configure?.call(settings);
    container.listen(eventsProvider, (_, _) {});
    container.listen(homeStopsProvider, (_, _) {});
    addTearDown(container.dispose);
  }

  final MutableClock clock;
  final FakeMapsLauncher maps;

  /// The notification scheduler `AppShell` and the reminders use.
  final FakeNotificationScheduler scheduler;

  /// Records what Announce destination speaks (never real speech).
  final FakeDestinationAnnouncer announcer;

  /// Canned geocoder results for announcements (finds nothing by default).
  final FakeAddressGeocoder geocoder;
  late final FakePermissionService permissions;
  late final FxCalendar calendar;
  late final ProviderContainer container;

  SettingsNotifier get settings =>
      container.read(settingsNotifierProvider.notifier);

  /// Lets the calendar catalog and the permission statuses load.
  Future<void> ready() => fxSettleSettings(container);

  Events get events => container.read(eventsProvider.notifier);

  HomeStopsState get state => container.read(homeStopsProvider);

  /// Event ids of the current stops, in order.
  List<String> get ids => [for (final s in state.stops) s.eventId];

  /// Moves the clock and re-reads "now", as resume does.
  void refreshNowTo(DateTime now) {
    clock.current = now;
    container.read(currentNowProvider.notifier).refresh();
  }
}

/// The widget tree [pumpHome] pumps: [HomePage] for [h], wrapped as `AppShell`
/// wraps it (`NowRefresher` and `HomeRefresher` mounted above the page).
/// [clearance] > 0 publishes a `NavPillClearance` (the shell does when the pill
/// is on).
Widget homeApp(
  HomeHarness h, {
  double textScale = 1.0,
  ThemeData? theme,
  double clearance = 0,
}) {
  Widget page = HomePage();
  if (clearance > 0) {
    page = NavPillClearance(extent: clearance, child: page);
  }
  return UncontrolledProviderScope(
    container: h.container,
    child: MaterialApp(
      theme: theme ?? AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: NowRefresher(
        child: HomeRefresher(child: Scaffold(body: page)),
      ),
    ),
  );
}

/// Pumps [HomePage] for [h] on a phone-sized surface (see [homeApp]).
Future<void> pumpHome(
  WidgetTester tester,
  HomeHarness h, {
  double textScale = 1.0,
  ThemeData? theme,
  Size size = const Size(800, 1400),

  /// Published as `NavPillClearance` when > 0 (A11Y-GLB-12).
  double clearance = 0,

  /// False when the page shows an endless animation (the hero's "Updating
  /// travel time…" spinner): pumps one second instead of settling.
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  // Unmount any earlier harness first (a test may pump several).
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    homeApp(h, textScale: textScale, theme: theme, clearance: clearance),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Moves [h]'s clock to [to] and lets the pending Home timer (fake time) fire.
Future<void> advanceTo(WidgetTester tester, HomeHarness h, DateTime to) async {
  final delta = to.difference(h.clock.current);
  h.clock.current = to;
  await tester.pump(delta);
  await tester.pump();
}
