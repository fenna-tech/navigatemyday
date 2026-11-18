// Shared helpers for the Settings and onboarding rule tests (M7).
//
// No real network: the Groups repository is always the in-memory fake.
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/main.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/settings_toggle_row.dart';

import '../../../fixtures/places_fixtures.dart';
import '../../../fixtures/settings_fixtures.dart';
import '../../../support/calendar_test_overrides.dart';
import '../../../support/override_utils.dart';

/// A localized, themed `MaterialApp` around [child].
Widget settingsTestApp(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

/// [settingsTestApp] inside a `ProviderScope` with an empty in-memory Groups
/// repository unless [overrides] are supplied.
Widget scopedSettingsTestApp(Widget child, {List<Override>? overrides}) {
  return ProviderScope(
    overrides:
        overrides ??
        [
          groupsRepositoryProvider.overrideWithValue(
            FakeGroupsRepository.empty(),
          ),
        ],
    retry: noProviderRetry,
    child: settingsTestApp(child),
  );
}

/// Tall enough that every row of a long `ListView` is built.
Future<void> useTallSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

/// The switch in the row titled [title] (nearest enclosing `Row`).
Finder switchInRow(String title) => find.descendant(
  of: find.ancestor(of: find.text(title), matching: find.byType(Row)).first,
  matching: find.byType(CupertinoSwitch),
);

/// A `testWidgets` that runs on [platform] (iOS by default: Apple Calendar and
/// the Maps picker exist there; the test host is Android).
///
/// The platform override is set and reset inside the test body. A `setUp` /
/// `addTearDown` reset runs after the binding's invariant check, which fails
/// the test with "The value of a foundation debug variable was changed".
void testWidgetsOn(
  String description,
  WidgetTesterCallback body, {
  TargetPlatform platform = TargetPlatform.iOS,
}) {
  testWidgets(description, (tester) async {
    debugDefaultTargetPlatformOverride = platform;
    try {
      await body(tester);
      // Unmount and let timers that outlive the tree run (the announcer's 1 s
      // de-duplication after a banner or an Assisted Care announcement).
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

/// The settings, permissions and calendar catalog of one test, over a
/// `ProviderContainer`. It reads and writes like the pre-M7 controller did, so
/// the rule tests keep their shape; the pages are pumped in [scope].
///
/// Starts from [fxDemoSettings] (the sample selections, Google, onboarding
/// done) with every OS permission granted, unless told otherwise. Groups,
/// Places and the secure store are fakes, so a page can be pumped alone or
/// inside `NavigateMyDayApp` (see [app]).
class TestSettings {
  TestSettings({
    bool onboarded = true,
    AppSettings? settings,
    FakePermissionService? permissions,
    CalendarCatalog? catalog,
    bool syncProviders = true,
    FxCalendar? calendar,
    List<Override> overrides = const [],
  }) : permissions = permissions ?? FakePermissionService(),
       calendar = calendar ?? fxCalendar() {
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxPlacesOverrides(),
        // Calendar sync and accounts: in memory, every source connected.
        ...this.calendar.overrides,
        groupsRepositoryProvider.overrideWithValue(
          FakeGroupsRepository.empty(),
        ),
        secureStoreProvider.overrideWithValue(FakeSecureStore()),
        ...fxSettingsOverrides(
          settings: settings ?? fxDemoSettings(hasOnboarded: onboarded),
          catalog: catalog,
          permissions: this.permissions,
          syncProviders: syncProviders,
        ),
        ...overrides,
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
  }

  late final ProviderContainer container;
  final FakePermissionService permissions;

  /// The calendar sync repository and accounts behind the screens.
  final FxCalendar calendar;

  SettingsNotifier get notifier =>
      container.read(settingsNotifierProvider.notifier);

  AppSettings get state => container.read(settingsNotifierProvider);

  /// The calendars of every source (empty until the catalog has loaded).
  Map<CalendarSource, List<CalendarInfo>> get calendarsBySource =>
      container.read(calendarsBySourceProvider).value ?? const {};

  List<CalendarInfo> get activeCalendars =>
      calendarsBySource[state.activeSource] ?? const [];

  /// [child] inside this test's provider scope (not a `MaterialApp`).
  Widget scope(Widget child) =>
      UncontrolledProviderScope(container: container, child: child);

  /// [child] in a themed, localized `MaterialApp` inside this scope.
  Widget app(Widget child, {ThemeData? theme}) =>
      scope(settingsTestApp(child, theme: theme));

  /// The real root widget, inside this scope.
  Widget root() => scope(const NavigateMyDayApp());

  // The pre-M7 controller's surface, for the tests that read it.
  bool get hasOnboarded => state.hasOnboarded;
  CalendarSource get activeSource => state.activeSource;
  CalendarChoice get activeChoice => state.activeChoice;
  Map<CalendarSource, CalendarChoice> get choicesBySource =>
      state.choicesBySource;
  AppThemePreference get themePreference => state.themePreference;
  MapsAppPreference get mapsApp => state.mapsApp;
  TravelMode get defaultTravelMode => state.defaultTravelMode;
  bool get leaveByReminders => state.leaveByReminders;
  bool get assistedCareEnabled => state.assistedCareEnabled;
  bool get simpleDisplay => state.simpleDisplay;
  bool get showLaterToday => state.showLaterToday;
  bool get use24HourTime => state.use24HourTime;
  bool get showPageBar => state.showPageBar;
  String? get assistedGroupId => state.assistedGroupId;
  CalendarPermissionState get permissionState => permissions.calendar;

  /// Calls [onChange] on every settings change.
  void addListener(void Function() onChange) {
    container.listen(settingsNotifierProvider, (_, _) => onChange());
  }

  void setAssistedCareEnabled(bool value) =>
      notifier.setAssistedCareEnabled(value);
  void setShowPageBar(bool value) => notifier.setShowPageBar(value);
  void setShowLaterToday(bool value) => notifier.setShowLaterToday(value);
  void setUse24HourTime(bool value) => notifier.setUse24HourTime(value);
  void setThemePreference(AppThemePreference value) =>
      notifier.setThemePreference(value);
  void setActiveSource(CalendarSource value) => notifier.setActiveSource(value);
  void setDefaultTravelMode(TravelMode value) =>
      notifier.setDefaultTravelMode(value);
  void setMapsApp(MapsAppPreference value) => notifier.setMapsApp(value);
  void toggleExtraCalendar(
    String id, {
    CalendarSource? source,
    bool? enabled,
  }) => notifier.toggleExtraCalendar(id, source: source, enabled: enabled);
  void setPrimaryCalendar(String id, {CalendarSource? source}) =>
      notifier.setPrimaryCalendar(id, source: source);
  void replayOnboarding() => notifier.replayOnboarding();
  void completeOnboarding() => notifier.completeOnboarding();
  void setLeaveByReminders(bool value) => notifier.setLeaveByReminders(value);
  void setSimpleDisplay(bool value) => notifier.setSimpleDisplay(value);
  void setAssistedGroupId(String? value) => notifier.setAssistedGroupId(value);

  /// Sets the OS calendar permission on the fake service.
  void setPermissionState(CalendarPermissionState value) =>
      permissions.calendar = value;

  /// `true` completes onboarding, `false` replays it (what the legacy setter
  /// did; `false` only has an effect once onboarding is done).
  void setHasOnboarded(bool value) =>
      value ? notifier.completeOnboarding() : notifier.replayOnboarding();
}

/// Taps [finder] inside a v2 `SettingsToggleRow`. The row lays a full-size
/// pressable over its content (the whole row toggles, V-SET-17), so the
/// tapped child never receives the hit itself: the miss warning is expected.
Future<void> tapToggleRow(WidgetTester tester, Finder finder) =>
    tester.tap(finder, warnIfMissed: false);

/// Taps a segment label of an `AppSegmented`: its pressable overlay takes the
/// hit, not the text, so the miss warning is expected.
Future<void> tapSegment(WidgetTester tester, String label) =>
    tester.tap(find.text(label), warnIfMissed: false);

/// The v2 `SettingsToggleRow` titled [title] (page titles repeat some row
/// titles, so a text finder alone can match twice).
Finder toggleRowTitled(String title) =>
    find.widgetWithText(SettingsToggleRow, title);

/// The current value of the toggle row titled [title].
bool toggleValue(WidgetTester tester, String title) =>
    tester.widget<SettingsToggleRow>(toggleRowTitled(title)).value;

/// Taps the sheet or page `AppButton` labelled [label] (the label can be
/// built twice by the button, so a plain text finder is ambiguous).
Future<void> tapAppButton(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(AppButton, label).first);
  await tester.pumpAndSettle();
}
