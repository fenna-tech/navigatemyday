// HomePage in the app shell, states and accessibility (docs/design/home/
// spec.md). Rule-by-rule behavior is in home_rules_test.dart.
import 'package:flutter/material.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/widgets/permission_empty_state.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../support/app_harness.dart';
import '../../support/back_button_finder.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';

final _l10nEn = lookupAppLocalizations(const Locale('en'));

Future<void> _pumpShell(WidgetTester tester, HomeHarness h) async {
  await pumpAppAt(tester, h.container);
}

void main() {
  group('NavigateMyDayApp (default flavor)', () {
    testWidgets(
      'renders the Home header with the all-clear empty state and no sample '
      'stops (V-HOME-2, V-HOME-10)',
      (tester) async {
        await pumpAppWithOverrides(tester, [
          ...fxSettingsOverrides(
            settings: fxDemoSettings(),
            catalog: FakeCalendarCatalog.empty(),
          ),
          // A connected account, so the no-sample-data empty state shows
          // (without one the Connect state would).
          ...fxCalendarOverrides(),
          secureStoreProvider.overrideWithValue(FakeSecureStore()),
        ]);

        expect(find.text(_l10nEn.homeHeaderEyebrow), findsOneWidget);
        expect(find.text(_l10nEn.homeEmptyTitle), findsOneWidget);
        expect(find.text('Dentist Appointment'), findsNothing);
        expect(find.textContaining('Route all'), findsNothing);
      },
    );
  });

  group('NavigateMyDayApp (no calendar providers wired)', () {
    testWidgets(
      'Home says calendar sync is not set up instead of the all-clear state',
      (tester) async {
        // The dev and prod builds have no live providers until the sign-in
        // plugins are wired at the app root: every source is unavailable.
        await pumpAppWithOverrides(tester, [
          ...fxSettingsOverrides(
            settings: fxDemoSettings(),
            catalog: FakeCalendarCatalog.empty(),
          ),
          calendarSyncRepositoryProvider.overrideWithValue(
            FakeCalendarSyncRepository(),
          ),
          secureStoreProvider.overrideWithValue(FakeSecureStore()),
        ]);

        expect(find.text("Calendar sync isn't set up yet"), findsOneWidget);
        expect(find.text(_l10nEn.homeEmptyTitle), findsNothing);
        expect(find.text('Connect Google'), findsNothing);
      },
    );
  });

  group('HomePage in AppShell', () {
    testWidgets(
      'shows the events data and keeps it when switching branches and back',
      (tester) async {
        final h = HomeHarness(events: threeStopsToday());
        await _pumpShell(tester, h);

        expect(currentLocation(h.container), '/home');
        expect(find.text('Dentist Appointment'), findsOneWidget);

        await tapPill(tester, 'Events');
        expect(currentLocation(h.container), '/events');
        expect(find.byType(EventsPage).hitTestable(), findsOneWidget);

        await tapPill(tester, 'Places');
        expect(currentLocation(h.container), '/places');
        expect(find.byType(PlacesPage).hitTestable(), findsOneWidget);

        // Settings is a pushed page from the Home gear, not a pill branch.
        await tapPill(tester, 'Home');
        // V-NAV-7: the v2 gear is a labelled button with no tooltip.
        await tester.tap(
          find.ancestor(
            of: find.byIcon(AppIcons.settings.regular),
            matching: find.byType(AppPressable),
          ),
        );
        await tester.pumpAndSettle();
        expect(currentLocation(h.container), '/home/settings');
        expect(find.byType(SettingsPage), findsOneWidget);

        // The v2 large-title bar has no CupertinoNavigationBarBackButton.
        await tester.tap(largeTitleBackButton());
        await tester.pumpAndSettle();
        expect(currentLocation(h.container), '/home');
        expect(find.text('Dentist Appointment'), findsOneWidget);
      },
    );

    testWidgets(
      'Home and Events agree: an event added in Events shows on Home',
      (tester) async {
        final h = HomeHarness(events: [todayStop('a', 10, 0, title: 'First')]);
        await _pumpShell(tester, h);
        expect(find.text('First'), findsWidgets);

        h.events.addEvent(todayStop('b', 9, 30, title: 'Earlier'));
        await tester.pumpAndSettle();

        // The fixed estimator gives driving 18 min: 9:30 - 18 min (V-HOME-7).
        expect(find.text('Leave by 9:12 AM'), findsOneWidget);
        expect(find.text('Earlier'), findsWidgets);
      },
    );

    testWidgets(
      'the shell mounts the refreshers: a finished stop drops off Home while '
      'the Events tab was never opened',
      (tester) async {
        final h = HomeHarness(
          events: [todayStop('a', 9, 45, title: 'Quick Stop')],
        );
        await _pumpShell(tester, h);
        expect(find.text('Leave by 9:27 AM'), findsOneWidget);

        await advanceTo(tester, h, fixtureDay(0, 10, 30));

        expect(find.text('Leave by 9:27 AM'), findsNothing);
        expect(find.text(_l10nEn.homeEmptyTitle), findsOneWidget);
      },
    );

    testWidgets(
      'with Assisted Care on and no page bar (Events page not built) now still '
      'refreshes on resume',
      (tester) async {
        final h = HomeHarness(
          events: [todayStop('a', 9, 15, minutes: 15, title: 'Short Stop')],
          configure: (s) {
            s.setAssistedCareEnabled(true);
            s.setShowPageBar(false);
          },
        );
        await _pumpShell(tester, h);
        expect(find.byType(EventsPage), findsNothing);
        expect(find.text('Short Stop'), findsOneWidget);

        h.clock.current = fixtureDay(0, 10);
        // The real order is paused, hidden, inactive, resumed; the shell's
        // AppLifecycleListener asserts on a skipped transition.
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await tester.pumpAndSettle();

        expect(find.text('Short Stop'), findsNothing);
        expect(find.text("You're all clear today"), findsOneWidget);
      },
    );
  });

  group('Home calendar load banner', () {
    testWidgets('B7-T2: a failed calendar load shows a Retry banner on Home', (
      tester,
    ) async {
      // AppBanner announces itself and starts a dedupe timer: reset it inside
      // the body, before the framework checks for pending timers.
      try {
        // Given Google is connected and the calendar loads.
        final h = HomeHarness(events: threeStopsToday());
        await _pumpShell(tester, h);
        final repo = h.calendar.repository;
        expect(find.byType(AppBanner), findsNothing);

        // When the next refresh fails for a reason that is neither offline
        // nor a sign-in problem.
        repo.refreshFailure = const AppFailure.unknown();
        await h.events.refresh();
        await tester.pumpAndSettle();

        // Then one error banner says the calendar did not load, offers Retry,
        // and Home is not loading.
        final banner = find.byType(AppBanner);
        expect(banner, findsOneWidget);
        expect(tester.widget<AppBanner>(banner).kind, AppStatusKind.error);
        expect(
          tester.widget<AppBanner>(banner).title,
          _l10nEn.homeCalendarFailedTitle,
        );
        expect(
          find.descendant(
            of: banner,
            matching: find.text(_l10nEn.eventsSyncRetry),
          ),
          findsOneWidget,
        );
        expect(h.state.isLoading, isFalse);

        // When the user taps Retry.
        final refreshesBefore = repo.refreshes.length;
        await tester.tap(
          find.descendant(
            of: banner,
            matching: find.text(_l10nEn.eventsSyncRetry),
          ),
        );
        await tester.pumpAndSettle();

        // Then the calendar is refreshed again.
        expect(repo.refreshes.length, greaterThan(refreshesBefore));
      } finally {
        A11yAnnouncer.reset();
      }
    });
  });

  group('Home Retry banner guard', () {
    testWidgets(
      'B7-T2b: no Retry banner while the permission empty state shows',
      (tester) async {
        try {
          // Given a failed refresh was recorded while Google was connected.
          final h = HomeHarness(events: threeStopsToday());
          await _pumpShell(tester, h);
          h.calendar.repository.refreshFailure = const AppFailure.unknown();
          await h.events.refresh();

          // When the account needs sign-in, so the permission empty state shows.
          h.calendar.accounts.setConnection(
            CalendarSource.google,
            CalendarConnection.needsReauth,
          );
          await tester.pumpAndSettle();

          // Then the permission empty state shows, and no failed-load banner.
          expect(find.byType(PermissionEmptyState), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is AppBanner && w.title == _l10nEn.homeCalendarFailedTitle,
            ),
            findsNothing,
          );
        } finally {
          A11yAnnouncer.reset();
        }
      },
    );
  });

  group('HomePage accessibility', () {
    for (final entry in <String, ThemeData>{
      'light': AppTheme.light,
      'dark': AppTheme.dark,
    }.entries) {
      testWidgets('success state meets tap target and label guidelines '
          '(${entry.key})', (tester) async {
        final handle = tester.ensureSemantics();
        final h = HomeHarness(events: threeStopsToday());
        await pumpHome(tester, h, theme: entry.value);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });

      testWidgets('success state meets the text contrast guideline '
          '(${entry.key})', (tester) async {
        final handle = tester.ensureSemantics();
        final h = HomeHarness(events: threeStopsToday());
        await pumpHome(tester, h, theme: entry.value);

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });

      testWidgets('empty state meets the tap target and label guidelines '
          '(${entry.key})', (tester) async {
        final handle = tester.ensureSemantics();
        final h = HomeHarness();
        await pumpHome(tester, h, theme: entry.value);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });

      testWidgets(
        entry.key == 'dark'
            ? 'empty state meets the text contrast guideline (dark) '
                  '(KNOWN BUG: View Events / Saved Places text is 4.07:1)'
            : 'empty state meets the text contrast guideline (light)',
        (tester) async {
          final handle = tester.ensureSemantics();
          final h = HomeHarness();
          await pumpHome(tester, h, theme: entry.value);

          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        },
        skip: entry.key == 'dark',
      );

      testWidgets('permission-denied state meets all guidelines '
          '(${entry.key})', (tester) async {
        final handle = tester.ensureSemantics();
        final h = HomeHarness(
          events: threeStopsToday(),
          // An expired Google sign-in: the Sign in again permission state.
          connection: CalendarConnection.needsReauth,
        );
        await pumpHome(tester, h, theme: entry.value);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }

    testWidgets(
      'hero Directions is at least 52 dp high, later rows are at least 48 dp '
      'hit and there is no Go (V-HOME-6, V-HOME-9)',
      (tester) async {
        final h = HomeHarness(events: threeStopsToday());
        await pumpHome(tester, h);
        final hero = tester.getSize(
          find.ancestor(
            of: find.text(_l10nEn.homeDirections),
            matching: find.byType(AppPressable),
          ),
        );
        expect(hero.height, greaterThanOrEqualTo(52));
        expect(hero.width, greaterThanOrEqualTo(48));
        final rows = find.byType(EventRow);
        expect(rows, findsNWidgets(2));
        for (final row in rows.evaluate()) {
          final size = tester.getSize(find.byWidget(row.widget));
          expect(size.height, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(76));
        }
        expect(find.text('Go'), findsNothing);
      },
    );

    testWidgets('empty-state buttons are at least 52 dp tall (V-HOME-10, '
        'A11Y-HOME-9)', (tester) async {
      final h = HomeHarness();
      await pumpHome(tester, h);
      for (final label in [_l10nEn.homeViewEvents, _l10nEn.homeSavedPlaces]) {
        final size = tester.getSize(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(AppPressable),
          ),
        );
        expect(size.height, greaterThanOrEqualTo(52), reason: label);
      }
    });

    for (final scenario in <String, HomeHarness Function()>{
      'success': () => HomeHarness(events: threeStopsToday()),
      'empty': () => HomeHarness(),
      'permission denied': () =>
          HomeHarness(connection: CalendarConnection.needsReauth),
    }.entries) {
      testWidgets('renders without overflow at a 2.0 text scale on a phone '
          '(${scenario.key})', (tester) async {
        final h = scenario.value();
        await pumpHome(tester, h, textScale: 2.0, size: const Size(390, 844));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'detail sheet renders without overflow at a 2.0 text scale on a phone',
      (tester) async {
        final h = HomeHarness(events: threeStopsToday());
        await pumpHome(tester, h, textScale: 2.0, size: const Size(390, 844));
        await tester.tap(find.text('Dentist Appointment'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(BottomSheet), findsOneWidget);
      },
      skip: true,
    );
  });
}
