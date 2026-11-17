// Rule tests for the v2 go_router configuration (docs/design/v2/spec.md
// section 2.1 and 2.5: V-NAV-7, 8, 18, 19, 20, 22; section 11: V-AC-2, 3, 4,
// 10). The real `NavigateMyDayApp` runs over fakes (support/shell_harness.dart).
//
// The legacy Settings, Groups and onboarding screens overflow at 393 dp under
// the Ahem test font (R6, R8 and R9 rebuild them), so these tests use a wider
// viewport; the pill and router behavior does not depend on the width.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';

import '../support/back_button_finder.dart';

import 'package:navigatemyday/app/pending_reminder_event.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/data/links/deep_link_source.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

import 'support/shell_harness.dart';

const Size _wide = Size(520, 852);

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

/// Emits [uri] as soon as it is listened to, like a cold-start link.
class _ColdLinks implements DeepLinkSource {
  _ColdLinks(this.uri);

  final Uri uri;

  @override
  Stream<Uri> get links => Stream<Uri>.multi((c) {
    c.add(uri);
  });
}

/// A sync repository whose refresh can be held back once a test sets [gate].
class _GatedRepository extends FakeCalendarSyncRepository {
  _GatedRepository({super.events});

  Completer<void>? gate;

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) async {
    final g = gate;
    if (g != null) {
      refreshes.add((source: source, calendarIds: Set.of(calendarIds)));
      await g.future;
    }
    return super.refresh(source, calendarIds, nowUtc: nowUtc);
  }
}

const String _link = 'https://fenna.tech/join/ABC123';

/// The code in the Join sheet that a join link opens on the hub (V-GR-18).
String _codeField(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

ScrollableState _scrollableOf(WidgetTester tester, Type page) =>
    tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(page, skipOffstage: false),
            matching: find.byType(Scrollable, skipOffstage: false),
          )
          .first,
    );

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

/// Every route path in the table, joined with its parents.
List<String> _allPaths(List<RouteBase> routes, [String prefix = '']) => [
  for (final route in routes) ...[
    if (route is GoRoute) ...[
      () {
        final path = route.path.startsWith('/')
            ? route.path
            : '$prefix/${route.path}';
        return path;
      }(),
      ..._allPaths(
        route.routes,
        route.path.startsWith('/') ? route.path : '$prefix/${route.path}',
      ),
    ] else
      ..._allPaths(route.routes, prefix),
  ],
];

/// Opens a sheet and a dialog above the current page, as an editor and a
/// confirmation would.
Future<void> _openSheetAndDialog(WidgetTester tester) async {
  await openRootSheet(tester, text: 'Probe sheet');
  await openRootDialog(tester, text: 'Probe dialog');
  expect(find.text('Probe sheet'), findsOneWidget);
  expect(find.text('Probe dialog'), findsOneWidget);
}

void _expectOverlaysGone() {
  expect(find.text('Probe sheet'), findsNothing);
  expect(find.text('Probe dialog'), findsNothing);
}

void main() {
  group('V-NAV-7 Settings from the Home gear', () {
    shellTest(
      'V-NAV-7: the Home gear (48 dp, "Settings") pushes /home/settings and '
      'the back chevron (48 dp) returns to Home with its scroll kept',
      (tester) async {
        final h = ShellHarness(events: shellEvents(6));
        await h.pump(tester, size: const Size(520, 500));
        final scroll = _scrollableOf(tester, HomePage);
        expect(scroll.position.maxScrollExtent, greaterThan(60));
        scroll.position.jumpTo(60);
        await tester.pump();

        // The gear scrolled off the top at 60? Scroll back for the tap, then
        // restore the offset through the same position.
        // The v2 gear has a "Settings" semantics label and no tooltip.
        final gear = find.ancestor(
          of: find.byIcon(AppIcons.settings.regular),
          matching: find.byType(AppPressable),
        );
        if (!tester.any(gear.hitTestable())) {
          scroll.position.jumpTo(0);
          await tester.pump();
        }
        final offset = scroll.position.pixels;
        expect(tester.getSize(gear).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(gear).height, greaterThanOrEqualTo(48));
        await tester.tap(gear);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.settings);
        expect(find.byType(SettingsPage), findsOneWidget);
        expect(_stack(h), [AppRoutes.home, AppRoutes.settings]);

        final back = largeTitleBackButton();
        expect(tester.getSize(back).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(back).height, greaterThanOrEqualTo(48));
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(find.byType(SettingsPage), findsNothing);
        expect(_scrollableOf(tester, HomePage).position.pixels, offset);
      },
    );

    shellTest(
      'V-NAV-7: Home scroll below the gear is unchanged after a visit to '
      'Settings',
      (tester) async {
        final h = ShellHarness(events: shellEvents(6));
        await h.pump(tester, size: const Size(520, 500));
        final scroll = _scrollableOf(tester, HomePage);
        scroll.position.jumpTo(scroll.position.maxScrollExtent);
        await tester.pump();
        final offset = scroll.position.pixels;
        expect(offset, greaterThan(0));

        // Pushing from the route table keeps the Home branch under the page.
        h.router.go(AppRoutes.settings);
        await tester.pumpAndSettle();
        expect(find.byType(SettingsPage), findsOneWidget);
        await tester.tap(largeTitleBackButton());
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(_scrollableOf(tester, HomePage).position.pixels, offset);
      },
    );

    shellTest(
      'V-NAV-7: a direct link to Settings from Events still has Home under it '
      'and back returns to Home',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.events);
        await tester.pumpAndSettle();
        h.router.go(AppRoutes.settings);
        await tester.pumpAndSettle();
        expect(_stack(h), [AppRoutes.home, AppRoutes.settings]);
        await tester.tap(largeTitleBackButton());
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );
  });

  group('V-NAV-8 Groups only from Settings or a join link', () {
    shellTest(
      'V-NAV-8: the route table has exactly one Groups hub, under Settings',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        final paths = _allPaths(h.router.configuration.routes);
        final groupPaths = paths.where((p) => p.contains('groups')).toList();
        // One hub, plus the group detail below it (V-GR-1).
        expect(groupPaths, [
          '/home/settings/groups',
          '/home/settings/groups/:groupId',
        ]);
        expect(h.router.namedLocation('groups'), AppRoutes.groups);
        // No top-level Groups branch: the shell has Places, Home, Events only.
        expect(
          paths.where((p) => !p.startsWith('/home')),
          unorderedEquals([
            AppRoutes.onboarding,
            AppRoutes.places,
            AppRoutes.events,
          ]),
        );
      },
    );

    shellTest(
      'V-NAV-8: the Settings "Groups" row opens the hub and back returns to '
      'Settings',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.settings);
        await tester.pumpAndSettle();
        final row = find.text(_l10n.settingsRowGroups);
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.groups);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(_stack(h), [
          AppRoutes.home,
          AppRoutes.settings,
          AppRoutes.groups,
        ]);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.settings);
      },
    );

    test('V-NAV-8: only Settings and the router refer to the hub route', () {
      final users = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final source = entity.readAsStringSync();
        if (source.contains('AppRoutes.groups') ||
            source.contains('GroupsHubPage(')) {
          users.add(entity.path);
        }
      }
      for (final path in users) {
        expect(
          path == 'lib/app/app_router.dart' ||
              path == 'lib/app/app_routes.dart' ||
              path.startsWith('lib/features/settings/') ||
              path.startsWith('lib/features/groups/'),
          isTrue,
          reason: '$path links to the Groups hub',
        );
      }
      expect(users, contains('lib/app/app_router.dart'));
    });

    shellTest(
      'V-NAV-8: /join/:code redirects to the hub, stores the code and never '
      'joins',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.join('ABC123'));
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.groups);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(_codeField(tester), 'ABC123');
        expect(h.groups.joinCalls, 0);
      },
    );
  });

  group('V-NAV-18 reminder tap', () {
    shellTest(
      'V-NAV-18: a reminder tap from Settings with a sheet and a dialog open '
      'ends with the detail sheet over Events and everything else gone',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.settings);
        await tester.pumpAndSettle();
        await _openSheetAndDialog(tester);

        h.scheduler.simulateTap('shell-event-2');
        await tester.pumpAndSettle();

        _expectOverlaysGone();
        expect(find.byType(SettingsPage), findsNothing);
        expect(h.location, AppRoutes.events);
        expect(find.byType(EventsPage), findsOneWidget);
        final sheet = find.byType(EventDetailSheet);
        expect(sheet, findsOneWidget);
        expect(
          find.descendant(of: sheet, matching: find.text('Event 2')),
          findsWidgets,
        );
        expect(h.container.read(pendingReminderEventProvider), isNull);
      },
    );

    shellTest(
      'V-NAV-18: a reminder tap from the Groups hub (three pages deep) with a '
      'sheet and a dialog open lands on the Events detail sheet',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.groups);
        await tester.pumpAndSettle();
        expect(find.byType(GroupsHubPage), findsOneWidget);
        await _openSheetAndDialog(tester);

        h.scheduler.simulateTap('shell-event-1');
        await tester.pumpAndSettle();

        _expectOverlaysGone();
        expect(find.byType(GroupsHubPage), findsNothing);
        expect(h.location, AppRoutes.events);
        expect(find.byType(EventDetailSheet), findsOneWidget);
      },
    );

    shellTest(
      'V-NAV-18: closing the detail sheet leaves the user on the Events list',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        h.scheduler.simulateTap('shell-event-3');
        await tester.pumpAndSettle();
        expect(find.byType(EventDetailSheet), findsOneWidget);
        await closeTopOverlay(tester);
        expect(find.byType(EventDetailSheet), findsNothing);
        expect(h.location, AppRoutes.events);
        expect(find.byType(EventsPage), findsOneWidget);
      },
    );

    shellTest(
      'V-NAV-18: a cold-start payload opens the same detail sheet over Events',
      (tester) async {
        final h = ShellHarness();
        h.scheduler.launchPayload = 'shell-event-3';
        await h.pump(tester, size: _wide);
        expect(h.location, AppRoutes.events);
        expect(find.byType(EventDetailSheet), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(EventDetailSheet),
            matching: find.text('Event 3'),
          ),
          findsWidgets,
        );
      },
    );

    shellTest(
      'V-NAV-18: an unknown id is dropped after one refresh and the user '
      'stays on Events',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        final before = h.calendar.repository.refreshes.length;
        h.scheduler.simulateTap('no-such-event');
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.events);
        expect(find.byType(EventDetailSheet), findsNothing);
        expect(h.container.read(pendingReminderEventProvider), isNull);
        expect(
          h.calendar.repository.refreshes.length - before,
          1,
          reason: 'exactly one refresh before the request is dropped',
        );
        expect(find.byType(EventsPage), findsOneWidget);
      },
    );

    shellTest('V-NAV-18: a known id needs no refresh', (tester) async {
      final h = ShellHarness();
      await h.pump(tester, size: _wide);
      final before = h.calendar.repository.refreshes.length;
      h.scheduler.simulateTap('shell-event-1');
      await tester.pumpAndSettle();
      expect(h.calendar.repository.refreshes.length, before);
      expect(find.byType(EventDetailSheet), findsOneWidget);
    });

    shellTest(
      'V-NAV-18: a reminder tap before onboarding is ignored and the user '
      'stays in onboarding',
      (tester) async {
        final h = ShellHarness(hasOnboarded: false);
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.eventReminder('shell-event-1'));
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.onboarding);
        expect(find.byType(EventDetailSheet), findsNothing);
      },
    );
  });

  group('V-NAV-19 join links', () {
    shellTest('V-NAV-19: a link from Events opens one Groups hub with the code '
        'prefilled, never joins, and back goes Settings then Home', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester, size: _wide);
      h.router.go(AppRoutes.events);
      await tester.pumpAndSettle();

      await h.sendLink(tester, _link);
      expect(h.location, AppRoutes.groups);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(_codeField(tester), 'ABC123');
      expect(h.container.read(pendingJoinCodeProvider), isNull);
      expect(h.groups.joinCalls, 0);
      expect(_stack(h), [AppRoutes.home, AppRoutes.settings, AppRoutes.groups]);

      // The first back closes the Join sheet the link opened (V-GR-18).
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.groups);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.settings);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.home);
    });

    shellTest(
      'V-NAV-19: the legacy navigatemyday:// scheme opens the hub too',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        await h.sendLink(tester, 'navigatemyday://join/abc123');
        expect(h.location, AppRoutes.groups);
        expect(_codeField(tester), 'ABC123');
        expect(h.groups.joinCalls, 0);
      },
    );

    shellTest(
      'V-NAV-19: two links in a row keep one hub and show the latest code',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        await h.sendLink(tester, _link);
        await h.sendLink(tester, 'https://fenna.tech/join/ZZZZ99');
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(_codeField(tester), 'ZZZZ99');
        expect(
          _stack(h).where((p) => p == AppRoutes.groups),
          hasLength(1),
          reason: 'never a second hub in the stack',
        );
        expect(h.groups.joinCalls, 0);
        // One back closes the Join sheet, the next goes to Settings, not to a
        // second hub.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(GroupsHubPage), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(GroupsHubPage), findsNothing);
        expect(h.location, AppRoutes.settings);
      },
    );

    shellTest('V-NAV-19: a link dismisses an open sheet and dialog first', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester, size: _wide);
      h.router.go(AppRoutes.events);
      await tester.pumpAndSettle();
      await _openSheetAndDialog(tester);

      await h.sendLink(tester, _link);
      _expectOverlaysGone();
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(_codeField(tester), 'ABC123');
    });

    shellTest(
      'V-NAV-19: a link while Settings is open with a sheet over it leaves a '
      'single hub above Settings',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.settings);
        await tester.pumpAndSettle();
        await openRootSheet(tester, text: 'Probe sheet');
        await h.sendLink(tester, _link);
        expect(find.text('Probe sheet'), findsNothing);
        expect(_stack(h), [
          AppRoutes.home,
          AppRoutes.settings,
          AppRoutes.groups,
        ]);
      },
    );

    shellTest('V-NAV-19: a link during onboarding keeps the code and leaves '
        'onboarding running; finishing it opens the hub with the code', (
      tester,
    ) async {
      final h = ShellHarness(hasOnboarded: false);
      await h.pump(tester, size: _wide);
      expect(find.byType(OnboardingFlow), findsOneWidget);

      await h.sendLink(tester, _link);
      expect(h.location, AppRoutes.onboarding);
      expect(find.byType(OnboardingFlow), findsOneWidget);
      expect(h.container.read(pendingJoinCodeProvider), 'ABC123');
      expect(h.groups.joinCalls, 0);

      h.settings.completeOnboarding();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.groups);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(_codeField(tester), 'ABC123');
      expect(h.groups.joinCalls, 0);
    });

    shellTest('V-NAV-19: a cold-start link opens the hub from launch', (
      tester,
    ) async {
      final h = ShellHarness(links: _ColdLinks(Uri.parse(_link)));
      await h.pump(tester, size: _wide);
      expect(h.location, AppRoutes.groups);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(_codeField(tester), 'ABC123');
      expect(h.groups.joinCalls, 0);
    });

    shellTest(
      'V-NAV-19: a cold-start link before onboarding is kept until onboarding '
      'is finished, then opens the hub',
      (tester) async {
        final h = ShellHarness(
          hasOnboarded: false,
          links: _ColdLinks(Uri.parse(_link)),
        );
        await h.pump(tester, size: _wide);
        expect(h.location, AppRoutes.onboarding);
        expect(h.container.read(pendingJoinCodeProvider), 'ABC123');
        h.settings.completeOnboarding();
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.groups);
        expect(_codeField(tester), 'ABC123');
        expect(h.groups.joinCalls, 0);
      },
    );

    shellTest('V-NAV-19: a link that is not an invite changes nothing', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester, size: _wide);
      await h.sendLink(tester, 'https://fenna.tech/other/ABC123');
      await h.sendLink(tester, 'https://evil.example/join/ABC123');
      expect(h.location, AppRoutes.home);
      expect(find.byType(GroupsHubPage), findsNothing);
      expect(h.container.read(pendingJoinCodeProvider), isNull);
    });
  });

  group('V-NAV-20 onboarding gate', () {
    shellTest(
      'V-NAV-20: without onboarding every location redirects to /onboarding',
      (tester) async {
        final h = ShellHarness(hasOnboarded: false);
        await h.pump(tester, size: _wide);
        expect(h.location, AppRoutes.onboarding);
        expect(find.byType(OnboardingFlow), findsOneWidget);
        for (final path in [
          AppRoutes.home,
          AppRoutes.places,
          AppRoutes.events,
          AppRoutes.settings,
          AppRoutes.groups,
        ]) {
          h.router.go(path);
          await tester.pumpAndSettle();
          expect(h.location, AppRoutes.onboarding, reason: path);
        }
      },
    );

    shellTest('V-NAV-20: completing onboarding goes to /home with the pill', (
      tester,
    ) async {
      final h = ShellHarness(hasOnboarded: false);
      await h.pump(tester, size: _wide);
      h.router.go(AppRoutes.events);
      await tester.pumpAndSettle();
      h.settings.completeOnboarding();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.home, reason: 'not the requested Events');
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(OnboardingFlow), findsNothing);
      expect(pillFinder, findsOneWidget);
    });

    shellTest(
      'V-NAV-20: "Join a shared group" completes onboarding and opens the '
      'Groups hub',
      (tester) async {
        final h = ShellHarness(hasOnboarded: false);
        await h.pump(tester, size: const Size(520, 1200));
        final join = find.text(_l10n.onboardingJoinGroup);
        await tester.ensureVisible(join);
        await tester.pumpAndSettle();
        await tester.tap(join);
        await tester.pumpAndSettle();
        expect(h.container.read(settingsNotifierProvider).hasOnboarded, isTrue);
        expect(h.location, AppRoutes.groups);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(h.groups.joinCalls, 0);
      },
    );

    shellTest(
      'V-NAV-20: /onboarding when already onboarded redirects to /home',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.onboarding);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(find.byType(OnboardingFlow), findsNothing);
      },
    );

    shellTest(
      'V-NAV-20: replaying onboarding shows Welcome and discards the shell; '
      'finishing starts a fresh shell on Home',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        await tester.tap(pillItem(_l10n.navPillPlaces));
        await tester.pumpAndSettle();
        final search = find.descendant(
          of: find.byType(PlacesPage),
          matching: find.byType(TextField),
        );
        await tester.enterText(search, 'Work');
        await tester.pump();

        h.settings.replayOnboarding();
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.onboarding);
        expect(find.byType(OnboardingFlow), findsOneWidget);
        expect(find.text(_l10n.onboardingWelcomeTitle), findsOneWidget);
        expect(pillFinder, findsNothing);
        expect(find.byType(PlacesPage, skipOffstage: false), findsNothing);

        h.settings.completeOnboarding();
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        await tester.tap(pillItem(_l10n.navPillPlaces));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(search).controller!.text, isEmpty);
      },
    );

    shellTest(
      'V-NAV-20: an invite link before onboarding keeps the code in the '
      'pending provider while onboarding is shown',
      (tester) async {
        final h = ShellHarness(hasOnboarded: false);
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.join('QWER12'));
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.onboarding);
        expect(h.container.read(pendingJoinCodeProvider), 'QWER12');
        expect(h.groups.joinCalls, 0);
      },
    );
  });

  group('V-AC Assisted Care routes', () {
    shellTest(
      'V-NAV-22 (c) / V-AC-3: a reminder tap in no-pill mode opens the event '
      'sheet over AC Home and closing it returns to AC Home',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: false);
        await h.pump(tester, size: _wide);
        expect(pillFinder, findsNothing);

        h.scheduler.simulateTap('shell-event-2');
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(find.byType(EventDetailSheet), findsOneWidget);
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(find.byType(EventsPage, skipOffstage: false), findsNothing);
        expect(h.container.read(pendingReminderEventProvider), isNull);

        await closeTopOverlay(tester);
        expect(find.byType(EventDetailSheet), findsNothing);
        expect(h.location, AppRoutes.home);
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(pillFinder, findsNothing);
      },
    );

    shellTest(
      'V-AC-3: a reminder tap in no-pill mode from Settings dismisses it and '
      'its overlays, then opens the sheet over AC Home',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: false);
        await h.pump(tester, size: _wide);
        await tester.tap(find.byTooltip(_l10n.assistedCareSettingsTooltip));
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.settings);
        await _openSheetAndDialog(tester);

        h.scheduler.simulateTap('shell-event-1');
        await tester.pumpAndSettle();
        _expectOverlaysGone();
        expect(find.byType(SettingsPage), findsNothing);
        expect(h.location, AppRoutes.home);
        expect(find.byType(EventDetailSheet), findsOneWidget);
      },
    );

    shellTest(
      'V-AC-3: an event-detail link /home/event/:id also lands on AC Home '
      'with the sheet',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: false);
        await h.pump(tester, size: _wide);
        h.router.go(AppRoutes.homeEventReminder('shell-event-3'));
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(find.byType(EventDetailSheet), findsOneWidget);
      },
    );

    shellTest(
      'V-NAV-22 (b): with Assisted Care and the pill on, a reminder tap goes '
      'to Events like in normal mode',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: true);
        await h.pump(tester, size: _wide);
        h.scheduler.simulateTap('shell-event-2');
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.events);
        expect(find.byType(EventDetailSheet), findsOneWidget);
        expect(pillFinder, findsOneWidget);
      },
    );

    shellTest(
      'V-NAV-22 (c): a join link in no-pill mode opens the hub, whose back '
      'path leads to Settings then AC Home',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: false);
        await h.pump(tester, size: _wide);
        await h.sendLink(tester, _link);
        expect(h.location, AppRoutes.groups);
        // Join sheet, then the hub, then Settings.
        for (var i = 0; i < 3; i++) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        expect(h.location, AppRoutes.home);
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
      },
    );

    shellTest(
      'V-AC-10: with the pill on, the last content of AC Home ends above the '
      'pill when scrolled to the end',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: true);
        await h.pump(tester, size: const Size(393, 520), bottomInset: 34);
        final scroll = _scrollableOf(tester, AssistedCareHomePage);
        scroll.position.jumpTo(scroll.position.maxScrollExtent);
        await tester.pump();
        final pillTop = pillRect(tester).top;
        final bottoms = [
          for (final e
              in find
                  .descendant(
                    of: find.byType(AssistedCareHomePage),
                    matching: find.byType(Text),
                  )
                  .evaluate())
            tester.getRect(find.byWidget(e.widget)).bottom,
        ];
        expect(bottoms, isNotEmpty);
        final lastBottom = bottoms.reduce((a, b) => a > b ? a : b);
        expect(
          lastBottom,
          lessThanOrEqualTo(pillTop - AppSpacing.lg + 0.01),
          reason: 'the last row is clear of the pill by NavPillClearance',
        );
      },
    );

    shellTest(
      'V-AC-10: without the pill, AC Home pads its end by AppSpacing.xl only',
      (tester) async {
        final h = ShellHarness(assistedCare: true, showPageBar: false);
        await h.pump(tester, size: const Size(393, 520), bottomInset: 34);
        final scroll = _scrollableOf(tester, AssistedCareHomePage);
        scroll.position.jumpTo(scroll.position.maxScrollExtent);
        await tester.pump();
        final bottoms = [
          for (final e
              in find
                  .descendant(
                    of: find.byType(AssistedCareHomePage),
                    matching: find.byType(Text),
                  )
                  .evaluate())
            tester.getRect(find.byWidget(e.widget)).bottom,
        ];
        final lastBottom = bottoms.reduce((a, b) => a > b ? a : b);
        expect(lastBottom, greaterThan(520 - 34 - 100));
      },
    );
  });

  group('R3 review regressions', () {
    shellTest('V-NAV-18: a reminder still waiting for its refresh when '
        'the shell unmounts is not replayed when the shell mounts again', (
      tester,
    ) async {
      final repo = _GatedRepository(events: const []);
      final h = ShellHarness(
        events: const [],
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      await h.pump(tester, size: _wide);
      repo.gate = Completer<void>();
      final before = repo.refreshes.length;

      h.scheduler.simulateTap('late-event');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.refreshes.length - before, 1, reason: 'refresh running');

      // The shell unmounts mid-refresh.
      h.settings.replayOnboarding();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.onboarding);
      expect(
        h.container.read(pendingReminderEventProvider),
        isNull,
        reason: 'dispose drops the waiting request',
      );

      // The refresh ends and the shell mounts again.
      repo.gate!.complete();
      repo.gate = null;
      await tester.pump();
      final afterUnmount = repo.refreshes.length;
      h.settings.completeOnboarding();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.home, reason: 'not Events: no replay');
      expect(find.byType(EventDetailSheet), findsNothing);
      expect(h.container.read(pendingReminderEventProvider), isNull);
      // The remounted shell builds a fresh (autoDispose) Events, which
      // refreshes once; the stale request adds nothing on top of that.
      final afterRemount = repo.refreshes.length;
      expect(
        afterRemount - afterUnmount,
        1,
        reason: 'only the Events rebuild refreshes, not the stale request',
      );
      await tester.pump(const Duration(seconds: 10));
      expect(repo.refreshes.length, afterRemount);
      expect(find.byType(EventDetailSheet), findsNothing);
    });

    shellTest(
      'V-NAV-18: two reminder taps in a row open exactly one sheet, for the '
      'second event',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        h.scheduler.simulateTap('shell-event-1');
        h.scheduler.simulateTap('shell-event-2');
        await tester.pumpAndSettle();
        final sheet = find.byType(EventDetailSheet);
        expect(sheet, findsOneWidget);
        expect(
          find.descendant(of: sheet, matching: find.text('Event 2')),
          findsWidgets,
        );
        expect(
          find.descendant(of: sheet, matching: find.text('Event 1')),
          findsNothing,
        );
        expect(h.location, AppRoutes.events);
        expect(h.container.read(pendingReminderEventProvider), isNull);
      },
    );

    shellTest(
      'V-NAV-19: a /join/:code go leaves the code in pendingJoinCodeProvider '
      'for the hub, which prefills it and clears it',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        final seen = <String?>[];
        h.container.listen(
          pendingJoinCodeProvider,
          (_, next) => seen.add(next),
        );
        h.router.go(AppRoutes.join('ABC123'));
        await tester.pumpAndSettle();
        expect(seen, [
          'ABC123',
          null,
        ], reason: 'set by the redirect, then read');
        expect(_codeField(tester), 'ABC123');
        expect(h.groups.joinCalls, 0);
      },
    );

    shellTest(
      'V-NAV-18: an /events/:id go sets pendingReminderEventProvider before '
      'the shell opens the sheet and clears it afterwards',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester, size: _wide);
        final seen = <String?>[];
        h.container.listen(
          pendingReminderEventProvider,
          (_, next) => seen.add(next),
        );
        h.router.go(AppRoutes.eventReminder('shell-event-3'));
        await tester.pumpAndSettle();
        expect(seen, ['shell-event-3', null]);
        expect(h.location, AppRoutes.events);
        expect(find.byType(EventDetailSheet), findsOneWidget);
      },
    );

    shellTest('V-NAV-7: the Settings back chevron is one 48 dp button labelled '
        '"Back" (uiBack)', (tester) async {
      expect(_l10n.uiBack, 'Back');
      final h = ShellHarness();
      await h.pump(tester, size: _wide);
      h.router.go(AppRoutes.settings);
      await tester.pumpAndSettle();
      expect(largeTitleBackButton(), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);
    });
  });
}
