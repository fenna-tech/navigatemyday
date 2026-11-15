// Shared helpers for the Settings and onboarding rule tests (M7).
//
// No real network: the Groups repository is always the in-memory fake.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

import '../../../fixtures/places_fixtures.dart';
import '../../../fixtures/settings_fixtures.dart';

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
    child: settingsTestApp(child),
  );
}

/// Tall enough that every row of a long `ListView` is built.
Future<void> useTallSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

/// Fails with a pointer to the missing M7 API. Used as the body of target
/// tests that cannot compile against today's code (they are always skipped).
Never targetNotBuildable(String what) =>
    fail('M7 target not buildable against current code: $what');

/// The switch in the row titled [title] (nearest enclosing `Row`).
Finder switchInRow(String title) => find.descendant(
  of: find.ancestor(of: find.text(title), matching: find.byType(Row)).first,
  matching: find.byType(CupertinoSwitch),
);

/// A skipped widget test with a string skip reason (`testWidgets` only takes
/// a bool). Reported as `<description> (target)`.
void skippedWidgetTest(
  String description,
  WidgetTesterCallback body, {
  required String skip,
}) {
  group(description, () {
    testWidgets('(target)', body);
  }, skip: skip);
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
    List<Override> overrides = const [],
  }) : permissions = permissions ?? FakePermissionService() {
    container = ProviderContainer(
      overrides: [
        ...fxPlacesOverrides(),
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
      ],
    );
    addTearDown(container.dispose);
  }

  late final ProviderContainer container;
  final FakePermissionService permissions;

  SettingsNotifier get notifier =>
      container.read(settingsNotifierProvider.notifier);

  AppSettings get state => container.read(settingsNotifierProvider);

  /// The calendars of every source (empty until the catalog has loaded).
  Map<CalendarSource, List<CalendarInfo>> get calendarsBySource =>
      container.read(calendarsBySourceProvider).valueOrNull ?? const {};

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
