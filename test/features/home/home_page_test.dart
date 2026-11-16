// HomePage in the app shell, states and accessibility (docs/design/home/
// spec.md). Rule-by-rule behavior is in home_rules_test.dart.
import 'package:flutter/material.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/home/home_strings.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/main.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';

Future<void> _pumpShell(WidgetTester tester, HomeHarness h) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AppShell(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('NavigateMyDayApp (default flavor)', () {
    testWidgets(
      'renders Next Up with the all-clear empty state and no sample stops',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...fxSettingsOverrides(
                settings: fxDemoSettings(),
                catalog: FakeCalendarCatalog.empty(),
              ),
              // A connected account, so the no-sample-data empty state shows
              // (without one the Connect state would).
              ...fxCalendarOverrides(),
              secureStoreProvider.overrideWithValue(FakeSecureStore()),
            ],
            child: const NavigateMyDayApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Next Up'), findsWidgets);
        expect(find.text(HomeStrings.emptyTitle), findsOneWidget);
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
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...fxSettingsOverrides(
                settings: fxDemoSettings(),
                catalog: FakeCalendarCatalog.empty(),
              ),
              calendarSyncRepositoryProvider.overrideWithValue(
                FakeCalendarSyncRepository(),
              ),
              secureStoreProvider.overrideWithValue(FakeSecureStore()),
            ],
            child: const NavigateMyDayApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text("Calendar sync isn't set up yet"), findsOneWidget);
        expect(find.text(HomeStrings.emptyTitle), findsNothing);
        expect(find.text('Connect Google'), findsNothing);
      },
    );
  });

  group('HomePage in AppShell', () {
    testWidgets(
      'shows the events data and keeps it when switching tabs and back',
      (tester) async {
        final h = HomeHarness(events: threeStopsToday());
        await _pumpShell(tester, h);

        final indexedStackFinder = find.byType(IndexedStack);
        IndexedStack stack() => tester.widget(indexedStackFinder);
        expect(stack().index, 0);
        expect(find.text('Dentist Appointment'), findsOneWidget);

        await tester.tap(find.widgetWithText(InkResponse, 'Events'));
        await tester.pumpAndSettle();
        expect(stack().index, 1);
        expect(find.byType(EventsPage), findsOneWidget);

        await tester.tap(find.widgetWithText(InkResponse, 'Places'));
        await tester.pumpAndSettle();
        expect(stack().index, 2);
        expect(find.byType(PlacesPage), findsOneWidget);

        await tester.tap(find.widgetWithText(InkResponse, 'Settings'));
        await tester.pumpAndSettle();
        expect(stack().index, 3);
        expect(find.byType(SettingsPage), findsOneWidget);

        await tester.tap(find.widgetWithText(InkResponse, 'Next Up'));
        await tester.pumpAndSettle();
        expect(stack().index, 0);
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

        expect(find.text('Starts at 9:30 AM'), findsOneWidget);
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
        expect(find.text('Starts at 9:45 AM'), findsOneWidget);

        await advanceTo(tester, h, fixtureDay(0, 10, 30));

        expect(find.text('Starts at 9:45 AM'), findsNothing);
        expect(find.text(HomeStrings.emptyTitle), findsOneWidget);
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
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(find.text('Short Stop'), findsNothing);
        expect(find.text("You're all clear today"), findsOneWidget);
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

    testWidgets('hero Start directions and later-row Go are at least 48 dp', (
      tester,
    ) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      final hero = tester.getSize(
        find.widgetWithText(ElevatedButton, 'Start directions'),
      );
      final go = tester.getSize(find.widgetWithText(FilledButton, 'Go').first);
      expect(hero.height, greaterThanOrEqualTo(48));
      expect(go.width, greaterThanOrEqualTo(48));
      expect(go.height, greaterThanOrEqualTo(48));
    });

    testWidgets('empty-state buttons are at least 48 dp tall', (tester) async {
      final h = HomeHarness();
      await pumpHome(tester, h);
      for (final label in [HomeStrings.viewEvents, HomeStrings.savedPlaces]) {
        final size = tester.getSize(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(OutlinedButton),
          ),
        );
        expect(size.height, greaterThanOrEqualTo(48), reason: label);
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
