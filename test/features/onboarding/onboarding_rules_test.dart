// Rule tests for Onboarding v2 (docs/design/v2/spec.md section 8.3: V-ONB-1 to
// V-ONB-16; docs/design/v2/a11y.md section 4.7: A11Y-ONB-1 to A11Y-ONB-10).
//
// The coach mark rules (V-ONB-9, V-ONB-16 for the mark, A11Y-ONB-9) are in
// `coach_mark_rules_test.dart`. Everything here runs over fakes: calendar
// accounts, permission service and settings (test/features/onboarding/support).
//
// Widget tests run on iOS unless a test says Android: Apple Calendar and the
// Maps app picker exist there only, and the test host is Android.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/onboarding/coach_mark.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/onboarding/widgets/onboarding_entrance.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/theme_card.dart';

import '../../fixtures/onboarding_fixtures.dart';
import '../../support/calendar_test_overrides.dart' show fxStatus;
import '../../support/app_harness.dart' show currentLocation, routerOf;
import '../../ui/support/semantics_probe.dart';
import 'support/onboarding_harness.dart';

// -- Probes -------------------------------------------------------------------

/// The semantics data of every node whose label contains [text].
List<SemanticsData> _nodesLabelled(WidgetTester tester, String text) =>
    semanticsNodesLabelled(
      tester,
      text,
    ).map((n) => n.getSemanticsData()).toList();

bool _checked(SemanticsData data) =>
    data.flagsCollection.isChecked.name == 'isTrue';

bool _selected(SemanticsData data) =>
    data.flagsCollection.isSelected.name == 'isTrue';

/// The heading focus node that holds primary focus, as its step (1 to 6), or
/// null when focus is elsewhere.
int? _focusedHeadingStep() {
  final label = FocusManager.instance.primaryFocus?.debugLabel ?? '';
  final match = RegExp(r'onboarding step (\d) heading').firstMatch(label);
  return match == null ? null : int.parse(match.group(1)!);
}

/// "Step n of 6: heading" for step [n].
String _announcement(int n) =>
    l10n.onbStepAnnouncement(n, 6, stepHeadings[n - 1]);

/// Messages sent through the accessibility channel, in order.
List<String> _messages(AnnouncementLog log) =>
    log.entries.map((e) => e.message).toList();

/// Records `SystemNavigator.pop` calls (the app would exit).
List<String> _recordPlatformCalls(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      calls.add(call.method);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return calls;
}

/// Taps a radio row or card by its visible name (the label is built once).
Future<void> _tapRow(WidgetTester tester, String name) async {
  await tester.ensureVisible(find.text(name));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name), warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// Taps a segment of an `AppSegmented` by its label (a pressable overlay takes
/// the hit, not the text).
Future<void> _tapSegment(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label), warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// Whether [bar] (an AppButton) is a descendant of a scroll view, i.e. the
/// action bar scrolls with the content.
bool _insideScroll(String label) => find
    .ancestor(
      of: buttonLabelled(label),
      matching: find.byType(SingleChildScrollView),
    )
    .evaluate()
    .isNotEmpty;

String _read(String path) => File(path).readAsStringSync();

void main() {
  // The full app builds one AppDatabase per pump.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUp(A11yAnnouncer.reset);

  // ---------------------------------------------------------------------------
  group('V-ONB-1 six steps in order', () {
    onbTest('V-ONB-1: the flow has six counted steps in the order Welcome, '
        'Calendar, Location, Notifications, Maps and mode, Theme', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      expectStep(tester, 1);
      for (var n = 2; n <= 6; n++) {
        await advanceTo(tester, n);
        expectStep(tester, n);
      }
      expect(stepHeadings, [
        'Welcome to NavigateMyDay',
        'Connect a calendar',
        'Live travel time',
        'Leave-by alerts',
        'Getting there',
        'Choose a look',
      ]);
    });

    onbTest(
      'V-ONB-1: the step is local and not persisted: a new flow starts at '
      'Welcome',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        await advanceTo(tester, 4);
        expectStep(tester, 4);
        // "Relaunch": unmount and mount a fresh flow over the same settings.
        await tester.pumpWidget(const SizedBox.shrink());
        await h.pumpFlow(tester);
        expectStep(tester, 1);
        expect(h.settings.hasOnboarded, isFalse);
      },
    );

    onbTest(
      'V-ONB-1: choices made on earlier steps apply and persist at once',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        await advanceTo(tester, 5);
        await _tapSegment(tester, l10n.settingsTravelSegmentWalk);
        expect(h.settings.defaultTravelMode, TravelMode.walking);
        expect(h.stored?.defaultTravelMode, TravelMode.walking);
        await _tapRow(tester, l10n.settingsMapsGoogleMaps);
        expect(h.stored?.mapsApp, MapsAppPreference.googleMaps);
        expect(h.stored?.hasOnboarded, isFalse, reason: 'not finished yet');
      },
    );
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-2 chrome and step changes', () {
    onbTest(
      'V-ONB-2: Back is absent on Welcome and present on steps 2 to 6; the '
      'Calendar step offers Skip; Location, Notifications, Maps and Theme '
      'have no secondary action; the last action is Finish',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        final back = find.byIcon(AppIcons.back.regular);
        // Buttons by step: primary, secondary.
        final expected = <int, List<String>>{
          1: [l10n.onboardingContinue, l10n.onboardingJoinGroup],
          2: [l10n.onboardingContinue, l10n.onbSkip],
          3: [l10n.onboardingContinue],
          4: [l10n.onboardingContinue],
          5: [l10n.onboardingContinue],
          6: [l10n.onbFinish],
        };
        for (var n = 1; n <= 6; n++) {
          if (n > 1) await advanceTo(tester, n);
          expect(back, n == 1 ? findsNothing : findsOneWidget, reason: '$n');
          final labels = tester
              .widgetList<AppButton>(find.byType(AppButton))
              .map((b) => b.label)
              .toList();
          expect(labels, expected[n], reason: 'buttons of step $n');
        }
      },
    );

    onbTest('V-ONB-2: on every step change focus moves to the new heading and '
        '"Step n of 6: heading" is announced once, politely', (tester) async {
      final log = AnnouncementLog(tester);
      final h = OnboardingHarness();
      await h.pumpFlow(tester);

      // Continue on Welcome, Calendar, Location, Notifications and Maps: each
      // lands on the next heading.
      final forward = <(String, int)>[
        (l10n.onboardingContinue, 2),
        (l10n.onboardingContinue, 3),
        (l10n.onboardingContinue, 4),
        (l10n.onboardingContinue, 5),
        (l10n.onboardingContinue, 6),
      ];
      for (final (label, step) in forward) {
        log.clear();
        await tapButton(tester, label);
        expectStep(tester, step);
        expect(_focusedHeadingStep(), step, reason: 'focus on $step');
        expect(_messages(log), [_announcement(step)], reason: 'step $step');
        expect(log.entries.single.assertive, isFalse);
      }

      // Back: to the previous heading, announced once.
      log.clear();
      await tapBack(tester);
      expectStep(tester, 5);
      expect(_focusedHeadingStep(), 5);
      expect(_messages(log), [_announcement(5)]);
    });

    onbTest('V-ONB-2: Skip on the Calendar step also moves focus to the next '
        'heading and announces it', (tester) async {
      final log = AnnouncementLog(tester);
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await tapButton(tester, l10n.onboardingContinue);
      log.clear();
      await tapButton(tester, l10n.onbSkip);
      expectStep(tester, 3);
      expect(_focusedHeadingStep(), 3);
      expect(_messages(log), [_announcement(3)]);
    });

    onbTest('V-ONB-2: Continue on Location and Notifications announces the '
        'next step once the prompt is answered', (tester) async {
      final log = AnnouncementLog(tester);
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 3);
      log.clear();
      await tapButton(tester, l10n.onboardingContinue);
      expect(_messages(log), [_announcement(4)]);
      expect(_focusedHeadingStep(), 4);
    });

    onbTest('V-ONB-2: the progress is one node "Step n of 6" read before the '
        'heading, segments excluded', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await tester.pumpAndSettle();
      for (var n = 1; n <= 6; n++) {
        if (n > 1) await advanceTo(tester, n);
        final progress = semanticsNodesWhere(
          tester,
          (_, d) => d.label == l10n.uiStepProgress(n, 6),
        );
        expect(progress, hasLength(1), reason: 'one progress node, step $n');
        final order = <String>[];
        void visit(SemanticsNode node) {
          order.add(node.getSemanticsData().label);
          node.visitChildren((child) {
            visit(child);
            return true;
          });
        }

        visit(
          tester
              .binding
              .renderViews
              .first
              .owner!
              .semanticsOwner!
              .rootSemanticsNode!,
        );
        expect(
          order.indexOf(l10n.uiStepProgress(n, 6)),
          lessThan(order.indexWhere((l) => l == stepHeadings[n - 1])),
          reason: 'progress before the heading, step $n',
        );
      }
    }, semantics: true);
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-3 Welcome', () {
    onbTest('V-ONB-3: Welcome shows three feature cards, Continue and the '
        '"Join a shared group" text button', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      for (final title in [
        l10n.onbFeatureNextTitle,
        l10n.onbFeaturePlacesTitle,
        l10n.onbFeatureGroupsTitle,
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(buttonLabelled(l10n.onboardingContinue), findsOneWidget);
      final join = tester.widget<AppButton>(
        buttonLabelled(l10n.onboardingJoinGroup),
      );
      expect(join.kind, AppButtonKind.text);
    });

    onbTest(
      'V-ONB-3: "Join a shared group" completes onboarding (fake settings see '
      'hasOnboarded true)',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        expect(h.settings.hasOnboarded, isFalse);
        await tapButton(tester, l10n.onboardingJoinGroup);
        expect(h.settings.hasOnboarded, isTrue);
        expect(h.stored?.hasOnboarded, isTrue);
      },
    );

    onbTest('V-ONB-3: "Join a shared group" is guarded against a double tap', (
      tester,
    ) async {
      final h = OnboardingHarness();
      var joins = 0;
      await h.pumpFlow(tester, onJoinGroup: () => joins++);
      final join = buttonLabelled(l10n.onboardingJoinGroup);
      await tester.tap(join);
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(joins, 1);
    });

    onbTest(
      'V-ONB-3: in the app "Join a shared group" completes onboarding and the '
      'router opens the Groups hub',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpApp(tester, size: const Size(520, 1200));
        expect(currentLocation(h.container), AppRoutes.onboarding);
        await tapButton(tester, l10n.onboardingJoinGroup);
        expect(h.settings.hasOnboarded, isTrue);
        expect(currentLocation(h.container), AppRoutes.groups);
        expect(find.byType(GroupsHubPage), findsOneWidget);
      },
    );
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-4 Calendar', () {
    onbTest(
      'V-ONB-4: on iOS the rows are Apple, Google, Microsoft and Apple is '
      'selected',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        await advanceTo(tester, 2);
        expect(find.text(l10n.onboardingCalendarApple), findsOneWidget);
        expect(find.text(l10n.onboardingCalendarGoogle), findsOneWidget);
        expect(find.text(l10n.onboardingCalendarMicrosoft), findsOneWidget);
        await tapButton(tester, l10n.onboardingContinue);
        expect(h.accounts.connectCalls, [CalendarSource.apple]);
      },
    );

    onbTest(
      'V-ONB-4: on Android there is no Apple row and Google is selected',
      (tester) async {
        final h = OnboardingHarness(platform: TargetPlatform.android);
        await h.pumpFlow(tester);
        await tapButton(tester, l10n.onboardingContinue);
        expect(find.text(l10n.onboardingCalendarApple), findsNothing);
        expect(find.text(l10n.onboardingCalendarGoogle), findsOneWidget);
        expect(find.text(l10n.onboardingCalendarMicrosoft), findsOneWidget);
        await tapButton(tester, l10n.onboardingContinue);
        expect(h.accounts.connectCalls, [CalendarSource.google]);
        expect(h.settings.activeSource, CalendarSource.google);
      },
      platform: TargetPlatform.android,
    );

    onbTest('V-ONB-4: Continue connects the chosen source and Ok advances', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      await _tapRow(tester, l10n.onboardingCalendarMicrosoft);
      expect(h.accounts.connectCalls, isEmpty, reason: 'selecting only');
      await tapButton(tester, l10n.onboardingContinue);
      expect(h.accounts.connectCalls, [CalendarSource.microsoft]);
      expect(h.settings.activeSource, CalendarSource.microsoft);
      expectStep(tester, 3);
    });

    onbTest(
      'V-ONB-4: Err(CancelledFailure) keeps the step and shows no message '
      'and no announcement',
      (tester) async {
        final log = AnnouncementLog(tester);
        final h = OnboardingHarness();
        h.accounts.connectResult = fxConnectCancelled;
        await h.pumpFlow(tester);
        await advanceTo(tester, 2);
        log.clear();
        await tapButton(tester, l10n.onboardingContinue);
        expect(h.accounts.connectCalls, hasLength(1));
        expectStep(tester, 2);
        expect(find.textContaining("Couldn't connect"), findsNothing);
        expect(log.entries, isEmpty);
        // The button is usable again.
        h.accounts.connectResult = null;
        await tapButton(tester, l10n.onboardingContinue);
        expectStep(tester, 3);
      },
    );

    onbTest(
      'V-ONB-4: any other Err keeps the step and shows the inline message, '
      'announced assertively',
      (tester) async {
        final log = AnnouncementLog(tester);
        final h = OnboardingHarness();
        h.accounts.connectResult = fxConnectFailed;
        await h.pumpFlow(tester);
        await advanceTo(tester, 2);
        log.clear();
        await tapButton(tester, l10n.onboardingContinue);
        final message = l10n.onbCalendarConnectError(
          l10n.onboardingCalendarApple,
        );
        expectStep(tester, 2);
        expect(find.text(message), findsOneWidget);
        expect(log.entries, hasLength(1));
        expect(log.entries.single.message, message);
        expect(log.entries.single.assertive, isTrue);
      },
    );

    onbTest('V-ONB-4: choosing another source clears the inline message', (
      tester,
    ) async {
      final h = OnboardingHarness();
      h.accounts.connectResult = fxConnectFailed;
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      await tapButton(tester, l10n.onboardingContinue);
      expect(find.textContaining("Couldn't connect"), findsOneWidget);
      await _tapRow(tester, l10n.onboardingCalendarGoogle);
      expect(find.textContaining("Couldn't connect"), findsNothing);
    });

    onbTest('V-ONB-4: a cancelled or failed connect leaves the stored calendar '
        'source unchanged', (tester) async {
      final h = OnboardingHarness(
        settings: fxOnboardingFreshSettings().copyWith(
          activeSource: CalendarSource.google,
        ),
      );
      h.accounts.connectResult = fxConnectCancelled;
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      await _tapRow(tester, l10n.onboardingCalendarMicrosoft);
      await tapButton(tester, l10n.onboardingContinue);
      expectStep(tester, 2);
      expect(h.settings.activeSource, CalendarSource.google);
      expect(h.stored?.activeSource, CalendarSource.google);

      h.accounts.connectResult = fxConnectFailed;
      await tapButton(tester, l10n.onboardingContinue);
      expectStep(tester, 2);
      expect(h.settings.activeSource, CalendarSource.google);

      await tapButton(tester, l10n.onbSkip);
      expectStep(tester, 3);
      expect(h.settings.activeSource, CalendarSource.google);
    });

    onbTest('V-ONB-4: Ok on another source sets it as the active source', (
      tester,
    ) async {
      final h = OnboardingHarness(
        settings: fxOnboardingFreshSettings().copyWith(
          activeSource: CalendarSource.google,
        ),
      );
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      await _tapRow(tester, l10n.onboardingCalendarMicrosoft);
      await tapButton(tester, l10n.onboardingContinue);
      expect(h.settings.activeSource, CalendarSource.microsoft);
    });

    onbTest('V-ONB-4: Skip advances without connecting', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      await tapButton(tester, l10n.onbSkip);
      expectStep(tester, 3);
      expect(h.accounts.connectCalls, isEmpty);
    });

    onbTest(
      'V-ONB-4: while the prompt is open Continue is busy and a second tap '
      'does not connect again; the answer then advances',
      (tester) async {
        final h = OnboardingHarness();
        final gate = Completer<void>();
        h.accounts.connectGate = gate;
        await h.pumpFlow(tester);
        await advanceTo(tester, 2);
        await tester.tap(buttonLabelled(l10n.onboardingContinue));
        await tester.pump();
        expect(
          tester
              .widget<AppButton>(buttonLabelled(l10n.onboardingContinue))
              .loading,
          isTrue,
        );
        await tester.tap(buttonLabelled(l10n.onboardingContinue));
        await tester.pump();
        expect(h.accounts.connectCalls, hasLength(1));
        expectStep(tester, 2);
        gate.complete();
        await settleStep(tester);
        expectStep(tester, 3);
      },
    );
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-5 Location', () {
    onbTest('V-ONB-5: Continue requests location and advances', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 3);
      await tapButton(tester, l10n.onboardingContinue);
      expect(h.permissions.requests, [FakePermissionRequest.location]);
      expectStep(tester, 4);
    });

    onbTest('V-ONB-5: a denied answer still advances and is not an error', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      final h = OnboardingHarness(
        permissions: FakePermissionService.undecided()
          ..locationRequestResult = AppPermissionStatus.denied,
      );
      await h.pumpFlow(tester);
      await advanceTo(tester, 3);
      log.clear();
      await tapButton(tester, l10n.onboardingContinue);
      expect(h.permissions.location, AppPermissionStatus.denied);
      expectStep(tester, 4);
      expect(_messages(log), [_announcement(4)], reason: 'only the step');
    });

    onbTest('V-ONB-5: Continue is the only action, so the step cannot be '
        'left forward without the OS prompt', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 3);
      final labels = tester
          .widgetList<AppButton>(find.byType(AppButton))
          .map((b) => b.label)
          .toList();
      expect(labels, [l10n.onboardingContinue]);
      expect(find.text('Not now'), findsNothing);
      expect(find.text('Skip'), findsNothing);
    });
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-6 Notifications', () {
    onbTest('V-ONB-6: Continue requests notifications and advances', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 4);
      h.permissions.requests.clear();
      await tapButton(tester, l10n.onboardingContinue);
      expect(h.permissions.requests, [FakePermissionRequest.notifications]);
      expectStep(tester, 5);
    });

    onbTest('V-ONB-6: Continue is the only action and a grant leaves '
        'leaveByReminders unchanged', (tester) async {
      final h = OnboardingHarness();
      final before = h.settings.leaveByReminders;
      await h.pumpFlow(tester);
      await advanceTo(tester, 4);
      final labels = tester
          .widgetList<AppButton>(find.byType(AppButton))
          .map((b) => b.label)
          .toList();
      expect(labels, [l10n.onboardingContinue]);
      await tapButton(tester, l10n.onboardingContinue);
      expect(h.permissions.notifications, AppPermissionStatus.granted);
      expectStep(tester, 5);
      expect(h.settings.leaveByReminders, before);
      expect(before, isTrue, reason: 'reminders default to on');
    });

    onbTest(
      'V-ONB-6: a denial advances, leaveByReminders stays unchanged and the '
      'permission reads denied for the Reminders banner',
      (tester) async {
        final h = OnboardingHarness(
          permissions: FakePermissionService.undecided()
            ..notificationsRequestResult = AppPermissionStatus.denied,
        );
        await h.pumpFlow(tester);
        await advanceTo(tester, 4);
        await tapButton(tester, l10n.onboardingContinue);
        expectStep(tester, 5);
        expect(h.settings.leaveByReminders, isTrue);
        expect(h.stored?.leaveByReminders, isTrue);
        expect(h.permissions.notifications, AppPermissionStatus.denied);
      },
    );
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-7 Maps and mode', () {
    onbTest(
      'V-ONB-7: on iOS the Maps app rows show with Apple Maps preselected '
      'and the travel modes read Drive, Transit, Walk, Bike with Driving '
      'selected',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        await advanceTo(tester, 5);
        expect(find.text(l10n.settingsMapsAppleMaps), findsOneWidget);
        expect(find.text(l10n.settingsMapsGoogleMaps), findsOneWidget);
        expect(h.settings.mapsApp, MapsAppPreference.appleMaps);
        expect(h.settings.defaultTravelMode, TravelMode.driving);
        // Reading order: side by side (left to right) or stacked (top to
        // bottom) when the labels do not fit on one line.
        final positions = [
          for (final label in [
            l10n.settingsTravelSegmentDrive,
            l10n.settingsTravelSegmentTransit,
            l10n.settingsTravelSegmentWalk,
            l10n.settingsTravelSegmentBike,
          ])
            tester.getTopLeft(find.text(label)),
        ];
        for (var i = 1; i < positions.length; i++) {
          final before = positions[i - 1];
          final after = positions[i];
          expect(
            after.dy > before.dy ||
                (after.dy == before.dy && after.dx > before.dx),
            isTrue,
            reason: 'segment $i follows segment ${i - 1}',
          );
        }
      },
    );

    onbTest(
      'V-ONB-7: on Android the Maps app rows are hidden and the travel modes '
      'still show in order',
      (tester) async {
        final h = OnboardingHarness(platform: TargetPlatform.android);
        await h.pumpFlow(tester);
        await advanceTo(tester, 5);
        expect(find.text(l10n.settingsMapsAppleMaps), findsNothing);
        expect(find.text(l10n.settingsMapsGoogleMaps), findsNothing);
        for (final label in [
          l10n.settingsTravelSegmentDrive,
          l10n.settingsTravelSegmentTransit,
          l10n.settingsTravelSegmentWalk,
          l10n.settingsTravelSegmentBike,
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        expect(h.settings.defaultTravelMode, TravelMode.driving);
      },
      platform: TargetPlatform.android,
    );

    onbTest('V-ONB-7: changes apply at once (maps app and each mode)', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 5);
      await _tapRow(tester, l10n.settingsMapsGoogleMaps);
      expect(h.settings.mapsApp, MapsAppPreference.googleMaps);
      for (final (label, mode) in [
        (l10n.settingsTravelSegmentTransit, TravelMode.transit),
        (l10n.settingsTravelSegmentWalk, TravelMode.walking),
        (l10n.settingsTravelSegmentBike, TravelMode.cycling),
        (l10n.settingsTravelSegmentDrive, TravelMode.driving),
      ]) {
        await _tapSegment(tester, label);
        expect(h.settings.defaultTravelMode, mode, reason: label);
      }
    });
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-8 Theme', () {
    onbTest(
      'V-ONB-8: four theme cards with Earth preselected (not a stored choice '
      'until tapped)',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        await advanceTo(tester, 6);
        expect(find.byType(ThemeCard), findsNWidgets(4));
        expect(h.settings.colorScheme, AppColorScheme.earth);
        final cards = tester.widgetList<ThemeCard>(find.byType(ThemeCard));
        expect(cards.where((c) => c.selected).map((c) => c.scheme).toList(), [
          AppColorScheme.earth,
        ]);
        expect(
          h.stored?.colorScheme,
          AppColorScheme.earth,
          reason: 'the default value, nothing else stored',
        );
      },
    );

    onbTest('V-ONB-8: choosing a card re-themes the screen at once; so does '
        'Light, Dark and System', (tester) async {
      final h = OnboardingHarness();
      await h.pumpApp(tester);
      await advanceTo(tester, 6);
      AppPalette palette() =>
          tester.element(find.byType(OnboardingFlow)).palette;
      final earth = palette().primary;

      await _tapRow(tester, l10n.appearanceColorSchemeForest);
      expect(h.settings.colorScheme, AppColorScheme.forest);
      expect(palette().primary, isNot(earth), reason: 'Forest re-themes');
      expect(h.stored?.colorScheme, AppColorScheme.forest);

      await _tapSegment(tester, l10n.appearanceThemeDark);
      expect(h.settings.themePreference, AppThemePreference.dark);
      expect(
        Theme.of(tester.element(find.byType(OnboardingFlow))).brightness,
        Brightness.dark,
      );
      await _tapSegment(tester, l10n.appearanceThemeLight);
      expect(
        Theme.of(tester.element(find.byType(OnboardingFlow))).brightness,
        Brightness.light,
      );
    });

    onbTest(
      'V-ONB-8: Finish completes onboarding and the router goes to /home',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpApp(tester, size: const Size(520, 1200));
        await advanceTo(tester, 6);
        expect(h.settings.hasOnboarded, isFalse);
        await tapButton(tester, l10n.onbFinish);
        expect(h.settings.hasOnboarded, isTrue);
        expect(h.stored?.hasOnboarded, isTrue);
        expect(currentLocation(h.container), AppRoutes.home);
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(OnboardingFlow), findsNothing);
      },
    );

    onbTest('V-ONB-8: Finish is guarded against a double tap', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 6);
      var completions = 0;
      h.container.listen(settingsNotifierProvider, (previous, next) {
        if (!previous!.hasOnboarded && next.hasOnboarded) completions++;
      });
      final finish = buttonLabelled(l10n.onbFinish);
      await tester.tap(finish);
      await tester.tap(finish, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(completions, 1);
    });
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-2 double tap guard', () {
    onbTest('V-ONB-2: a fast double tap does not reach the next step\'s '
        'action', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      final finder = buttonLabelled(l10n.onboardingContinue);
      await tester.tap(finder);
      await tester.pump(const Duration(milliseconds: 100));
      // The second tap is expected to miss (pointer input is ignored).
      await tester.tap(finder, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.accounts.connectCalls, isEmpty);
      await tester.pump(kDoubleTapTimeout);
      await settleStep(tester);
      expectStep(tester, 2);
      // Taps work again once the window has passed.
      await tapButton(tester, l10n.onboardingContinue);
      expect(h.accounts.connectCalls, hasLength(1));
    });

    onbTest('V-ONB-2: a fast double tap on Maps Continue shows Theme and '
        'does not complete onboarding', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 5);
      final point = tester.getCenter(buttonLabelled(l10n.onboardingContinue));
      await tester.tapAt(point);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(point);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(kDoubleTapTimeout);
      await settleStep(tester);
      expectStep(tester, 6);
      expect(h.settings.hasOnboarded, isFalse);
    });

    onbTest('V-ONB-2: semantics tap still works right after a step change', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await tester.tap(buttonLabelled(l10n.onboardingContinue));
      await tester.pump(const Duration(milliseconds: 100));
      expectStep(tester, 2);
      // Inside the 300 ms touch guard: a screen reader's tap still acts.
      tester.semantics.tap(find.semantics.byLabel(l10n.onboardingContinue));
      await tester.pump();
      expect(h.accounts.connectCalls, hasLength(1));
      await settleStep(tester);
      expectStep(tester, 3);
    }, semantics: true);
  });

  group('V-ONB-10 Back while busy', () {
    onbTest('V-ONB-10: Back is ignored while a connect is pending', (
      tester,
    ) async {
      final h = OnboardingHarness();
      final gate = Completer<void>();
      h.accounts.connectGate = gate;
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      await tester.tap(buttonLabelled(l10n.onboardingContinue));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(l10n.onboardingBackTooltip));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expectStep(tester, 2);
      gate.complete();
      await settleStep(tester);
      expectStep(tester, 3);
    });

    onbTest('V-ONB-10: Back is ignored while a location request is pending', (
      tester,
    ) async {
      final permissions = GatedPermissionService();
      final h = OnboardingHarness(permissions: permissions);
      await h.pumpFlow(tester);
      await advanceTo(tester, 3);
      await tester.tap(buttonLabelled(l10n.onboardingContinue));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(l10n.onboardingBackTooltip));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expectStep(tester, 3);
      permissions.gate.complete();
      await settleStep(tester);
      expectStep(tester, 4);
    });
  });

  group('V-ONB-10 Back', () {
    onbTest(
      'V-ONB-10: the chevron goes to the previous step with choices kept',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        await advanceTo(tester, 5);
        await _tapSegment(tester, l10n.settingsTravelSegmentWalk);
        await _tapRow(tester, l10n.settingsMapsGoogleMaps);
        await tapBack(tester);
        expectStep(tester, 4);
        await tapButton(tester, l10n.onboardingContinue);
        expectStep(tester, 5);
        expect(h.settings.defaultTravelMode, TravelMode.walking);
        expect(h.settings.mapsApp, MapsAppPreference.googleMaps);
        final googleRow = _nodesLabelled(tester, l10n.settingsMapsGoogleMaps);
        expect(googleRow.where(_checked), isNotEmpty);
      },
      semantics: true,
    );

    onbTest('V-ONB-10: back from Calendar keeps the chosen source selected', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      await _tapRow(tester, l10n.onboardingCalendarMicrosoft);
      await tapButton(tester, l10n.onboardingContinue);
      expectStep(tester, 3);
      await tapBack(tester);
      expectStep(tester, 2);
      final rows = _nodesLabelled(tester, l10n.onboardingCalendarMicrosoft);
      expect(rows.where(_checked), isNotEmpty);
    }, semantics: true);

    onbTest(
      'V-ONB-10: Android back goes to the previous step down to Welcome',
      (tester) async {
        final h = OnboardingHarness();
        final platform = _recordPlatformCalls(tester);
        await h.pumpFlow(tester);
        await advanceTo(tester, 4);
        for (var n = 3; n >= 1; n--) {
          await tester.binding.handlePopRoute();
          await settleStep(tester);
          expectStep(tester, n);
        }
        expect(platform, isNot(contains('SystemNavigator.pop')));
      },
    );

    onbTest('V-ONB-10: on Welcome Android back exits the app', (tester) async {
      final h = OnboardingHarness();
      final platform = _recordPlatformCalls(tester);
      await h.pumpFlow(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(platform, contains('SystemNavigator.pop'));
    }, platform: TargetPlatform.android);

    onbTest(
      'V-ONB-10: Android back keeps the choices of the step it returns to',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        await advanceTo(tester, 5);
        await _tapSegment(tester, l10n.settingsTravelSegmentBike);
        await tester.binding.handlePopRoute();
        await settleStep(tester);
        expectStep(tester, 4);
        expect(h.settings.defaultTravelMode, TravelMode.cycling);
      },
    );
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-11 launch', () {
    onbTest(
      'V-ONB-11: a fresh install\'s first Flutter frame is Welcome step 1 (no '
      'in-app splash, no timer)',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpApp(tester, settle: false);
        // One frame, no settling.
        expect(find.text(l10n.onbWelcomeTitle), findsOneWidget);
        expect(find.byType(OnboardingFlow), findsOneWidget);
        expect(shownStep(tester), 1);
        await settleStep(tester);
      },
    );

    test('V-ONB-11: the iOS launch storyboard shows LaunchBackground', () {
      final storyboard = _read('ios/Runner/Base.lproj/LaunchScreen.storyboard');
      expect(storyboard, contains('LaunchBackground'));
      expect(
        Directory('ios/Runner/Assets.xcassets/LaunchBackground.colorset')
            .existsSync(),
        isTrue,
      );
    });

    test('V-ONB-11: the iOS AppIcon set has any, dark and tinted 1024 icons '
        'and their files exist', () {
      const dir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final contents = _read('$dir/Contents.json');
      final images = (RegExp(r'"filename"\s*:\s*"([^"]+)"')
          .allMatches(contents)
          .map((m) => m.group(1)!)
          .toList());
      expect(images, hasLength(3));
      for (final file in images) {
        expect(File('$dir/$file').existsSync(), isTrue, reason: file);
      }
      expect(contents, contains('"1024x1024"'));
      expect(contents, contains('"value" : "dark"'));
      expect(contents, contains('"value" : "tinted"'));
      // The "any" entry is the one without an appearance.
      expect(
        RegExp(r'"appearance"').allMatches(contents).length,
        2,
        reason: 'dark and tinted carry an appearance; any does not',
      );
    });

    test('V-ONB-11: the Android adaptive launcher icon has a monochrome '
        'layer', () {
      const path = 'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml';
      expect(File(path).existsSync(), isTrue);
      final xml = _read(path);
      expect(xml, contains('<monochrome'));
      expect(xml, contains('<foreground'));
      expect(xml, contains('<background'));
    });

    test(
      'V-ONB-11: the Android 12+ launch theme sets the system splash icon',
      () {
        final styles = _read('android/app/src/main/res/values-v31/styles.xml');
        expect(styles, contains('windowSplashScreenAnimatedIcon'));
      },
    );
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-12 replay', () {
    onbTest('V-ONB-12: replay starts at Welcome with the existing choices '
        'preselected, with no coach mark, and finishing returns to /home', (
      tester,
    ) async {
      final h = OnboardingHarness(
        settings: fxReplaySettings(),
        accounts: {
          for (final s in CalendarSource.values)
            s: fxStatus(s, CalendarConnection.connected),
        },
      );
      await h.pumpApp(tester, size: const Size(520, 1200));
      expect(currentLocation(h.container), AppRoutes.home);

      h.settingsScope.replayOnboarding();
      await settleStep(tester);
      expect(currentLocation(h.container), AppRoutes.onboarding);
      expectStep(tester, 1);
      expect(find.byType(CoachMark), findsNothing);

      await tapButton(tester, l10n.onboardingContinue);
      final microsoft = _nodesLabelled(
        tester,
        l10n.onboardingCalendarMicrosoft,
      );
      expect(microsoft.where(_checked), isNotEmpty, reason: 'source');
      await tapButton(tester, l10n.onbSkip);
      await tapButton(tester, l10n.onboardingContinue);
      await tapButton(tester, l10n.onboardingContinue);
      expectStep(tester, 5);
      expect(
        _nodesLabelled(tester, l10n.settingsMapsGoogleMaps).where(_checked),
        isNotEmpty,
        reason: 'maps app',
      );
      expect(h.settings.defaultTravelMode, TravelMode.walking);
      await tapButton(tester, l10n.onboardingContinue);
      expect(
        tester
            .widgetList<ThemeCard>(find.byType(ThemeCard))
            .where((c) => c.selected)
            .map((c) => c.scheme),
        [AppColorScheme.forest],
      );

      await tapButton(tester, l10n.onbFinish);
      expect(currentLocation(h.container), AppRoutes.home);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(CoachMark), findsNothing);
    }, semantics: true);

    onbTest(
      'V-ONB-12: replaying is session-only: onboarding is never stored as not '
      'done',
      (tester) async {
        final h = OnboardingHarness(settings: fxReplaySettings());
        await h.pumpApp(tester, size: const Size(520, 1200));
        h.settingsScope.replayOnboarding();
        await settleStep(tester);
        expect(h.settings.hasOnboarded, isFalse);
        expect(h.stored?.hasOnboarded, isTrue, reason: 'a restart skips it');
      },
    );

    onbTest('V-ONB-12: replay with a connected calendar continues without '
        'signing in again', (tester) async {
      final h = OnboardingHarness(
        settings: fxReplaySettings(),
        accounts: {
          ...fxSignedOutAccounts(),
          CalendarSource.microsoft: fxStatus(
            CalendarSource.microsoft,
            CalendarConnection.connected,
          ),
        },
      );
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      await tapButton(tester, l10n.onboardingContinue);
      expectStep(tester, 3);
      expect(h.accounts.connectCalls, isEmpty);
      expect(h.settings.activeSource, CalendarSource.microsoft);
    });

    onbTest('V-ONB-12: replay with a different, not connected calendar '
        'selected still signs in', (tester) async {
      final h = OnboardingHarness(
        settings: fxReplaySettings(),
        accounts: {
          ...fxSignedOutAccounts(),
          CalendarSource.microsoft: fxStatus(
            CalendarSource.microsoft,
            CalendarConnection.connected,
          ),
        },
      );
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      await tester.tap(find.text(l10n.onboardingCalendarGoogle));
      await tester.pumpAndSettle();
      await tapButton(tester, l10n.onboardingContinue);
      expectStep(tester, 3);
      expect(h.accounts.connectCalls, [CalendarSource.google]);
      expect(h.settings.activeSource, CalendarSource.google);
    });
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-13 join link during onboarding', () {
    onbTest('V-ONB-13: a join link keeps the code while onboarding shows, and '
        'finishing opens the hub with the code prefilled', (tester) async {
      final h = OnboardingHarness();
      await h.pumpApp(tester, size: const Size(520, 1200));
      routerOf(h.container).go(AppRoutes.join('QWER12'));
      await settleStep(tester);
      expect(currentLocation(h.container), AppRoutes.onboarding);
      expect(h.container.read(pendingJoinCodeProvider), 'QWER12');
      expectStep(tester, 1);

      await advanceTo(tester, 6);
      await tapButton(tester, l10n.onbFinish);
      expect(currentLocation(h.container), AppRoutes.groups);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SheetContainer), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'QWER12',
      );
    });
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-14 entrance and Reduce Motion', () {
    onbTest(
      'V-ONB-14: the blocks enter staggered: on the first frames the last '
      'block is still more transparent than the first',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester, settle: false);
        await tester.pump(const Duration(milliseconds: 150));
        final fades = tester
            .widgetList<FadeTransition>(
              find.descendant(
                of: find.byType(OnboardingEntrance),
                matching: find.byType(FadeTransition),
              ),
            )
            .map((f) => f.opacity.value)
            .toList();
        expect(fades.length, greaterThan(2));
        expect(fades.first, greaterThan(fades.last));
        expect(fades.first, lessThan(1.0));
        await settleStep(tester);
      },
    );

    onbTest('V-ONB-14: under Reduce Motion no block rises (no Transform in the '
        'entrance) and all blocks fade together', (tester) async {
      final h = OnboardingHarness();
      h.configureView(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpWidget(h.settingsScope.app(const OnboardingFlow()));
      await tester.pump(const Duration(milliseconds: 40));
      expect(
        find.descendant(
          of: find.byType(OnboardingEntrance),
          matching: find.byType(Transform),
        ),
        findsNothing,
        reason: 'no rise',
      );
      final fades = tester
          .widgetList<FadeTransition>(
            find.descendant(
              of: find.byType(OnboardingEntrance),
              matching: find.byType(FadeTransition),
            ),
          )
          .map((f) => f.opacity.value)
          .toSet();
      expect(fades, hasLength(1), reason: 'one shared fade, no stagger');
      await settleStep(tester);
      // The Transform probe is not vacuous: with motion on, blocks rise.
    });

    onbTest(
      'V-ONB-14: with motion on the blocks rise by a Transform that is gone '
      'when the entrance ends',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester, settle: false);
        await tester.pump(const Duration(milliseconds: 50));
        bool rising() => find
            .descendant(
              of: find.byType(OnboardingEntrance),
              matching: find.byWidgetPredicate(
                (w) => w is Transform && w.transform.getTranslation().y > 0,
              ),
            )
            .evaluate()
            .isNotEmpty;
        expect(rising(), isTrue);
        await settleStep(tester);
        expect(rising(), isFalse);
      },
    );

    onbTest('V-ONB-14: going Back only fades (no rise)', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 3);
      await tester.tap(find.byIcon(AppIcons.back.regular));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.descendant(
          of: find.byType(OnboardingEntrance),
          matching: find.byWidgetPredicate(
            (w) => w is Transform && w.transform.getTranslation().y != 0,
          ),
        ),
        findsNothing,
      );
      await settleStep(tester);
    });
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-15 action bar and large text', () {
    onbTest(
      'V-ONB-15: at text 1.0 on a phone the action bar is pinned below the '
      'scrolling content (not inside it)',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        expect(_insideScroll(l10n.onboardingContinue), isFalse);
        expect(
          tester.getBottomLeft(buttonLabelled(l10n.onboardingJoinGroup)).dy,
          lessThanOrEqualTo(852),
        );
      },
    );

    onbTest(
      'V-ONB-15: at text 2.0 on 320 x 640 the Welcome action bar scrolls with '
      'the content, and on every step the bar is inside the scroll view '
      'exactly when it would take more than a third of the viewport',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester, size: const Size(320, 640), textScale: 2.0);
        final steps = <(String, String?)>[
          (l10n.onboardingContinue, l10n.onboardingJoinGroup),
          (l10n.onboardingContinue, l10n.onbSkip),
          (l10n.onboardingContinue, null),
          (l10n.onboardingContinue, null),
          (l10n.onboardingContinue, null),
          (l10n.onbFinish, null),
        ];
        const barPadding = AppSpacing.md + AppSpacing.lg;
        for (var n = 1; n <= 6; n++) {
          if (n > 1) await advanceTo(tester, n);
          final (primary, secondary) = steps[n - 1];
          final top = tester.getTopLeft(buttonLabelled(primary)).dy;
          final bottom = tester
              .getBottomLeft(buttonLabelled(secondary ?? primary))
              .dy;
          final bar = bottom - top + barPadding;
          final inside = _insideScroll(primary);
          if (n == 1) {
            expect(inside, isTrue, reason: 'Welcome bar scrolls');
          }
          expect(inside, bar * 3 > 640, reason: 'step $n: bar $bar dp of 640');
          expect(tester.takeException(), isNull, reason: 'step $n');
          await tester.ensureVisible(buttonLabelled(primary));
          await tester.pumpAndSettle();
          expect(buttonLabelled(primary).hitTestable(), findsOneWidget);
        }
      },
    );

    onbTest(
      'V-ONB-15: at text 2.0 on 320 x 568 nothing is clipped on any step and '
      'every action can be scrolled into view',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester, size: const Size(320, 568), textScale: 2.0);
        for (var n = 1; n <= 6; n++) {
          if (n > 1) await advanceTo(tester, n);
          expectStep(tester, n);
          // A RenderFlex overflow is reported as an exception.
          expect(tester.takeException(), isNull, reason: 'step $n');
          final buttons = tester.widgetList<AppButton>(find.byType(AppButton));
          for (final b in buttons) {
            await tester.ensureVisible(buttonLabelled(b.label));
            await tester.pumpAndSettle();
            final rect = tester.getRect(buttonLabelled(b.label));
            expect(rect.left, greaterThanOrEqualTo(0), reason: b.label);
            expect(rect.right, lessThanOrEqualTo(320), reason: b.label);
            expect(rect.bottom, lessThanOrEqualTo(568), reason: b.label);
            expect(rect.top, greaterThanOrEqualTo(0), reason: b.label);
          }
        }
      },
    );

    onbTest('V-ONB-15: in landscape the action bar scrolls with the content', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester, size: const Size(740, 360));
      expect(_insideScroll(l10n.onboardingContinue), isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  // ---------------------------------------------------------------------------
  group('V-ONB-16 semantics', () {
    onbTest('V-ONB-16: the progress reads "Step n of 6" on every step', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      for (var n = 1; n <= 6; n++) {
        if (n > 1) await advanceTo(tester, n);
        expect(
          _nodesLabelled(tester, l10n.uiStepProgress(n, 6)),
          isNotEmpty,
          reason: 'step $n',
        );
      }
    }, semantics: true);

    onbTest(
      'V-ONB-16: each calendar source row is a radio with its selected state',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        await advanceTo(tester, 2);
        final groups = semanticsNodesWhere(
          tester,
          (_, d) =>
              d.role == SemanticsRole.radioGroup &&
              d.label == l10n.onbCalendarGroupLabel,
        );
        expect(groups, hasLength(1));
        for (final (name, checked) in [
          (l10n.onboardingCalendarApple, true),
          (l10n.onboardingCalendarGoogle, false),
          (l10n.onboardingCalendarMicrosoft, false),
        ]) {
          final nodes = _nodesLabelled(tester, name);
          expect(nodes, hasLength(1), reason: name);
          expect(
            nodes.single.flagsCollection.isInMutuallyExclusiveGroup,
            isTrue,
            reason: name,
          );
          expect(_checked(nodes.single), checked, reason: name);
        }
        await _tapRow(tester, l10n.onboardingCalendarGoogle);
        expect(
          _checked(
            _nodesLabelled(tester, l10n.onboardingCalendarGoogle).single,
          ),
          isTrue,
        );
        expect(
          _checked(_nodesLabelled(tester, l10n.onboardingCalendarApple).single),
          isFalse,
        );
      },
      semantics: true,
    );

    onbTest('V-ONB-16: each theme card is a mutually exclusive button with its '
        'selected state', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 6);
      final groups = semanticsNodesWhere(
        tester,
        (_, d) =>
            d.role == SemanticsRole.radioGroup &&
            d.label == l10n.appearanceColorSchemeLabel,
      );
      expect(groups, hasLength(1));
      for (final (name, selected) in [
        (l10n.appearanceColorSchemeEarth, true),
        (l10n.appearanceColorSchemeForest, false),
        (l10n.appearanceColorSchemeCoast, false),
        (l10n.appearanceColorSchemeDusk, false),
      ]) {
        final nodes = _nodesLabelled(
          tester,
          name,
        ).where((d) => d.flagsCollection.isInMutuallyExclusiveGroup).toList();
        expect(nodes, hasLength(1), reason: name);
        expect(nodes.single.flagsCollection.isButton, isTrue, reason: name);
        expect(_selected(nodes.single), selected, reason: name);
      }
      await _tapRow(tester, l10n.appearanceColorSchemeCoast);
      final coast = _nodesLabelled(
        tester,
        l10n.appearanceColorSchemeCoast,
      ).where((d) => d.flagsCollection.isInMutuallyExclusiveGroup);
      expect(coast.single, isNotNull);
      expect(_selected(coast.single), isTrue);
    }, semantics: true);
  });

  // ---------------------------------------------------------------------------
  group('A11Y-ONB accessibility', () {
    onbTest(
      'A11Y-ONB-1: the first Flutter screen of a fresh install is Welcome '
      'and heading focus announces it; replay starts at Welcome too',
      (tester) async {
        final log = AnnouncementLog(tester);
        final h = OnboardingHarness();
        await h.pumpApp(tester, settle: false);
        expect(find.text(l10n.onbWelcomeTitle), findsOneWidget);
        expect(find.byType(AppButton), findsWidgets);
        await settleStep(tester);
        expect(log.entries.where((e) => e.assertive), isEmpty);

        // Replay lands on Welcome as well.
        final replay = OnboardingHarness(settings: fxReplaySettings());
        await tester.pumpWidget(const SizedBox.shrink());
        await replay.pumpApp(tester);
        replay.settingsScope.replayOnboarding();
        await settleStep(tester);
        expectStep(tester, 1);
      },
      semantics: true,
    );

    onbTest(
      'A11Y-ONB-2: focus lands on the new heading after Continue and after '
      'Back, and the announcement names step, total and heading',
      (tester) async {
        final log = AnnouncementLog(tester);
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        await tapButton(tester, l10n.onboardingContinue);
        expect(_focusedHeadingStep(), 2);
        expect(_messages(log), contains('Step 2 of 6: Connect a calendar'));
        await tapBack(tester);
        expect(_focusedHeadingStep(), 1);
        expect(_messages(log).last, 'Step 1 of 6: Welcome to NavigateMyDay');
      },
      semantics: true,
    );

    onbTest(
      'A11Y-ONB-3: the Back chevron is a 48 x 48 button labelled "Back" on '
      'steps 2 to 6 and absent on step 1; the right spacer adds no node',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        expect(
          semanticsNodesWhere(
            tester,
            (_, d) => d.label == l10n.onboardingBackTooltip,
          ),
          isEmpty,
        );
        for (var n = 2; n <= 6; n++) {
          await advanceTo(tester, n);
          final nodes = semanticsNodesWhere(
            tester,
            (_, d) =>
                d.label == l10n.onboardingBackTooltip &&
                d.flagsCollection.isButton,
          );
          expect(nodes, hasLength(1), reason: 'step $n');
          expect(nodes.single.rect.width, greaterThanOrEqualTo(48));
          expect(nodes.single.rect.height, greaterThanOrEqualTo(48));
          expect(
            nodes.single.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );
        }
      },
      semantics: true,
    );

    onbTest(
      'A11Y-ONB-4: Welcome feature cards are merged text nodes, not buttons; '
      'Continue is at least 52 dp high',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        for (final (title, body) in [
          (l10n.onbFeatureNextTitle, l10n.onbFeatureNextBody),
          (l10n.onbFeaturePlacesTitle, l10n.onbFeaturePlacesBody),
          (l10n.onbFeatureGroupsTitle, l10n.onbFeatureGroupsBody),
        ]) {
          final nodes = _nodesLabelled(tester, title);
          expect(nodes, hasLength(1), reason: title);
          expect(nodes.single.label, contains(body), reason: 'merged');
          expect(nodes.single.flagsCollection.isButton, isFalse);
          expect(nodes.single.hasAction(SemanticsAction.tap), isFalse);
        }
        expect(
          tester.getSize(buttonLabelled(l10n.onboardingContinue)).height,
          greaterThanOrEqualTo(52),
        );
      },
      semantics: true,
    );

    onbTest('A11Y-ONB-4: "Join a shared group" is at least 52 dp high', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      expect(
        tester.getSize(buttonLabelled(l10n.onboardingJoinGroup)).height,
        greaterThanOrEqualTo(52),
      );
    });

    onbTest('A11Y-ONB-5: Calendar rows are a radio group "Calendar source" and '
        'Continue shows busy while the sign-in is open', (tester) async {
      final h = OnboardingHarness();
      final gate = Completer<void>();
      h.accounts.connectGate = gate;
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      expect(
        semanticsNodesWhere(
          tester,
          (_, d) =>
              d.role == SemanticsRole.radioGroup &&
              d.label == l10n.onbCalendarGroupLabel,
        ),
        hasLength(1),
      );
      await tester.tap(buttonLabelled(l10n.onboardingContinue));
      await tester.pump();
      final busy = semanticsNodesWhere(
        tester,
        (_, d) =>
            d.label == l10n.onboardingContinue &&
            d.value == l10n.uiLoading &&
            d.flagsCollection.isButton,
      );
      expect(busy, hasLength(1), reason: 'busy, still a button');
      gate.complete();
      await settleStep(tester);
    }, semantics: true);

    onbTest('A11Y-ONB-5: the inline failure is announced assertively and a '
        'cancelled prompt is silent', (tester) async {
      final log = AnnouncementLog(tester);
      final h = OnboardingHarness();
      h.accounts.connectResult = fxConnectCancelled;
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      log.clear();
      await tapButton(tester, l10n.onboardingContinue);
      expect(log.entries, isEmpty);
      h.accounts.connectResult = fxConnectFailed;
      await tapButton(tester, l10n.onboardingContinue);
      expect(log.entries.where((e) => e.assertive), hasLength(1));
      expect(
        log.entries.single.message,
        l10n.onbCalendarConnectError(l10n.onboardingCalendarApple),
      );
    });

    onbTest(
      'A11Y-ONB-6: Allow location is busy during the OS prompt and a denied '
      'answer is not announced',
      (tester) async {
        final log = AnnouncementLog(tester);
        final permissions = GatedPermissionService()
          ..locationRequestResult = AppPermissionStatus.denied
          ..notificationsRequestResult = AppPermissionStatus.denied;
        final h = OnboardingHarness(permissions: permissions);
        await h.pumpFlow(tester);
        await advanceTo(tester, 3);

        await tester.tap(buttonLabelled(l10n.onboardingContinue));
        await tester.pump();
        expect(
          semanticsNodesWhere(
            tester,
            (_, d) =>
                d.label == l10n.onboardingContinue && d.value == l10n.uiLoading,
          ),
          hasLength(1),
          reason: 'location busy',
        );
        log.clear();
        permissions.gate.complete();
        await settleStep(tester);
        expectStep(tester, 4);
        expect(_messages(log), [_announcement(4)], reason: 'no denial notice');
        expect(_focusedHeadingStep(), 4);

        // The gate is open now: Notifications answers at once. Not asserting
        // busy here (it has no time to show); denial is silent again.
        log.clear();
        await tapButton(tester, l10n.onboardingContinue);
        expectStep(tester, 5);
        expect(_messages(log), [_announcement(5)]);
      },
      semantics: true,
    );

    onbTest('A11Y-ONB-5: Skip is at least 52 dp high', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 2);
      expect(
        tester.getSize(buttonLabelled(l10n.onbSkip)).height,
        greaterThanOrEqualTo(52),
      );
    });

    onbTest('A11Y-ONB-6: Continue is at least 52 dp high on the Location '
        'step', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 3);
      expect(
        tester.getSize(buttonLabelled(l10n.onboardingContinue)).height,
        greaterThanOrEqualTo(52),
      );
    });

    onbTest('A11Y-ONB-6: Continue is at least 52 dp high on the Notifications '
        'step', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      await advanceTo(tester, 4);
      expect(
        tester.getSize(buttonLabelled(l10n.onboardingContinue)).height,
        greaterThanOrEqualTo(52),
      );
    });

    onbTest('A11Y-ONB-7: the Theme step re-themes live and focus survives the '
        're-theme; Finish is at least 52 dp', (tester) async {
      final h = OnboardingHarness();
      await h.pumpApp(tester);
      await advanceTo(tester, 6);
      expect(_focusedHeadingStep(), 6);
      expect(
        tester.getSize(buttonLabelled(l10n.onbFinish)).height,
        greaterThanOrEqualTo(52),
      );
      h.settingsScope.notifier.setColorScheme(AppColorScheme.dusk);
      await tester.pumpAndSettle();
      h.settingsScope.setThemePreference(AppThemePreference.dark);
      await tester.pumpAndSettle();
      expect(_focusedHeadingStep(), 6, reason: 'focus survives the re-theme');
      expectStep(tester, 6);
    });

    onbTest('A11Y-ONB-8: the semantics tree is complete from frame 0, and an '
        'action is tappable during the entrance', (tester) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester, settle: false);
      // Frame 0: nothing has animated yet.
      for (final text in [
        l10n.onbWelcomeTitle,
        l10n.onbFeatureGroupsTitle,
        l10n.onboardingContinue,
        l10n.onboardingJoinGroup,
      ]) {
        expect(_nodesLabelled(tester, text), isNotEmpty, reason: text);
      }
      // Tap Continue in the middle of the entrance.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(buttonLabelled(l10n.onboardingContinue));
      await settleStep(tester);
      expectStep(tester, 2);
    }, semantics: true);

    onbTest('A11Y-ONB-8: with Reduce Motion the semantics tree is complete at '
        'frame 0 and there is no Transform rise', (tester) async {
      final h = OnboardingHarness();
      h.configureView(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpWidget(h.settingsScope.app(const OnboardingFlow()));
      for (final text in [
        l10n.onbWelcomeTitle,
        l10n.onbFeatureNextTitle,
        l10n.onboardingContinue,
      ]) {
        expect(_nodesLabelled(tester, text), isNotEmpty, reason: text);
      }
      expect(
        find.descendant(
          of: find.byType(OnboardingEntrance),
          matching: find.byWidgetPredicate(
            (w) => w is Transform && w.transform.getTranslation().y != 0,
          ),
        ),
        findsNothing,
      );
      await settleStep(tester);
    }, semantics: true);

    onbTest(
      'A11Y-ONB-10: at text 2.0 on 320 x 568 the headings wrap to several '
      'lines and the content scrolls above the action bar without clipping',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        final oneLine = tester.getSize(find.text(l10n.onbWelcomeTitle)).height;
        await tester.pumpWidget(const SizedBox.shrink());

        final scaled = OnboardingHarness();
        await scaled.pumpFlow(
          tester,
          size: const Size(320, 568),
          textScale: 2.0,
        );
        final wrapped = tester.getSize(find.text(l10n.onbWelcomeTitle)).height;
        expect(wrapped, greaterThan(oneLine * 2), reason: 'wraps at 2.0');
        expect(tester.takeException(), isNull);
        // The content scrolls: the Welcome content is taller than the view.
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(OnboardingFlow),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(scroll.position.maxScrollExtent, greaterThan(0));
      },
    );
  });

  // ---------------------------------------------------------------------------
  group('accessibility guidelines on every step', () {
    for (final (name, check) in <(String, AccessibilityGuideline)>[
      ('Android tap target', androidTapTargetGuideline),
      ('iOS tap target', iOSTapTargetGuideline),
      ('labeled tap target', labeledTapTargetGuideline),
    ]) {
      onbTest('A11Y-ONB-3: every step meets the $name guideline', (
        tester,
      ) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester);
        for (var n = 1; n <= 6; n++) {
          if (n > 1) await advanceTo(tester, n);
          await expectLater(tester, meetsGuideline(check), reason: 'step $n');
        }
      }, semantics: true);
    }

    onbTest('A11Y-ONB-10: every step meets the text contrast guideline', (
      tester,
    ) async {
      final h = OnboardingHarness();
      await h.pumpFlow(tester);
      for (var n = 1; n <= 6; n++) {
        if (n > 1) await advanceTo(tester, n);
        await expectLater(
          tester,
          meetsGuideline(textContrastGuideline),
          reason: 'step $n',
        );
      }
    }, semantics: true);

    onbTest(
      'A11Y-ONB-10: at text scale 2.0 the tap-target guidelines still hold '
      'on every step',
      (tester) async {
        final h = OnboardingHarness();
        await h.pumpFlow(tester, size: const Size(393, 852), textScale: 2.0);
        for (var n = 1; n <= 6; n++) {
          if (n > 1) await advanceTo(tester, n);
          await expectLater(
            tester,
            meetsGuideline(androidTapTargetGuideline),
            reason: 'step $n',
          );
          await expectLater(
            tester,
            meetsGuideline(labeledTapTargetGuideline),
            reason: 'step $n',
          );
        }
      },
      semantics: true,
    );
  });
}
