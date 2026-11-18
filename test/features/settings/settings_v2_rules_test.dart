// Rule tests for Settings v2 (docs/design/v2/spec.md section 6.3, V-SET-1 to
// V-SET-21). One test per rule, named `V-SET-<n>: <rule>`.
//
// The pages run on the harness in support/settings_v2_harness.dart (real pages,
// fake data layer). Where the rule lives:
// - V-SET-3 and V-SET-12 (routes, back, scroll): test/app/settings_routes_test.dart
// - V-SET-10 `nextChoice` unit cases: calendar_picker_next_choice_test.dart
// - V-SET-18 persistence in the repository: test/data/settings/ (this file only
//   checks that a UI change writes once and an unchanged value does not)
// - A11Y-SET-*: settings_v2_a11y_test.dart
// Text is the Ahem test font, so the 4-segment control only stays a track on a
// wide surface; tests that read segments use kWide (the default).
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart'
    show
        PermissionStatusNotifier,
        PermissionStatuses,
        permissionStatusNotifierProvider;
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/theme/app_palette.dart' show AppPalette;
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart' show AppTextStyles;
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_chip.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/setting_row.dart';
import 'package:navigatemyday/ui/settings_toggle_row.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/theme_card.dart';

import '../../app/support/shell_harness.dart' show ShellHarness, shellTest;
import 'support/settings_v2_harness.dart';

const List<String> _rootTitles = [
  'Navigation',
  'Reminders',
  'Calendars',
  'Groups',
  'Assisted Care',
  'Appearance',
  'About & support',
];

/// Push rows of the root and the route each opens (Groups is V-SET-12).
const Map<String, String> _rootRoutes = {
  'Navigation': '/home/settings/navigation',
  'Reminders': '/home/settings/reminders',
  'Calendars': '/home/settings/calendars',
  'Assisted Care': '/home/settings/assisted-care',
  'Appearance': '/home/settings/appearance',
  'About & support': '/home/settings/about',
};

AppSettings _settings({
  TravelMode travel = TravelMode.driving,
  bool reminders = true,
  int lead = 10,
  CalendarSource source = CalendarSource.google,
  bool assistedCare = false,
  AppColorScheme scheme = AppColorScheme.earth,
  AppThemePreference theme = AppThemePreference.system,
  bool showPageBar = false,
  bool showLaterToday = true,
  Map<CalendarSource, CalendarChoice>? choices,
}) => fxDemoSettings().copyWith(
  defaultTravelMode: travel,
  leaveByReminders: reminders,
  leaveByLeadMinutes: lead,
  activeSource: source,
  assistedCareEnabled: assistedCare,
  colorScheme: scheme,
  themePreference: theme,
  showPageBar: showPageBar,
  showLaterToday: showLaterToday,
  choicesBySource: choices ?? fxDemoChoices(),
);

Future<void> _tapBack(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Back'));
  await tester.pumpAndSettle();
}

/// Source accounts of the Calendars tests: Apple and Google connected,
/// Microsoft not.
Map<CalendarSource, AccountStatus> _accounts({
  CalendarConnection microsoft = CalendarConnection.signedOut,
  CalendarConnection google = CalendarConnection.connected,
}) => {
  CalendarSource.apple: fxStatus(
    CalendarSource.apple,
    CalendarConnection.connected,
  ),
  CalendarSource.google: fxStatus(CalendarSource.google, google),
  CalendarSource.microsoft: fxStatus(CalendarSource.microsoft, microsoft),
};

const String _calendars = '/home/settings/calendars';
const String _reminders = '/home/settings/reminders';

/// A permission status notifier whose first read fails, so
/// `permissionStatusNotifierProvider.future` throws (R7-5 b).
class _FailingPermissionStatusNotifier extends PermissionStatusNotifier {
  @override
  FutureOr<PermissionStatuses> build() =>
      Future<PermissionStatuses>.error(StateError('status unavailable'));
}

/// A permission service whose notification request throws (PR #37 review).
class _ThrowingNotificationsPermissionService extends FakePermissionService {
  _ThrowingNotificationsPermissionService()
    : super(notifications: AppPermissionStatus.notDetermined);

  @override
  Future<AppPermissionStatus> requestNotifications() async {
    requests.add(FakePermissionRequest.notifications);
    throw StateError('notification prompt failed');
  }
}

/// A permission service whose resume re-read throws (PR #37 review).
class _ThrowingResumePermissionService extends FakePermissionService {
  @override
  Future<void> onAppResumed() async {
    resumeCalls++;
    throw StateError('status re-read failed');
  }
}

/// Body of the V-SET-6 "permission request throws" test.
Future<void> _requestThrowsQuietly(WidgetTester tester) async {
  final log = AnnouncementLog(tester);
  // The prompt-result announcements (the banner announces itself on show).
  List<String> results() => [
    for (final e in log.entries)
      if (e.message == 'Notifications allowed' ||
          e.message == 'Notifications are off')
        e.message,
  ];
  // Turning the toggle on asks (no announcement by design).
  final turnOn = SettingsV2Harness(
    settings: _settings(reminders: false),
    permissions: _ThrowingNotificationsPermissionService(),
  );
  await withHarness(tester, turnOn, location: _reminders, (h) async {
    await tapText(tester, 'Leave-by alerts');
    expect(tester.takeException(), isNull);
    expect(h.permissions.requests, [FakePermissionRequest.notifications]);
    expect(h.state.leaveByReminders, isTrue);
    expect(find.text('Turn off reminders?'), findsNothing);
    expect(results(), isEmpty);
    expect(h.toasts.current, isNull);
  });

  // "Allow" in the banner announces on success; a throw announces nothing.
  final allow = SettingsV2Harness(
    permissions: _ThrowingNotificationsPermissionService(),
  );
  await withHarness(tester, allow, location: _reminders, (h) async {
    await tapText(tester, 'Allow');
    expect(tester.takeException(), isNull);
    expect(h.permissions.requests, [FakePermissionRequest.notifications]);
    expect(h.state.leaveByReminders, isTrue);
    expect(results(), isEmpty);
    expect(h.toasts.current, isNull);
    // The request guard was cleared: a second tap asks again.
    await tapText(tester, 'Allow');
    expect(h.permissions.requests, hasLength(2));
  });
}

/// Body of the "re-theme is immediate" test (V-SET-14, V-GLB-2).
Future<void> _reThemesAtOnce(WidgetTester tester) async {
  final h = ShellHarness();
  await h.pump(tester);
  h.router.go('/home/settings/appearance');
  await tester.pumpAndSettle();
  Color primary() =>
      Theme.of(tester.element(find.byType(AppearancePage)))
          .extension<AppPalette>()!
          .primary;

  await tester.tap(find.widgetWithText(ThemeCard, 'Forest'));
  // One frame, no animation: the new colors are already there.
  await tester.pump();
  expect(
    primary(),
    AppPalette.of(AppColorScheme.forest, Brightness.light).primary,
    reason: 'themeAnimationDuration must be zero for a scheme change',
  );
}

void main() {
  // -- Root -------------------------------------------------------------------

  group('Root', () {
    settingsTest(
      'V-SET-1: seven root rows in order, each one button >= 56 dp that '
      'pushes its page; the value is right-aligned and moves under the title '
      'at >= 1.3',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, (h) async {
          expect(find.byType(SettingRow), findsNWidgets(7));
          expect(verticalOrder(tester, _rootTitles), _rootTitles);
          for (var i = 0; i < 7; i++) {
            final size = tester.getSize(find.byType(SettingRow).at(i));
            expect(size.height, greaterThanOrEqualTo(AppSizes.rowSetting));
            expect(size.width, greaterThanOrEqualTo(AppSizes.minTapTarget));
          }
          // Value right-aligned on the title's line.
          final row = tester.getRect(find.byType(SettingRow).first);
          final title = tester.getRect(find.text('Navigation'));
          final value = tester.getRect(find.text('Driving'));
          expect(value.center.dx, greaterThan(row.center.dx));
          expect(value.left, greaterThanOrEqualTo(title.right));
          expect((value.center.dy - title.center.dy).abs(), lessThan(4));

          // Each row pushes its page; back returns to the root.
          for (final entry in _rootRoutes.entries) {
            await tapText(tester, entry.key);
            expect(h.location, entry.value, reason: entry.key);
            await _tapBack(tester);
            expect(h.location, '/home/settings', reason: entry.key);
          }
        });

        final large = SettingsV2Harness();
        await withHarness(tester, large, (h) async {
          final title = tester.getRect(find.text('Navigation'));
          final value = tester.getRect(find.text('Driving'));
          expect(value.top, greaterThanOrEqualTo(title.bottom - 0.5));
          expect(value.left, closeTo(title.left, 0.5));
        }, textScale: 1.3);
      },
    );

    settingsTest(
      'V-SET-2: row values are the travel mode, "On, <n> min" or "Off", the '
      'source, the group count plural, "On"/"Off" and the scheme; About has '
      'none',
      (tester) async {
        final h = SettingsV2Harness(settings: _settings());
        await withHarness(tester, h, (h) async {
          void expectLabels(Map<String, String> labels) {
            labels.forEach((title, value) {
              expect(
                nodesLabelled(tester, '$title, $value'),
                hasLength(1),
                reason: '$title, $value',
              );
            });
          }

          expectLabels({
            'Navigation': 'Driving',
            'Reminders': 'On, 10 min',
            'Calendars': 'Google',
            'Groups': 'No groups',
            'Assisted Care': 'Off',
            'Appearance': 'Earth',
          });
          // About: the label is the title alone.
          expect(nodesLabelled(tester, 'About & support'), hasLength(1));

          // Other values.
          h.notifier
            ..setDefaultTravelMode(TravelMode.cycling)
            ..setLeaveByLeadMinutes(30)
            ..setActiveSource(CalendarSource.microsoft)
            ..setAssistedCareEnabled(true)
            ..setColorScheme(AppColorScheme.forest);
          await h.addGroup('Club');
          await h.syncGroups(tester);
          expectLabels({
            'Navigation': 'Cycling',
            'Reminders': 'On, 30 min',
            'Calendars': 'Microsoft',
            'Groups': '1 group',
            'Assisted Care': 'On',
            'Appearance': 'Forest',
          });

          h.notifier
            ..setLeaveByReminders(false)
            ..setActiveSource(CalendarSource.apple)
            ..setDefaultTravelMode(TravelMode.transit)
            ..setColorScheme(AppColorScheme.coast);
          await h.addGroup('Family');
          await h.addGroup('Friends');
          await h.syncGroups(tester);
          expectLabels({
            'Navigation': 'Transit',
            'Reminders': 'Off',
            'Calendars': 'Apple',
            'Groups': '3 groups',
            'Appearance': 'Coast',
          });

          h.notifier
            ..setDefaultTravelMode(TravelMode.walking)
            ..setColorScheme(AppColorScheme.dusk);
          await tester.pumpAndSettle();
          expectLabels({'Navigation': 'Walking', 'Appearance': 'Dusk'});
        });
      },
    );
  });

  // -- Navigation page --------------------------------------------------------

  group('Navigation page', () {
    const nav = '/home/settings/navigation';

    settingsTest(
      'V-SET-4: the segmented control (Drive, Transit, Walk, Bike) writes '
      'defaultTravelMode, the Maps app rows show on iOS and write mapsApp, '
      'and "Announce destination" writes announceDestination',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: nav, (h) async {
          const labels = ['Drive', 'Transit', 'Walk', 'Bike'];
          final xs = [
            for (final l in labels) tester.getTopLeft(find.text(l)).dx,
          ];
          expect(xs, [...xs]..sort(), reason: 'segment order');
          expect(xs.toSet(), hasLength(4));

          expect(h.state.defaultTravelMode, TravelMode.driving);
          for (final (label, mode) in [
            ('Transit', TravelMode.transit),
            ('Walk', TravelMode.walking),
            ('Bike', TravelMode.cycling),
            ('Drive', TravelMode.driving),
          ]) {
            await tapText(tester, label);
            expect(h.state.defaultTravelMode, mode, reason: label);
          }
          expect(lastSaved(h)?.defaultTravelMode, TravelMode.driving);

          // Maps app: Apple Maps selected, switch to Google Maps (iOS only).
          expect(find.text('MAPS APP'), findsOneWidget);
          expect(find.text('Apple Maps'), findsOneWidget);
          expect(find.text('Google Maps'), findsOneWidget);
          expect(h.state.mapsApp, MapsAppPreference.appleMaps);
          await tapText(tester, 'Google Maps');
          expect(h.state.mapsApp, MapsAppPreference.googleMaps);
          expect(lastSaved(h)?.mapsApp, MapsAppPreference.googleMaps);

          // Announce destination: off by default, the row toggles.
          expect(h.state.announceDestination, isFalse);
          await tapText(tester, 'Announce destination');
          expect(h.state.announceDestination, isTrue);
          expect(lastSaved(h)?.announceDestination, isTrue);
          final announceSwitch = find.descendant(
            of: find.widgetWithText(SettingsToggleRow, 'Announce destination'),
            matching: find.byType(AppSwitch),
          );
          await tester.tap(announceSwitch);
          await tester.pumpAndSettle();
          expect(h.state.announceDestination, isFalse);
        });
      },
    );

    settingsTest(
      'V-SET-4: on Android the Maps app rows are not shown (one option)',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: nav, (h) async {
          expect(find.text('DEFAULT TRAVEL MODE'), findsOneWidget);
          expect(find.text('MAPS APP'), findsNothing);
          expect(find.text('Apple Maps'), findsNothing);
          expect(find.text('Google Maps'), findsNothing);
          expect(find.text('Announce destination'), findsOneWidget);
        });
      },
      platform: TargetPlatform.android,
    );

    settingsTest(
      'S-R45 (B11-R7): the "Auto-start navigation" row sits above "Announce '
      'destination", defaults off, and a tap writes autoStartNavigation',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: nav, (h) async {
          expect(find.text('Auto-start navigation'), findsOneWidget);
          final autoY = tester
              .getTopLeft(find.text('Auto-start navigation'))
              .dy;
          final announceY = tester
              .getTopLeft(find.text('Announce destination'))
              .dy;
          expect(autoY, lessThan(announceY));

          expect(h.state.autoStartNavigation, isFalse);
          await tapText(tester, 'Auto-start navigation');
          expect(h.state.autoStartNavigation, isTrue);
          expect(lastSaved(h)?.autoStartNavigation, isTrue);

          await tapText(tester, 'Auto-start navigation');
          expect(h.state.autoStartNavigation, isFalse);
          expect(lastSaved(h)?.autoStartNavigation, isFalse);
        });
      },
    );

    settingsTest(
      'S-R45 (B11-R7): on Android the "Auto-start navigation" row is still shown',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: nav, (h) async {
          expect(find.text('Auto-start navigation'), findsOneWidget);
        });
      },
      platform: TargetPlatform.android,
    );
  });

  // -- Reminders page ---------------------------------------------------------

  group('Reminders page', () {
    const reminders = '/home/settings/reminders';

    settingsTest(
      'V-SET-5: the master toggle and the chips 5, 10, 15, 20, 30 write '
      'leaveByReminders and leaveByLeadMinutes; chips are single-select and '
      'disabled while the toggle is off',
      (tester) async {
        final h = SettingsV2Harness(settings: _settings(lead: 10));
        await withHarness(tester, h, location: reminders, (h) async {
          expect(find.text('Leave-by alerts'), findsOneWidget);
          expect(find.text('Remind me'), findsOneWidget);
          const minutes = [5, 10, 15, 20, 30];
          for (final m in minutes) {
            expect(find.text('$m min'), findsOneWidget);
          }
          final chipNodes = semanticsNodesWhere(
            tester,
            (_, d) => d.label.endsWith('minutes before leave-by'),
          );
          expect(chipNodes, hasLength(5));
          expect(
            chipNodes.where((n) => isSelectedNode(n.getSemanticsData())),
            hasLength(1),
          );
          expect(
            isSelectedNode(nodeData(tester, '10 minutes before leave-by')),
            isTrue,
          );

          await tapText(tester, '20 min');
          expect(h.state.leaveByLeadMinutes, 20);
          expect(lastSaved(h)?.leaveByLeadMinutes, 20);
          expect(
            isSelectedNode(nodeData(tester, '20 minutes before leave-by')),
            isTrue,
          );
          expect(
            isSelectedNode(nodeData(tester, '10 minutes before leave-by')),
            isFalse,
          );

          // Off (through the sheet): chips disabled and dimmed.
          await tapText(tester, 'Leave-by alerts');
          await tapButton(tester, 'Turn off');
          expect(h.state.leaveByReminders, isFalse);
          await tapText(tester, '5 min');
          expect(h.state.leaveByLeadMinutes, 20);
          final chip = nodeData(tester, '5 minutes before leave-by');
          expect(isEnabledNode(chip), isFalse);
          expect(chip.hint, 'Turn on leave-by alerts to change this');
          // The selection is kept while disabled.
          expect(
            isSelectedNode(nodeData(tester, '20 minutes before leave-by')),
            isTrue,
          );
        });
      },
    );

    settingsTest(
      'V-SET-6: granted shows the "Allowed" row; denied shows the banner and '
      '"Open settings" opens the OS settings (false does nothing); not '
      'determined shows "Allow" and requests the permission',
      (tester) async {
        // Granted.
        final granted = SettingsV2Harness();
        await withHarness(tester, granted, location: reminders, (h) async {
          expect(find.text('Notifications'), findsOneWidget);
          expect(find.text('Allowed'), findsOneWidget);
          expect(
            find.text(
              'Notifications are off. Turn them on in Settings to get '
              'leave-by alerts.',
            ),
            findsNothing,
          );
          // Not color alone: a text label and an icon.
          expect(
            find.descendant(
              of: find.bySemanticsLabel('Notifications, Allowed'),
              matching: find.byType(Icon),
            ),
            findsOneWidget,
          );
        });

        // Denied: banner and Open settings.
        final denied = SettingsV2Harness(
          permissions: FakePermissionService(
            notifications: AppPermissionStatus.denied,
          ),
        );
        await withHarness(tester, denied, location: reminders, (h) async {
          const banner =
              'Notifications are off. Turn them on in Settings to get '
              'leave-by alerts.';
          expect(find.text(banner), findsOneWidget);
          expect(find.text('Allowed'), findsNothing);
          expect(find.text('Open settings'), findsOneWidget);
          expect(h.state.leaveByReminders, isTrue, reason: 'toggle as set');

          await tapText(tester, 'Open settings');
          expect(h.permissions.openSettingsCalls, 1);

          // Could not open: nothing happens, no error shows.
          h.permissions.openSettingsResult = false;
          await tapText(tester, 'Open settings');
          expect(h.permissions.openSettingsCalls, 2);
          expect(h.toasts.current, isNull);
          expect(find.byType(SnackBar), findsNothing);
          expect(find.text(banner), findsOneWidget);
          expect(h.state.leaveByReminders, isTrue);
        });

        // Not determined: Allow requests.
        final undecided = SettingsV2Harness(
          permissions: FakePermissionService.undecided(),
        );
        await withHarness(tester, undecided, location: reminders, (h) async {
          expect(
            find.text('Allow notifications to get leave-by alerts'),
            findsOneWidget,
          );
          expect(h.permissions.requests, isEmpty);
          await tapText(tester, 'Allow');
          expect(h.permissions.requests, [FakePermissionRequest.notifications]);
          expect(find.text('Allowed'), findsOneWidget);
        });

        // Turning the toggle on asks when it is not determined.
        final turnOn = SettingsV2Harness(
          settings: _settings(reminders: false),
          permissions: FakePermissionService.undecided(),
        );
        await withHarness(tester, turnOn, location: reminders, (h) async {
          expect(h.permissions.requests, isEmpty);
          await tapText(tester, 'Leave-by alerts');
          expect(h.state.leaveByReminders, isTrue);
          expect(h.permissions.requests, [FakePermissionRequest.notifications]);
        });
      },
    );

    settingsTest(
      'V-SET-7: turning off opens the "Turn off reminders?" sheet; Cancel '
      'keeps it on, "Turn off" applies it; turning on needs no sheet',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: reminders, (h) async {
          await tapText(tester, 'Leave-by alerts');
          expect(find.text('Turn off reminders?'), findsOneWidget);
          expect(find.text('Turn off'), findsWidgets);
          expect(find.text('Cancel'), findsOneWidget);
          final action = tester.widget<AppButton>(
            find.widgetWithText(AppButton, 'Turn off').first,
          );
          expect(action.kind, AppButtonKind.primary);
          // Nothing applied while the sheet is open.
          expect(h.state.leaveByReminders, isTrue);

          await tapButton(tester, 'Cancel');
          expect(find.text('Turn off reminders?'), findsNothing);
          expect(h.state.leaveByReminders, isTrue);
          expect(h.repository.saved, isEmpty);

          await tapText(tester, 'Leave-by alerts');
          await tapButton(tester, 'Turn off');
          expect(find.text('Turn off reminders?'), findsNothing);
          expect(h.state.leaveByReminders, isFalse);
          expect(lastSaved(h)?.leaveByReminders, isFalse);

          // On again: no sheet.
          await tapText(tester, 'Leave-by alerts');
          expect(find.text('Turn off reminders?'), findsNothing);
          expect(h.state.leaveByReminders, isTrue);
          expect(lastSaved(h)?.leaveByReminders, isTrue);
        });
      },
    );
    // Regression (R7-5 b): the permission read was unguarded, so an error
    // escaped the toggle's handler.
    settingsTest(
      'V-SET-5: turning leave-by alerts on when the permission status cannot '
      'be read keeps the toggle on, requests nothing and throws nothing',
      (tester) async {
        final h = SettingsV2Harness(
          settings: _settings(reminders: false),
          overrides: [
            permissionStatusNotifierProvider.overrideWith(
              _FailingPermissionStatusNotifier.new,
            ),
          ],
        );
        await withHarness(tester, h, location: reminders, (h) async {
          await tapText(tester, 'Leave-by alerts');
          expect(tester.takeException(), isNull);
          expect(h.state.leaveByReminders, isTrue);
          expect(h.permissions.requests, isEmpty);
        });
      },
    );

    // Regression (PR #37 review): a throwing permission request escaped
    // `_requestNotifications`, which had only a `finally`.
    settingsTest(
      'V-SET-6: a notification permission request that throws keeps '
      'reminders on, announces nothing and throws nothing',
      _requestThrowsQuietly,
    );
  });

  // -- Calendars page ---------------------------------------------------------

  group('Calendars page', () {
    settingsTest(
      'V-SET-8: source rows show the account state and select a connected '
      'source at once; Apple is iOS only',
      (tester) async {
        final h = SettingsV2Harness(
          accounts: _accounts(),
          settings: _settings(),
        );
        await withHarness(tester, h, location: _calendars, (h) async {
          expect(find.text('CALENDAR SOURCE'), findsOneWidget);
          final apple = nodeData(tester, 'Apple, apple@example.test');
          final google = nodeData(tester, 'Google, google@example.test');
          final microsoft = nodeData(tester, 'Microsoft, Not connected');
          expect(isCheckedNode(google), isTrue, reason: 'active source');
          expect(isCheckedNode(apple), isFalse);
          expect(isCheckedNode(microsoft), isFalse);

          // A connected source becomes active at once, no connect flow.
          await tapText(tester, 'Apple');
          expect(h.accounts.connectCalls, isEmpty);
          expect(h.state.activeSource, CalendarSource.apple);
          expect(lastSaved(h)?.activeSource, CalendarSource.apple);
          // Each source keeps its own choice.
          expect(h.state.choicesBySource, fxDemoChoices());
        });

        // Needs sign-in and checking texts.
        final states = SettingsV2Harness(
          accounts: _accounts(
            google: CalendarConnection.needsReauth,
            microsoft: CalendarConnection.connecting,
          ),
        );
        await withHarness(tester, states, location: _calendars, (h) async {
          expect(nodesLabelled(tester, 'Google, Needs sign-in'), hasLength(1));
          expect(nodesLabelled(tester, 'Microsoft, Checking…'), hasLength(1));
        });
      },
    );

    settingsTest('V-SET-8: Apple is not listed on Android', (tester) async {
      final h = SettingsV2Harness(accounts: _accounts());
      await withHarness(tester, h, location: _calendars, (h) async {
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('Microsoft'), findsOneWidget);
        expect(find.text('Apple'), findsNothing);
      });
    }, platform: TargetPlatform.android);

    settingsTest(
      'V-SET-8: selecting a source that is not connected starts the connect '
      'flow and becomes active on success',
      (tester) async {
        final h = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, h, location: _calendars, (h) async {
          await tapText(tester, 'Microsoft');
          expect(h.accounts.connectCalls, [CalendarSource.microsoft]);
          expect(h.state.activeSource, CalendarSource.microsoft);
          expect(h.toasts.current, isNull);
          expect(
            nodesLabelled(tester, 'Microsoft, microsoft@example.test'),
            hasLength(1),
          );
        });
      },
    );

    settingsTest(
      'V-SET-8: a cancelled connect keeps the previous source and shows no '
      'toast; a failed connect keeps it and shows the error toast',
      (tester) async {
        final h = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, h, location: _calendars, (h) async {
          // Cancel (dismissed prompt): no change, no error.
          h.accounts.connectResult = const Err<ProviderAccount, AppFailure>(
            AppFailure.cancelled(),
          );
          await tapText(tester, 'Microsoft');
          expect(h.accounts.connectCalls, [CalendarSource.microsoft]);
          expect(h.state.activeSource, CalendarSource.google);
          expect(h.toasts.current, isNull);
          expect(
            nodesLabelled(tester, 'Microsoft, Not connected'),
            hasLength(1),
          );

          // Failure: error toast.
          h.accounts.connectResult = const Err<ProviderAccount, AppFailure>(
            AppFailure.offline(),
          );
          await tapText(tester, 'Microsoft');
          expect(h.accounts.connectCalls, hasLength(2));
          expect(h.state.activeSource, CalendarSource.google);
          expect(h.toasts.current, isNotNull);
          expect(h.toasts.current!.kind, AppStatusKind.error);
          expect(
            h.toasts.current!.text,
            "Couldn't connect. Check your connection and try again.",
          );
          expect(
            lastSaved(h)?.activeSource ?? CalendarSource.google,
            CalendarSource.google,
          );
        });
      },
    );

    settingsTest(
      'V-SET-9: "Disconnect Google/Microsoft" open the destructive Remove '
      'sheet; Cancel keeps the account, Remove disconnects it',
      (tester) async {
        final h = SettingsV2Harness(
          accounts: _accounts(microsoft: CalendarConnection.connected),
        );
        await withHarness(tester, h, location: _calendars, (h) async {
          expect(find.text('Disconnect Google'), findsOneWidget);
          expect(find.text('Disconnect Microsoft'), findsOneWidget);
          // Apple has no in-app disconnect.
          expect(find.text('Disconnect Apple'), findsNothing);
          // The label is the error color (red text button).
          final label = tester.widget<Text>(find.text('Disconnect Google'));
          expect(
            label.style?.color,
            AppPalette.of(AppColorScheme.earth, Brightness.light).error,
          );

          await tapText(tester, 'Disconnect Google');
          expect(find.text('Remove calendar account?'), findsOneWidget);
          final remove = tester.widget<AppButton>(
            find.widgetWithText(AppButton, 'Remove').first,
          );
          expect(remove.kind, AppButtonKind.destructive);
          await tapButton(tester, 'Cancel');
          expect(find.text('Remove calendar account?'), findsNothing);
          expect(h.accounts.disconnectCalls, isEmpty);

          await tapText(tester, 'Disconnect Google');
          await tapButton(tester, 'Remove');
          expect(h.accounts.disconnectCalls, [CalendarSource.google]);
          expect(nodesLabelled(tester, 'Google, Not connected'), hasLength(1));
          expect(find.text('Disconnect Google'), findsNothing);
          expect(find.text('Disconnect Microsoft'), findsOneWidget);
        });

        // A failed disconnect shows the error toast.
        final failing = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, failing, location: _calendars, (h) async {
          h.accounts.disconnectResult = const Err<void, AppFailure>(
            AppFailure.offline(),
          );
          await tapText(tester, 'Disconnect Google');
          await tapButton(tester, 'Remove');
          expect(h.toasts.current?.kind, AppStatusKind.error);
          expect(h.toasts.current?.text, "Couldn't disconnect. Try again.");
        });
      },
    );

    // Regression (PR #37 review): a thrown connect left `_connecting` set, so
    // every source row ignored taps afterwards.
    settingsTest(
      'V-SET-8: a connect that throws shows the error toast, keeps the '
      'previous source and leaves the rows tappable',
      (tester) async {
        final h = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, h, location: _calendars, (h) async {
          final gate = Completer<void>();
          h.accounts.connectGate = gate;
          await tester.tap(find.text('Microsoft'), warnIfMissed: false);
          await tester.pump();
          gate.completeError(StateError('platform sign-in crashed'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(h.accounts.connectCalls, [CalendarSource.microsoft]);
          expect(h.state.activeSource, CalendarSource.google);
          expect(h.toasts.current?.kind, AppStatusKind.error);
          expect(
            h.toasts.current?.text,
            "Couldn't connect. Check your connection and try again.",
          );

          // The connecting guard was cleared: a connected row still switches.
          await tapText(tester, 'Apple');
          expect(h.state.activeSource, CalendarSource.apple);
        });
      },
    );

    settingsTest(
      'V-SET-8: Apple connects even when re-reading the permission status '
      'throws; the connect result decides',
      (tester) async {
        final h = SettingsV2Harness(
          permissions: _ThrowingResumePermissionService(),
          accounts: {
            ..._accounts(),
            CalendarSource.apple: fxStatus(
              CalendarSource.apple,
              CalendarConnection.signedOut,
            ),
          },
        );
        await withHarness(tester, h, location: _calendars, (h) async {
          await tapText(tester, 'Apple');
          expect(tester.takeException(), isNull);
          expect(h.accounts.connectCalls, [CalendarSource.apple]);
          expect(h.permissions.resumeCalls, 1);
          expect(h.state.activeSource, CalendarSource.apple);
          expect(h.toasts.current, isNull);

          // Not stuck: another connected row still switches.
          await tapText(tester, 'Google');
          expect(h.state.activeSource, CalendarSource.google);
        });
      },
    );

    // Regression (PR #37 review): sign-out can succeed and only the cache
    // clean-up fail; the row then reads "Not connected", so an error toast
    // saying the disconnect failed was wrong.
    settingsTest(
      'V-SET-9: a disconnect error shows the toast only when the account is '
      'still connected',
      (tester) async {
        // Signed out, then the clean-up failed: no toast.
        final partial = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, partial, location: _calendars, (h) async {
          h.accounts.disconnectResult = const Err<void, AppFailure>(
            AppFailure.storage(),
          );
          await tapText(tester, 'Disconnect Google');
          // The real accounts sign out before the clean-up fails; the fake
          // leaves the state alone on Err, so sign out here.
          h.accounts.setConnection(
            CalendarSource.google,
            CalendarConnection.signedOut,
          );
          await tapButton(tester, 'Remove');
          expect(h.accounts.disconnectCalls, [CalendarSource.google]);
          expect(nodesLabelled(tester, 'Google, Not connected'), hasLength(1));
          expect(h.toasts.current, isNull);
        });

        // Still connected after the error: the toast shows.
        final failed = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, failed, location: _calendars, (h) async {
          h.accounts.disconnectResult = const Err<void, AppFailure>(
            AppFailure.offline(),
          );
          await tapText(tester, 'Disconnect Google');
          await tapButton(tester, 'Remove');
          expect(h.accounts.disconnectCalls, [CalendarSource.google]);
          expect(h.toasts.current?.kind, AppStatusKind.error);
          expect(h.toasts.current?.text, "Couldn't disconnect. Try again.");
        });
      },
    );

    // Regression (R7-5 c): only connected accounts had a Disconnect action,
    // so a broken account could not be removed.
    settingsTest(
      'V-SET-9: a Google or Microsoft account that needs sign-in still shows '
      '"Disconnect <source>" and can be removed',
      (tester) async {
        final h = SettingsV2Harness(
          accounts: _accounts(
            google: CalendarConnection.needsReauth,
            microsoft: CalendarConnection.needsReauth,
          ),
        );
        await withHarness(tester, h, location: _calendars, (h) async {
          expect(find.text('Disconnect Google'), findsOneWidget);
          expect(find.text('Disconnect Microsoft'), findsOneWidget);
          await tapText(tester, 'Disconnect Microsoft');
          await tapButton(tester, 'Remove');
          expect(h.accounts.disconnectCalls, [CalendarSource.microsoft]);
          expect(find.text('Disconnect Microsoft'), findsNothing);
          expect(find.text('Disconnect Google'), findsOneWidget);
        });
      },
    );

    // Guard rail (R7-5 a): `_chooseDefault` returns when the page is gone
    // after the sheet. The sheet route is removed with the page, so this
    // checks that leaving with the sheet open writes nothing and throws
    // nothing.
    settingsTest(
      'V-SET-10: leaving Calendars while the default sheet is open writes '
      'nothing and throws nothing',
      (tester) async {
        final h = SettingsV2Harness(settings: _settings());
        await withHarness(tester, h, location: _calendars, (h) async {
          await tapText(tester, 'Default for new events');
          expect(find.byType(SheetContainer), findsOneWidget);
          h.router.go('/home/settings');
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(SheetContainer), findsNothing);
          expect(h.state.defaultCalendarIds, isEmpty);
        });
      },
    );

    settingsTest(
      'V-SET-9: "Manage in iOS Settings" is shown on iOS and opens the OS '
      'settings',
      (tester) async {
        final h = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, h, location: _calendars, (h) async {
          expect(find.text('Manage in iOS Settings'), findsOneWidget);
          await tapText(tester, 'Manage in iOS Settings');
          expect(h.permissions.openSettingsCalls, 1);
        });
      },
    );

    settingsTest('V-SET-9: "Manage in iOS Settings" is not shown on Android', (
      tester,
    ) async {
      final h = SettingsV2Harness(accounts: _accounts());
      await withHarness(tester, h, location: _calendars, (h) async {
        expect(find.text('Manage in iOS Settings'), findsNothing);
        expect(find.text('Disconnect Google'), findsOneWidget);
      });
    }, platform: TargetPlatform.android);

    settingsTest(
      'V-SET-16: the Microsoft row shows the official logo asset, the Apple '
      'row no Apple logo, and the assets exist',
      (tester) async {
        final h = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, h, location: _calendars, (h) async {
          const asset = 'assets/branding/logos/microsoft_logo.png';
          final logos = find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName == asset,
          );
          expect(logos, findsOneWidget);
          // It sits in the Microsoft source row.
          final microsoftRow = find.ancestor(
            of: find.text('Microsoft'),
            matching: find.byType(AppRadioRow),
          );
          expect(
            find.descendant(of: microsoftRow, matching: logos),
            findsOneWidget,
          );
          // Apple: no image at all (no Apple logo is allowed).
          final appleRow = find.ancestor(
            of: find.text('Apple'),
            matching: find.byType(AppRadioRow),
          );
          expect(
            find.descendant(of: appleRow, matching: find.byType(Image)),
            findsNothing,
          );
        });

        for (final path in const [
          'assets/branding/logos/microsoft_logo.png',
          'assets/branding/logos/2.0x/microsoft_logo.png',
          'assets/branding/logos/3.0x/microsoft_logo.png',
          'assets/branding/logos/microsoft_logo.svg',
        ]) {
          expect(File(path).existsSync(), isTrue, reason: path);
        }
        // No Apple glyph exists in the icon set the rows draw from.
        final icons = File('lib/theme/app_icons.dart').readAsStringSync();
        expect(
          RegExp('apple', caseSensitive: false).hasMatch(icons),
          isFalse,
          reason: 'an Apple logo is not allowed (logos/README.md)',
        );
      },
    );

    settingsTest(
      'V-SET-10: "Default for new events" offers only checked, writable '
      'calendars and writes defaultCalendarIds',
      (tester) async {
        // Checked: Primary (primary), Family and a read-only holiday calendar
        // (extras); Unchecked writable: none. Add one unchecked writable by
        // removing Family from the extras below.
        final h = SettingsV2Harness(
          settings: _settings(
            choices: {
              ...fxDemoChoices(),
              CalendarSource.google: const CalendarChoice(
                primaryId: 'google_primary',
                extraIds: {'google_holidays'},
              ),
            },
          ),
        );
        await withHarness(tester, h, location: _calendars, (h) async {
          // The default resolves to the first candidate: Primary.
          expect(
            nodesLabelled(tester, 'Default for new events, Primary'),
            hasLength(1),
          );
          await tapText(tester, 'Default for new events');
          expect(find.byType(SheetContainer), findsOneWidget);
          final inSheet = find.descendant(
            of: find.byType(SheetContainer),
            matching: find.byType(AppRadioRow),
          );
          // Primary only: Family is unchecked, the holiday calendar is
          // read-only.
          expect(inSheet, findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(SheetContainer),
              matching: find.text('Holidays in United States'),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: find.byType(SheetContainer),
              matching: find.text('Family'),
            ),
            findsNothing,
          );
          // Dismiss with the barrier: nothing is written.
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
          expect(h.state.defaultCalendarIds, isEmpty);
        });

        final two = SettingsV2Harness(settings: _settings());
        await withHarness(tester, two, location: _calendars, (h) async {
          await tapText(tester, 'Default for new events');
          final inSheet = find.descendant(
            of: find.byType(SheetContainer),
            matching: find.byType(AppRadioRow),
          );
          expect(inSheet, findsNWidgets(2));
          // Pick Family.
          await tester.tap(
            find.descendant(
              of: find.byType(SheetContainer),
              matching: find.text('Family'),
            ),
          );
          await tester.pumpAndSettle();
          expect(h.state.defaultCalendarIds, {
            CalendarSource.google: 'google_family',
          });
          expect(
            lastSaved(h)?.defaultCalendarIds[CalendarSource.google],
            'google_family',
          );
          expect(
            nodesLabelled(tester, 'Default for new events, Family'),
            hasLength(1),
          );
        });
      },
    );

    settingsTest(
      'V-SET-10: with no checked writable calendar the row reads "None" and '
      'is disabled with the note',
      (tester) async {
        final h = SettingsV2Harness(
          settings: _settings(
            choices: {
              ...fxDemoChoices(),
              // Only the read-only calendar is checked.
              CalendarSource.google: const CalendarChoice(
                primaryId: 'google_holidays',
              ),
            },
          ),
        );
        await withHarness(tester, h, location: _calendars, (h) async {
          const note = 'Check a calendar you can edit to choose a default';
          expect(find.text('None'), findsOneWidget);
          expect(find.text(note), findsOneWidget);
          // The disabled row says why (the visible note is also its hint).
          final node = nodeContaining(tester, 'Default for new events, None');
          final data = node.getSemanticsData();
          expect(isEnabledNode(data), isFalse);
          expect(data.hint, note);

          await tapText(tester, 'Default for new events');
          expect(find.byType(SheetContainer), findsNothing);
          expect(h.state.defaultCalendarIds, isEmpty);
        });

        // Nothing checked at all.
        final empty = SettingsV2Harness(
          settings: _settings(
            choices: {
              ...fxDemoChoices(),
              CalendarSource.google: const CalendarChoice(primaryId: ''),
            },
          ),
        );
        await withHarness(tester, empty, location: _calendars, (h) async {
          expect(
            isEnabledNode(
              nodeContaining(
                tester,
                'Default for new events, None',
              ).getSemanticsData(),
            ),
            isFalse,
          );
        });
      },
    );

    settingsTest(
      'V-SET-10: the picker lists checkbox rows with Read-only text and '
      'checking or unchecking updates the visible calendars',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(
          tester,
          h,
          location: '/home/settings/calendars/choose',
          (h) async {
            // Catalog order, one node per calendar with the account.
            final primary = nodeData(tester, 'Primary, alex@fenna.tech');
            final family = nodeData(tester, 'Family, alex@fenna.tech');
            final holidays = nodeData(
              tester,
              'Holidays in United States, Holidays, Read-only',
            );
            expect(isCheckedNode(primary), isTrue);
            expect(isCheckedNode(family), isTrue);
            expect(isCheckedNode(holidays), isFalse);
            expect(find.text('Read-only'), findsOneWidget);
            expect(
              verticalOrder(tester, [
                'Holidays in United States',
                'Family',
                'Primary',
              ]),
              ['Primary', 'Family', 'Holidays in United States'],
            );

            // Check the read-only calendar: it becomes visible (an extra).
            await tapText(tester, 'Holidays in United States');
            expect(
              h.state.choicesBySource[CalendarSource.google],
              const CalendarChoice(
                primaryId: 'google_primary',
                extraIds: {'google_family', 'google_holidays'},
              ),
            );
            // Uncheck the primary: the first checked calendar in catalog order
            // (Family) takes over.
            await tapText(tester, 'Primary');
            expect(
              h.state.choicesBySource[CalendarSource.google],
              const CalendarChoice(
                primaryId: 'google_family',
                extraIds: {'google_holidays'},
              ),
            );
          },
        );
      },
    );

    skippedSettingsTest(
      'V-SET-10: the event editor lists the default calendar first',
      'R7 follow-up: editor wiring owned by R6',
      (tester) async {},
    );

    settingsTest(
      'V-SET-11: the neutral banner shows when the source has no calendars; '
      '"Calendar access is restricted" with "Fix access" opens the recovery '
      'sheet',
      (tester) async {
        // No calendars: neutral banner (S-R26).
        final none = SettingsV2Harness(catalog: const {});
        await withHarness(tester, none, location: _calendars, (h) async {
          expect(find.text("Calendar sync isn't set up yet"), findsOneWidget);
          expect(find.text('Fix access'), findsNothing);
        });

        // Healthy source: no banner.
        final ok = SettingsV2Harness();
        await withHarness(tester, ok, location: _calendars, (h) async {
          expect(find.text("Calendar sync isn't set up yet"), findsNothing);
          expect(find.text('Calendar access is restricted'), findsNothing);
        });

        // Apple restricted: banner, Fix access opens the sheet.
        for (final state in [
          CalendarPermissionState.writeOnly,
          CalendarPermissionState.denied,
        ]) {
          final restricted = SettingsV2Harness(
            settings: _settings(source: CalendarSource.apple),
            permissions: FakePermissionService(calendar: state),
            accounts: _accounts(),
          );
          await withHarness(tester, restricted, location: _calendars, (
            h,
          ) async {
            expect(
              find.text('Calendar access is restricted'),
              findsOneWidget,
              reason: '$state',
            );
            await tapText(tester, 'Fix access');
            expect(find.byType(PermissionRecoverySheet), findsOneWidget);
          });
        }

        // A restricted Apple does not matter while Google is active.
        final google = SettingsV2Harness(
          permissions: FakePermissionService(
            calendar: CalendarPermissionState.denied,
          ),
        );
        await withHarness(tester, google, location: _calendars, (h) async {
          expect(find.text('Calendar access is restricted'), findsNothing);
        });
      },
    );
  });

  // -- Assisted Care page -----------------------------------------------------

  group('Assisted Care page', () {
    const care = '/home/settings/assisted-care';

    settingsTest(
      'V-SET-13: off shows only the master toggle; on shows "Show later '
      'today", "Show navigation pill" (writes showPageBar) and no Simple '
      'display',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: care, (h) async {
          expect(h.state.assistedCareEnabled, isFalse);
          expect(find.text('Assisted Care'), findsNWidgets(2)); // title + row
          expect(find.text('Show later today'), findsNothing);
          expect(find.text('Show navigation pill'), findsNothing);
          expect(find.text('Assisted group'), findsNothing);
          expect(find.text('Simple display'), findsNothing);

          await tapText(tester, 'Assisted Care', index: 1);
          expect(h.state.assistedCareEnabled, isTrue);
          expect(find.text('Show later today'), findsOneWidget);
          expect(find.text('Show navigation pill'), findsOneWidget);
          expect(find.text('Simple display'), findsNothing);
          // Dependent rows follow the toggle in order.
          expect(
            verticalOrder(tester, [
              'Show navigation pill',
              'Show later today',
              'Assisted Care',
            ]),
            ['Assisted Care', 'Show later today', 'Show navigation pill'],
          );

          // "Show later today": on by default.
          expect(h.state.showLaterToday, isTrue);
          await tapText(tester, 'Show later today');
          expect(h.state.showLaterToday, isFalse);

          // "Show navigation pill": off by default (V-NAV-23), writes the
          // unchanged `showPageBar` setting.
          expect(h.state.showPageBar, isFalse);
          await tapText(tester, 'Show navigation pill');
          expect(h.state.showPageBar, isTrue);
          expect(lastSaved(h)?.showPageBar, isTrue);

          // Off hides the dependent rows again.
          await tapText(tester, 'Assisted Care', index: 1);
          expect(h.state.assistedCareEnabled, isFalse);
          expect(find.text('Show later today'), findsNothing);
          expect(find.text('Show navigation pill'), findsNothing);
        });
      },
    );

    settingsTest(
      'V-SET-13: the "Assisted group" row is hidden with no groups; with '
      'groups its action sheet lists None first and writes assistedGroupId',
      (tester) async {
        final none = SettingsV2Harness(settings: _settings(assistedCare: true));
        await withHarness(tester, none, location: care, (h) async {
          expect(find.text('Show later today'), findsOneWidget);
          expect(find.text('Assisted group'), findsNothing);
        });

        final h = SettingsV2Harness(settings: _settings(assistedCare: true));
        await h.addGroup('Zeta');
        await h.addGroup('Alpha');
        await withHarness(tester, h, location: care, (h) async {
          expect(find.text('Assisted group'), findsOneWidget);
          expect(find.text('None'), findsOneWidget);
          await tapText(tester, 'Assisted group');
          // Sheet: None first, then the groups by name.
          expect(verticalOrder(tester, ['Alpha', 'None', 'Zeta']), [
            'None',
            'Alpha',
            'Zeta',
          ]);
          await tester.tap(find.text('Alpha').last);
          await tester.pumpAndSettle();
          expect(h.state.assistedGroupId, isNotNull);
          expect(find.text('Alpha'), findsOneWidget); // row value
          expect(lastSaved(h)?.assistedGroupId, h.state.assistedGroupId);

          await tapText(tester, 'Assisted group');
          await tapText(tester, 'None');
          expect(h.state.assistedGroupId, isNull);
        });
      },
    );
    // Regression (R7-5 e): the options used hard-coded weights on a Material
    // text theme style instead of a type token.
    settingsTest(
      'V-SET-13: the "Assisted group" sheet options use the button-label '
      'type token; the selected one has the check',
      (tester) async {
        final h = SettingsV2Harness(settings: _settings(assistedCare: true));
        await h.addGroup('Alpha');
        await withHarness(tester, h, location: care, (h) async {
          await tapText(tester, 'Assisted group');
          for (final label in ['None', 'Alpha']) {
            final text = tester.widget<Text>(find.text(label).last);
            expect(text.style?.fontSize, AppTextStyles.buttonLabel.fontSize);
            expect(
              text.style?.fontWeight,
              AppTextStyles.buttonLabel.fontWeight,
              reason: label,
            );
          }
          expect(find.byIcon(AppIcons.check.regular), findsOneWidget);
        });
      },
    );
  });

  // -- Appearance page --------------------------------------------------------

  group('Appearance page', () {
    const appearance = '/home/settings/appearance';

    settingsTest(
      'V-SET-14: tapping a theme card writes colorScheme and re-themes the '
      'whole app; each card previews its own scheme; the selected card has '
      'the selected stroke and a check',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: appearance, (h) async {
          // 2 x 2 grid in the order Earth, Forest, Coast, Dusk.
          final rects = [
            for (final name in ['Earth', 'Forest', 'Coast', 'Dusk'])
              tester.getRect(find.widgetWithText(ThemeCard, name)),
          ];
          expect(rects[0].top, rects[1].top);
          expect(rects[2].top, rects[3].top);
          expect(rects[2].top, greaterThan(rects[0].bottom - 1));
          expect(rects[1].left, greaterThan(rects[0].left));
          expect(rects[3].left, greaterThan(rects[2].left));

          // Each card previews its own colors, whatever theme is active.
          for (final (name, scheme) in [
            ('Earth', AppColorScheme.earth),
            ('Forest', AppColorScheme.forest),
            ('Coast', AppColorScheme.coast),
            ('Dusk', AppColorScheme.dusk),
          ]) {
            final preview = AppPalette.of(scheme, Brightness.light);
            expect(
              find.descendant(
                of: find.widgetWithText(ThemeCard, name),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is DecoratedBox &&
                      w.decoration is BoxDecoration &&
                      (w.decoration as BoxDecoration).color ==
                          preview.primaryFill,
                ),
              ),
              findsWidgets,
              reason: name,
            );
          }

          // Selected: stroke and check icon only on Earth.
          double strokeOf(String name) {
            final box = tester.widget<DecoratedBox>(
              find
                  .descendant(
                    of: find.widgetWithText(ThemeCard, name),
                    matching: find.byWidgetPredicate(
                      (w) =>
                          w is DecoratedBox &&
                          w.decoration is BoxDecoration &&
                          (w.decoration as BoxDecoration).border != null,
                    ),
                  )
                  .first,
            );
            return ((box.decoration as BoxDecoration).border! as Border)
                .top
                .width;
          }

          expect(strokeOf('Earth'), AppStroke.selected);
          expect(strokeOf('Forest'), AppStroke.hairline);
          expect(isSelectedNode(nodeData(tester, 'Earth, Default')), isTrue);
          expect(isSelectedNode(nodeData(tester, 'Forest')), isFalse);

          // Tap Forest: persisted and selected (the re-theme itself is
          // checked against the real app in the next test).
          await tester.tap(find.widgetWithText(ThemeCard, 'Forest'));
          await tester.pumpAndSettle();
          expect(h.state.colorScheme, AppColorScheme.forest);
          expect(lastSaved(h)?.colorScheme, AppColorScheme.forest);
          expect(isSelectedNode(nodeData(tester, 'Forest')), isTrue);
          expect(isSelectedNode(nodeData(tester, 'Earth, Default')), isFalse);
          expect(strokeOf('Forest'), AppStroke.selected);
          expect(strokeOf('Earth'), AppStroke.hairline);
        });
      },
    );

    shellTest(
      'V-SET-14: tapping a card re-themes the whole app (the real shell and '
      'router) and persists the scheme',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        h.router.go('/home/settings/appearance');
        await tester.pumpAndSettle();

        Color primary() =>
            Theme.of(tester.element(find.byType(AppearancePage)))
                .extension<AppPalette>()!
                .primary;
        expect(
          primary(),
          AppPalette.of(AppColorScheme.earth, Brightness.light).primary,
        );

        await tester.tap(find.widgetWithText(ThemeCard, 'Forest'));
        await tester.pumpAndSettle();
        expect(
          h.container.read(settingsNotifierProvider).colorScheme,
          AppColorScheme.forest,
        );
        expect(
          primary(),
          AppPalette.of(AppColorScheme.forest, Brightness.light).primary,
        );
        // Every route sees it, not only the page that was tapped.
        h.router.go('/home');
        await tester.pumpAndSettle();
        expect(
          Theme.of(tester.element(find.byType(Scaffold).first))
              .extension<AppPalette>()!
              .primary,
          AppPalette.of(AppColorScheme.forest, Brightness.light).primary,
        );
      },
    );

    // Regression (R7-4): `MaterialApp.router` had no `themeAnimationDuration`,
    // so a scheme change faded over the 200 ms default.
    shellTest(
      'V-SET-14: the re-theme is immediate, with no color animation (V-GLB-2)',
      _reThemesAtOnce,
    );

    settingsTest(
      'V-SET-14: the Light / Dark / System segmented writes themePreference '
      'and the "24-hour time" toggle writes use24HourTime',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: appearance, (h) async {
          expect(find.text('MODE'), findsOneWidget);
          final xs = [
            for (final l in ['Light', 'Dark', 'System'])
              tester.getTopLeft(find.text(l)).dx,
          ];
          expect(xs, [...xs]..sort());

          expect(h.state.themePreference, AppThemePreference.system);
          await tapText(tester, 'Dark');
          expect(h.state.themePreference, AppThemePreference.dark);
          expect(lastSaved(h)?.themePreference, AppThemePreference.dark);
          expect(
            Theme.of(tester.element(find.byType(ThemeCard).first)).brightness,
            Brightness.dark,
          );
          await tapText(tester, 'Light');
          expect(h.state.themePreference, AppThemePreference.light);
          expect(
            Theme.of(tester.element(find.byType(ThemeCard).first)).brightness,
            Brightness.light,
          );

          expect(h.state.use24HourTime, isFalse);
          await tapText(tester, '24-hour time');
          expect(h.state.use24HourTime, isTrue);
          expect(lastSaved(h)?.use24HourTime, isTrue);
        });
      },
    );

    settingsTest(
      'V-SET-21: Appearance has "Always show navigation" (off by default) '
      'that writes alwaysShowNavigation, and no "Show navigation pill" row',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: appearance, (h) async {
          const subtitle =
              'Keeps the navigation pill and message actions on screen';
          expect(find.text('Always show navigation'), findsOneWidget);
          expect(find.text(subtitle), findsOneWidget);
          expect(find.text('Show navigation pill'), findsNothing);

          // One node: title and subtitle together, off.
          final node = nodeContaining(tester, 'Always show navigation');
          final data = node.getSemanticsData();
          expect(data.label, contains(subtitle));
          expect(isToggledNode(data), isFalse);

          expect(h.state.alwaysShowNavigation, isFalse);
          await tapText(tester, 'Always show navigation');
          expect(h.state.alwaysShowNavigation, isTrue);
          expect(lastSaved(h)?.alwaysShowNavigation, isTrue);
          expect(
            isToggledNode(
              nodeContaining(
                tester,
                'Always show navigation',
              ).getSemanticsData(),
            ),
            isTrue,
          );
        });
      },
    );
  });

  // -- About & support --------------------------------------------------------

  group('About & support', () {
    const about = '/home/settings/about';

    settingsTest(
      'V-SET-15: Privacy opens exactly the privacy URL externally; the '
      'version is a static row "Version <x.y.z> (<build>)"; Replay '
      'onboarding starts onboarding in memory only',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: about, (h) async {
          // Privacy.
          expect(find.text('Privacy'), findsOneWidget);
          expect(h.launcher.opened, isEmpty);
          await tapText(tester, 'Privacy');
          expect(h.launcher.opened, [
            Uri.parse('https://www.fenna.tech/apps/navigate/privacy'),
          ]);

          // Version: static text, not a button, no tap.
          expect(find.text('Version 1.2.3 (45)'), findsOneWidget);
          final version = nodeData(tester, 'Version 1.2.3, build 45');
          expect(isButtonNode(version), isFalse);
          expect(hasTap(version), isFalse);

          // Replay onboarding: hasOnboarded false in memory, never stored as
          // false (S-R5).
          expect(h.state.hasOnboarded, isTrue);
          await tapText(tester, 'Replay onboarding');
          expect(h.state.hasOnboarded, isFalse);
          expect(h.repository.stored?.hasOnboarded, isTrue);
        });
      },
    );

    settingsTest(
      'V-SET-15: debug rows (permission recovery preview) show only for the '
      'dev and demo flavors',
      (tester) async {
        for (final flavor in AppFlavor.values) {
          final h = SettingsV2Harness(
            overrides: [appFlavorProvider.overrideWithValue(flavor)],
          );
          await withHarness(tester, h, location: about, (h) async {
            final showsDebug = flavor != AppFlavor.prod;
            expect(
              find.text('Permission recovery preview'),
              showsDebug ? findsOneWidget : findsNothing,
              reason: '$flavor',
            );
            expect(
              find.text('DEBUG'),
              showsDebug ? findsOneWidget : findsNothing,
              reason: '$flavor',
            );
            if (showsDebug) {
              await tapText(tester, 'Permission recovery preview');
              expect(find.byType(PermissionRecoverySheet), findsOneWidget);
            }
          });
        }
      },
    );
  });

  // -- Cross-cutting ----------------------------------------------------------

  group('Cross-cutting', () {
    settingsTest(
      'V-SET-17: switch rows are one semantics node with title and subtitle, '
      'and the whole row toggles',
      (tester) async {
        // Navigation: Announce destination (with subtitle).
        final nav = SettingsV2Harness();
        await withHarness(tester, nav, location: '/home/settings/navigation', (
          h,
        ) async {
          final node = nodeContaining(tester, 'Announce destination');
          final data = node.getSemanticsData();
          expect(
            data.label,
            contains("Say where you're going before Maps opens"),
          );
          expect(isToggledNode(data), isFalse);
          expect(node.childrenCount, 0, reason: 'switch is not a child node');

          // The title area toggles; so does a tap on the switch itself.
          await tester.tap(find.text('Announce destination'));
          await tester.pumpAndSettle();
          expect(h.state.announceDestination, isTrue);
          final announceSwitch = find.descendant(
            of: find.widgetWithText(SettingsToggleRow, 'Announce destination'),
            matching: find.byType(AppSwitch),
          );
          await tester.tap(announceSwitch);
          await tester.pumpAndSettle();
          expect(h.state.announceDestination, isFalse);
          await tester.tapAt(
            tester.getTopRight(announceSwitch) + const Offset(0, 2),
          );
          await tester.pumpAndSettle();
          expect(h.state.announceDestination, isTrue);
          expect(
            isToggledNode(
              nodeContaining(tester, 'Announce destination').getSemanticsData(),
            ),
            isTrue,
          );
        });

        // Reminders and Assisted Care toggles, title only.
        final rem = SettingsV2Harness(settings: _settings(assistedCare: true));
        await withHarness(tester, rem, location: '/home/settings/reminders', (
          h,
        ) async {
          final data = nodeData(tester, 'Leave-by alerts');
          expect(isToggledNode(data), isTrue);
          expect(hasTap(data), isTrue);
        });
        final care = SettingsV2Harness(settings: _settings(assistedCare: true));
        await withHarness(
          tester,
          care,
          location: '/home/settings/assisted-care',
          (h) async {
            for (final title in ['Show later today', 'Show navigation pill']) {
              expect(
                semanticsNodesLabelled(tester, title),
                hasLength(1),
                reason: title,
              );
            }
            expect(isToggledNode(nodeData(tester, 'Show later today')), isTrue);
          },
        );
      },
    );

    settingsTest(
      'V-SET-18: a UI change writes once through the repository and an '
      'unchanged value does not write',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: '/home/settings/navigation', (
          h,
        ) async {
          expect(h.repository.saved, isEmpty);
          // Driving is already selected: no write.
          await tapText(tester, 'Drive');
          expect(h.repository.saved, isEmpty);
          await tapText(tester, 'Transit');
          expect(h.repository.saved, hasLength(1));
          expect(
            h.repository.saved.single.defaultTravelMode,
            TravelMode.transit,
          );
          await tapText(tester, 'Transit');
          expect(h.repository.saved, hasLength(1));
        });
      },
    );

    settingsTest(
      'V-SET-19: the permission recovery sheet shows the warning card, three '
      'steps and "Open iOS Settings"',
      (tester) async {
        for (final flavor in AppFlavor.values) {
          final h = SettingsV2Harness(
            settings: _settings(source: CalendarSource.apple),
            permissions: FakePermissionService(
              calendar: CalendarPermissionState.writeOnly,
            ),
            accounts: _accounts(),
            overrides: [appFlavorProvider.overrideWithValue(flavor)],
          );
          await withHarness(tester, h, location: _calendars, (h) async {
            await tapText(tester, 'Fix access');
            expect(find.byType(PermissionRecoverySheet), findsOneWidget);
            expect(find.text('Allow full calendar access'), findsOneWidget);
            expect(find.text('1. Open iOS Settings'), findsOneWidget);
            expect(
              find.text('2. Tap NavigateMyDay > Calendars'),
              findsOneWidget,
            );
            expect(find.text('3. Select Full Access'), findsOneWidget);
            // `AppButton` lays out its label twice (normal and loading), so
            // match the sheet's button, not the text.
            Finder sheetButton(String label) => find.descendant(
              of: find.byType(PermissionRecoverySheet),
              matching: find.byWidgetPredicate(
                (w) => w is AppButton && w.label == label,
              ),
            );
            expect(sheetButton('Open iOS Settings'), findsOneWidget);
            // The preview grant is for dev and demo only.
            expect(
              sheetButton('Grant Full Access (Preview)'),
              flavor == AppFlavor.prod ? findsNothing : findsOneWidget,
              reason: '$flavor',
            );
          });
        }
      },
    );

    settingsTest(
      'V-SET-19: the permission recovery sheet is restyled as SheetContainer',
      _recoverySheetIsSheetContainer,
    );

    settingsTest(
      'V-SET-20: at 2.0 text on 320 dp the 4-segment control is a vertical '
      'radio list, theme cards are one column and the chips wrap',
      (tester) async {
        // Navigation: Drive, Transit, Walk, Bike as radio rows.
        final nav = SettingsV2Harness();
        await withHarness(
          tester,
          nav,
          location: '/home/settings/navigation',
          size: kSmallPhone,
          textScale: 2.0,
          (h) async {
            expect(find.byType(AppRadioRow), findsAtLeastNWidgets(4));
            final drive = tester.getRect(find.text('Drive'));
            final transit = tester.getRect(find.text('Transit'));
            expect(transit.top, greaterThan(drive.bottom - 1));
            expect(transit.left, drive.left, reason: 'stacked, not a row');
            expect(tester.takeException(), isNull);
          },
        );

        // At 1.0 on a wide surface it stays a track (no radio rows for it).
        final wide = SettingsV2Harness();
        await withHarness(tester, wide, location: '/home/settings/navigation', (
          h,
        ) async {
          expect(
            tester.getTopLeft(find.text('Transit')).dy,
            tester.getTopLeft(find.text('Drive')).dy,
          );
        });

        // Appearance: one column from 1.3 up.
        for (final (size, scale) in [(kWide, 1.3), (kSmallPhone, 2.0)]) {
          final appearance = SettingsV2Harness();
          await withHarness(
            tester,
            appearance,
            location: '/home/settings/appearance',
            size: size,
            textScale: scale,
            (h) async {
              final earth = tester.getRect(
                find.widgetWithText(ThemeCard, 'Earth'),
              );
              final forest = tester.getRect(
                find.widgetWithText(ThemeCard, 'Forest'),
              );
              expect(forest.top, greaterThanOrEqualTo(earth.bottom));
              expect(forest.left, earth.left, reason: 'x$scale');
              expect(tester.takeException(), isNull);
            },
          );
        }

        // Reminders: the chips wrap onto a second line.
        final reminders = SettingsV2Harness();
        await withHarness(
          tester,
          reminders,
          location: '/home/settings/reminders',
          size: kSmallPhone,
          textScale: 2.0,
          (h) async {
            final tops = {
              for (var i = 0; i < 5; i++)
                tester.getTopLeft(find.byType(AppChip).at(i)).dy,
            };
            expect(tops.length, greaterThanOrEqualTo(2));
            expect(tester.takeException(), isNull);
          },
        );
      },
    );
  });
}

/// Body of the V-SET-19 "restyled as SheetContainer" test.
Future<void> _recoverySheetIsSheetContainer(WidgetTester tester) async {
  final h = SettingsV2Harness(
    settings: _settings(source: CalendarSource.apple),
    permissions: FakePermissionService(
      calendar: CalendarPermissionState.writeOnly,
    ),
    accounts: _accounts(),
  );
  await withHarness(tester, h, location: _calendars, (h) async {
    await tapText(tester, 'Fix access');
    expect(
      find.descendant(
        of: find.byType(PermissionRecoverySheet),
        matching: find.byType(SheetContainer),
      ),
      findsOneWidget,
    );
  });
}
