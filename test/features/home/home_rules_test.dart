// Home (Next Up) rules H-R1..H-R36 from docs/design/home/spec.md.
//
// Step 2 of M4: this file pins TODAY's behavior of HomePage / HomeController /
// AssistedCareHomePage so the refactor has a safety net. Each DECIDED target
// that the code does not meet yet is written as a skipped test:
//
//  * Targets expressible on today's public surface are skipped `testWidgets`
//    (reason in the name, `skip: true`, as M3 did). They keep the same
//    HomeController-based harness, so M4 must re-point them to the new surface.
//  * Targets that need the planned surface (`homeStopsProvider`, derived from
//    the events provider, and the `MapsLauncher` interface with a fake) cannot
//    compile yet. They are in the clearly marked commented block at the end of
//    this file, one sketch per rule ID. M4 turns each into a real `test(...)`.
//
// Pins whose name ends "(today)" describe behavior the spec REMOVES or changes
// (leave-by, Route all, SnackBar stubs, notice banner, 12-hour only). They are
// expected to be deleted or flipped when the matching target test is unskipped.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/places/models/place.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

const _dentist = HomeStop(
  id: 'dentist',
  title: 'Dentist Appointment',
  location: '123 Main St, Suite 400',
  startTimeLabel: '2:00 PM',
  timeRangeLabel: '2:00 – 2:45 PM',
  leaveByLabel: '1:42 PM',
  etaMinutes: 18,
  travelMode: TravelMode.driving,
  calendarName: 'Personal',
  isWritable: true,
);

const _pharmacy = HomeStop(
  id: 'pharmacy',
  title: 'Pharmacy Pickup',
  location: '450 Oak Ave',
  startTimeLabel: '4:00 PM',
  timeRangeLabel: '4:00 – 4:15 PM',
  leaveByLabel: '3:48 PM',
  etaMinutes: 12,
  travelMode: TravelMode.walking,
  calendarName: '',
  isWritable: false,
);

const _dinner = HomeStop(
  id: 'dinner',
  title: 'Dinner with Alex',
  location: '78 Market St',
  startTimeLabel: '6:30 PM',
  timeRangeLabel: '6:30 – 8:00 PM',
  leaveByLabel: '6:05 PM',
  etaMinutes: 25,
  travelMode: TravelMode.driving,
  calendarName: 'Personal',
  isWritable: true,
);

Future<void> pumpHome(
  WidgetTester tester,
  HomeController controller, {
  ValueChanged<int>? onSwitchTab,
  double textScale = 1.0,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: HomePage(controller: controller, onSwitchTab: onSwitchTab),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Size _sizeOfButton(WidgetTester tester, Type type, String label) {
  final button = find.ancestor(
    of: find.text(label),
    matching: find.byType(type),
  );
  return tester.getSize(button.first);
}

void main() {
  group('Home rules: selection (H-R1..H-R10)', () {
    testWidgets(
      'H-R1 (today): Home renders HomeController.stops, its own sample '
      'dataset, not Events data',
      (tester) async {
        // Pins the legacy source; flips to "derived from eventsProvider" in M4.
        await pumpHome(tester, HomeController());
        expect(find.text('Dentist Appointment'), findsOneWidget);
        expect(find.text('Pharmacy Pickup'), findsOneWidget);
        expect(find.text('Dinner with Alex'), findsOneWidget);
        expect(HomeController.defaultSampleStops.map((s) => s.id), <String>[
          'sample-dentist',
          'sample-pharmacy',
          'sample-dinner',
        ]);
      },
    );

    testWidgets(
      'H-R10: first stop is the hero, the rest are listed under LATER TODAY in order',
      (tester) async {
        await pumpHome(
          tester,
          HomeController(initialStops: [_dentist, _pharmacy, _dinner]),
        );
        expect(find.text('LATER TODAY'), findsOneWidget);
        expect(find.byType(FilledButton), findsNWidgets(2)); // two "Go"
        expect(find.text('Go'), findsNWidgets(2));
        // Hero shows the first stop's overline; later rows show the others.
        expect(find.text('NEXT STOP · DRIVING'), findsOneWidget);
        final pharmacyY = tester.getTopLeft(find.text('Pharmacy Pickup')).dy;
        final dinnerY = tester.getTopLeft(find.text('Dinner with Alex')).dy;
        final dentistY = tester.getTopLeft(find.text('Dentist Appointment')).dy;
        expect(dentistY, lessThan(pharmacyY));
        expect(pharmacyY, lessThan(dinnerY));
      },
    );

    testWidgets(
      'H-R10: LATER TODAY label and list are hidden with a single stop',
      (tester) async {
        await pumpHome(tester, HomeController(initialStops: [_dentist]));
        expect(find.text('Dentist Appointment'), findsOneWidget);
        expect(find.text('LATER TODAY'), findsNothing);
        expect(find.text('Go'), findsNothing);
      },
    );

    testWidgets('H-R10: every later stop is rendered, no cap', (tester) async {
      final many = [
        _dentist,
        for (var i = 0; i < 6; i++)
          _pharmacy.copyWith(id: 'p$i', title: 'Stop $i'),
      ];
      await pumpHome(tester, HomeController(initialStops: many));
      for (var i = 0; i < 6; i++) {
        expect(find.text('Stop $i'), findsOneWidget);
      }
    });
  });

  group('Home rules: travel mode, ETA, leave-by, headline (H-R14..H-R20)', () {
    testWidgets('H-R18: hero overline is NEXT STOP · <MODE LABEL UPPERCASED>', (
      tester,
    ) async {
      await pumpHome(
        tester,
        HomeController(
          initialStops: [_pharmacy], // walking
        ),
      );
      expect(
        find.text('NEXT STOP · ${TravelMode.walking.label.toUpperCase()}'),
        findsOneWidget,
      );
    });

    testWidgets(
      'H-R20: hero metadata row is "<time range> · <address>" on one line',
      (tester) async {
        await pumpHome(tester, HomeController(initialStops: [_dentist]));
        final meta = tester.widget<Text>(
          find.text('2:00 – 2:45 PM · 123 Main St, Suite 400'),
        );
        expect(meta.maxLines, 1);
        expect(meta.overflow, TextOverflow.ellipsis);
      },
    );

    testWidgets('H-R15 (today): ETA is stored and always shown: hero pill and '
        'later-row "(<n>m)"', (tester) async {
      // Flips in M4: ETA derived from EtaEstimator, hidden when null.
      await pumpHome(
        tester,
        HomeController(initialStops: [_dentist, _pharmacy]),
      );
      expect(find.text('18 min'), findsOneWidget);
      expect(find.textContaining('(12m)'), findsOneWidget);
    });

    testWidgets(
      'H-R14 (today): travel mode is the stop\'s stored mode, per stop',
      (tester) async {
        // Flips in M4: override ?? SettingsController.defaultTravelMode.
        await pumpHome(tester, HomeController(initialStops: [_pharmacy]));
        expect(find.text('NEXT STOP · WALKING'), findsOneWidget);
      },
    );

    testWidgets('H-R16 (today): leave-by literals are shown in hero, later row '
        'and detail sheet', (tester) async {
      // Flips in M4: leave-by hidden everywhere.
      await pumpHome(
        tester,
        HomeController(initialStops: [_dentist, _pharmacy]),
      );
      expect(find.text('Leave by 1:42 PM'), findsOneWidget);
      expect(find.text('4:00 PM · Leave 3:48 PM (12m)'), findsOneWidget);
      await tester.tap(find.text('Dentist Appointment'));
      await tester.pumpAndSettle();
      expect(find.text('2:00 – 2:45 PM · Leave by 1:42 PM'), findsOneWidget);
    });

    testWidgets(
      'H-R16 target: no leave-by anywhere on Home (KNOWN BUG: H-R16 literal leave-by, fixed in M4)',
      (tester) async {
        await pumpHome(
          tester,
          HomeController(initialStops: [_dentist, _pharmacy]),
        );
        expect(find.textContaining('Leave'), findsNothing);
        await tester.tap(find.text('Dentist Appointment'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Leave'), findsNothing);
      },
      skip: true,
    );

    testWidgets(
      'H-R17 target: hero headline is "Starts at <start time>" (KNOWN BUG: H-R17 headline is "Leave by", fixed in M4)',
      (tester) async {
        await pumpHome(tester, HomeController(initialStops: [_dentist]));
        expect(find.text('Starts at 2:00 PM'), findsOneWidget);
      },
      skip: true,
    );

    testWidgets(
      'H-R19 target: later row subtitle is "<start>" or "<start> · <n>m" (KNOWN BUG: H-R19 shows Leave text, fixed in M4)',
      (tester) async {
        await pumpHome(
          tester,
          HomeController(initialStops: [_dentist, _pharmacy]),
        );
        expect(find.text('4:00 PM · 12m'), findsOneWidget);
      },
      skip: true,
    );
  });

  group('Home rules: formatting (H-R21, H-R22)', () {
    testWidgets('H-R21 (today): times are pre-formatted 12-hour labels, '
        'ignoring the 24-hour setting', (tester) async {
      await pumpHome(tester, HomeController(initialStops: [_dentist, _dinner]));
      expect(find.textContaining('2:00 – 2:45 PM'), findsOneWidget);
      expect(find.textContaining('6:30 PM'), findsOneWidget);
    });
  });

  group('Home rules: actions (H-R23..H-R28)', () {
    testWidgets(
      'H-R23 (today): hero "Start directions" only shows a SnackBar stub',
      (tester) async {
        // Flips in M4: real Maps launch with address + effective mode.
        await pumpHome(
          tester,
          HomeController(initialStops: [_dentist, _pharmacy]),
        );
        await tester.tap(find.text('Start directions'));
        await tester.pump();
        expect(
          find.text('Starting directions to Dentist Appointment...'),
          findsOneWidget,
        );
      },
    );

    testWidgets('H-R23 (today): later-row "Go" only shows a SnackBar stub', (
      tester,
    ) async {
      await pumpHome(
        tester,
        HomeController(initialStops: [_dentist, _pharmacy]),
      );
      await tester.tap(find.text('Go'));
      await tester.pump();
      expect(
        find.text('Starting directions to Pharmacy Pickup...'),
        findsOneWidget,
      );
    });

    testWidgets(
      'H-R23 (today): sheet "Start directions" closes the sheet, then shows the stub',
      (tester) async {
        await pumpHome(tester, HomeController(initialStops: [_dentist]));
        await tester.tap(find.text('Dentist Appointment'));
        await tester.pumpAndSettle();
        // Hero button and sheet button both read "Start directions".
        expect(find.text('Start directions'), findsNWidgets(2));
        await tester.tap(find.text('Start directions').last);
        await tester.pumpAndSettle();
        expect(find.text('Start directions'), findsOneWidget); // sheet gone
        expect(
          find.text('Starting directions to Dentist Appointment...'),
          findsOneWidget,
        );
      },
    );

    testWidgets('H-R27 (today): "Route all (N)" pill shows with 2+ stops and '
        'only shows a SnackBar', (tester) async {
      await pumpHome(
        tester,
        HomeController(initialStops: [_dentist, _pharmacy, _dinner]),
      );
      expect(find.text('Route all (3)'), findsOneWidget);
      await tester.tap(find.text('Route all (3)'));
      await tester.pump();
      expect(find.text('Routing all 3 stops in Maps...'), findsOneWidget);
    });

    testWidgets('H-R27 (today): no "Route all" pill with a single stop', (
      tester,
    ) async {
      await pumpHome(tester, HomeController(initialStops: [_dentist]));
      expect(find.textContaining('Route all'), findsNothing);
    });

    testWidgets(
      'H-R27 target: no Route all pill with several stops (KNOWN BUG: H-R27 pill still present, fixed in M4)',
      (tester) async {
        await pumpHome(
          tester,
          HomeController(initialStops: [_dentist, _pharmacy, _dinner]),
        );
        expect(find.textContaining('Route all'), findsNothing);
      },
      skip: true,
    );
  });

  group('Home rules: detail sheet (H-R29, H-R30)', () {
    testWidgets('H-R29: tapping the hero card opens a sheet with title, range, '
        'address, mode+ETA, calendar and a Start directions button', (
      tester,
    ) async {
      await pumpHome(
        tester,
        HomeController(initialStops: [_dentist, _pharmacy]),
      );
      await tester.tap(find.text('Dentist Appointment'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      final sheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text('Dentist Appointment')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('123 Main St, Suite 400'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('${TravelMode.driving.label} · 18 min ETA'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Personal')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Start directions')),
        findsOneWidget,
      );
    });

    testWidgets('H-R29: tapping a later row opens the sheet for that stop; '
        'the calendar row is omitted when calendarName is empty', (
      tester,
    ) async {
      await pumpHome(
        tester,
        HomeController(initialStops: [_dentist, _pharmacy]),
      );
      await tester.tap(find.text('Pharmacy Pickup'));
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text('450 Oak Ave')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Personal')),
        findsNothing,
      );
    });

    testWidgets('H-R29: sheet "Start directions" button is 48 dp tall', (
      tester,
    ) async {
      await pumpHome(tester, HomeController(initialStops: [_dentist]));
      await tester.tap(find.text('Dentist Appointment'));
      await tester.pumpAndSettle();
      final button = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(FilledButton),
      );
      expect(tester.getSize(button).height, 48);
    });

    testWidgets(
      'H-R30: the sheet is read-only: no edit, delete or travel-mode controls',
      (tester) async {
        await pumpHome(tester, HomeController(initialStops: [_dentist]));
        await tester.tap(find.text('Dentist Appointment'));
        await tester.pumpAndSettle();
        final sheet = find.byType(BottomSheet);
        for (final label in ['Edit', 'Delete', 'Reset', 'Save']) {
          expect(
            find.descendant(of: sheet, matching: find.textContaining(label)),
            findsNothing,
            reason: label,
          );
        }
        expect(
          find.descendant(of: sheet, matching: find.byType(TextField)),
          findsNothing,
        );
      },
    );
  });

  group('Home rules: empty, permission, notice, states (H-R31..H-R35)', () {
    testWidgets(
      'H-R32: with no stops Home shows the all-clear empty state and no hero or list',
      (tester) async {
        await pumpHome(tester, HomeController(initialStops: const []));
        expect(find.text("You're all clear for today"), findsOneWidget);
        expect(
          find.text("No remaining stops with addresses on today's schedule."),
          findsOneWidget,
        );
        expect(find.text('View Events'), findsOneWidget);
        expect(find.text('Saved Places'), findsOneWidget);
        expect(find.text('LATER TODAY'), findsNothing);
        expect(find.text('Start directions'), findsNothing);
      },
    );

    testWidgets(
      'H-R32/H-R33: "View Events" switches to tab 1, "Saved Places" to tab 2',
      (tester) async {
        final tabs = <int>[];
        await pumpHome(
          tester,
          HomeController(initialStops: const []),
          onSwitchTab: tabs.add,
        );
        await tester.tap(find.text('View Events'));
        await tester.tap(find.text('Saved Places'));
        expect(tabs, [1, 2]);
      },
    );

    testWidgets(
      'H-R32: empty-state buttons do not throw when onSwitchTab is null',
      (tester) async {
        await pumpHome(tester, HomeController(initialStops: const []));
        await tester.tap(find.text('View Events'));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'H-R32: updating the controller to empty swaps list for empty state live',
      (tester) async {
        final controller = HomeController(initialStops: [_dentist, _pharmacy]);
        await pumpHome(tester, controller);
        expect(find.text('Dentist Appointment'), findsOneWidget);
        controller.setStops(const []);
        await tester.pumpAndSettle();
        expect(find.text("You're all clear for today"), findsOneWidget);
        expect(find.text('Dentist Appointment'), findsNothing);
      },
    );

    testWidgets(
      'H-R35: Home renders on the first frame, with no loading or error state',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: HomePage(
                controller: HomeController(initialStops: [_dentist]),
              ),
            ),
          ),
        );
        // No pumpAndSettle: one frame is enough.
        expect(find.text('Dentist Appointment'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );

    testWidgets(
      'H-R31 (today): Home ignores calendar permission and still shows stops',
      (tester) async {
        // The page has no access to SettingsController at all. Flips in M4:
        // permission empty state replaces hero and list.
        await pumpHome(tester, HomeController(initialStops: [_dentist]));
        expect(find.text('Dentist Appointment'), findsOneWidget);
        expect(
          find.text('Calendar access denied. Tap Fix to enable access.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'H-R34 (today): a HomeNotice banner shows above the list and its action clears it',
      (tester) async {
        // Dead in production (setNotice has no caller). Removed in M4.
        final controller = HomeController(
          initialStops: [_dentist],
          initialNotice: const HomeNotice(
            message: 'Sign in again',
            actionLabel: 'Fix it',
          ),
        );
        await pumpHome(tester, controller);
        expect(find.text('Sign in again'), findsOneWidget);
        await tester.tap(find.text('Fix it'));
        await tester.pumpAndSettle();
        expect(find.text('Sign in again'), findsNothing);
        expect(controller.notice, isNull);
      },
    );

    test('H-R34 (today): no notice is set by default', () {
      expect(HomeController().notice, isNull);
    });
  });

  group('Home rules: accessibility (H-R16 era tap targets, 48 dp)', () {
    testWidgets('hero "Start directions" is 46 dp tall today', (tester) async {
      await pumpHome(tester, HomeController(initialStops: [_dentist]));
      expect(
        _sizeOfButton(tester, ElevatedButton, 'Start directions').height,
        46,
      );
    });

    testWidgets('later-row "Go" is 44 dp tall today', (tester) async {
      await pumpHome(
        tester,
        HomeController(initialStops: [_dentist, _pharmacy]),
      );
      expect(_sizeOfButton(tester, FilledButton, 'Go').height, 44);
    });

    testWidgets(
      'tap targets target: hero Start directions and later Go are at least 48x48 (KNOWN BUG: 46 dp and 44 dp, fixed in M4)',
      (tester) async {
        await pumpHome(
          tester,
          HomeController(initialStops: [_dentist, _pharmacy]),
        );
        final hero = _sizeOfButton(tester, ElevatedButton, 'Start directions');
        final go = _sizeOfButton(tester, FilledButton, 'Go');
        expect(hero.height, greaterThanOrEqualTo(48));
        expect(go.width, greaterThanOrEqualTo(48));
        expect(go.height, greaterThanOrEqualTo(48));
      },
      skip: true,
    );

    testWidgets('renders without overflow at a large text scale', (
      tester,
    ) async {
      await pumpHome(
        tester,
        HomeController(initialStops: [_dentist, _pharmacy]),
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Home rules: Assisted Care coupling (H-R36)', () {
    Future<void> pumpAssisted(WidgetTester tester, HomeController home) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final settings = SettingsController();
      final places = PlacesController();
      addTearDown(settings.dispose);
      addTearDown(places.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AssistedCareHomePage(
              settingsController: settings,
              homeController: home,
              placesController: places,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'H-R36 (today): Assisted Care hero and later list read HomeController.stops',
      (tester) async {
        await pumpAssisted(
          tester,
          HomeController(initialStops: [_dentist, _pharmacy, _dinner]),
        );
        expect(find.text('Dentist Appointment'), findsOneWidget);
        expect(find.text('LEAVE AT 1:42 PM'), findsOneWidget);
        expect(find.text('LATER TODAY'), findsOneWidget);
        expect(find.textContaining('Pharmacy Pickup'), findsOneWidget);
        expect(find.textContaining('Dinner with Alex'), findsOneWidget);
      },
    );

    testWidgets(
      'H-R36: with no stops Assisted Care shows its own all-clear hero',
      (tester) async {
        await pumpAssisted(tester, HomeController(initialStops: const []));
        expect(find.text("You're all clear today"), findsOneWidget);
        expect(find.text('Take me there'), findsNothing);
      },
    );

    testWidgets(
      'H-R36 (today): "Take me there" shows the SnackBar stub for the first stop',
      (tester) async {
        // Stays a stub after M4 (real launch is M8).
        await pumpAssisted(tester, HomeController(initialStops: [_dentist]));
        await tester.tap(find.text('Take me there'));
        await tester.pump();
        expect(
          find.text('Starting directions to Dentist Appointment...'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'H-R36 target: Assisted Care hero has no "LEAVE AT" text (KNOWN BUG: H-R16/H-R36 leave-by shown, fixed in M4)',
      (tester) async {
        await pumpAssisted(tester, HomeController(initialStops: [_dentist]));
        expect(find.textContaining('LEAVE AT'), findsNothing);
      },
      skip: true,
    );
  });

  group('Home rules: spec statements with no behavior change', () {
    test(
      'H-R22: stops carry no all-day concept (HomeStop has no isAllDay)',
      () {
        // Today a stop is only pre-formatted labels; "All day" never appears.
        expect(_dentist.timeRangeLabel, isNot(contains('All day')));
      },
    );
  });

  // ==========================================================================
  // TARGET TESTS THAT CANNOT COMPILE YET (planned surface, M4)
  //
  // `homeStopsProvider` (Riverpod; today's stops derived from eventsProvider,
  // currentNowProvider, settingsControllerProvider; the spec names it
  // `nextUpProvider` in section 5, M4 settles the final name) and
  // `MapsLauncher` + `FakeMapsLauncher` (lib/data/maps/, lib/data/fakes/) do
  // not exist. Sketches below use the existing Events harness pattern
  // (ProviderContainer with settingsControllerProvider, clockProvider
  // = FixedClock(eventsFixtureNow), eventsRepositoryProvider =
  // FakeEventsRepository, etaEstimatorProvider) and `fixtureEvent`
  // from test/fixtures/events_fixtures.dart. eventsFixtureNow = 2026-11-15 09:00.
  // Each is to be unskipped/converted to a real `test(...)` by M4.
  //
  // KNOWN BUG: H-R1 (fixed in M4)
  //   test('H-R1: stops are derived from events, not a separate dataset', () {
  //     final c = harness(events: [fixtureEvent(id: 'a', location: '1 A St',
  //         startsAt: fixtureDay(0, 14), endsAt: fixtureDay(0, 15))]);
  //     expect(stopIds(c.read(homeStopsProvider)), ['a']);
  //   }, skip: 'KNOWN BUG: H-R1 Home uses its own sample stops (fixed in M4)');
  //
  // KNOWN BUG: H-R2 calendar selection same as Events (primary + extras + groups)
  //   events on a non-selected calendar excluded; group event (groupName != null)
  //   on a non-selected calendar included; changing source/extras in settings
  //   re-filters live.
  //
  // KNOWN BUG: H-R3 "today" = local day of now; candidate when startsAt is before
  //   DateTime(y, m, d + 1) and endsAt is after now; tomorrow's event excluded;
  //   DST day (23/25 h) boundary correct.
  //
  // KNOWN BUG: H-R4 all-day events (even with an address) never appear.
  //
  // KNOWN BUG: H-R5 timed multi-day (Mon 10:00 to Wed 11:00, crossing two or more
  //   midnights) excluded; 22:00 to 01:00 (one midnight) is NOT multi-day.
  //
  // KNOWN BUG: H-R6 remaining = endsAt after now: in-progress included, event
  //   ended before now excluded, endsAt == now excluded, zero-length event at
  //   now excluded.
  //
  // KNOWN BUG: H-R7 only events with non-blank trimmed location (null, '' and
  //   '   ' excluded); the trimmed address is what the stop carries; group and
  //   read-only events with an address included.
  //
  // KNOWN BUG: H-R8 (decided A): timed event started yesterday 22:00, ends today
  //   01:00 is included when now is before 01:00 (use a now before 01:00).
  //
  // KNOWN BUG: H-R9 order: startsAt asc, then endsAt asc, then title
  //   (case-insensitive), then id; a full tie must give the same order on
  //   every run and for either input order.
  //
  // KNOWN BUG: H-R11 recompute on events add/edit/delete, travel-mode override,
  //   and settings changes (calendar choice, default travel mode, 24-hour).
  //
  // KNOWN BUG: H-R12 uses currentNowProvider (refresh on resume / midnight).
  //
  // KNOWN BUG: H-R13 timer drop of the ended Next Up (testWidgets, fake time):
  //   pump HomePage inside the AppShell-level refresher with FixedClock moving;
  //   at the earliest endsAt the hero disappears, the next stop is promoted,
  //   and with none left the H-R32 empty state shows; an open detail sheet keeps
  //   its snapshot.
  //
  // KNOWN BUG: H-R14 effective mode = travelModeOverride ?? default setting
  //   (setDefaultTravelMode(walking) changes the hero overline to WALKING).
  //
  // KNOWN BUG: H-R15 ETA from etaEstimatorProvider: NoEtaEstimator hides the
  //   hero pill, the "(<n>m)" in the later row, and the ETA part of the sheet
  //   row; FixedEtaEstimator shows 18/38/24/22 by mode.
  //
  // KNOWN BUG: H-R21 24-hour setting: with setUse24HourTime(true) the hero
  //   metadata reads "14:00 – 14:45 · <address>", the headline "Starts at
  //   14:00"; with false "2:00 – 2:45 PM"; times converted from UTC to local.
  //
  // KNOWN BUG: H-R23/H-R25/H-R24 Maps launch with FakeMapsLauncher:
  //   hero "Start directions", later "Go", sheet "Start directions" each call
  //   launcher.openDirections(address: <trimmed location>, mode: <effective
  //   mode>) once; Google (Android): https://www.google.com/maps/dir/?api=1
  //   &destination=<address>&travelmode=<driving|walking|transit|bicycling>;
  //   Apple (iOS): https://maps.apple.com/?daddr=<address>&dirflg=<d|w|r|c>;
  //   address is URI-encoded; origin omitted. Sheet button pops the sheet first.
  //
  // KNOWN BUG: H-R26 launcher returns false or throws: friendly floating
  //   SnackBar ("Couldn't open Maps. Try again or check that a maps app is
  //   installed."), no crash, no retry (FakeMapsLauncher: ok / false / throws).
  //
  // KNOWN BUG: H-R28 Events detail sheet "Start directions" uses the same
  //   launcher (event_detail_sheet.dart).
  //
  // KNOWN BUG: H-R31 permission gate in the provider: writeOnly / denied /
  //   notDetermined give permissionRequired (no stops) and HomePage shows
  //   PermissionEmptyState with the Events copy (EventsStrings) and the action
  //   opening PermissionRecoverySheet; fullAccess gives ready(...).
  //
  // KNOWN BUG: H-R34 no HomeNotice banner: HomeNotice and notice state removed
  //   (covered by the removal of the (today) pins above).
  //
  // KNOWN BUG: H-R36 Assisted Care reads the same provider (same selection and
  //   order as Home) instead of HomeController.
  // ==========================================================================
}
