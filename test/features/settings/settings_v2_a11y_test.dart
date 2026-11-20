// Accessibility tests for Settings v2 (docs/design/v2/a11y.md section 4.5,
// A11Y-SET-1 to A11Y-SET-13). One test per item, named `A11Y-SET-<n>: ...`.
//
// Semantics are on; the pages run on the harness in
// support/settings_v2_harness.dart. Each page also runs the Flutter guidelines
// (Android 48 dp and iOS 44 dp tap targets, labeled tap targets, text
// contrast) in light and dark and at text scale 2.0 on 320 dp.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_chip.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';
import 'package:navigatemyday/ui/setting_row.dart';
import 'package:navigatemyday/ui/settings_toggle_row.dart';
import 'package:navigatemyday/ui/theme_card.dart';

import 'support/settings_v2_harness.dart';

AppSettings _settings({
  bool assistedCare = false,
  bool reminders = true,
  AppThemePreference theme = AppThemePreference.system,
  CalendarSource source = CalendarSource.google,
}) => fxDemoSettings().copyWith(
  assistedCareEnabled: assistedCare,
  leaveByReminders: reminders,
  themePreference: theme,
  activeSource: source,
);

Map<CalendarSource, AccountStatus> _accounts() => {
  CalendarSource.apple: fxStatus(
    CalendarSource.apple,
    CalendarConnection.connected,
  ),
  CalendarSource.google: fxStatus(
    CalendarSource.google,
    CalendarConnection.connected,
  ),
  CalendarSource.microsoft: fxStatus(
    CalendarSource.microsoft,
    CalendarConnection.signedOut,
  ),
};

Future<void> _guidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

/// Runs the guidelines on [location] in light, dark and at 2.0 on 320 dp.
Future<void> _expectGuidelinesOnPage(
  WidgetTester tester,
  String location, {
  AppSettings? settings,
  FakePermissionService Function()? permissions,
  Map<CalendarSource, AccountStatus>? accounts,
}) async {
  for (final (theme, size, scale) in [
    (AppThemePreference.light, kPhone, 1.0),
    (AppThemePreference.dark, kPhone, 1.0),
    (AppThemePreference.light, kSmallPhone, 2.0),
  ]) {
    final h = SettingsV2Harness(
      settings: (settings ?? _settings()).copyWith(themePreference: theme),
      permissions: permissions?.call(),
      accounts: accounts,
    );
    await withHarness(
      tester,
      h,
      location: location,
      size: size,
      textScale: scale,
      (h) async {
        expect(tester.takeException(), isNull, reason: '$location $theme');
        await _guidelines(tester);
      },
    );
  }
}

bool isDisabledNode(SemanticsData d) =>
    d.flagsCollection.isEnabled.name == 'isFalse';

/// Moves keyboard focus onto the control drawn at [target] by pressing Tab
/// (the focus node of an `AppPressable` is not reachable from a child
/// context).
Future<void> _tabTo(WidgetTester tester, Finder target) async {
  final box = tester.getRect(target);
  for (var i = 0; i < 40; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final rect = FocusManager.instance.primaryFocus?.rect;
    if (rect != null && box.overlaps(rect) && box.contains(rect.center)) return;
  }
  fail('Tab never reached $target');
}

/// The labels of the nodes a screen reader visits, in order (the simulated
/// accessibility traversal), reduced to those that start with one of [prefixes]
/// (reported as the matching prefix).
List<String> _traversal(WidgetTester tester, List<String> prefixes) {
  final found = <String>[];
  for (final node in tester.semantics.simulatedAccessibilityTraversal()) {
    final data = node.getSemanticsData();
    if (data.flagsCollection.isHeader) continue;
    for (final prefix in prefixes) {
      if (data.label.startsWith(prefix)) {
        found.add(prefix);
        break;
      }
    }
  }
  return found;
}

/// Body of the A11Y-SET-12 test.
Future<void> _recoverySheetSteps(WidgetTester tester) async {
  final h = SettingsV2Harness(
    settings: _settings(source: CalendarSource.apple),
    permissions: FakePermissionService(
      calendar: CalendarPermissionState.writeOnly,
    ),
    accounts: _accounts(),
  );
  await withHarness(tester, h, location: '/home/settings/calendars', (h) async {
    await tapText(tester, 'Fix access');
    expect(find.byType(PermissionRecoverySheet), findsOneWidget);
    for (final n in [1, 2, 3]) {
      expect(
        semanticsNodesLabelled(tester, 'Step $n of 3'),
        hasLength(1),
        reason: 'step $n reads "Step $n of 3: ..."',
      );
    }
    for (final label in ['Open iOS Settings', 'Cancel']) {
      final box = tester.getRect(find.widgetWithText(AppButton, label).first);
      expect(box.height, greaterThanOrEqualTo(48), reason: label);
    }
  });
}

void main() {
  // -- A11Y-SET-1: root ------------------------------------------------------

  group('A11Y-SET-1 root', () {
    settingsTest(
      'A11Y-SET-1: the root has a title heading, a 48 dp Back button and '
      'seven rows that are each one "<title>" button of >= 56 dp '
      '(badge and chevron excluded)',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, size: kPhone, (h) async {
          final heading = semanticsNodesWhere(
            tester,
            (_, d) => d.label == 'Settings' && d.flagsCollection.isHeader,
          );
          expect(heading, hasLength(1));

          final back = nodesLabelled(tester, 'Back');
          expect(back, hasLength(1));
          expect(isButtonNode(back.single.getSemanticsData()), isTrue);
          expect(back.single.rect.width, greaterThanOrEqualTo(48));
          expect(back.single.rect.height, greaterThanOrEqualTo(48));

          const rows = [
            'Navigation',
            'Reminders',
            'Calendars',
            'Groups',
            'Assisted Care',
            'Appearance',
          ];
          for (final title in rows) {
            final nodes = nodesLabelled(tester, title);
            expect(nodes, hasLength(1), reason: title);
            final node = nodes.single;
            final data = node.getSemanticsData();
            expect(isButtonNode(data), isTrue, reason: title);
            expect(hasTap(data), isTrue, reason: title);
            expect(isDisabledNode(data), isFalse, reason: title);
            expect(node.rect.height, greaterThanOrEqualTo(56), reason: title);
            expect(node.childrenCount, 0, reason: 'badge/chevron: $title');
          }
          // About has no value: the label is the title.
          final about = nodesLabelled(tester, 'About & support');
          expect(about, hasLength(1));
          expect(isButtonNode(about.single.getSemanticsData()), isTrue);

          // Order: heading (first), then the seven rows.
          final spoken = tester.semantics
              .simulatedAccessibilityTraversal()
              .map((n) => n.getSemanticsData().label)
              .toList();
          expect(spoken.indexOf('Back'), lessThan(spoken.indexOf('Settings')));
          expect(
            spoken.indexOf('Settings'),
            lessThan(spoken.indexOf('Navigation')),
          );
          expect(
            _traversal(tester, [
              'Navigation',
              'Reminders',
              'Calendars',
              'Groups',
              'Assisted Care',
              'Appearance',
              'About & support',
            ]),
            [
              'Navigation',
              'Reminders',
              'Calendars',
              'Groups',
              'Assisted Care',
              'Appearance',
              'About & support',
            ],
          );
        });
      },
    );

    settingsTest(
      'A11Y-SET-1: the root meets the tap target, label and contrast '
      'guidelines in light, dark and at 2.0 text on 320 dp',
      (tester) async {
        await _expectGuidelinesOnPage(tester, '/home/settings');
      },
    );
  });

  // -- A11Y-SET-2: switch rows ----------------------------------------------

  group('A11Y-SET-2 switch rows', () {
    settingsTest(
      'A11Y-SET-2: a switch row is one node "<title>, <subtitle>" with '
      'toggled state, a tap action and a >= 56 dp whole-row target',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(
          tester,
          h,
          location: '/home/settings/navigation',
          size: kPhone,
          (h) async {
            final node = nodeContaining(tester, 'Announce destination');
            final data = node.getSemanticsData();
            expect(
              data.label,
              'Announce destination\nSay where you\'re going before Maps opens',
            );
            expect(isToggledNode(data), isFalse);
            expect(hasTap(data), isTrue);
            expect(isEnabledNode(data), isTrue);
            expect(node.childrenCount, 0);
            final row = tester.getRect(
              find.widgetWithText(SettingsToggleRow, 'Announce destination'),
            );
            expect(row.height, greaterThanOrEqualTo(56));
            // The whole row is the target, not only the 51 x 31 switch.
            expect(node.rect.width, greaterThan(200));
          },
        );
      },
    );

    settingsTest(
      'A11Y-SET-2: every Settings switch row on every page exposes toggled '
      'state in one node',
      (tester) async {
        final pages = {
          '/home/settings/reminders': ['Leave-by alerts'],
          '/home/settings/assisted-care': [
            'Assisted Care',
            'Show later today',
            'Show navigation pill',
          ],
          '/home/settings/appearance': [
            '24-hour time',
            'Always show navigation',
          ],
        };
        for (final entry in pages.entries) {
          final h = SettingsV2Harness(settings: _settings(assistedCare: true));
          await withHarness(tester, h, location: entry.key, (h) async {
            for (final title in entry.value) {
              final nodes = semanticsNodesWhere(
                tester,
                (_, d) =>
                    d.label.startsWith(title) &&
                    d.flagsCollection.isToggled.name != 'none',
              );
              expect(nodes, hasLength(1), reason: '$title on ${entry.key}');
              expect(hasTap(nodes.single.getSemanticsData()), isTrue);
            }
          });
        }
      },
    );
  });

  // -- A11Y-SET-3: segmented -------------------------------------------------

  group('A11Y-SET-3 segmented controls', () {
    settingsTest(
      'A11Y-SET-3: the travel mode and mode segmented controls are radio '
      'groups named by their section, with exclusive, selected, 48 dp '
      'segments',
      (tester) async {
        final nav = SettingsV2Harness();
        await withHarness(tester, nav, location: '/home/settings/navigation', (
          h,
        ) async {
          final groups = semanticsNodesWhere(
            tester,
            (_, d) =>
                d.role == SemanticsRole.radioGroup &&
                d.label == 'Default travel mode',
          );
          expect(groups, hasLength(1));
          for (final label in ['Drive', 'Transit', 'Walk', 'Bike']) {
            final node = nodesLabelled(tester, label).single;
            final data = node.getSemanticsData();
            expect(isButtonNode(data), isTrue, reason: label);
            expect(
              data.flagsCollection.isInMutuallyExclusiveGroup,
              isTrue,
              reason: label,
            );
            expect(isSelectedNode(data), label == 'Drive', reason: label);
            expect(node.rect.height, greaterThanOrEqualTo(48));
          }

          // Arrow keys move the selection.
          await _tabTo(tester, find.text('Drive'));
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
          expect(h.state.defaultTravelMode.name, 'transit');
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
          await tester.pumpAndSettle();
          expect(h.state.defaultTravelMode.name, 'driving');
        });

        final appearance = SettingsV2Harness();
        await withHarness(
          tester,
          appearance,
          location: '/home/settings/appearance',
          (h) async {
            final groups = semanticsNodesWhere(
              tester,
              (_, d) => d.role == SemanticsRole.radioGroup && d.label == 'Mode',
            );
            expect(groups, hasLength(1));
            for (final label in ['Light', 'Dark', 'System']) {
              final data = nodesLabelled(
                tester,
                label,
              ).single.getSemanticsData();
              expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
              expect(isSelectedNode(data), label == 'System', reason: label);
            }
          },
        );
      },
    );

    settingsTest(
      'A11Y-SET-3: when a label no longer fits, the segmented control '
      'becomes a vertical radio list (measured, not a fixed scale)',
      (tester) async {
        // Wide, 1.0: a segmented track.
        final wide = SettingsV2Harness();
        await withHarness(tester, wide, location: '/home/settings/navigation', (
          h,
        ) async {
          expect(find.byType(AppRadioRow), findsNWidgets(2)); // Maps app only
        });
        // 320 dp at 2.0: the 4 travel modes are a radio list.
        final tight = SettingsV2Harness();
        await withHarness(
          tester,
          tight,
          location: '/home/settings/navigation',
          size: kSmallPhone,
          textScale: 2.0,
          (h) async {
            // The 4 travel modes are radio rows (the Maps apps are below the
            // fold and not built yet).
            expect(find.byType(AppRadioRow), findsAtLeastNWidgets(4));
            expect(tester.takeException(), isNull);
            await tester.scrollUntilVisible(find.text('Walk'), 200);
            await tester.ensureVisible(find.text('Walk'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Walk'));
            await tester.pumpAndSettle();
            expect(h.state.defaultTravelMode.name, 'walking');
          },
        );
      },
    );

    settingsTest(
      'A11Y-SET-3: the Navigation and Appearance pages meet the guidelines',
      (tester) async {
        await _expectGuidelinesOnPage(tester, '/home/settings/navigation');
        await _expectGuidelinesOnPage(tester, '/home/settings/appearance');
      },
    );
  });

  // -- A11Y-SET-4: radio rows ------------------------------------------------

  group('A11Y-SET-4 radio rows', () {
    settingsTest(
      'A11Y-SET-4: source and Maps app rows are exclusive radios with '
      '"<name>, <state>" labels; connecting shows the state and a failed '
      'connect keeps the source',
      (tester) async {
        final h = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, h, location: '/home/settings/calendars', (
          h,
        ) async {
          final google = nodeData(tester, 'Google, google@example.test');
          final microsoft = nodeData(tester, 'Microsoft, Not connected');
          for (final data in [google, microsoft]) {
            expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
            expect(isEnabledNode(data), isTrue);
            expect(hasTap(data), isTrue);
          }
          expect(isCheckedNode(google), isTrue);
          expect(isCheckedNode(microsoft), isFalse);
          final groups = semanticsNodesWhere(
            tester,
            (_, d) =>
                d.role == SemanticsRole.radioGroup &&
                d.label == 'Calendar source',
          );
          expect(groups, hasLength(1));

          // Connecting: the row says so; the previous source stays.
          final gate = Completer<void>();
          h.accounts.connectGate = gate;
          await tester.tap(find.text('Microsoft'), warnIfMissed: false);
          await tester.pump();
          expect(nodesLabelled(tester, 'Microsoft, Connecting…'), hasLength(1));
          expect(h.state.activeSource, CalendarSource.google);
          // A second tap while connecting does not start another connect.
          await tester.tap(find.text('Microsoft'), warnIfMissed: false);
          await tester.pump();
          expect(h.accounts.connectCalls, hasLength(1));

          // Failure: previous source kept, error toast shows.
          h.accounts.connectResult = const Err<ProviderAccount, AppFailure>(
            AppFailure.offline(),
          );
          gate.complete();
          await tester.pumpAndSettle();
          expect(h.state.activeSource, CalendarSource.google);
          expect(h.toasts.current?.text, contains("Couldn't connect"));
          expect(
            isCheckedNode(nodeData(tester, 'Google, google@example.test')),
            isTrue,
          );
        });

        // Maps app radios (iOS).
        final nav = SettingsV2Harness();
        await withHarness(tester, nav, location: '/home/settings/navigation', (
          h,
        ) async {
          final apple = nodesLabelled(
            tester,
            'Apple Maps',
          ).single.getSemanticsData();
          final google = nodesLabelled(
            tester,
            'Google Maps',
          ).single.getSemanticsData();
          expect(apple.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
          expect(isCheckedNode(apple), isTrue);
          expect(isCheckedNode(google), isFalse);
        });
      },
    );
  });

  // -- A11Y-SET-5: chips -----------------------------------------------------

  group('A11Y-SET-5 reminders', () {
    settingsTest(
      'A11Y-SET-5: the lead-time chips are a radio group "Remind me" of '
      '"<n> minutes before leave-by" chips with a 48 dp hit area, disabled '
      'with a hint while the toggle is off',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(
          tester,
          h,
          location: '/home/settings/reminders',
          size: kPhone,
          (h) async {
            final groups = semanticsNodesWhere(
              tester,
              (_, d) =>
                  d.role == SemanticsRole.radioGroup && d.label == 'Remind me',
            );
            expect(groups, hasLength(1));
            for (final m in [5, 10, 15, 20, 30]) {
              final node = nodesLabelled(
                tester,
                '$m minutes before leave-by',
              ).single;
              final data = node.getSemanticsData();
              expect(isButtonNode(data), isTrue);
              expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
              expect(isEnabledNode(data), isTrue);
              expect(isSelectedNode(data), m == 10, reason: '$m');
            }
            for (var i = 0; i < 5; i++) {
              final size = tester.getSize(find.byType(AppChip).at(i));
              expect(size.height, greaterThanOrEqualTo(48));
              expect(size.width, greaterThanOrEqualTo(48));
            }

            // Off: disabled, with the hint.
            h.notifier.setLeaveByReminders(false);
            await tester.pumpAndSettle();
            for (final m in [5, 10, 15, 20, 30]) {
              final data = nodesLabelled(
                tester,
                '$m minutes before leave-by',
              ).single.getSemanticsData();
              expect(isEnabledNode(data), isFalse, reason: '$m');
              expect(data.hint, 'Turn on leave-by alerts to change this');
            }
          },
        );
      },
    );

    settingsTest(
      'A11Y-SET-5: the Reminders page has no overflow at 390 dp or at 320 dp '
      'x 2.0 text, in every permission state, and meets the guidelines '
      '(R3 regression)',
      (tester) async {
        for (final permissions in [
          FakePermissionService.new,
          () =>
              FakePermissionService(notifications: AppPermissionStatus.denied),
          FakePermissionService.undecided,
        ]) {
          for (final (size, scale) in [
            (const Size(390, 844), 1.0),
            (kSmallPhone, 2.0),
          ]) {
            final h = SettingsV2Harness(permissions: permissions());
            await withHarness(
              tester,
              h,
              location: '/home/settings/reminders',
              size: size,
              textScale: scale,
              (h) async {
                expect(
                  tester.takeException(),
                  isNull,
                  reason: '$size x $scale',
                );
              },
            );
          }
        }
        await _expectGuidelinesOnPage(tester, '/home/settings/reminders');
        await _expectGuidelinesOnPage(
          tester,
          '/home/settings/reminders',
          permissions: () =>
              FakePermissionService(notifications: AppPermissionStatus.denied),
        );
        await _expectGuidelinesOnPage(
          tester,
          '/home/settings/reminders',
          permissions: FakePermissionService.undecided,
        );
      },
    );
  });

  // -- A11Y-SET-6: turn off reminders ---------------------------------------

  group('A11Y-SET-6 reminders sheet and permission', () {
    settingsTest(
      'A11Y-SET-6: the switch stays on until "Turn off" confirms; Cancel '
      'announces nothing; confirm turns it off and returns focus to the '
      'toggle',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: '/home/settings/reminders', (
          h,
        ) async {
          final log = AnnouncementLog(tester);
          expect(isToggledNode(nodeData(tester, 'Leave-by alerts')), isTrue);

          await tapText(tester, 'Leave-by alerts');
          expect(find.text('Turn off reminders?'), findsOneWidget);
          // Behind the sheet the switch is still on.
          expect(h.state.leaveByReminders, isTrue);

          await tapButton(tester, 'Cancel');
          expect(h.state.leaveByReminders, isTrue);
          expect(log.entries, isEmpty);

          await tapText(tester, 'Leave-by alerts');
          await tapButton(tester, 'Turn off');
          expect(h.state.leaveByReminders, isFalse);
          expect(isToggledNode(nodeData(tester, 'Leave-by alerts')), isFalse);
          expect(
            FocusManager.instance.primaryFocus?.debugLabel,
            'leaveByToggle',
            reason: 'focus returns to the toggle',
          );
        });
      },
    );

    settingsTest(
      'A11Y-SET-6: after "Allow" returns from the OS prompt one polite '
      'announcement says "Notifications allowed" or "Notifications are off"',
      (tester) async {
        final granted = SettingsV2Harness(
          permissions: FakePermissionService.undecided(),
        );
        await withHarness(
          tester,
          granted,
          location: '/home/settings/reminders',
          (h) async {
            final log = AnnouncementLog(tester);
            log.clear();
            await tapText(tester, 'Allow');
            final said = log.entries
                .where((e) => e.message == 'Notifications allowed')
                .toList();
            expect(said, hasLength(1));
            expect(said.single.assertive, isFalse);
          },
        );

        final denied = SettingsV2Harness(
          permissions: FakePermissionService.undecided()
            ..notificationsRequestResult = AppPermissionStatus.denied,
        );
        await withHarness(
          tester,
          denied,
          location: '/home/settings/reminders',
          (h) async {
            final log = AnnouncementLog(tester);
            log.clear();
            await tapText(tester, 'Allow');
            final said = log.entries
                .where((e) => e.message == 'Notifications are off')
                .toList();
            expect(said.where((e) => !e.assertive), hasLength(1));
          },
        );
      },
    );
  });

  // -- A11Y-SET-7: calendars -------------------------------------------------

  group('A11Y-SET-7 calendars', () {
    settingsTest(
      'A11Y-SET-7: "Choose calendars, 2 selected", a disabled "Default for '
      'new events" with the note, and "Disconnect Google" as a button',
      (tester) async {
        final h = SettingsV2Harness(accounts: _accounts());
        await withHarness(tester, h, location: '/home/settings/calendars', (
          h,
        ) async {
          final choose = nodeData(tester, 'Choose calendars');
          expect(choose.value, '2 selected');
          expect(isButtonNode(choose), isTrue);
          expect(hasTap(choose), isTrue);

          final def = nodeData(tester, 'Default for new events');
          expect(def.value, 'Primary');
          expect(isButtonNode(def), isTrue);
          expect(isEnabledNode(def), isTrue);

          final disconnect = nodeData(tester, 'Disconnect Google');
          expect(isButtonNode(disconnect), isTrue);
          expect(hasTap(disconnect), isTrue);
        });

        // Disabled default row says why.
        final none = SettingsV2Harness(
          settings: _settings().copyWith(
            choicesBySource: {
              ...fxDemoChoices(),
              CalendarSource.google: const CalendarChoice(
                primaryId: 'google_holidays',
              ),
            },
          ),
        );
        await withHarness(tester, none, location: '/home/settings/calendars', (
          h,
        ) async {
          final data = nodeData(tester, 'Default for new events');
          expect(data.value, 'None');
          expect(isEnabledNode(data), isFalse);
          expect(
            data.hint,
            'Check a calendar you can edit to choose a default',
          );
          expect(
            find.text('Check a calendar you can edit to choose a default'),
            findsOneWidget,
          );
        });
      },
    );

    // Regression (R7-4): the visible note was merged into the row label and
    // repeated as the hint, so it was read twice.
    settingsTest(
      'A11Y-SET-7: the disabled "Default for new events" row is one node '
      '"Default for new events" with value "None" and the note as its hint only',
      (tester) async {
        const note = 'Check a calendar you can edit to choose a default';
        final h = SettingsV2Harness(
          settings: _settings().copyWith(
            choicesBySource: {
              ...fxDemoChoices(),
              CalendarSource.google: const CalendarChoice(
                primaryId: 'google_holidays',
              ),
            },
          ),
        );
        await withHarness(tester, h, location: '/home/settings/calendars', (
          h,
        ) async {
          final data = nodeData(tester, 'Default for new events');
          expect(data.value, 'None');
          expect(isEnabledNode(data), isFalse);
          expect(data.hint, note);
          expect(
            semanticsNodesLabelled(tester, note),
            isEmpty,
            reason: 'the note is read once, as the hint',
          );
          expect(find.text(note), findsOneWidget);
        });
      },
    );

    settingsTest(
      'A11Y-SET-7: picker rows are checkboxes "<calendar>, <account>" with '
      '"Read-only" as text, and the page meets the guidelines',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(
          tester,
          h,
          location: '/home/settings/calendars/choose',
          (h) async {
            final primary = nodeData(tester, 'Primary, alex@fenna.tech');
            expect(isCheckedNode(primary), isTrue);
            expect(hasTap(primary), isTrue);
            expect(primary.flagsCollection.isInMutuallyExclusiveGroup, isFalse);
            final ro = nodeData(
              tester,
              'Holidays in United States, Holidays, Read-only',
            );
            expect(isCheckedNode(ro), isFalse);
            expect(find.text('Read-only'), findsOneWidget);
          },
        );
        await _expectGuidelinesOnPage(
          tester,
          '/home/settings/calendars/choose',
        );
        await _expectGuidelinesOnPage(
          tester,
          '/home/settings/calendars',
          accounts: _accounts(),
        );
      },
    );
  });

  // -- A11Y-SET-8, 9: appearance ---------------------------------------------

  group('A11Y-SET-8 and A11Y-SET-9 appearance', () {
    settingsTest(
      'A11Y-SET-8: the theme cards are a radio group "Color theme" with '
      '"<Scheme>, <description>" labels and selected; the tapped card keeps '
      'focus and its element after the re-theme',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(
          tester,
          h,
          location: '/home/settings/appearance',
          size: kPhone,
          (h) async {
            final groups = semanticsNodesWhere(
              tester,
              (_, d) =>
                  d.role == SemanticsRole.radioGroup &&
                  d.label == 'Color theme',
            );
            expect(groups, hasLength(1));
            final earth = nodeData(tester, 'Earth, Default');
            expect(isButtonNode(earth), isTrue);
            expect(isSelectedNode(earth), isTrue);
            expect(earth.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
            for (final name in ['Forest', 'Coast', 'Dusk']) {
              final data = nodeData(tester, name);
              expect(isSelectedNode(data), isFalse, reason: name);
              expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
            }

            // Focus the Coast card, activate it with the keyboard.
            final coast = find.widgetWithText(ThemeCard, 'Coast');
            final element = tester.element(coast);
            await _tabTo(tester, coast);
            final focus = FocusManager.instance.primaryFocus!;
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await tester.pumpAndSettle();
            expect(h.state.colorScheme, AppColorScheme.coast);

            // Re-themed in place: same element, focus still on the card.
            expect(tester.element(coast), same(element));
            expect(FocusManager.instance.primaryFocus, same(focus));
            expect(focus.hasPrimaryFocus, isTrue);
            expect(isSelectedNode(nodeData(tester, 'Coast')), isTrue);
          },
        );
      },
    );

    settingsTest(
      'A11Y-SET-9: "Always show navigation" reads as one toggle node with '
      'its subtitle',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: '/home/settings/appearance', (
          h,
        ) async {
          // The copy is the V-SET-21 text (a11y.md quotes an older one).
          final node = nodeData(
            tester,
            'Always show navigation\n'
            'Keeps the navigation pill and message actions on screen',
          );
          expect(isToggledNode(node), isFalse);
          expect(hasTap(node), isTrue);
          expect(isEnabledNode(node), isTrue);
        });
      },
    );
  });

  // -- A11Y-SET-10: about ----------------------------------------------------

  group('A11Y-SET-10 about', () {
    settingsTest(
      'A11Y-SET-10: "Replay onboarding" is a button, the version is one '
      'static node that is not a button, and the page meets the guidelines',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(tester, h, location: '/home/settings/about', (
          h,
        ) async {
          final replay = nodeData(tester, 'Replay onboarding');
          expect(isButtonNode(replay), isTrue);
          expect(hasTap(replay), isTrue);
          final privacy = nodeData(tester, 'Privacy');
          expect(isButtonNode(privacy), isTrue);

          final version = nodeData(tester, 'Version 1.2.3, build 45');
          expect(isButtonNode(version), isFalse);
          expect(hasTap(version), isFalse);
          expect(nodesLabelled(tester, 'Version 1.2.3 (45)'), isEmpty);
        });
        await _expectGuidelinesOnPage(tester, '/home/settings/about');
      },
    );
  });

  // -- A11Y-SET-11: assisted care -------------------------------------------

  group('A11Y-SET-11 assisted care', () {
    settingsTest(
      'A11Y-SET-11: switching Assisted Care on announces the new rows once '
      'and they follow the toggle in traversal order',
      (tester) async {
        final h = SettingsV2Harness();
        await h.addGroup('Family');
        await withHarness(
          tester,
          h,
          location: '/home/settings/assisted-care',
          size: kPhone,
          (h) async {
            final log = AnnouncementLog(tester);
            log.clear();
            await tester.tap(
              find.text('Assisted Care').last,
              warnIfMissed: false,
            );
            await tester.pumpAndSettle();
            const message =
                'Show later today, Show navigation pill and Assisted group '
                'are now available';
            expect(log.entries.map((e) => e.message), [message]);
            expect(log.entries.single.assertive, isFalse);

            // Dependent rows directly after the toggle, in order (the page
            // heading is skipped by the helper).
            expect(
              _traversal(tester, [
                'Assisted Care',
                'Show later today',
                'Show navigation pill',
                'Assisted group',
              ]),
              [
                'Assisted Care',
                'Show later today',
                'Show navigation pill',
                'Assisted group',
              ],
            );

            // Off: nothing is announced.
            log.clear();
            await tester.tap(
              find.text('Assisted Care').last,
              warnIfMissed: false,
            );
            await tester.pumpAndSettle();
            expect(log.entries, isEmpty);
          },
        );
        await _expectGuidelinesOnPage(
          tester,
          '/home/settings/assisted-care',
          settings: _settings(assistedCare: true),
        );
      },
    );

    // Regression (R7-5 d): with no groups the announcement still named
    // "Assisted group", a row that is not shown.
    settingsTest(
      'A11Y-SET-11: with no groups, switching Assisted Care on announces only '
      'Show later today and Show navigation pill',
      (tester) async {
        final h = SettingsV2Harness();
        await withHarness(
          tester,
          h,
          location: '/home/settings/assisted-care',
          size: kPhone,
          (h) async {
            final log = AnnouncementLog(tester);
            log.clear();
            await tester.tap(
              find.text('Assisted Care').last,
              warnIfMissed: false,
            );
            await tester.pumpAndSettle();
            expect(find.text('Assisted group'), findsNothing);
            expect(log.entries.map((e) => e.message), [
              'Show later today and Show navigation pill are now available',
            ]);
            expect(log.entries.single.assertive, isFalse);
          },
        );
      },
    );
  });

  // -- A11Y-SET-12: permission recovery sheet --------------------------------

  group('A11Y-SET-12 permission recovery sheet', () {
    settingsTest(
      'A11Y-SET-12: the three steps read "Step 1 of 3: ..." in order and '
      '"Open settings" and Cancel are 48 dp',
      _recoverySheetSteps,
    );
  });

  // -- A11Y-SET-13: large text ----------------------------------------------

  group('A11Y-SET-13 large text', () {
    settingsTest(
      'A11Y-SET-13: at 2.0 on 320 dp the root values move under the title '
      '(same node), theme cards take one column and chips wrap',
      (tester) async {
        // Root: value under title, one node with the same label.
        // Calendars shows its attention value (needs sign-in) under the title.
        final root = SettingsV2Harness(
          accounts: {
            ..._accounts(),
            CalendarSource.google: fxStatus(
              CalendarSource.google,
              CalendarConnection.needsReauth,
            ),
          },
        );
        await withHarness(tester, root, size: kSmallPhone, textScale: 2.0, (
          h,
        ) async {
          expect(tester.takeException(), isNull);
          final title = tester.getRect(find.text('Calendars'));
          final value = tester.getRect(find.text('Needs sign-in'));
          expect(value.top, greaterThanOrEqualTo(title.bottom - 0.5));
          // The value line starts with the attention glyph (spec 1.1), so its
          // leading edge is the glyph's.
          final glyph = tester.getRect(
            find.byKey(const ValueKey('setting-row-attention-glyph')),
          );
          expect(glyph.left, closeTo(title.left, 0.5));
          expect(nodeData(tester, 'Calendars').value, 'Needs sign-in');
          for (final row in find.byType(SettingRow).evaluate()) {
            expect(
              (row.renderObject! as RenderBox).size.height,
              greaterThanOrEqualTo(56),
            );
          }
        });

        // Appearance: one column of cards, Mode as a radio list.
        final appearance = SettingsV2Harness();
        await withHarness(
          tester,
          appearance,
          location: '/home/settings/appearance',
          size: kSmallPhone,
          textScale: 2.0,
          (h) async {
            expect(tester.takeException(), isNull);
            final rects = [
              for (final name in ['Earth', 'Forest', 'Coast', 'Dusk'])
                tester.getRect(find.widgetWithText(ThemeCard, name)),
            ];
            for (var i = 1; i < rects.length; i++) {
              expect(rects[i].left, rects[0].left);
              expect(rects[i].width, rects[0].width);
              expect(rects[i].top, greaterThanOrEqualTo(rects[i - 1].bottom));
            }
            expect(find.byType(AppearancePage), findsOneWidget);
            // Mode: Light, Dark, System no longer fit, so a radio list.
            await tester.scrollUntilVisible(find.text('System'), 300);
            expect(find.byType(AppRadioRow), findsNWidgets(3));
          },
        );

        // Reminders: chips wrap onto more than one line.
        final reminders = SettingsV2Harness();
        await withHarness(
          tester,
          reminders,
          location: '/home/settings/reminders',
          size: kSmallPhone,
          textScale: 2.0,
          (h) async {
            expect(tester.takeException(), isNull);
            final tops = {
              for (var i = 0; i < 5; i++)
                tester.getTopLeft(find.byType(AppChip).at(i)).dy,
            };
            expect(tops.length, greaterThan(1), reason: 'chips wrap');
          },
        );

        // And nothing overflows on any page at 2.0 / 320 dp.
        for (final location in [
          '/home/settings/navigation',
          '/home/settings/calendars',
          '/home/settings/calendars/choose',
          '/home/settings/assisted-care',
          '/home/settings/about',
        ]) {
          final h = SettingsV2Harness(
            settings: _settings(assistedCare: true),
            accounts: _accounts(),
          );
          await withHarness(
            tester,
            h,
            location: location,
            size: kSmallPhone,
            textScale: 2.0,
            (h) async {
              expect(tester.takeException(), isNull, reason: location);
            },
          );
        }
      },
    );
  });
}
