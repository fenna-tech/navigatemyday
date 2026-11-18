// Shared setup for the v2 shell and router rule tests (V-NAV, V-AC).
//
// Pumps the real `NavigateMyDayApp` (router, shell, pill, toast host) over
// fakes: no network, no plugins, no real clock. Everything the test needs to
// drive or inspect is a field on [ShellHarness].
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_router.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/data/links/deep_link_source.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/join_group_sheet.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/main.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/nav_pill.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart' show MutableClock;
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

/// A [DeepLinkSource] a test pushes links into.
class ShellLinks implements DeepLinkSource {
  final StreamController<Uri> controller = StreamController<Uri>.broadcast();

  @override
  Stream<Uri> get links => controller.stream;
}

/// An empty Groups repository that records every join call (V-NAV-19: a link
/// never joins).
class RecordingGroupsRepository extends FakeGroupsRepository {
  RecordingGroupsRepository() : super.empty();

  int joinCalls = 0;

  @override
  Future<Result<SharedGroup, AppFailure>> joinGroup({
    required String code,
    bool asViewer = false,
  }) {
    joinCalls++;
    return super.joinGroup(code: code, asViewer: asViewer);
  }
}

/// A long, stable event list: [count] one-hour events from 10:00 on the
/// fixture day (09:00 "now"), one per day slot so Events and Home both have
/// rows, titled `Event 1`, `Event 2`, ...
List<CalendarEvent> shellEvents([int count = 3]) => [
  for (var i = 0; i < count; i++)
    fixtureEvent(
      id: 'shell-event-${i + 1}',
      title: 'Event ${i + 1}',
      location: '${100 + i} Main St',
      startsAt: fixtureDay(i ~/ 3, 10 + (i % 3) * 2),
      endsAt: fixtureDay(i ~/ 3, 11 + (i % 3) * 2),
    ),
];

class ShellHarness {
  ShellHarness({
    bool hasOnboarded = true,
    bool coachMarkSeen = true,
    bool assistedCare = false,
    bool showPageBar = false,
    bool alwaysShowNavigation = false,
    List<CalendarEvent>? events,
    DeepLinkSource? links,
    List<Override> overrides = const [],
  }) : events = events ?? shellEvents(),
       links = links ?? ShellLinks(),
       groups = RecordingGroupsRepository(),
       scheduler = FakeNotificationScheduler(),
       clock = MutableClock(eventsFixtureNow) {
    _live.add(this);
    final base = fxDemoSettings(
      hasOnboarded: hasOnboarded,
      coachMarkSeen: coachMarkSeen,
    );
    calendar = fxCalendar(events: this.events);
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxPlacesOverrides(groups: groups),
        ...fxSettingsOverrides(
          settings: base.copyWith(
            assistedCareEnabled: assistedCare,
            showPageBar: showPageBar,
            alwaysShowNavigation: alwaysShowNavigation,
          ),
        ),
        ...calendar.overrides,
        clockProvider.overrideWithValue(clock),
        etaEstimatorProvider.overrideWithValue(const FixedEtaEstimator()),
        mapsLauncherProvider.overrideWithValue(FakeMapsLauncher()),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        secureStoreProvider.overrideWithValue(FakeSecureStore()),
        deepLinkSourceProvider.overrideWithValue(this.links),
        ...overrides,
      ]),
      retry: noProviderRetry,
    );
  }

  /// Harnesses built in the running test; [shellTest] shuts them down.
  static final List<ShellHarness> _live = [];

  final List<CalendarEvent> events;
  final DeepLinkSource links;
  final RecordingGroupsRepository groups;
  final FakeNotificationScheduler scheduler;
  final MutableClock clock;
  late final FxCalendar calendar;
  late final ProviderContainer container;

  SettingsNotifier get settings =>
      container.read(settingsNotifierProvider.notifier);

  GoRouter get router => container.read(appRouterProvider);

  /// The current location, e.g. `/home` or `/home/settings/groups`.
  String get location =>
      router.routerDelegate.currentConfiguration.uri.toString();

  /// Pushes [url] into the link source as the OS would and settles.
  Future<void> sendLink(WidgetTester tester, String url) async {
    (links as ShellLinks).controller.add(Uri.parse(url));
    await tester.pumpAndSettle();
  }

  /// Pumps the app and settles. Sizes the view (default 393x852, ratio 1),
  /// sets the safe bottom inset, and tears everything down in the right order:
  /// the widget tree first, then the container (the shell resets the toast
  /// clearance after unmount).
  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double bottomInset = 0,
    bool settle = true,
  }) async {
    GroupsHubPage.resetColdStartForTest();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    if (bottomInset > 0) {
      tester.view.padding = FakeViewPadding(bottom: bottomInset);
      tester.view.viewPadding = FakeViewPadding(bottom: bottomInset);
    }
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.view.resetViewPadding();
      tester.view.resetViewInsets();
      tester.platformDispatcher.clearAllTestValues();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const NavigateMyDayApp(),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }
}

// -- Finders and probes ------------------------------------------------------

/// The one [NavPill] in the tree.
Finder get pillFinder => find.byType(NavPill, skipOffstage: false);

/// The opacity the pill is painted with (1 visible, 0 hidden).
double pillOpacity(WidgetTester tester) {
  final fade = tester.widget<FadeTransition>(
    find.descendant(
      of: pillFinder,
      matching: find.byType(FadeTransition, skipOffstage: false),
    ),
  );
  return fade.opacity.value;
}

/// Screen rect of the pill.
Rect pillRect(WidgetTester tester) => tester.getRect(pillFinder);

/// Semantics label of a pill item: name, tab index of 3.
String pillLabel(String name, int index) => '$name, tab $index of 3';

/// The pressable of a pill item by its visible name.
Finder pillItem(String name) => find.ancestor(
  of: find.descendant(
    of: pillFinder,
    matching: find.text(name, skipOffstage: false),
  ),
  matching: find.byType(AppPressable, skipOffstage: false),
);

/// The current branch index of the shell (0 Places, 1 Home, 2 Events), read
/// from the router's location.
int branchOf(ShellHarness harness) {
  final path = Uri.parse(harness.location).path;
  if (path.startsWith('/places')) return 0;
  if (path.startsWith('/events')) return 2;
  return 1;
}

/// Unmounts the app and disposes every harness built in the test. Must run
/// inside the test body: the binding checks for pending timers (reminder
/// debounce, toast countdown) before any tearDown runs.
Future<void> _shutdownHarnesses(WidgetTester tester) async {
  // `showJoinGroupSheet` keeps an app-wide "open" flag that only its own route
  // clears; a test that ends with the Join sheet up would block the next one.
  if (isJoinGroupSheetOpen) {
    rootNavigatorKey.currentState?.popUntil((route) => route.settings is Page);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.pumpWidget(const SizedBox.shrink());
  // The announcer's 1 s de-duplication timer outlives the tree.
  await tester.pump(const Duration(seconds: 2));
  for (final harness in ShellHarness._live) {
    harness.container.dispose();
    final links = harness.links;
    if (links is ShellLinks) await links.controller.close();
  }
  ShellHarness._live.clear();
}

/// A widget test for the shell: shuts the harnesses down when the body ends
/// and, with [semantics], keeps semantics on (a handle left to a tearDown
/// fails the test).
void shellTest(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  bool semantics = false,
  bool skip = false,
}) {
  testWidgets(description, skip: skip, (tester) async {
    final handle = semantics ? tester.ensureSemantics() : null;
    try {
      await body(tester);
    } finally {
      await _shutdownHarnesses(tester);
      handle?.dispose();
    }
  });
}

/// [shellTest] with semantics on.
void semanticsTest(
  String description,
  Future<void> Function(WidgetTester tester) body,
) => shellTest(description, body, semantics: true);

/// Opens a bottom sheet on the root navigator, as the app's sheets do.
Future<void> openRootSheet(
  WidgetTester tester, {
  String text = 'Probe sheet',
}) async {
  unawaited(
    showModalBottomSheet<void>(
      context: rootNavigatorKey.currentContext!,
      useRootNavigator: true,
      builder: (_) => SizedBox(height: 240, child: Center(child: Text(text))),
    ),
  );
  await tester.pumpAndSettle();
}

/// Opens a dialog on the root navigator.
Future<void> openRootDialog(
  WidgetTester tester, {
  String text = 'Probe dialog',
}) async {
  unawaited(
    showDialog<void>(
      context: rootNavigatorKey.currentContext!,
      useRootNavigator: true,
      builder: (_) => AlertDialog(content: Text(text)),
    ),
  );
  await tester.pumpAndSettle();
}

/// Pops the topmost root-navigator route (the sheet or dialog) and settles.
Future<void> closeTopOverlay(WidgetTester tester) async {
  rootNavigatorKey.currentState!.pop();
  await tester.pumpAndSettle();
}
