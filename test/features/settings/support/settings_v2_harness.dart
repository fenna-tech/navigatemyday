// Harness for the Settings v2 rule and a11y tests (V-SET-1..21, A11Y-SET-1..13).
//
// Pumps the REAL Settings pages (`SettingsPage` and the six subpages plus the
// calendar picker) on a small `GoRouter` with the same paths as the app's
// route table (spec 2.1), under a localized, themed `MaterialApp.router` with
// a `ToastHost`. Home and the Groups hub are stubs: the shell is tested in
// `test/app/settings_routes_test.dart`.
//
// Everything behind the pages is a fake: settings repository, permissions,
// calendar accounts and catalog, groups, version and URL launcher. No network,
// no plugin channels. Text is the Ahem test font, so at 393 dp the 4-segment
// control already stacks (a label is as wide as its font size per glyph):
// tests that need the segmented track use [kWide].

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/app_info/app_version.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/links/external_url_launcher.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/pages/about_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/assisted_care_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/calendars_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/navigation_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/reminders_settings_page.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_toast.dart';

import '../../../fixtures/places_fixtures.dart' show fxAddGroup;
import '../../../fixtures/settings_fixtures.dart';
import '../../../support/calendar_test_overrides.dart';
import '../../../ui/support/semantics_probe.dart';
import '../../../support/override_utils.dart';

export 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart'
    show AccountStatus, CalendarConnection;
export 'package:navigatemyday/data/fakes/fake_permission_service.dart';
export 'package:navigatemyday/features/settings/providers/permission_status_provider.dart'
    show AppPermissionStatus, CalendarPermissionState;
export 'package:navigatemyday/data/calendars/models/calendar_info.dart';
export 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

export '../../../fixtures/settings_fixtures.dart';
export '../../../support/calendar_test_overrides.dart';
export '../../../ui/support/semantics_probe.dart';

/// 393 x 852 (the design width).
const Size kPhone = Size(393, 852);

/// Wide enough for the 4-segment track under the Ahem test font.
const Size kWide = Size(1000, 1600);

/// The smallest phone width of the large-text rules (V-SET-20).
const Size kSmallPhone = Size(320, 640);

/// Records every URL the app asked to open; [result] is what `open` answers.
class FakeExternalUrlLauncher implements ExternalUrlLauncher {
  final List<Uri> opened = [];
  bool result = true;

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return result;
  }
}

/// The pieces of one Settings test: fakes plus the router the pages run on.
class SettingsV2Harness {
  SettingsV2Harness({
    AppSettings? settings,
    FakePermissionService? permissions,
    Map<CalendarSource, AccountStatus>? accounts,
    Map<CalendarSource, List<CalendarInfo>>? catalog,
    this.version = const AppVersion(version: '1.2.3', buildNumber: '45'),
    List<Override> overrides = const [],
  }) : permissions = permissions ?? FakePermissionService(),
       groups = FakeGroupsRepository.empty(),
       repository = FakeSettingsRepository(
         stored: settings ?? fxDemoSettings(),
       ),
       launcher = FakeExternalUrlLauncher(),
       toasts = ToastController() {
    calendar = fxCalendar(accounts: accounts);
    container = ProviderContainer(
      overrides: dedupeOverrides([
        groupsRepositoryProvider.overrideWithValue(groups),
        secureStoreProvider.overrideWithValue(FakeSecureStore()),
        ...fxSettingsOverrides(
          repository: repository,
          permissions: this.permissions,
          catalog: catalog == null
              ? null
              : FakeCalendarCatalog(calendars: catalog),
        ),
        ...calendar.overrides,
        toastControllerProvider.overrideWithValue(toasts),
        externalUrlLauncherProvider.overrideWithValue(launcher),
        appVersionProvider.overrideWith((ref) async => version),
        ...overrides,
      ]),
      retry: noProviderRetry,
    );
  }

  final FakePermissionService permissions;
  final FakeGroupsRepository groups;
  final FakeSettingsRepository repository;
  final FakeExternalUrlLauncher launcher;
  final ToastController toasts;
  final AppVersion version;
  late final FxCalendar calendar;
  late final ProviderContainer container;
  GoRouter? _router;

  FakeCalendarAccounts get accounts => calendar.accounts;

  SettingsNotifier get notifier =>
      container.read(settingsNotifierProvider.notifier);

  AppSettings get state => container.read(settingsNotifierProvider);

  /// The router the pages run on (after [pump]).
  GoRouter get router => _router!;

  /// The current location, e.g. `/home/settings/appearance`.
  ///
  /// This is the last matched route: a pushed page (`context.push`) does not
  /// change `currentConfiguration.uri`, but it is the last match.
  String get location =>
      router.routerDelegate.currentConfiguration.last.matchedLocation;

  /// Adds a group named [name] to the repository (call [syncGroups] to let
  /// the Groups state, and so the pages, see it).
  Future<void> addGroup(String name) async {
    await fxAddGroup(groups, name);
  }

  /// Syncs the repository into the Groups state and settles.
  Future<void> syncGroups(WidgetTester tester) async {
    await container.read(groupsNotifierProvider.notifier).syncAll();
    await tester.pumpAndSettle();
  }

  /// Pumps the app at [location] (default: the Settings root, which gives the
  /// stack Home > Settings, like the app) and settles.
  Future<void> pump(
    WidgetTester tester, {
    String location = AppRoutes.settings,
    Size size = kWide,
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    _router = GoRouter(initialLocation: location, routes: _routes());
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: _HarnessApp(
          router: _router!,
          textScale: textScale,
          textDirection: textDirection,
        ),
      ),
    );
    await container.read(groupsNotifierProvider.notifier).syncAll();
    await tester.pumpAndSettle();
  }

  /// Settles and lets the fake repository record the pending write.
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
  }

  /// Unmounts the app and runs the timers that outlive the tree (the
  /// announcer's 1 s de-duplication). Must run inside the test body.
  Future<void> shutdown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
    _router?.dispose();
    container.dispose();
    toasts.dispose();
  }

  List<RouteBase> _routes() => [
    GoRoute(
      path: AppRoutes.home,
      pageBuilder: (context, state) => const MaterialPage<void>(
        child: Scaffold(body: Center(child: Text('Home stub'))),
      ),
      routes: [
        GoRoute(
          path: 'settings',
          pageBuilder: (context, state) =>
              const MaterialPage<void>(child: SettingsPage()),
          routes: [
            _page('navigation', const NavigationSettingsPage()),
            _page('reminders', const RemindersSettingsPage()),
            GoRoute(
              path: 'calendars',
              pageBuilder: (context, state) =>
                  const MaterialPage<void>(child: CalendarsSettingsPage()),
              routes: [_page('choose', const CalendarPickerPage())],
            ),
            _page('assisted-care', const AssistedCareSettingsPage()),
            _page('appearance', const AppearancePage()),
            _page('about', const AboutSettingsPage()),
            _page(
              'groups',
              const Scaffold(body: Center(child: Text('Groups hub stub'))),
            ),
          ],
        ),
      ],
    ),
  ];

  GoRoute _page(String path, Widget child) => GoRoute(
    path: path,
    pageBuilder: (context, state) => MaterialPage<void>(child: child),
  );
}

class _HarnessApp extends ConsumerWidget {
  const _HarnessApp({
    required this.router,
    required this.textScale,
    required this.textDirection,
  });

  final GoRouter router;
  final double textScale;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsNotifierProvider);
    final toasts = ref.watch(toastControllerProvider);
    return MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.build(settings.colorScheme, Brightness.light),
      darkTheme: AppTheme.build(settings.colorScheme, Brightness.dark),
      themeMode: switch (settings.themePreference) {
        AppThemePreference.light => ThemeMode.light,
        AppThemePreference.dark => ThemeMode.dark,
        AppThemePreference.system => ThemeMode.system,
      },
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: textDirection,
          child: ToastHost(
            controller: toasts,
            persistentTasks: settings.alwaysShowNavigation,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// A `testWidgets` for a Settings page, on [platform] (iOS by default: Apple
/// Calendar and the Maps picker exist there; the test host is Android).
///
/// Semantics are on (the `testWidgets` default). The platform override is set
/// and reset inside the body: a tearDown reset runs after the binding's
/// invariant check and fails the test.
void settingsTest(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  TargetPlatform platform = TargetPlatform.iOS,
}) {
  testWidgets(description, (tester) async {
    debugDefaultTargetPlatformOverride = platform;
    try {
      await body(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

/// A skipped test with its reason shown (`testWidgets` only takes a bool).
/// [body] is the expectation to enable once the reason is gone; it is
/// compiled but not run.
void skippedSettingsTest(
  String description,
  String reason,
  Future<void> Function(WidgetTester tester) body,
) {
  test(description, () {}, skip: reason);
}

/// Pumps [harness] and runs [body]; always shuts the harness down.
Future<void> withHarness(
  WidgetTester tester,
  SettingsV2Harness harness,
  Future<void> Function(SettingsV2Harness h) body, {
  String location = AppRoutes.settings,
  Size size = kWide,
  double textScale = 1.0,
  TextDirection textDirection = TextDirection.ltr,
}) async {
  try {
    await harness.pump(
      tester,
      location: location,
      size: size,
      textScale: textScale,
      textDirection: textDirection,
    );
    await body(harness);
  } finally {
    await harness.shutdown(tester);
  }
}

// -- Semantics and geometry helpers ----------------------------------------

/// The semantics nodes whose label is exactly [label].
List<SemanticsNode> nodesLabelled(WidgetTester tester, String label) =>
    semanticsNodesWhere(tester, (_, d) => d.label == label);

/// The single node labelled exactly [label] (fails when there is not one).
SemanticsData nodeData(WidgetTester tester, String label) {
  final nodes = nodesLabelled(tester, label);
  expect(
    nodes,
    hasLength(1),
    reason: 'expected one semantics node labelled "$label"',
  );
  return nodes.single.getSemanticsData();
}

/// The single node whose label contains [text].
SemanticsNode nodeContaining(WidgetTester tester, String text) {
  final nodes = semanticsNodesLabelled(tester, text);
  expect(
    nodes,
    hasLength(1),
    reason: 'expected one semantics node containing "$text"',
  );
  return nodes.single;
}

bool isButtonNode(SemanticsData d) => d.flagsCollection.isButton;

bool isSelectedNode(SemanticsData d) =>
    d.flagsCollection.isSelected.name == 'isTrue';

bool isCheckedNode(SemanticsData d) =>
    d.flagsCollection.isChecked.name == 'isTrue';

bool isToggledNode(SemanticsData d) =>
    d.flagsCollection.isToggled.name == 'isTrue';

bool isEnabledNode(SemanticsData d) =>
    d.flagsCollection.isEnabled.name == 'isTrue';

bool hasTap(SemanticsData d) => d.hasAction(SemanticsAction.tap);

/// [texts] sorted top to bottom by where they are drawn (the last match of
/// a text that appears twice, e.g. a page title and a row).
List<String> verticalOrder(WidgetTester tester, List<String> texts) {
  final sorted = [...texts]
    ..sort(
      (a, b) => tester
          .getTopLeft(find.text(a).last)
          .dy
          .compareTo(tester.getTopLeft(find.text(b).last).dy),
    );
  return sorted;
}

/// Taps the text [text] and settles.
Future<void> tapText(WidgetTester tester, String text, {int index = 0}) async {
  await tester.tap(find.text(text).at(index), warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// Taps the [AppButton] labelled [label] and settles. A filled button lays its
/// label out twice (normal and loading content), so `find.text` finds two.
Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.tap(
    find.widgetWithText(AppButton, label).first,
    warnIfMissed: false,
  );
  await tester.pumpAndSettle();
}

/// The current value of a persisted setting after the write has settled.
AppSettings? lastSaved(SettingsV2Harness h) =>
    h.repository.saved.isEmpty ? null : h.repository.saved.last;
