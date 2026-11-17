// Router rule tests for the Settings tree (docs/design/v2/spec.md section 2.1
// route table, V-SET-1, V-SET-3, V-SET-12, V-NAV-7). The real
// `NavigateMyDayApp` runs over fakes (support/shell_harness.dart), so the
// shell, the root navigator and the real pages are all in play.
//
// Text is the Ahem test font, so every page is also pumped at 393 dp here:
// `tester.takeException()` must stay null (no overflow) on each.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/pages/about_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/assisted_care_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/calendars_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/navigation_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/reminders_settings_page.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/ui/nav_pill.dart';

import '../support/back_button_finder.dart';
import 'support/shell_harness.dart';

/// Every Settings route with the page it builds, in root order.
final List<({String path, Type page, String title})> _routes = [
  (
    path: AppRoutes.settingsNavigation,
    page: NavigationSettingsPage,
    title: 'Navigation',
  ),
  (
    path: AppRoutes.settingsReminders,
    page: RemindersSettingsPage,
    title: 'Reminders',
  ),
  (
    path: AppRoutes.settingsCalendars,
    page: CalendarsSettingsPage,
    title: 'Calendars',
  ),
  (
    path: AppRoutes.settingsAssistedCare,
    page: AssistedCareSettingsPage,
    title: 'Assisted Care',
  ),
  (
    path: AppRoutes.settingsAppearance,
    page: AppearancePage,
    title: 'Appearance',
  ),
  (
    path: AppRoutes.settingsAbout,
    page: AboutSettingsPage,
    title: 'About & support',
  ),
];

/// The last matched route: a pushed page (`context.push`) does not change
/// `currentConfiguration.uri`, but it is the last match.
String _location(ShellHarness h) =>
    h.router.routerDelegate.currentConfiguration.last.matchedLocation;

/// The pages in the router stack, as matched locations (shell matches are
/// flattened into the pages they hold).
List<String> _stack(ShellHarness h) {
  Iterable<String> flat(List<RouteMatchBase> matches) sync* {
    for (final m in matches) {
      if (m is ShellRouteMatch) {
        yield* flat(m.matches);
      } else {
        yield m.matchedLocation;
      }
    }
  }

  return flat(h.router.routerDelegate.currentConfiguration.matches).toList();
}

ScrollableState _scrollableOf(WidgetTester tester, Type page) =>
    tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(page, skipOffstage: false),
            matching: find.byType(Scrollable, skipOffstage: false),
          )
          .first,
    );

Future<void> _openSettingsFromGear(WidgetTester tester) async {
  final gear = find.bySemanticsLabel('Settings');
  await tester.tap(gear.first);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(largeTitleBackButton());
  await tester.pumpAndSettle();
}

/// The system back (Android back, iOS edge swipe): pops the top route. Used
/// where the chevron is scrolled out of view (the large title scrolls) or the
/// page has no large-title bar yet (the Groups hub, R8).
Future<void> _systemBack(ShellHarness h, WidgetTester tester) async {
  h.router.pop();
  await tester.pumpAndSettle();
}

void main() {
  group('Settings routes', () {
    shellTest(
      'V-SET-1: each root row pushes its route over Settings and the back '
      'chevron returns to the root (real shell, 393 dp)',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await _openSettingsFromGear(tester);
        expect(find.byType(SettingsPage), findsOneWidget);
        expect(_location(h), AppRoutes.settings);
        expect(tester.takeException(), isNull);

        for (final route in _routes) {
          await tester.tap(find.text(route.title));
          await tester.pumpAndSettle();
          expect(_location(h), route.path, reason: route.title);
          expect(find.byType(route.page), findsOneWidget, reason: route.title);
          expect(tester.takeException(), isNull, reason: route.title);
          // Same back chevron (48 dp) and large title as every page.
          final back = largeTitleBackButton();
          expect(tester.getSize(back).width, greaterThanOrEqualTo(48));
          expect(tester.getSize(back).height, greaterThanOrEqualTo(48));
          // No pill on a pushed page.
          expect(find.byType(NavPill), findsNothing, reason: route.title);

          await _back(tester);
          expect(_location(h), AppRoutes.settings, reason: route.title);
          expect(find.byType(SettingsPage), findsOneWidget);
        }

        // Settings back returns to Home.
        await _back(tester);
        expect(_location(h), AppRoutes.home);
        expect(find.byType(SettingsPage), findsNothing);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );

    shellTest(
      'V-SET-3: subpages are pushed with the same back chevron and large '
      'title, and the root and subpages start at the top again after a pop',
      (tester) async {
        // Short enough that the root and Appearance scroll.
        final h = ShellHarness();
        await h.pump(tester, size: const Size(393, 360));
        await _openSettingsFromGear(tester);

        // Root: scroll, leave, come back: top.
        final root = _scrollableOf(tester, SettingsPage);
        expect(root.position.maxScrollExtent, greaterThan(40));
        root.position.jumpTo(root.position.maxScrollExtent);
        await tester.pump();
        expect(
          _scrollableOf(tester, SettingsPage).position.pixels,
          greaterThan(0),
        );
        await _systemBack(h, tester);
        expect(find.byType(SettingsPage), findsNothing);
        await _openSettingsFromGear(tester);
        expect(_scrollableOf(tester, SettingsPage).position.pixels, 0);

        // Subpage: same (the row is below the fold: push by route).
        unawaited(h.router.push(AppRoutes.settingsAppearance));
        await tester.pumpAndSettle();
        final page = _scrollableOf(tester, AppearancePage);
        expect(page.position.maxScrollExtent, greaterThan(40));
        page.position.jumpTo(page.position.maxScrollExtent);
        await tester.pump();
        expect(
          _scrollableOf(tester, AppearancePage).position.pixels,
          greaterThan(0),
        );
        await _systemBack(h, tester);
        expect(find.byType(AppearancePage), findsNothing);
        unawaited(h.router.push(AppRoutes.settingsAppearance));
        await tester.pumpAndSettle();
        expect(_scrollableOf(tester, AppearancePage).position.pixels, 0);
      },
    );

    shellTest(
      'V-SET-3: the calendar picker route is /home/settings/calendars/choose '
      'and its back returns to Calendars',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        h.router.go(AppRoutes.settingsCalendars);
        await tester.pumpAndSettle();
        expect(find.byType(CalendarsSettingsPage), findsOneWidget);

        await tester.tap(find.text('Choose calendars'));
        await tester.pumpAndSettle();
        expect(
          AppRoutes.settingsCalendarPicker,
          '/home/settings/calendars/choose',
        );
        expect(_location(h), '/home/settings/calendars/choose');
        expect(find.byType(CalendarPickerPage), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(find.byType(NavPill), findsNothing);

        await _back(tester);
        expect(_location(h), AppRoutes.settingsCalendars);
        expect(find.byType(CalendarsSettingsPage), findsOneWidget);
      },
    );

    shellTest('V-SET-3: a deep link to /home/settings/appearance yields Home > '
        'Settings > Appearance, and back twice reaches Home', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      h.router.go(AppRoutes.settingsAppearance);
      await tester.pumpAndSettle();
      expect(find.byType(AppearancePage), findsOneWidget);
      expect(_stack(h), [
        AppRoutes.home,
        AppRoutes.settings,
        AppRoutes.settingsAppearance,
      ]);

      await _back(tester);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(_location(h), AppRoutes.settings);

      await _back(tester);
      expect(find.byType(SettingsPage), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
      expect(_location(h), AppRoutes.home);
    });

    shellTest(
      'V-SET-3: every Settings route is a deep link with Home > Settings '
      'under it',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        for (final route in [
          ..._routes.map((r) => (path: r.path, page: r.page)),
          (path: AppRoutes.settingsCalendarPicker, page: CalendarPickerPage),
        ]) {
          h.router.go(route.path);
          await tester.pumpAndSettle();
          expect(find.byType(route.page), findsOneWidget, reason: route.path);
          final stack = _stack(h);
          expect(stack.first, AppRoutes.home, reason: route.path);
          expect(stack, contains(AppRoutes.settings), reason: route.path);
          expect(stack.last, route.path, reason: route.path);
          expect(tester.takeException(), isNull, reason: route.path);
        }
      },
    );

    shellTest(
      'V-SET-12: the Groups row opens the hub at /home/settings/groups, and '
      'back goes to Settings, then Home',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        await _openSettingsFromGear(tester);
        expect(find.text('No groups'), findsOneWidget);

        await tester.tap(find.text('Groups'));
        await tester.pumpAndSettle();
        expect(AppRoutes.groups, '/home/settings/groups');
        expect(_location(h), '/home/settings/groups');
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(_stack(h), [
          AppRoutes.home,
          AppRoutes.settings,
          AppRoutes.groups,
        ]);

        await _systemBack(h, tester);
        expect(find.byType(SettingsPage), findsOneWidget);
        await _back(tester);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );
  });
}
