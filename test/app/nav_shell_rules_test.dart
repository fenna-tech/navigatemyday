// Rule tests for the v2 shell: the three branches, the auto-hiding nav pill,
// Android back, the Assisted Care modes and the shell-level services
// (docs/design/v2/spec.md section 2: V-NAV-1, 5, 6, 9, 10..14, 16, 21, 22, 24,
// 25..28; a11y.md D-1 and A11Y-NAV-3..6, 7, 8, 12).
//
// The real `NavigateMyDayApp` runs over fakes (see support/shell_harness.dart).
// Time is the test clock: `tester.pump(Duration)` advances the idle timer.
//
// Known open points, deliberately not tested here: A11Y-NAV-11 (a sheet or
// hub title takes initial focus, R6/R8) and the device checks of V-NAV-12
// (which assistive tools set `accessibleNavigation`).
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_router.dart' show rootNavigatorKey;
import 'package:navigatemyday/app/app_routes.dart';

import '../support/back_button_finder.dart';

import 'package:navigatemyday/app/pill_visibility_controller.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/home/widgets/home_refresher.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/nav_pill.dart';

import '../ui/support/semantics_probe.dart';
import 'support/shell_harness.dart';

/// The legacy Settings rows overflow at 393 dp under the Ahem test font (R6
/// rebuilds them); tests that open Settings use a wider viewport.
const Size _settingsViewport = Size(520, 852);

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

/// The Home header gear (V-NAV-7): a 48 dp button labelled "Settings" with no
/// tooltip, so it is found by its icon's `AppPressable`.
Finder _homeGear() => find.ancestor(
  of: find.byIcon(AppIcons.settings.regular),
  matching: find.byType(AppPressable),
);

/// A scheduler that counts `initialize`, to prove the reminder coordinator and
/// tap handling start once.
class _CountingScheduler extends FakeNotificationScheduler {
  int initializeCalls = 0;

  @override
  Future<void> initialize({void Function(String payload)? onTap}) {
    initializeCalls++;
    return super.initialize(onTap: onTap);
  }
}

// -- Probes -------------------------------------------------------------------

/// The `visible` flag the shell passes to the pill (false = auto-hidden).
bool _shown(WidgetTester tester) => tester.widget<NavPill>(pillFinder).visible;

/// Restarts the idle timer from now: a pointer up in the empty corner.
Future<void> _restartIdle(WidgetTester tester) async {
  final gesture = await tester.startGesture(const Offset(2, 2));
  await gesture.up();
  await tester.pump();
}

/// Lets 5 s of idle pass, then the fade, so the pill is fully hidden.
Future<void> _hidePill(WidgetTester tester) async {
  await _restartIdle(tester);
  await tester.pump(AppMotion.pillIdle);
  await tester.pump(AppMotion.medium);
  expect(_shown(tester), isFalse);
  expect(pillOpacity(tester), 0.0);
}

/// Asserts the pill is still shown after [elapsed] and then hides within
/// 5 s of the last activity: used for "hidden only after a fresh 5 s".
Future<void> _expectFreshIdle(WidgetTester tester) async {
  // The restart happened at the last release, up to one route animation ago.
  await tester.pump(const Duration(milliseconds: 4000));
  expect(_shown(tester), isTrue, reason: 'still visible 4 s after release');
  await tester.pump(const Duration(milliseconds: 1500));
  expect(_shown(tester), isFalse, reason: 'hidden after a fresh 5 s');
}

int _branchIndex(WidgetTester tester) => tester
    .widget<StatefulNavigationShell>(find.byType(StatefulNavigationShell))
    .currentIndex;

FocusNode _pillNode(int index) => FocusManager.instance.rootScope.descendants
    .firstWhere((n) => n.debugLabel == 'NavPillItem$index');

/// Records the platform-channel calls; [_exits] picks `SystemNavigator.pop`
/// (the app would exit) out of them.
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

int _exits(List<String> platform) =>
    platform.where((c) => c == 'SystemNavigator.pop').length;

ScrollableState _scrollableOf(WidgetTester tester, Type page) =>
    tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(page, skipOffstage: false),
            matching: find.byType(Scrollable, skipOffstage: false),
          )
          .first,
    );

void _setAccessibleNavigation(WidgetTester tester, {required bool on}) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(accessibleNavigation: on);
}

void main() {
  group('V-NAV-1 branches and launch', () {
    shellTest('V-NAV-1: the shell opens on /home with Home selected and three '
        'branches in the order Places, Home, Events', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      expect(h.location, AppRoutes.home);
      expect(_branchIndex(tester), 1);
      expect(find.byType(HomePage), findsOneWidget);
      final shell = tester.widget<StatefulNavigationShell>(
        find.byType(StatefulNavigationShell),
      );
      expect(
        (shell.shellRouteContext.route as StatefulShellRoute).branches,
        hasLength(3),
      );

      // Branch i opens its own root: 0 Places, 1 Home, 2 Events.
      await tester.tap(pillItem(_l10n.navPillPlaces));
      await tester.pumpAndSettle();
      expect((h.location, _branchIndex(tester)), (AppRoutes.places, 0));
      await tester.tap(pillItem(_l10n.navPillEvents));
      await tester.pumpAndSettle();
      expect((h.location, _branchIndex(tester)), (AppRoutes.events, 2));
      await tester.tap(pillItem(_l10n.navPillHome));
      await tester.pumpAndSettle();
      expect((h.location, _branchIndex(tester)), (AppRoutes.home, 1));
    });

    shellTest(
      'V-NAV-1: a cold start after visiting Events lands on Home again',
      (tester) async {
        final first = ShellHarness();
        await first.pump(tester);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        expect(first.location, AppRoutes.events);

        // A new process: new container, same settings; nothing is restored.
        await tester.pumpWidget(const SizedBox.shrink());
        final second = ShellHarness();
        await second.pump(tester);
        expect(second.location, AppRoutes.home);
        expect(_branchIndex(tester), 1);
      },
    );
  });

  group('V-NAV-5 / V-NAV-21 switching branches', () {
    shellTest(
      'V-NAV-5: tapping an unselected item switches branch with no page '
      'transition, tapping the selected item does nothing',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pump();
        // One frame is enough: no animated page transition is running.
        expect(h.location, AppRoutes.events);
        expect(tester.hasRunningAnimations, isFalse);

        final before = tester.widgetList(find.byType(EventsPage)).length;
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.events);
        expect(tester.widgetList(find.byType(EventsPage)).length, before);
        expect(_branchIndex(tester), 2);
      },
    );

    shellTest(
      'V-NAV-21: the Home empty-state buttons go to the Events and Places '
      'branches',
      (tester) async {
        final h = ShellHarness(events: const []);
        await h.pump(tester);
        expect(find.text(_l10n.homeEmptyTitle), findsOneWidget);
        await tester.tap(find.text(_l10n.homeViewEvents));
        await tester.pumpAndSettle();
        expect((h.location, _branchIndex(tester)), (AppRoutes.events, 2));

        await tester.tap(pillItem(_l10n.navPillHome));
        await tester.pumpAndSettle();
        await tester.tap(find.text(_l10n.homeSavedPlaces));
        await tester.pumpAndSettle();
        expect((h.location, _branchIndex(tester)), (AppRoutes.places, 0));
      },
    );
  });

  group('V-NAV-6 section state', () {
    shellTest('V-NAV-6: Places search text survives a visit to Events', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester);
      await tester.tap(pillItem(_l10n.navPillPlaces));
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(PlacesPage),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'Work');
      await tester.pump();
      await tester.tap(pillItem(_l10n.navPillEvents));
      await tester.pumpAndSettle();
      await tester.tap(pillItem(_l10n.navPillPlaces));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, 'Work');
    });

    shellTest(
      'V-NAV-6: Events and Home scroll offsets survive branch switches',
      (tester) async {
        final h = ShellHarness(events: shellEvents(12));
        // A short viewport so Home and Events both scroll.
        await h.pump(tester, size: const Size(393, 500));
        final home = _scrollableOf(tester, HomePage);
        expect(home.position.maxScrollExtent, greaterThan(40));
        home.position.jumpTo(40);
        await tester.pump();

        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        final events = _scrollableOf(tester, EventsPage);
        expect(events.position.maxScrollExtent, greaterThan(300));
        events.position.jumpTo(300);
        await tester.pump();

        await tester.tap(pillItem(_l10n.navPillPlaces));
        await tester.pumpAndSettle();
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        expect(_scrollableOf(tester, EventsPage).position.pixels, 300);

        await tester.tap(pillItem(_l10n.navPillHome));
        await tester.pumpAndSettle();
        expect(_scrollableOf(tester, HomePage).position.pixels, 40);
      },
    );
  });

  group('V-NAV-9 / V-NAV-25 where the pill is shown', () {
    shellTest('V-NAV-9: the pill is shown on the three branch roots', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester);
      for (final path in [AppRoutes.home, AppRoutes.places, AppRoutes.events]) {
        h.router.go(path);
        await tester.pumpAndSettle();
        expect(pillFinder, findsOneWidget, reason: path);
        expect(pillFinder.hitTestable(), findsOneWidget, reason: path);
      }
    });

    shellTest(
      'V-NAV-9: a pushed page covers the pill and returning shows it again',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _settingsViewport);
        h.router.go(AppRoutes.settings);
        await tester.pumpAndSettle();
        expect(pillFinder.hitTestable(), findsNothing);
        rootNavigatorKey.currentState!.pop();
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(pillFinder.hitTestable(), findsOneWidget);
      },
    );

    shellTest(
      'V-NAV-9 / V-NAV-25: a sheet covers the pill and a tap there does not '
      'reach it',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await openRootSheet(tester);
        expect(pillFinder.hitTestable(), findsNothing);
        await tester.tapAt(pillRect(tester).center);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
      },
    );

    shellTest(
      'V-NAV-9 / V-NAV-25: a dialog covers the pill and a tap there does not '
      'reach it',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await openRootDialog(tester);
        expect(pillFinder.hitTestable(), findsNothing);
        await tester.tapAt(pillRect(tester).centerRight - const Offset(16, 0));
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
      },
    );

    shellTest(
      'V-NAV-9: the keyboard covers the pill and the idle timer is stopped',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pump();
        // The system keyboard is drawn over the bottom 300 dp, which holds the
        // pill (pill top 776 > 852 - 300).
        expect(pillRect(tester).top, greaterThan(852 - 300));
        await tester.pump(const Duration(seconds: 30));
        expect(_shown(tester), isTrue);
        tester.view.resetViewInsets();
        await tester.pump();
        await _expectFreshIdle(tester);
      },
    );

    shellTest('V-NAV-9: there is no pill in onboarding', (tester) async {
      final h = ShellHarness(hasOnboarded: false);
      await h.pump(tester);
      expect(h.location, AppRoutes.onboarding);
      expect(find.byType(OnboardingFlow), findsOneWidget);
      expect(pillFinder, findsNothing);
    });

    shellTest(
      'V-NAV-9: the pill sits 8 dp above the bottom safe area, centered',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, bottomInset: 34);
        final rect = pillRect(tester);
        expect(rect.bottom, 852 - 34 - AppSizes.navPillBottomGap);
        expect(rect.center.dx, closeTo(393 / 2, 0.01));
        expect(rect.width, 296);
      },
    );
  });

  group('V-NAV-10 / V-NAV-12 auto-hide', () {
    shellTest(
      'V-NAV-10: the pill is visible at 4.9 s and hidden at 5.0 s, fading '
      'over 200 ms',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        expect(h.location, AppRoutes.home);
        await _restartIdle(tester);
        await tester.pump(const Duration(milliseconds: 4900));
        expect(_shown(tester), isTrue);
        expect(pillOpacity(tester), 1.0);
        await tester.pump(const Duration(milliseconds: 100));
        expect(_shown(tester), isFalse);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pillOpacity(tester), allOf(greaterThan(0.0), lessThan(1.0)));
        await tester.pump(const Duration(milliseconds: 100));
        expect(pillOpacity(tester), 0.0);
      },
    );

    semanticsTest(
      'V-NAV-10 / A11Y-NAV-3: after 5 s the hidden pill keeps its three '
      'nodes with a tap action',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await _hidePill(tester);
        for (final label in [
          pillLabel('Places', 1),
          pillLabel('Home', 2),
          pillLabel('Events', 3),
        ]) {
          final nodes = semanticsNodesLabelled(tester, label);
          expect(nodes, hasLength(1), reason: label);
          expect(
            nodes.single.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
            reason: label,
          );
        }
      },
    );

    shellTest(
      'V-NAV-10: under Reduce Motion the pill hides and shows with no fade',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        await tester.pump();
        await _restartIdle(tester);
        await tester.pump(AppMotion.pillIdle);
        expect(_shown(tester), isFalse);
        expect(pillOpacity(tester), 0.0, reason: 'no fade frames');
        final gesture = await tester.startGesture(const Offset(2, 2));
        await tester.pump();
        expect(_shown(tester), isTrue);
        expect(pillOpacity(tester), 1.0, reason: 'shown at once');
        await gesture.up();
      },
    );

    shellTest(
      'V-NAV-12: with accessibleNavigation on the pill is still visible at '
      '30 s',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        _setAccessibleNavigation(tester, on: true);
        await tester.pump();
        await tester.pump(const Duration(seconds: 30));
        expect(_shown(tester), isTrue);
        expect(pillOpacity(tester), 1.0);
      },
    );

    shellTest(
      'V-NAV-12: turning accessibleNavigation off starts a fresh 5 s idle',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        _setAccessibleNavigation(tester, on: true);
        await tester.pump(const Duration(seconds: 30));
        _setAccessibleNavigation(tester, on: false);
        await tester.pump();
        await _expectFreshIdle(tester);
      },
    );

    shellTest(
      'V-NAV-12 / V-NAV-28: with Always show navigation on the pill is still '
      'visible at 30 s, and off it hides at 5 s',
      (tester) async {
        final h = ShellHarness(alwaysShowNavigation: true);
        await h.pump(tester);
        await tester.pump(const Duration(seconds: 30));
        expect(_shown(tester), isTrue);

        h.settings.setAlwaysShowNavigation(false);
        await tester.pump();
        await _expectFreshIdle(tester);
      },
    );

    shellTest(
      'V-NAV-12: a sheet open at 4 s holds the pill; closing it hides the '
      'pill only after a fresh 5 s',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await _restartIdle(tester);
        await tester.pump(const Duration(seconds: 4));
        await openRootSheet(tester);
        await tester.pump(const Duration(seconds: 20));
        expect(_shown(tester), isTrue);
        await closeTopOverlay(tester);
        expect(_shown(tester), isTrue);
        await _expectFreshIdle(tester);
      },
    );

    shellTest('V-NAV-12: a dialog holds the pill like a sheet', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      await _restartIdle(tester);
      await tester.pump(const Duration(seconds: 4));
      await openRootDialog(tester);
      await tester.pump(const Duration(seconds: 20));
      expect(_shown(tester), isTrue);
      await closeTopOverlay(tester);
      await _expectFreshIdle(tester);
    });

    shellTest('V-NAV-12: a pushed page holds the pill; returning shows it and '
        'restarts the timer', (tester) async {
      final h = ShellHarness();
      await h.pump(tester, size: _settingsViewport);
      await _hidePill(tester);
      await tester.tap(_homeGear());
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.settings);
      expect(_shown(tester), isTrue, reason: 'covered: restored and held');
      await tester.pump(const Duration(seconds: 30));
      expect(_shown(tester), isTrue);
      rootNavigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(_shown(tester), isTrue, reason: 'on return the pill is shown');
      await _expectFreshIdle(tester);
    });

    shellTest(
      'V-NAV-12: the app not being resumed holds the pill; resuming shows it '
      'and restarts the timer',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await _hidePill(tester);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(_shown(tester), isTrue);
        await tester.pump(const Duration(seconds: 30));
        expect(_shown(tester), isTrue);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(_shown(tester), isTrue);
        await _expectFreshIdle(tester);
      },
    );

    shellTest(
      'V-NAV-12: keyboard focus on a pill item holds the pill; losing focus '
      'restarts a fresh 5 s',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        _pillNode(1).requestFocus();
        await tester.pump();
        expect(_pillNode(1).hasFocus, isTrue);
        await tester.pump(const Duration(seconds: 30));
        expect(_shown(tester), isTrue);
        _pillNode(1).unfocus();
        await tester.pump();
        await _expectFreshIdle(tester);
      },
    );

    shellTest(
      'V-NAV-12: the coach mark hold keeps the pill visible and releases to a '
      'fresh 5 s',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        final hold = h.container.read(pillHoldVisibleProvider);
        hold.value = true;
        await tester.pump();
        await tester.pump(const Duration(seconds: 30));
        expect(_shown(tester), isTrue);
        hold.value = false;
        await tester.pump();
        await _expectFreshIdle(tester);
      },
    );

    shellTest(
      'V-NAV-12: with a persistent toast and Always show navigation both gone '
      'the pill hides after a fresh 5 s',
      (tester) async {
        final h = ShellHarness(alwaysShowNavigation: true);
        await h.pump(tester);
        h.container
            .read(toastControllerProvider)
            .show(
              kind: AppStatusKind.error,
              text: 'Could not save',
              actionLabel: 'Retry',
              onAction: () {},
            );
        await tester.pump();
        await tester.pump(const Duration(seconds: 30));
        expect(_shown(tester), isTrue);
        // Drop the always-on hold: the persistent toast still holds the pill.
        h.settings.setAlwaysShowNavigation(false);
        await tester.pump();
        expect(find.text('Retry'), findsOneWidget);
        // Toast timer restarts with persistTasks off; wait it out, then the
        // pill hides after its own fresh 5 s.
        await tester.pump(const Duration(seconds: 20));
        expect(find.text('Retry'), findsNothing);
        await tester.pump(const Duration(seconds: 6));
        expect(_shown(tester), isFalse);
      },
    );
  });

  group('V-NAV-11 restore triggers', () {
    shellTest(
      'V-NAV-11: a pointer down on content restores the pill before the row '
      'acts; the tap still reaches the row',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        await _hidePill(tester);

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Event 1')),
        );
        await tester.pump();
        expect(_shown(tester), isTrue, reason: 'restored on pointer down');
        expect(find.byType(EventDetailSheet), findsNothing);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.byType(EventDetailSheet), findsOneWidget);
        expect(h.location, AppRoutes.events);
      },
    );

    shellTest(
      'V-NAV-11 / A11Y-NAV-4: a tap in the hidden pill area reaches the row '
      'beneath it and restores the pill',
      (tester) async {
        final h = ShellHarness(events: shellEvents(12));
        await h.pump(tester);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        // Scroll so a row sits under the pill centre.
        final target = pillRect(tester).center;
        final scroll = _scrollableOf(tester, EventsPage);
        final row = find.text('Event 6');
        scroll.position.jumpTo(
          scroll.position.pixels + tester.getCenter(row).dy - target.dy,
        );
        await tester.pump();
        expect(tester.getRect(row).overlaps(pillRect(tester)), isTrue);
        await _hidePill(tester);

        final gesture = await tester.startGesture(
          Offset(tester.getRect(row).left + 10, target.dy),
        );
        await tester.pump();
        expect(_shown(tester), isTrue);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.byType(EventDetailSheet), findsOneWidget);
        expect(h.location, AppRoutes.events, reason: 'not a pill selection');
      },
    );

    shellTest('V-NAV-11: a scroll drag start restores the pill', (
      tester,
    ) async {
      final h = ShellHarness(events: shellEvents(12));
      await h.pump(tester);
      await tester.tap(pillItem(_l10n.navPillEvents));
      await tester.pumpAndSettle();
      await _hidePill(tester);
      final gesture = await tester.startGesture(const Offset(200, 400));
      await tester.pump();
      expect(_shown(tester), isTrue);
      await gesture.moveBy(const Offset(0, -80));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    shellTest('V-NAV-11: any key event restores the pill', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      await _hidePill(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(_shown(tester), isTrue);
    });

    shellTest('V-NAV-11 / A11Y-NAV-5: keyboard focus entering the hidden pill '
        'restores it', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      await _hidePill(tester);
      _pillNode(2).requestFocus();
      await tester.pump();
      expect(_shown(tester), isTrue);
      await tester.pump(AppMotion.medium);
      expect(pillOpacity(tester), 1.0);
    });

    semanticsTest(
      'V-NAV-11 / A11Y-NAV-5: a semantic tap on a hidden item restores the '
      'pill and switches branch',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await _hidePill(tester);
        final node = semanticsNodesLabelled(tester, pillLabel('Events', 3));
        tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
          node.single.id,
          SemanticsAction.tap,
        );
        await tester.pumpAndSettle();
        expect(_shown(tester), isTrue);
        expect(h.location, AppRoutes.events);
        expect(pillOpacity(tester), 1.0);
      },
    );

    semanticsTest(
      'A11Y-NAV-5: accessibility focus on a hidden item restores the pill',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await _hidePill(tester);
        final node = semanticsNodesLabelled(tester, pillLabel('Places', 1));
        tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
          node.single.id,
          SemanticsAction.didGainAccessibilityFocus,
        );
        await tester.pump();
        expect(_shown(tester), isTrue);
        expect(h.location, AppRoutes.home, reason: 'focus does not select');
      },
    );

    shellTest('V-NAV-11: a hidden pill returns over AppMotion.medium', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester);
      await _hidePill(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(pillOpacity(tester), allOf(greaterThan(0.0), lessThan(1.0)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(pillOpacity(tester), 1.0);
    });

    shellTest('V-NAV-11: resuming the app restores a hidden pill', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester);
      await _hidePill(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(_shown(tester), isTrue);
    });

    shellTest('V-NAV-11: returning to a branch root restores a hidden pill', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester, size: _settingsViewport);
      await _hidePill(tester);
      h.router.go(AppRoutes.settings);
      await tester.pumpAndSettle();
      h.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.home);
      expect(_shown(tester), isTrue);
    });
  });

  group('A11Y-NAV-10 focus stays on the pill item', () {
    Future<void> activate(WidgetTester tester, int index) async {
      _pillNode(index).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }

    shellTest(
      'A11Y-NAV-10: activating a pill item of an already visited branch '
      'switches branch and keeps focus on that item',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        await activate(tester, 1);
        expect(h.location, AppRoutes.home);
        expect(_pillNode(1).hasFocus, isTrue);
        await activate(tester, 2);
        expect(h.location, AppRoutes.events);
        expect(_pillNode(2).hasFocus, isTrue);
      },
    );

    // BUG: A11Y-NAV-10 the first visit to Places or Events moves focus from
    // the pill item to that branch's route scope (the branch navigator
    // pushes its first route and `ModalRoute.didPush` takes focus). Revisits
    // keep focus.
    shellTest('A11Y-NAV-10: activating a pill item of a branch never '
        'shown before keeps focus on that item', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      await activate(tester, 2);
      expect(h.location, AppRoutes.events);
      expect(_pillNode(2).hasFocus, isTrue);
    });
  });

  group('V-NAV-13 constant layout', () {
    shellTest(
      'V-NAV-13: hiding the pill changes neither the scroll extent nor the '
      'row positions',
      (tester) async {
        final h = ShellHarness(events: shellEvents(12));
        await h.pump(tester, bottomInset: 34);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        final scroll = _scrollableOf(tester, EventsPage);
        final extentShown = scroll.position.maxScrollExtent;
        final rowShown = tester.getRect(find.text('Event 1'));
        final pillShown = pillRect(tester);

        await _hidePill(tester);
        expect(scroll.position.maxScrollExtent, extentShown);
        expect(tester.getRect(find.text('Event 1')), rowShown);
        expect(pillRect(tester), pillShown);

        await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();
        expect(scroll.position.maxScrollExtent, extentShown);
        expect(tester.getRect(find.text('Event 1')), rowShown);
      },
    );
  });

  group('V-NAV-16 Android back', () {
    shellTest('V-NAV-16: back from Events goes to Home and does not exit', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester);
      final platform = _recordPlatformCalls(tester);
      await tester.tap(pillItem(_l10n.navPillEvents));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.home);
      expect(_exits(platform), 0);
    });

    shellTest('V-NAV-16: back from Places goes to Home', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      final platform = _recordPlatformCalls(tester);
      await tester.tap(pillItem(_l10n.navPillPlaces));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.home);
      expect(_exits(platform), 0);
    });

    shellTest('V-NAV-16: back from Home exits the app', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      final platform = _recordPlatformCalls(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.home);
      expect(_exits(platform), 1);
    });

    shellTest(
      'V-NAV-16: back closes a sheet first, then goes Events to Home, then '
      'exits',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        final platform = _recordPlatformCalls(tester);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        await openRootSheet(tester);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Probe sheet'), findsNothing);
        expect(h.location, AppRoutes.events, reason: 'the sheet took the back');

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(_exits(platform), 0);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(_exits(platform), 1);
      },
    );

    shellTest('V-NAV-16: back closes a dialog first', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      await tester.tap(pillItem(_l10n.navPillEvents));
      await tester.pumpAndSettle();
      await openRootDialog(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Probe dialog'), findsNothing);
      expect(h.location, AppRoutes.events);
    });

    shellTest(
      'V-NAV-16: back from a pushed page returns to Home, not out of the app',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _settingsViewport);
        final platform = _recordPlatformCalls(tester);
        await tester.tap(_homeGear());
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.settings);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(find.byType(HomePage), findsOneWidget);
        expect(_exits(platform), 0);
      },
    );
  });

  group('V-NAV-22 / V-AC-4 Assisted Care modes', () {
    shellTest('V-NAV-22 (a): with Assisted Care off the shell is normal', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(AssistedCareHomePage), findsNothing);
      expect(pillFinder, findsOneWidget);
    });

    shellTest(
      'V-NAV-22 (b) / V-AC-4: with Assisted Care and the pill on, AC Home is '
      'the Home branch and Events and Places stay reachable',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: true);
        await h.pump(tester);
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(find.byType(HomePage), findsNothing);
        expect(pillFinder, findsOneWidget);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        expect((h.location, _branchIndex(tester)), (AppRoutes.events, 2));
        expect(find.byType(EventsPage), findsOneWidget);
        await tester.tap(pillItem(_l10n.navPillPlaces));
        await tester.pumpAndSettle();
        expect((h.location, _branchIndex(tester)), (AppRoutes.places, 0));
        await tester.tap(pillItem(_l10n.navPillHome));
        await tester.pumpAndSettle();
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
      },
    );

    shellTest(
      'V-NAV-22 (c) / V-AC-4: with Assisted Care and the pill off, AC Home is '
      'the only screen: no pill, and /places and /events go to /home',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: false);
        await h.pump(tester);
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(pillFinder, findsNothing);

        h.router.go(AppRoutes.places);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        h.router.go(AppRoutes.events);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        h.router.go('${AppRoutes.places}/anything');
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
      },
    );

    shellTest(
      'V-NAV-22 (c) / V-AC-2: the AC gear (48 dp) is the way out to Settings '
      'and back returns to AC Home',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: false);
        await h.pump(tester, size: _settingsViewport);
        final gear = find.byTooltip(_l10n.assistedCareSettingsTooltip);
        expect(tester.getSize(gear).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(gear).height, greaterThanOrEqualTo(48));
        await tester.tap(gear);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.settings);
        await tester.tap(largeTitleBackButton());
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
      },
    );

    shellTest(
      'V-NAV-22: turning Assisted Care without the pill on while on Events '
      'sends the user Home and removes the pill',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        h.settings.setAssistedCareEnabled(true);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(pillFinder, findsNothing);
      },
    );

    shellTest('V-NAV-22: turning the pill on in Assisted Care shows it without '
        'leaving Home', (tester) async {
      final h = ShellHarness(assistedCare: true, showPageBar: false);
      await h.pump(tester);
      expect(pillFinder, findsNothing);
      h.settings.setShowPageBar(true);
      await tester.pumpAndSettle();
      expect(pillFinder, findsOneWidget);
      expect(h.location, AppRoutes.home);
    });

    shellTest('V-NAV-22: back from AC Home with no pill exits the app', (
      tester,
    ) async {
      final h = ShellHarness(assistedCare: true, showPageBar: false);
      await h.pump(tester);
      final platform = _recordPlatformCalls(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.home);
      expect(_exits(platform), 1);
    });
  });

  group('V-NAV-24 shell-level services', () {
    for (final mode in [
      ('normal', false, false),
      ('Assisted Care with the pill', true, true),
      ('Assisted Care without the pill', true, false),
    ]) {
      shellTest(
        'V-NAV-24: in ${mode.$1} mode the reminder tap handler starts once and '
        'the refreshers are mounted once',
        (tester) async {
          final scheduler = _CountingScheduler();
          final h = ShellHarness(
            assistedCare: mode.$2,
            showPageBar: mode.$3,
            overrides: [
              notificationSchedulerProvider.overrideWithValue(scheduler),
            ],
          );
          await h.pump(tester);
          expect(scheduler.initializeCalls, 1);
          expect(find.byType(NowRefresher), findsOneWidget);
          expect(find.byType(HomeRefresher), findsOneWidget);
          if (pillFinder.evaluate().isNotEmpty) {
            await tester.tap(pillItem(_l10n.navPillEvents));
            await tester.pumpAndSettle();
            await tester.tap(pillItem(_l10n.navPillHome));
            await tester.pumpAndSettle();
          }
          expect(
            scheduler.initializeCalls,
            1,
            reason: 'leaving a branch never restarts the shell services',
          );
          expect(find.byType(NowRefresher), findsOneWidget);
        },
      );
    }

    shellTest(
      'V-NAV-24: in AC no-pill mode the events listener stays alive and '
      '"now" still advances on resume',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: false);
        await h.pump(tester);
        expect(find.byType(EventsPage, skipOffstage: false), findsNothing);
        expect(h.container.read(eventsProvider.exists), isTrue);

        final before = h.container.read(currentNowProvider);
        h.clock.current = h.clock.current.add(const Duration(hours: 2));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        final after = h.container.read(currentNowProvider);
        expect(after.difference(before), const Duration(hours: 2));
        expect(h.container.read(eventsProvider.exists), isTrue);
      },
    );
  });

  group('V-NAV-26 reading and focus order', () {
    semanticsTest(
      'V-NAV-26: the pill is last in the reading order on Home, Events and '
      'Places, also when hidden',
      (tester) async {
        final h = ShellHarness(events: shellEvents(6));
        await h.pump(tester);
        for (final item in [
          (_l10n.navPillHome, false),
          (_l10n.navPillEvents, false),
          (_l10n.navPillPlaces, false),
          (_l10n.navPillHome, true),
        ]) {
          await tester.tap(pillItem(item.$1));
          await tester.pumpAndSettle();
          if (item.$2) await _hidePill(tester);
          final order = tester.semantics
              .simulatedAccessibilityTraversal()
              .map((n) => n.getSemanticsData().label)
              .where((l) => l.isNotEmpty)
              .toList();
          final tail = order.sublist(order.length - 3);
          expect(tail, [
            pillLabel('Places', 1),
            pillLabel('Home', 2),
            pillLabel('Events', 3),
          ], reason: '${item.$1} hidden=${item.$2}');
          expect(
            order.take(order.length - 3).any((l) => l.contains(', tab ')),
            isFalse,
          );
        }
      },
    );

    shellTest(
      'V-NAV-26 / A11Y-NAV-7: with a hardware keyboard Tab reaches the pill '
      'items last, in order, and the pill is not the first stop',
      (tester) async {
        final h = ShellHarness(events: shellEvents(3));
        await h.pump(tester);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        final seen = <String>[];
        for (var i = 0; i < 80; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final label = FocusManager.instance.primaryFocus?.debugLabel ?? '';
          seen.add(label);
          if (label == 'NavPillItem2') break;
        }
        expect(seen.last, 'NavPillItem2', reason: 'Tab reaches the pill');
        expect(seen.first, isNot(startsWith('NavPillItem')));
        final pillStops = seen.where((l) => l.startsWith('NavPillItem'));
        expect(pillStops, ['NavPillItem0', 'NavPillItem1', 'NavPillItem2']);
        expect(seen.sublist(seen.length - 3), [
          'NavPillItem0',
          'NavPillItem1',
          'NavPillItem2',
        ], reason: 'the pill is the last stop');
      },
    );
  });

  group('V-NAV-27 / V-NAV-28 toasts and the pill', () {
    shellTest(
      'V-NAV-27: a toast sits above the pill and does not overlap it, shown '
      'or hidden',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, bottomInset: 34);
        h.container
            .read(toastControllerProvider)
            .show(kind: AppStatusKind.info, text: 'Saved');
        await tester.pumpAndSettle();
        final toast = tester.getRect(find.byType(AppToast));
        final pill = pillRect(tester);
        expect(toast.bottom, lessThanOrEqualTo(pill.top));
        expect(
          pill.top - toast.bottom,
          closeTo(AppSpacing.lg, 1),
          reason: 'one AppSpacing.lg above the pill top',
        );
        expect(toast.overlaps(pill), isFalse);

        await tester.pump(const Duration(seconds: 2));
        await _hidePill(tester);
        expect(find.byType(AppToast), findsNothing, reason: 'toast timed out');
        h.container
            .read(toastControllerProvider)
            .show(kind: AppStatusKind.info, text: 'Saved again');
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(AppToast)).bottom,
          lessThanOrEqualTo(pill.top),
          reason: 'the clearance does not change while the pill is hidden',
        );
        h.container.read(toastControllerProvider).clear();
        await tester.pump();
      },
    );

    shellTest('V-NAV-27: a toast never blocks a pill tap', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      h.container
          .read(toastControllerProvider)
          .show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pumpAndSettle();
      expect(find.byType(AppToast), findsOneWidget);
      await tester.tap(pillItem(_l10n.navPillEvents));
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.events);
    });

    shellTest('V-NAV-27: a toast never blocks the Home gear', (tester) async {
      final h = ShellHarness();
      await h.pump(tester, size: _settingsViewport);
      h.container
          .read(toastControllerProvider)
          .show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pumpAndSettle();
      await tester.tap(_homeGear());
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.settings);
    });

    shellTest('V-NAV-27: on a pushed page (no pill) the toast clearance is 0', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester, size: _settingsViewport, bottomInset: 34);
      h.router.go(AppRoutes.settings);
      await tester.pumpAndSettle();
      h.container
          .read(toastControllerProvider)
          .show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pumpAndSettle();
      expect(
        h.container.read(toastBottomClearanceProvider).value,
        0,
        reason: 'no pill under a pushed page',
      );
      expect(
        tester.getRect(find.byType(AppToast)).bottom,
        closeTo(852 - 34 - AppSpacing.lg, 1),
      );
      h.container.read(toastControllerProvider).clear();
      await tester.pump();
      h.container.read(toastControllerProvider).clear();
      await tester.pump();
      h.container.read(toastControllerProvider).clear();
      await tester.pump();
    });

    shellTest('V-NAV-27: in AC no-pill mode the toast clearance is 0', (
      tester,
    ) async {
      final h = ShellHarness(assistedCare: true, showPageBar: false);
      await h.pump(tester);
      expect(h.container.read(toastBottomClearanceProvider).value, 0);
    });

    shellTest(
      'V-NAV-27: the shell publishes pill height + gap (the host adds the '
      'safe inset and AppSpacing.lg itself)',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, bottomInset: 34);
        expect(
          h.container.read(toastBottomClearanceProvider).value,
          pillRect(tester).height + AppSizes.navPillBottomGap,
        );
      },
    );

    shellTest(
      'V-NAV-28: with Always show navigation on, a Retry toast and the pill '
      'both stay at 30 s and the toast has a 48 dp Dismiss',
      (tester) async {
        final h = ShellHarness(alwaysShowNavigation: true);
        await h.pump(tester);
        h.container
            .read(toastControllerProvider)
            .show(
              kind: AppStatusKind.error,
              text: 'Could not save',
              actionLabel: 'Retry',
              onAction: () {},
            );
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 30));
        expect(find.text('Retry'), findsOneWidget);
        expect(find.text(_l10n.uiDismiss), findsOneWidget);
        expect(_shown(tester), isTrue);
        final dismiss = find.widgetWithText(AppButton, _l10n.uiDismiss);
        expect(tester.getSize(dismiss).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(dismiss).width, greaterThanOrEqualTo(48));

        await tester.tap(dismiss);
        await tester.pumpAndSettle();
        expect(find.text('Could not save'), findsNothing);
      },
    );

    shellTest(
      'V-NAV-28: with Always show navigation off, an action toast times out '
      'and the pill hides at 5 s',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        h.container
            .read(toastControllerProvider)
            .show(
              kind: AppStatusKind.error,
              text: 'Could not save',
              actionLabel: 'Retry',
              onAction: () {},
            );
        await tester.pumpAndSettle();
        expect(find.text(_l10n.uiDismiss), findsNothing);
        await tester.pump(const Duration(seconds: 12));
        expect(find.text('Could not save'), findsNothing);
        expect(_shown(tester), isFalse);
      },
    );

    shellTest(
      'V-NAV-28: Always show navigation does not change where the pill is '
      'shown (hidden under a pushed page)',
      (tester) async {
        final h = ShellHarness(alwaysShowNavigation: true);
        await h.pump(tester, size: _settingsViewport);
        h.router.go(AppRoutes.settings);
        await tester.pumpAndSettle();
        expect(pillFinder.hitTestable(), findsNothing);
      },
    );
  });
}
