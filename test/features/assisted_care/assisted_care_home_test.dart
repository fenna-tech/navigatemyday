import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';

/// Assisted Care (tab 0 replacement) reads Home's stops provider (H-R36):
/// same selection and order, no leave-by, directions still stubbed until M8.
Future<HomeHarness> _pump(
  WidgetTester tester, {
  List<CalendarEvent>? events,
  void Function(SettingsController s)? configure,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final h = HomeHarness(
    events: events ?? threeStopsToday(),
    configure: (s) {
      s.setAssistedCareEnabled(true);
      s.setShowPageBar(false);
      configure?.call(s);
    },
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: AppShell(settingsController: h.settings),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return h;
}

void main() {
  group('Assisted Care Mode (S2) Widget Tests', () {
    testWidgets(
      'H-R36: renders AssistedCareHomePage with the first stop as hero, the '
      'rest under LATER TODAY, and no bottom tab bar',
      (tester) async {
        await _pump(tester);

        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(find.text('Your next stop'), findsOneWidget);
        expect(find.text('Dentist Appointment'), findsOneWidget);
        expect(find.text('Take me there'), findsOneWidget);
        expect(find.text('LATER TODAY'), findsOneWidget);
        expect(find.text('11:00 AM · Pharmacy Pickup'), findsOneWidget);
        expect(find.text('6:30 PM · Dinner with Alex'), findsOneWidget);
        expect(find.text('SAVED PLACES · CARE GROUP'), findsOneWidget);

        expect(find.text('Next Up'), findsNothing);
        expect(find.text('Events'), findsNothing);
        expect(find.text('Places'), findsNothing);
        expect(find.text('Settings'), findsNothing);
      },
    );

    testWidgets(
      'H-R16/H-R36: the hero shows STARTS AT <time> and no LEAVE AT text',
      (tester) async {
        await _pump(tester);
        expect(find.text('STARTS AT 9:45 AM'), findsOneWidget);
        expect(find.textContaining('LEAVE'), findsNothing);
        expect(
          find.text('9:45 – 10:30 AM · 123 Main St, Suite 400'),
          findsOneWidget,
        );
      },
    );

    testWidgets('H-R21/H-R36: the 24-hour setting applies to the hero and the '
        'later list', (tester) async {
      final h = await _pump(tester);
      h.settings.setUse24HourTime(true);
      await tester.pumpAndSettle();
      expect(find.text('STARTS AT 09:45'), findsOneWidget);
      expect(find.text('11:00 · Pharmacy Pickup'), findsOneWidget);
    });

    testWidgets(
      'H-R36: same selection and order as Home: ended and address-less events '
      'are left out, an in-progress one is the hero',
      (tester) async {
        await _pump(
          tester,
          events: [
            todayStop('ended', 7, 0, title: 'Ended Stop'),
            fixtureEvent(
              id: 'no-address',
              title: 'No Address',
              startsAt: fixtureDay(0, 12),
              endsAt: fixtureDay(0, 13),
            ),
            homeEvent(
              'running',
              title: 'Running Stop',
              startsAt: fixtureDay(0, 8, 30),
              endsAt: fixtureDay(0, 9, 30),
            ),
            todayStop('next', 13, 0, title: 'Next Stop'),
          ],
        );
        expect(find.text('Running Stop'), findsOneWidget);
        expect(find.text('Ended Stop'), findsNothing);
        expect(find.text('No Address'), findsNothing);
        expect(find.text('1:00 PM · Next Stop'), findsOneWidget);
      },
    );

    testWidgets('H-R36: with no stops it shows its own all-clear hero', (
      tester,
    ) async {
      await _pump(tester, events: const []);
      expect(find.text("You're all clear today"), findsOneWidget);
      expect(find.text('Take me there'), findsNothing);
      expect(find.text('LATER TODAY'), findsNothing);
    });

    testWidgets('H-R31/H-R36: without full calendar access it shows no stops', (
      tester,
    ) async {
      await _pump(
        tester,
        configure: (s) => s.setPermissionState(CalendarPermissionState.denied),
      );
      expect(find.text("You're all clear today"), findsOneWidget);
      expect(find.text('Dentist Appointment'), findsNothing);
    });

    testWidgets('H-R17/H-R36: the hero flips from STARTS AT to STARTED once '
        'the stop has started', (tester) async {
      final h = await _pump(tester);
      expect(find.text('STARTS AT 9:45 AM'), findsOneWidget);

      await advanceTo(tester, h, fixtureDay(0, 9, 45));
      expect(find.text('STARTS AT 9:45 AM'), findsNothing);
      expect(find.text('STARTED 9:45 AM'), findsOneWidget);

      await advanceTo(tester, h, fixtureDay(0, 10, 30));
      expect(find.text('STARTED 9:45 AM'), findsNothing);
      expect(find.text('STARTS AT 11:00 AM'), findsOneWidget);
    });

    testWidgets('H-R13/H-R36: a stop that ends drops off Assisted Care and the '
        'next one is promoted', (tester) async {
      final h = await _pump(tester);
      expect(find.text('Dentist Appointment'), findsOneWidget);

      await advanceTo(tester, h, fixtureDay(0, 10, 30));
      expect(find.text('Dentist Appointment'), findsNothing);
      expect(find.text('STARTS AT 11:00 AM'), findsOneWidget);
    });

    testWidgets(
      'tapping Take me there still shows the directions SnackBar stub (real '
      'launch is M8)',
      (tester) async {
        final h = await _pump(tester);
        await tester.tap(find.text('Take me there'));
        await tester.pump();

        expect(
          find.text('Starting directions to Dentist Appointment...'),
          findsOneWidget,
        );
        expect(h.maps.calls, isEmpty);
      },
    );

    testWidgets(
      'tapping a quick place card (Home) shows SnackBar "Starting directions to Home..."',
      (tester) async {
        await _pump(tester);
        await tester.tap(find.text('Home'));
        await tester.pump();

        expect(find.text('Starting directions to Home...'), findsOneWidget);
      },
    );

    testWidgets(
      'when settingsController.setShowLaterToday(false) is called, LATER TODAY is hidden',
      (tester) async {
        final h = await _pump(tester);
        expect(find.text('LATER TODAY'), findsOneWidget);

        h.settings.setShowLaterToday(false);
        await tester.pumpAndSettle();

        expect(find.text('LATER TODAY'), findsNothing);
      },
    );

    testWidgets(
      'tapping the Settings gear (Open settings) pushes SettingsPage',
      (tester) async {
        await _pump(tester);
        expect(find.byType(SettingsPage), findsNothing);

        await tester.tap(find.byTooltip('Open settings'));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsPage), findsOneWidget);
      },
    );
  });
}
