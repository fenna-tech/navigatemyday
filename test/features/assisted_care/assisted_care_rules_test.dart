// Rule tests for Assisted Care (docs/design/assisted-care/spec.md, AC-R1..AC-R40).
//
// Written before the M8 refactor. A test whose rule the current code already
// follows passes now. A test for behavior the decided target adds or changes
// is written for the target and skipped with `M8 target: AC-Rn`; the builder
// removes the skip as each slice lands.
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_places_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_stops_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_sync_provider.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../settings/support/settings_test_support.dart';

const String _mapsFailed =
    "Couldn't open Maps. Try again or check that a maps app is installed.";

/// Pumps the real `AppShell` in Assisted Care mode (no page bar by default).
///
/// With [groups] given, the seeded groups are loaded as a sync would, unless
/// [syncGroups] is false (tests of who triggers the sync, AC-R27).
Future<HomeHarness> _pump(
  WidgetTester tester, {
  List<CalendarEvent>? events,
  void Function(SettingsNotifier s)? configure,
  CalendarPermissionState calendarPermission =
      CalendarPermissionState.fullAccess,
  FakePlacesRepository? places,
  FakeGroupsRepository? groups,
  bool syncGroups = true,
  FakeMapsLauncher? maps,
  double textScale = 1.0,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final h = HomeHarness(
    places: places,
    groups: groups,
    maps: maps,
    events: events ?? threeStopsToday(),
    calendarPermission: calendarPermission,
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
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const AppShell(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (groups != null && syncGroups) {
    await h.container.read(groupsNotifierProvider.notifier).syncAll();
    await tester.pumpAndSettle();
  }
  return h;
}

/// Names found on screen, top to bottom then left to right.
List<String> _onScreen(WidgetTester tester, Iterable<String> names) {
  final found = [
    for (final name in names)
      if (find.text(name).evaluate().isNotEmpty) name,
  ];
  found.sort((a, b) {
    final pa = tester.getTopLeft(find.text(a));
    final pb = tester.getTopLeft(find.text(b));
    final byRow = pa.dy.compareTo(pb.dy);
    return byRow != 0 ? byRow : pa.dx.compareTo(pb.dx);
  });
  return found;
}

Finder _iconIn(String place, IconData icon) => find.descendant(
  of: find.ancestor(of: find.text(place), matching: find.byType(InkWell)).first,
  matching: find.byIcon(icon),
);

Finder _cardOf(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(InkWell)).first;

/// A text whose content equals [text] ignoring case.
Finder _textIgnoringCase(String text) => find.byWidgetPredicate(
  (w) => w is Text && (w.data?.toLowerCase() == text.toLowerCase()),
);

typedef _GroupEvent = ({
  String id,
  String title,
  String address,
  DateTime start,
  DateTime end,
});

/// A group named [name] with [places] and [events] in a new fake repository.
Future<(FakeGroupsRepository, SharedGroup)> _group(
  String name, {
  List<({String id, String name, String address})> places = const [],
  List<_GroupEvent> events = const [],
  FakeGroupsRepository? into,
}) async {
  final repo = into ?? FakeGroupsRepository.empty();
  final group = await fxAddGroup(repo, name, places: places);
  for (final e in events) {
    await repo.createEvent(
      group.id,
      id: e.id,
      title: e.title,
      address: e.address,
      startsAt: e.start,
      endsAt: e.end,
    );
  }
  return (repo, group);
}

_GroupEvent _gEvent(
  String id,
  String title,
  DateTime start,
  DateTime end, {
  String address = '9 Group Rd',
}) => (id: id, title: title, address: address, start: start, end: end);

List<SavedPlace> _saved(List<String> names, {bool pinned = false}) => [
  for (final (i, name) in names.indexed)
    fxSaved(
      'q$i',
      name: name,
      address: '$i Quick St',
      minutesAgo: i,
      isPinned: pinned,
    ),
];

/// Provider-level harness (slice A: data only, no page): the Assisted Care
/// providers kept alive over [HomeHarness], with the Groups repository synced
/// unless [sync] is false. Without [places] the private places are empty.
Future<HomeHarness> _providers({
  List<CalendarEvent>? events,
  FakeGroupsRepository? groups,
  FakePlacesRepository? places,
  bool sync = true,
  CalendarPermissionState calendarPermission =
      CalendarPermissionState.fullAccess,
  void Function(SettingsNotifier s)? configure,
}) async {
  final h = HomeHarness(
    events: events ?? threeStopsToday(),
    groups: groups,
    places: places ?? FakePlacesRepository(seed: const []),
    calendarPermission: calendarPermission,
    configure: configure,
  );
  await h.ready();
  h.container.listen(assistedCareStopsProvider, (_, _) {});
  h.container.listen(assistedCarePlacesProvider, (_, _) {});
  await h.container.read(savedPlacesProvider.future);
  if (groups != null && sync) {
    await h.container.read(groupsNotifierProvider.notifier).syncAll();
  }
  return h;
}

List<String> _stopIds(HomeHarness h) => [
  for (final s in h.container.read(assistedCareStopsProvider)) s.eventId,
];

List<String> _quickNames(HomeHarness h) => [
  for (final e in h.container.read(assistedCarePlacesProvider).entries) e.name,
];

/// A widget test for target behavior that the current code does not have yet:
/// wrapped in a skipped group, as the M7 tests did.
void skippedWidgets(
  String rule,
  String description,
  WidgetTesterCallback body,
) {
  group(description, () {
    testWidgets('M8 target', body);
  }, skip: 'M8 target: $rule');
}

void main() {
  // --- 2.1 Entry, shell and navigation ---------------------------------

  group('AC-R1: Assisted Care is tab 0, or the whole screen without the page '
      'bar', () {
    testWidgets(
      'with Assisted Care on and no page bar it is the whole screen',
      (tester) async {
        await _pump(tester);
        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(find.byType(HomePage), findsNothing);
        expect(find.text('Next Up'), findsNothing);
        expect(find.text('Events'), findsNothing);
        expect(find.text('Places'), findsNothing);
      },
    );

    testWidgets('with the page bar on it replaces tab 0 and keeps the bar', (
      tester,
    ) async {
      await _pump(tester, configure: (s) => s.setShowPageBar(true));
      expect(find.byType(AssistedCareHomePage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
      expect(find.text('Events'), findsWidgets);
      expect(find.text('Places'), findsWidgets);
    });

    testWidgets('with Assisted Care off the tab is Home', (tester) async {
      await _pump(tester, configure: (s) => s.setAssistedCareEnabled(false));
      expect(find.byType(AssistedCareHomePage), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
    });
  });

  testWidgets('AC-R2: the shell keeps "now" and the hero current without the '
      'page bar', (tester) async {
    final h = await _pump(tester);
    expect(find.text('Dentist Appointment'), findsOneWidget);
    await advanceTo(tester, h, fixtureDay(0, 10, 30));
    expect(find.text('Dentist Appointment'), findsNothing);
    expect(find.text('Pharmacy Pickup'), findsOneWidget);
    expect(find.text('STARTS AT 11:00 AM'), findsOneWidget);
  });

  group('AC-R3: the gear opens Settings with a Back button', () {
    testWidgets('gear pushes SettingsPage and Back returns', (tester) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Open settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsNothing);
      expect(find.text('Your next stop'), findsOneWidget);
    });

    testWidgets('turning Assisted Care off inside Settings swaps tab 0 to '
        'Home', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.byTooltip('Open settings'));
      await tester.pumpAndSettle();
      h.settings.setAssistedCareEnabled(false);
      await tester.pumpAndSettle();
      expect(
        find.byType(AssistedCareHomePage, skipOffstage: false),
        findsNothing,
      );
      expect(find.byType(HomePage, skipOffstage: false), findsOneWidget);
    });
  });

  // --- 2.2 Header -------------------------------------------------------

  group('AC-R4: the date line comes from the injected clock via intl', () {
    testWidgets('shows the long date of currentNowProvider', (tester) async {
      await _pump(tester);
      // eventsFixtureNow is Sunday 2026-11-15.
      expect(find.text('Sunday, November 15'), findsOneWidget);
    });

    testWidgets('moves to the next day when the clock crosses local midnight', (
      tester,
    ) async {
      final h = await _pump(tester);
      h.refreshNowTo(fixtureDay(1, 0, 5));
      await tester.pumpAndSettle();
      expect(find.text('Monday, November 16'), findsOneWidget);
    });
  }, skip: 'M8 target: AC-R4');

  group('AC-R5: the heading is always "Your next stop"', () {
    testWidgets('with stops', (tester) async {
      await _pump(tester);
      expect(find.text('Your next stop'), findsOneWidget);
    });

    testWidgets('with no stops', (tester) async {
      await _pump(tester, events: const []);
      expect(find.text('Your next stop'), findsOneWidget);
    });
  });

  // --- 2.3 Hero card ----------------------------------------------------

  group('AC-R6: the hero is the first Next Up stop', () {
    testWidgets('earliest remaining timed event with an address', (
      tester,
    ) async {
      await _pump(
        tester,
        events: [
          todayStop('late', 15, 0, title: 'Late Stop'),
          todayStop('early', 10, 0, title: 'Early Stop'),
        ],
      );
      expect(find.text('Early Stop'), findsOneWidget);
      expect(find.text('3:00 PM · Late Stop'), findsOneWidget);
    });

    testWidgets('an in-progress event is the hero; ended, address-less and '
        'all-day events are left out', (tester) async {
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
            'allday',
            title: 'All Day',
            startsAt: fixtureDay(0),
            endsAt: fixtureDay(1),
            isAllDay: true,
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
      expect(find.text('All Day'), findsNothing);
      expect(find.text('1:00 PM · Next Stop'), findsOneWidget);
    });
  });

  group('AC-R7: the hero overline says Starts at or Started', () {
    testWidgets('before the start: STARTS AT <time>, no LEAVE AT', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('STARTS AT 9:45 AM'), findsOneWidget);
      expect(find.textContaining('LEAVE'), findsNothing);
    });

    testWidgets('startsAt equal to now counts as STARTED', (tester) async {
      await _pump(tester, events: [todayStop('now', 9, 0, title: 'Right Now')]);
      expect(find.text('STARTED 9:00 AM'), findsOneWidget);
    });

    testWidgets('flips to STARTED when the clock passes the start', (
      tester,
    ) async {
      final h = await _pump(tester);
      await advanceTo(tester, h, fixtureDay(0, 9, 45));
      expect(find.text('STARTS AT 9:45 AM'), findsNothing);
      expect(find.text('STARTED 9:45 AM'), findsOneWidget);
    });
  });

  group('AC-R8: hero title and metadata line', () {
    testWidgets('shows the title and "<range> · <address>" with no ETA, '
        'travel mode or calendar name', (tester) async {
      await _pump(tester);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(
        find.text('9:45 – 10:30 AM · 123 Main St, Suite 400'),
        findsOneWidget,
      );
      expect(find.text('Personal'), findsNothing);
      expect(find.textContaining('min'), findsNothing);
      expect(find.textContaining('Driving'), findsNothing);
    });

    testWidgets('a long address wraps instead of ellipsizing', (tester) async {
      const long =
          '1234 A Very Long Boulevard Name That Goes On, Building 7, Floor 12, '
          'Suite 1200, Springfield, Illinois 62704, United States';
      await _pump(
        tester,
        events: [todayStop('long', 10, 0, title: 'Far Away', location: long)],
      );
      final metadata = tester.widget<Text>(find.textContaining(long));
      expect(metadata.maxLines, isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('AC-R9: Take me there opens directions', () {
    testWidgets('opens the hero address with its mode and the Maps app', (
      tester,
    ) async {
      final h = await _pump(tester);
      await tester.tap(find.text('Take me there'));
      await tester.pumpAndSettle();
      expect(h.maps.calls, [
        (address: '123 Main St, Suite 400', mode: TravelMode.driving),
      ]);
      final mapsApp = h.container.read(settingsNotifierProvider).mapsApp;
      expect(h.maps.apps, [mapsApp]);
      expect(find.textContaining('Starting directions'), findsNothing);
    });

    testWidgets('uses the stop travel mode override', (tester) async {
      final h = await _pump(
        tester,
        events: [
          todayStop(
            'walk',
            10,
            0,
            title: 'Walk There',
            location: '5 Park Ln',
            travelModeOverride: TravelMode.walking,
          ),
        ],
      );
      await tester.tap(find.text('Take me there'));
      await tester.pumpAndSettle();
      expect(h.maps.calls.single.mode, TravelMode.walking);
    });

    testWidgets('a launch that returns false shows the failure SnackBar', (
      tester,
    ) async {
      final h = await _pump(tester, maps: FakeMapsLauncher(result: false));
      await tester.tap(find.text('Take me there'));
      await tester.pump();
      expect(find.text(_mapsFailed), findsOneWidget);
      expect(h.maps.calls, hasLength(1));
    });
  }, skip: 'M8 target: AC-R9');

  group('AC-R10: the all-clear hero', () {
    testWidgets('with no stops: check, title, body and no button', (
      tester,
    ) async {
      await _pump(tester, events: const []);
      expect(find.text("You're all clear today"), findsOneWidget);
      expect(
        find.text('Tap any saved place below for directions.'),
        findsOneWidget,
      );
      expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsOneWidget);
      expect(find.text('Take me there'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.text('LATER TODAY'), findsNothing);
    });

    testWidgets('without full calendar access it shows the same card', (
      tester,
    ) async {
      await _pump(tester, calendarPermission: CalendarPermissionState.denied);
      expect(find.text("You're all clear today"), findsOneWidget);
      expect(find.text('Dentist Appointment'), findsNothing);
    });
  });

  // --- 2.4 Later Today --------------------------------------------------

  group('AC-R11: LATER TODAY lists the stops after the first', () {
    testWidgets('shows every stop after the hero, in order, with no cap', (
      tester,
    ) async {
      await _pump(
        tester,
        events: [
          for (var i = 1; i <= 5; i++)
            todayStop('s$i', 9 + i, 0, title: 'S$i', location: '$i Rd'),
        ],
      );
      expect(find.text('LATER TODAY'), findsOneWidget);
      expect(find.text('10:00 AM · S1'), findsNothing);
      expect(
        _onScreen(tester, [
          '11:00 AM · S2',
          '12:00 PM · S3',
          '1:00 PM · S4',
          '2:00 PM · S5',
        ]),
        ['11:00 AM · S2', '12:00 PM · S3', '1:00 PM · S4', '2:00 PM · S5'],
      );
    });

    testWidgets('a single stop shows no LATER TODAY card', (tester) async {
      await _pump(tester, events: [todayStop('only', 10, 0)]);
      expect(find.text('LATER TODAY'), findsNothing);
    });

    testWidgets('showLaterToday off hides the card and keeps the hero', (
      tester,
    ) async {
      await _pump(tester, configure: (s) => s.setShowLaterToday(false));
      expect(find.text('LATER TODAY'), findsNothing);
      expect(find.text('11:00 AM · Pharmacy Pickup'), findsNothing);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.text('Take me there'), findsOneWidget);
    });
  });

  group('AC-R12: the assisted group events join the Next Up list', () {
    testWidgets('without an assistedGroupId group events are not added', (
      tester,
    ) async {
      final (repo, _) = await _group(
        'Family',
        events: [
          _gEvent('g1', 'Group Lunch', fixtureDay(0, 12), fixtureDay(0, 13)),
        ],
      );
      await _pump(tester, groups: repo);
      expect(find.textContaining('Group Lunch'), findsNothing);
    });

    group('with an assistedGroupId', () {
      testWidgets('today remaining timed events with an address appear in '
          'LATER TODAY', (tester) async {
        final (repo, group) = await _group(
          'Family',
          events: [
            _gEvent('g1', 'Group Lunch', fixtureDay(0, 12), fixtureDay(0, 13)),
            _gEvent('g2', 'Group Done', fixtureDay(0, 6), fixtureDay(0, 7)),
            _gEvent(
              'g3',
              'Group Blank',
              fixtureDay(0, 14),
              fixtureDay(0, 15),
              address: '  ',
            ),
            _gEvent(
              'g4',
              'Group Tomorrow',
              fixtureDay(1, 9),
              fixtureDay(1, 10),
            ),
            _gEvent('g5', 'Group Retreat', fixtureDay(-1, 9), fixtureDay(2, 9)),
          ],
        );
        await _pump(
          tester,
          groups: repo,
          configure: (s) => s.setAssistedGroupId(group.id),
        );
        expect(find.text('12:00 PM · Group Lunch'), findsOneWidget);
        expect(find.textContaining('Group Done'), findsNothing);
        expect(find.textContaining('Group Blank'), findsNothing);
        expect(find.textContaining('Group Tomorrow'), findsNothing);
        expect(find.textContaining('Group Retreat'), findsNothing);
      });

      testWidgets('group events use the default travel mode', (tester) async {
        final (repo, group) = await _group(
          'Family',
          events: [
            _gEvent(
              'g1',
              'Group Lunch',
              fixtureDay(0, 12),
              fixtureDay(0, 13),
              address: '77 Lunch Ln',
            ),
          ],
        );
        final h = await _pump(
          tester,
          groups: repo,
          configure: (s) {
            s.setAssistedGroupId(group.id);
            s.setDefaultTravelMode(TravelMode.transit);
          },
        );
        await tester.tap(find.text('12:00 PM · Group Lunch'));
        await tester.pumpAndSettle();
        expect(h.maps.calls, [
          (address: '77 Lunch Ln', mode: TravelMode.transit),
        ]);
      });

      testWidgets('events of another group are not added', (tester) async {
        final (repo, group) = await _group('Family');
        await _group(
          'Other',
          into: repo,
          events: [
            _gEvent('o1', 'Other Event', fixtureDay(0, 12), fixtureDay(0, 13)),
          ],
        );
        await _pump(
          tester,
          groups: repo,
          configure: (s) => s.setAssistedGroupId(group.id),
        );
        expect(find.textContaining('Other Event'), findsNothing);
      });
    });
  }, skip: 'M8 target: AC-R12');

  testWidgets('AC-R12: without an assistedGroupId the Next Up list is only '
      'the personal stops', (tester) async {
    await _pump(tester);
    expect(find.text('Dentist Appointment'), findsOneWidget);
    expect(find.text('11:00 AM · Pharmacy Pickup'), findsOneWidget);
    expect(find.text('6:30 PM · Dinner with Alex'), findsOneWidget);
  });

  group('AC-R13: personal and group stops are merged; the first is the '
      'hero', () {
    testWidgets('a group event before the first personal stop is the hero', (
      tester,
    ) async {
      final (repo, group) = await _group(
        'Family',
        events: [
          _gEvent(
            'g1',
            'Early Group Visit',
            fixtureDay(0, 9, 15),
            fixtureDay(0, 9, 40),
          ),
        ],
      );
      await _pump(
        tester,
        groups: repo,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(find.text('STARTS AT 9:15 AM'), findsOneWidget);
      expect(find.text('Early Group Visit'), findsOneWidget);
      expect(find.text('9:45 AM · Dentist Appointment'), findsOneWidget);
    });

    testWidgets('ties on start order by end, title (case-insensitive), id', (
      tester,
    ) async {
      final (repo, group) = await _group(
        'Family',
        events: [
          _gEvent('g1', 'beta', fixtureDay(0, 9, 45), fixtureDay(0, 10, 30)),
        ],
      );
      await _pump(
        tester,
        groups: repo,
        events: [todayStop('p1', 9, 45, title: 'Alpha')],
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('9:45 AM · beta'), findsOneWidget);
    });
  }, skip: 'M8 target: AC-R13');

  group('AC-R14: Later Today rows', () {
    testWidgets('time and title on one ellipsized line, dot and chevron, no '
        'address', (tester) async {
      await _pump(tester);
      final row = tester.widget<Text>(find.text('11:00 AM · Pharmacy Pickup'));
      expect(row.maxLines, 1);
      expect(row.overflow, TextOverflow.ellipsis);
      expect(find.byIcon(CupertinoIcons.chevron_right), findsNWidgets(2));
      expect(find.byIcon(CupertinoIcons.circle_fill), findsNWidgets(2));
      expect(find.textContaining('450 Oak Ave'), findsNothing);
    });

    testWidgets('rows follow the 24-hour setting', (tester) async {
      await _pump(tester, configure: (s) => s.setUse24HourTime(true));
      expect(find.text('11:00 · Pharmacy Pickup'), findsOneWidget);
      expect(find.text('18:30 · Dinner with Alex'), findsOneWidget);
    });
  });

  group('AC-R15: tapping a Later Today row opens that stop', () {
    testWidgets('opens the row address with its mode and the Maps app', (
      tester,
    ) async {
      final h = await _pump(tester);
      await tester.tap(find.text('11:00 AM · Pharmacy Pickup'));
      await tester.pumpAndSettle();
      expect(h.maps.calls, [
        (address: '450 Oak Ave', mode: TravelMode.driving),
      ]);
      expect(h.maps.apps, [h.container.read(settingsNotifierProvider).mapsApp]);
      expect(find.textContaining('Starting directions'), findsNothing);
    });

    testWidgets('a failed launch shows the failure SnackBar', (tester) async {
      await _pump(tester, maps: FakeMapsLauncher(result: false));
      await tester.tap(find.text('11:00 AM · Pharmacy Pickup'));
      await tester.pump();
      expect(find.text(_mapsFailed), findsOneWidget);
    });
  }, skip: 'M8 target: AC-R15');

  group('AC-R16: group stops do not depend on calendar access', () {
    testWidgets('with access denied, group stops are still shown and there is '
        'no permission UI', (tester) async {
      final (repo, group) = await _group(
        'Family',
        events: [
          _gEvent('g1', 'Group Lunch', fixtureDay(0, 12), fixtureDay(0, 13)),
        ],
      );
      await _pump(
        tester,
        groups: repo,
        calendarPermission: CalendarPermissionState.denied,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(find.text('Group Lunch'), findsOneWidget);
      expect(find.text('Dentist Appointment'), findsNothing);
      expect(find.text("You're all clear today"), findsNothing);
    });
  }, skip: 'M8 target: AC-R16');

  testWidgets('AC-R16: with access denied and no group the all-clear card '
      'shows and no permission prompt is added', (tester) async {
    await _pump(tester, calendarPermission: CalendarPermissionState.denied);
    expect(find.text("You're all clear today"), findsOneWidget);
    expect(find.textContaining('permission'), findsNothing);
    expect(find.textContaining('Allow'), findsNothing);
  });

  // --- 2.5 Quick Places -------------------------------------------------

  group('AC-R17: with an assisted group the Quick Places are its shared '
      'places', () {
    testWidgets('shows only the group places, not private or other groups', (
      tester,
    ) async {
      final (repo, group) = await _group(
        'Family',
        places: [
          (id: 's1', name: 'Oak Clinic', address: '1 Oak St'),
          (id: 's2', name: 'Pharmacy', address: '2 Elm St'),
        ],
      );
      await _group(
        'Other',
        into: repo,
        places: [(id: 'o1', name: 'Other Place', address: '3 Other St')],
      );
      await _pump(
        tester,
        groups: repo,
        places: FakePlacesRepository(
          seed: [fxSaved('p1', name: 'Mine', isPinned: true)],
        ),
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_onScreen(tester, ['Oak Clinic', 'Pharmacy']), [
        'Oak Clinic',
        'Pharmacy',
      ]);
      expect(find.text('Mine'), findsNothing);
      expect(find.text('Other Place'), findsNothing);
    });
  }, skip: 'M8 target: AC-R17');

  group('AC-R18: with no assisted group the Quick Places are private '
      'places', () {
    testWidgets('pinned places only when any is pinned', (tester) async {
      await _pump(
        tester,
        places: FakePlacesRepository(
          seed: [
            fxSaved('p1', name: 'Pinned', isPinned: true),
            fxSaved('p2', name: 'Plain'),
          ],
        ),
      );
      expect(find.text('Pinned'), findsOneWidget);
      expect(find.text('Plain'), findsNothing);
    });

    testWidgets('the saved places when none is pinned', (tester) async {
      await _pump(
        tester,
        places: FakePlacesRepository(seed: _saved(['Bravo', 'Alpha'])),
      );
      expect(_onScreen(tester, ['Alpha', 'Bravo']), ['Alpha', 'Bravo']);
    });

    testWidgets('the shared places of the user groups are excluded', (
      tester,
    ) async {
      final (repo, _) = await _group(
        'Family',
        places: [(id: 's1', name: 'Shared Spot', address: '1 S St')],
      );
      await _pump(
        tester,
        groups: repo,
        places: FakePlacesRepository(
          seed: [fxSaved('p1', name: 'Mine', isPinned: true)],
        ),
      );
      expect(find.text('Mine'), findsOneWidget);
      expect(find.text('Shared Spot'), findsNothing);
    });
  }, skip: 'M8 target: AC-R18');

  group('AC-R19: at most four Quick Places, in Places order', () {
    testWidgets('private places: the first four A-Z, case-insensitive', (
      tester,
    ) async {
      final names = ['Echo', 'alpha', 'Delta', 'Bravo', 'Charlie'];
      await _pump(tester, places: FakePlacesRepository(seed: _saved(names)));
      expect(_onScreen(tester, names), ['alpha', 'Bravo', 'Charlie', 'Delta']);
      expect(find.text('Echo'), findsNothing);
    });

    testWidgets('pinned places in A-Z order, at most four', (tester) async {
      final names = ['E', 'D', 'C', 'B', 'A'];
      await _pump(
        tester,
        places: FakePlacesRepository(seed: _saved(names, pinned: true)),
      );
      expect(_onScreen(tester, names), ['A', 'B', 'C', 'D']);
    });

    testWidgets('group places: the first four by name then id', (tester) async {
      final names = ['Echo', 'Alpha', 'Delta', 'Bravo', 'Charlie'];
      final (repo, group) = await _group(
        'Family',
        places: [
          for (final (i, n) in names.indexed)
            (id: 's$i', name: n, address: '$i G St'),
        ],
      );
      await _pump(
        tester,
        groups: repo,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_onScreen(tester, names), ['Alpha', 'Bravo', 'Charlie', 'Delta']);
    });

    testWidgets('a selected group with no places falls back to the private '
        'places', (tester) async {
      final (repo, group) = await _group('Family');
      await _pump(
        tester,
        groups: repo,
        places: FakePlacesRepository(
          seed: [fxSaved('p1', name: 'Mine', isPinned: true)],
        ),
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(find.text('Mine'), findsOneWidget);
    });
  }, skip: 'M8 target: AC-R19');

  testWidgets('AC-R19: private places show at most four, A-Z, case-'
      'insensitive', (tester) async {
    final names = ['Echo', 'alpha', 'Delta', 'Bravo', 'Charlie'];
    await _pump(tester, places: FakePlacesRepository(seed: _saved(names)));
    expect(_onScreen(tester, names), ['alpha', 'Bravo', 'Charlie', 'Delta']);
    expect(find.text('Echo'), findsNothing);
  });

  skippedWidgets(
    'AC-R20',
    'AC-R20: places with a blank address are not Quick Places, so '
        'four usable ones fill the slots',
    (tester) async {
      await _pump(
        tester,
        places: FakePlacesRepository(
          seed: [
            fxSaved('blank', name: 'Aardvark', address: ''),
            ..._saved(['Alpha', 'Bravo', 'Charlie', 'Delta']),
          ],
        ),
      );
      expect(find.text('Aardvark'), findsNothing);
      expect(_onScreen(tester, ['Alpha', 'Bravo', 'Charlie', 'Delta']), [
        'Alpha',
        'Bravo',
        'Charlie',
        'Delta',
      ]);
    },
  );

  group('AC-R21: heading of the places section', () {
    testWidgets('private source: "Saved places"', (tester) async {
      await _pump(
        tester,
        places: FakePlacesRepository(seed: _saved(['Alpha'])),
      );
      expect(_textIgnoringCase('Saved places'), findsOneWidget);
      expect(find.textContaining('CARE GROUP'), findsNothing);
    });

    testWidgets('group source: "<Group name> places"', (tester) async {
      final (repo, group) = await _group(
        'Family',
        places: [(id: 's1', name: 'Oak Clinic', address: '1 Oak St')],
      );
      await _pump(
        tester,
        groups: repo,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_textIgnoringCase('Family places'), findsOneWidget);
    });

    testWidgets('no cards: no heading and no grid', (tester) async {
      await _pump(tester, places: FakePlacesRepository());
      expect(_textIgnoringCase('Saved places'), findsNothing);
      expect(find.byType(GridView), findsNothing);
    });
  }, skip: 'M8 target: AC-R21');

  group('AC-R22: Quick Places layout', () {
    testWidgets('two columns at phone width', (tester) async {
      await _pump(
        tester,
        places: FakePlacesRepository(
          seed: _saved(['Alpha', 'Bravo', 'Charlie']),
        ),
      );
      final a = tester.getTopLeft(find.text('Alpha'));
      final b = tester.getTopLeft(find.text('Bravo'));
      final c = tester.getTopLeft(find.text('Charlie'));
      expect(a.dy, b.dy);
      expect(b.dx, greaterThan(a.dx));
      expect(c.dy, greaterThan(a.dy));
    });

    skippedWidgets(
      'AC-R22',
      'at a large text scale the cards neither overflow nor clip',
      (tester) async {
        await _pump(
          tester,
          textScale: 2.0,
          places: FakePlacesRepository(
            seed: _saved(['Alpha', 'Bravo', 'Charlie', 'Delta']),
          ),
        );
        expect(tester.takeException(), isNull);
        // One column when the scale is large: all cards share a left edge.
        final lefts = {
          for (final n in ['Alpha', 'Bravo', 'Charlie', 'Delta'])
            tester.getTopLeft(find.text(n)).dx,
        };
        expect(lefts, hasLength(1));
      },
    );
  });

  group('AC-R23: place icons', () {
    testWidgets('category first, then the name heuristics, else the pin', (
      tester,
    ) async {
      await _pump(
        tester,
        places: FakePlacesRepository(
          seed: [
            fxSaved(
              'i1',
              name: 'Nest',
              category: PlaceCategory.home,
              isPinned: true,
            ),
            fxSaved('i2', name: 'Oak Clinic', isPinned: true),
            fxSaved('i3', name: 'Downtown Gym', isPinned: true),
            fxSaved(
              'i4',
              name: 'Office',
              category: PlaceCategory.work,
              isPinned: true,
            ),
          ],
        ),
      );
      expect(_iconIn('Nest', CupertinoIcons.house_fill), findsOneWidget);
      expect(
        _iconIn('Oak Clinic', CupertinoIcons.bandage_fill),
        findsOneWidget,
      );
      expect(_iconIn('Downtown Gym', CupertinoIcons.bolt_fill), findsOneWidget);
      expect(_iconIn('Office', CupertinoIcons.briefcase_fill), findsOneWidget);
    });

    testWidgets('a place matching nothing gets the map pin', (tester) async {
      await _pump(
        tester,
        places: FakePlacesRepository(
          seed: [fxSaved('i5', name: 'Park', isPinned: true)],
        ),
      );
      expect(_iconIn('Park', CupertinoIcons.map_pin_ellipse), findsOneWidget);
    });

    testWidgets('name heuristics are substring matches and home wins over '
        'clinic', (tester) async {
      await _pump(
        tester,
        places: FakePlacesRepository(
          seed: [
            fxSaved('i1', name: 'Homestead', isPinned: true),
            fxSaved('i2', name: 'Gymnasium', isPinned: true),
            fxSaved('i3', name: 'Home Clinic', isPinned: true),
          ],
        ),
      );
      expect(_iconIn('Homestead', CupertinoIcons.house_fill), findsOneWidget);
      expect(_iconIn('Gymnasium', CupertinoIcons.bolt_fill), findsOneWidget);
      expect(_iconIn('Home Clinic', CupertinoIcons.house_fill), findsOneWidget);
    });
  });

  group('AC-R24: place card content', () {
    testWidgets('icon and one-line name only, at least 72 high', (
      tester,
    ) async {
      await _pump(
        tester,
        places: FakePlacesRepository(
          seed: [
            fxSaved(
              'c1',
              name: 'A Place With A Really Long Name That Cannot Fit',
              address: '55 Secret St',
              isPinned: true,
            ),
          ],
        ),
      );
      final name = tester.widget<Text>(
        find.text('A Place With A Really Long Name That Cannot Fit'),
      );
      expect(name.maxLines, 1);
      expect(name.overflow, TextOverflow.ellipsis);
      expect(find.textContaining('55 Secret St'), findsNothing);
      expect(
        tester
            .getSize(_cardOf('A Place With A Really Long Name That Cannot Fit'))
            .height,
        greaterThanOrEqualTo(72),
      );
    });
  });

  group('AC-R25: tapping a place card opens directions', () {
    testWidgets('opens the trimmed address with the default mode and Maps '
        'app', (tester) async {
      final h = await _pump(
        tester,
        configure: (s) => s.setDefaultTravelMode(TravelMode.walking),
        places: FakePlacesRepository(
          seed: [
            fxSaved(
              'p1',
              name: 'Oak Clinic',
              address: ' 9 Oak St ',
              isPinned: true,
            ),
          ],
        ),
      );
      await tester.tap(find.text('Oak Clinic'));
      await tester.pumpAndSettle();
      expect(h.maps.calls, [(address: '9 Oak St', mode: TravelMode.walking)]);
      expect(h.maps.apps, [h.container.read(settingsNotifierProvider).mapsApp]);
      expect(find.textContaining('Starting directions'), findsNothing);
    });

    testWidgets('a failed launch shows the failure SnackBar', (tester) async {
      await _pump(
        tester,
        maps: FakeMapsLauncher(result: false),
        places: FakePlacesRepository(
          seed: [fxSaved('p1', name: 'Oak Clinic', isPinned: true)],
        ),
      );
      await tester.tap(find.text('Oak Clinic'));
      await tester.pump();
      expect(find.text(_mapsFailed), findsOneWidget);
    });
  }, skip: 'M8 target: AC-R25');

  testWidgets('AC-R26: a places read error renders as no places, with no '
      'error text or spinner', (tester) async {
    final repo = FakePlacesRepository(
      seed: [fxSaved('p1', name: 'Hidden', isPinned: true)],
    )..readFailure = const AppFailure.unknown(debugMessage: 'disk');
    await _pump(tester, places: repo);
    expect(find.text('Hidden'), findsNothing);
    expect(find.text('Your next stop'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('rror'), findsNothing);
    expect(find.textContaining('retry'), findsNothing);
  });

  // --- 2.6 Group data and the assisted group ----------------------------

  group('AC-R27: Assisted Care syncs Groups', () {
    testWidgets('the first time it is shown it loads the group data itself', (
      tester,
    ) async {
      final (repo, group) = await _group(
        'Family',
        places: [(id: 's1', name: 'Oak Clinic', address: '1 Oak St')],
      );
      final h = await _pump(
        tester,
        groups: repo,
        syncGroups: false,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(h.container.read(groupsNotifierProvider).hasSyncedOnce, isTrue);
      expect(find.text('Oak Clinic'), findsOneWidget);
    });

    testWidgets('pull-to-refresh runs a sync that picks up new data', (
      tester,
    ) async {
      final (repo, group) = await _group(
        'Family',
        places: [(id: 's1', name: 'Oak Clinic', address: '1 Oak St')],
      );
      await _pump(
        tester,
        groups: repo,
        syncGroups: false,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(find.text('New Spot'), findsNothing);
      await repo.createPlace(
        group.id,
        id: 's2',
        name: 'New Spot',
        address: '2 New St',
      );
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('New Spot'), findsOneWidget);
    });
  }, skip: 'M8 target: AC-R27');

  group('AC-R28: resolving the stored assistedGroupId', () {
    testWidgets('an id that matches no group acts as None and is cleared '
        'after a clean sync', (tester) async {
      final (repo, _) = await _group(
        'Family',
        places: [(id: 's1', name: 'Shared Spot', address: '1 S St')],
      );
      final h = await _pump(
        tester,
        groups: repo,
        places: FakePlacesRepository(
          seed: [fxSaved('p1', name: 'Mine', isPinned: true)],
        ),
        configure: (s) => s.setAssistedGroupId('left-group'),
      );
      expect(find.text('Mine'), findsOneWidget);
      expect(find.text('Shared Spot'), findsNothing);
      expect(
        h.container.read(settingsNotifierProvider).assistedGroupId,
        isNull,
      );
    });

    testWidgets('an id that matches a group is kept', (tester) async {
      final (repo, group) = await _group('Family');
      final h = await _pump(
        tester,
        groups: repo,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(
        h.container.read(settingsNotifierProvider).assistedGroupId,
        group.id,
      );
    });
  }, skip: 'M8 target: AC-R28');

  // --- 2.7 Settings rows ------------------------------------------------

  group('AC-R29: the ASSISTED CARE settings section', () {
    testWidgets('dependent rows appear only when Assisted Care is on', (
      tester,
    ) async {
      final t = TestSettings();
      await useTallSurface(tester);
      await tester.pumpWidget(t.app(const SettingsPage()));
      await tester.pumpAndSettle();
      expect(find.text('ASSISTED CARE'), findsOneWidget);
      expect(find.text('Assisted Care'), findsOneWidget);
      expect(find.text('Simple display'), findsNothing);
      expect(find.text('Show later today'), findsNothing);

      t.notifier.setAssistedCareEnabled(true);
      await tester.pumpAndSettle();
      expect(find.text('Simple display'), findsOneWidget);
      expect(find.text('Show later today'), findsOneWidget);
    });

    skippedWidgets(
      'AC-R29',
      'the assisted-group selector row appears with them when the '
          'user has groups',
      (tester) async {
        final (repo, _) = await _group('Family');
        final t = TestSettings(
          overrides: [groupsRepositoryProvider.overrideWithValue(repo)],
        );
        await useTallSurface(tester);
        await tester.pumpWidget(t.app(const SettingsPage()));
        t.notifier.setAssistedCareEnabled(true);
        await t.container.read(groupsNotifierProvider.notifier).syncAll();
        await tester.pumpAndSettle();
        expect(find.text('Assisted group'), findsOneWidget);
      },
    );
  });

  testWidgets('AC-R30: showLaterToday defaults to on and its switch '
      'toggles it', (tester) async {
    expect(fxFreshSettings().showLaterToday, isTrue);
    final t = TestSettings(
      settings: fxDemoSettings().copyWith(assistedCareEnabled: true),
    );
    await useTallSurface(tester);
    await tester.pumpWidget(t.app(const SettingsPage()));
    await tester.pumpAndSettle();
    expect(t.state.showLaterToday, isTrue);
    await tester.tap(switchInRow('Show later today'));
    await tester.pumpAndSettle();
    expect(t.state.showLaterToday, isFalse);
  });

  group('AC-R31: simpleDisplay', () {
    testWidgets('defaults to on and has no effect on the page today', (
      tester,
    ) async {
      expect(fxFreshSettings().simpleDisplay, isTrue);
      await _pump(tester, configure: (s) => s.setSimpleDisplay(false));
      expect(find.text('Your next stop'), findsOneWidget);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.text('LATER TODAY'), findsOneWidget);
    });

    skippedWidgets('AC-R31', 'the Simple display row is hidden', (
      tester,
    ) async {
      final t = TestSettings(
        settings: fxDemoSettings().copyWith(assistedCareEnabled: true),
      );
      await useTallSurface(tester);
      await tester.pumpWidget(t.app(const SettingsPage()));
      await tester.pumpAndSettle();
      expect(find.text('Show later today'), findsOneWidget);
      expect(find.text('Simple display'), findsNothing);
    });
  });

  group('AC-R32..R34: the assisted-group selector', () {
    Future<TestSettings> pumpSettings(
      WidgetTester tester, {
      List<String> groupNames = const [],
      String? assistedGroupId,
    }) async {
      final repo = FakeGroupsRepository.empty();
      for (final n in groupNames) {
        await fxAddGroup(repo, n);
      }
      final t = TestSettings(
        settings: fxDemoSettings().copyWith(
          assistedCareEnabled: true,
          assistedGroupId: assistedGroupId,
        ),
        overrides: [groupsRepositoryProvider.overrideWithValue(repo)],
      );
      await useTallSurface(tester);
      await tester.pumpWidget(t.app(const SettingsPage()));
      await t.container.read(groupsNotifierProvider.notifier).syncAll();
      await tester.pumpAndSettle();
      return t;
    }

    skippedWidgets(
      'AC-R32',
      'AC-R32: the row shows None and opens an action sheet with '
          'None, the groups and Cancel',
      (tester) async {
        await pumpSettings(tester, groupNames: ['Family', 'Club']);
        expect(find.text('Assisted group'), findsOneWidget);
        expect(find.text('None'), findsOneWidget);

        await tester.tap(find.text('Assisted group'));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoActionSheet), findsOneWidget);
        expect(find.text('Family'), findsOneWidget);
        expect(find.text('Club'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
      },
    );

    skippedWidgets(
      'AC-R32',
      'AC-R32: choosing a group writes assistedGroupId, choosing '
          'None clears it',
      (tester) async {
        final t = await pumpSettings(tester, groupNames: ['Family']);
        await tester.tap(find.text('Assisted group'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(CupertinoActionSheet),
            matching: find.text('Family'),
          ),
        );
        await tester.pumpAndSettle();
        final id = t.container.read(groupsNotifierProvider).groups.single.id;
        expect(t.state.assistedGroupId, id);
        expect(find.byType(CupertinoActionSheet), findsNothing);

        await tester.tap(find.text('Assisted group'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(CupertinoActionSheet),
            matching: find.text('None'),
          ),
        );
        await tester.pumpAndSettle();
        expect(t.state.assistedGroupId, isNull);
      },
    );

    skippedWidgets(
      'AC-R33',
      'AC-R33: options are None first, then groups A-Z '
          '(case-insensitive)',
      (tester) async {
        await pumpSettings(tester, groupNames: ['zeta', 'Alpha', 'beta']);
        await tester.tap(find.text('Assisted group'));
        await tester.pumpAndSettle();
        expect(_onScreen(tester, ['None', 'Alpha', 'beta', 'zeta']), [
          'None',
          'Alpha',
          'beta',
          'zeta',
        ]);
      },
    );

    skippedWidgets(
      'AC-R34',
      'AC-R34: the row is hidden when the user has no groups',
      (tester) async {
        await pumpSettings(tester);
        expect(find.text('Show later today'), findsOneWidget);
        expect(find.text('Assisted group'), findsNothing);
      },
    );

    skippedWidgets(
      'AC-R34',
      'AC-R34: a stored id that matches no group shows None',
      (tester) async {
        await pumpSettings(
          tester,
          groupNames: ['Family'],
          assistedGroupId: 'gone',
        );
        expect(find.text('Assisted group'), findsOneWidget);
        expect(find.text('None'), findsOneWidget);
      },
    );
  });

  // --- 2.8 Time, formatting, accessibility, feedback --------------------

  group('AC-R35: today follows the injected clock and the local day', () {
    testWidgets("tomorrow's personal events are not shown", (tester) async {
      await _pump(
        tester,
        events: [
          todayStop('today', 10, 0, title: 'Today Stop'),
          homeEvent(
            'tomorrow',
            title: 'Tomorrow Stop',
            startsAt: fixtureDay(1, 0, 30),
            endsAt: fixtureDay(1, 1, 30),
          ),
        ],
      );
      expect(find.text('Today Stop'), findsOneWidget);
      expect(find.textContaining('Tomorrow Stop'), findsNothing);
    });

    testWidgets('a stop that has ended after the clock moves is dropped', (
      tester,
    ) async {
      final h = await _pump(tester);
      h.refreshNowTo(fixtureDay(0, 12));
      await tester.pumpAndSettle();
      expect(find.text('Dentist Appointment'), findsNothing);
      expect(find.text('Pharmacy Pickup'), findsNothing);
      expect(find.text('Dinner with Alex'), findsOneWidget);
      expect(find.text('STARTS AT 6:30 PM'), findsOneWidget);
    });

    skippedWidgets(
      'AC-R35',
      'a group event that starts just after local midnight is not '
          'today',
      (tester) async {
        final (repo, group) = await _group(
          'Family',
          events: [
            _gEvent('g1', 'After Midnight', fixtureDay(1, 0), fixtureDay(1, 1)),
            _gEvent(
              'g2',
              'Late Tonight',
              fixtureDay(0, 23, 30),
              fixtureDay(1, 0, 30),
            ),
          ],
        );
        await _pump(
          tester,
          groups: repo,
          configure: (s) => s.setAssistedGroupId(group.id),
        );
        expect(find.textContaining('After Midnight'), findsNothing);
        expect(find.text('11:30 PM · Late Tonight'), findsOneWidget);
      },
    );
  });

  group('AC-R36: times follow the 24-hour setting', () {
    testWidgets('12-hour by default: overline, range and rows', (tester) async {
      await _pump(tester);
      expect(find.text('STARTS AT 9:45 AM'), findsOneWidget);
      expect(
        find.text('9:45 – 10:30 AM · 123 Main St, Suite 400'),
        findsOneWidget,
      );
      expect(find.text('6:30 PM · Dinner with Alex'), findsOneWidget);
    });

    testWidgets('24-hour: overline, range and rows', (tester) async {
      await _pump(tester, configure: (s) => s.setUse24HourTime(true));
      expect(find.text('STARTS AT 09:45'), findsOneWidget);
      expect(
        find.textContaining('09:45 – 10:30 · 123 Main St'),
        findsOneWidget,
      );
      expect(find.text('18:30 · Dinner with Alex'), findsOneWidget);
    });
  });

  group('AC-R37: tap targets are at least 48 x 48', () {
    skippedWidgets('AC-R37', 'the settings gear', (tester) async {
      await _pump(tester);
      final size = tester.getSize(find.byTooltip('Open settings'));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    skippedWidgets('AC-R37', 'the Settings Back button', (tester) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Open settings'));
      await tester.pumpAndSettle();
      final back = tester.getSize(find.byTooltip('Back'));
      expect(back.width, greaterThanOrEqualTo(48));
      expect(back.height, greaterThanOrEqualTo(48));
    });

    skippedWidgets('AC-R37', 'every Later Today row', (tester) async {
      await _pump(tester);
      for (final label in [
        '11:00 AM · Pharmacy Pickup',
        '6:30 PM · Dinner with Alex',
      ]) {
        expect(
          tester.getSize(_cardOf(label)).height,
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
    });

    testWidgets('the hero button and the place cards', (tester) async {
      await _pump(tester);
      expect(
        tester.getSize(find.byType(FilledButton)).height,
        greaterThanOrEqualTo(48),
      );
      expect(tester.getSize(_cardOf('Home')).height, greaterThanOrEqualTo(48));
    });
  });

  group('AC-R38: a failed directions launch shows one failure SnackBar', () {
    testWidgets('hero, row and place card all show the shared copy and '
        'nothing else happens', (tester) async {
      await _pump(tester, maps: FakeMapsLauncher(result: false));
      for (final label in [
        'Take me there',
        '11:00 AM · Pharmacy Pickup',
        'Home',
      ]) {
        await tester.tap(find.text(label));
        await tester.pump();
        expect(find.text(_mapsFailed), findsOneWidget, reason: label);
        expect(find.byType(SnackBar), findsOneWidget, reason: label);
      }
      expect(find.byType(AssistedCareHomePage), findsOneWidget);
    });
  }, skip: 'M8 target: AC-R38');

  skippedWidgets(
    'AC-R39',
    'AC-R39: the page has no hard-coded date arrays, DateTime.now() '
        'or stub strings',
    (tester) async {
      final source = File(
        'lib/features/assisted_care/assisted_care_home_page.dart',
      ).readAsStringSync();
      expect(source, isNot(contains('DateTime.now()')));
      expect(source, isNot(contains("'Monday'")));
      expect(source, isNot(contains('Starting directions')));
      expect(source, isNot(contains("'Your next stop'")));
      expect(source, isNot(contains('Colors.')));
      expect(source, isNot(contains('EdgeInsets.all(20)')));
    },
  );

  // --- Provider level (slice A): the data the page will render ----------

  group('AC-R12 (providers): the assisted group events join the stops', () {
    test('without an assistedGroupId group events are not added', () async {
      final (repo, _) = await _group(
        'Family',
        events: [
          _gEvent('g1', 'Group Lunch', fixtureDay(0, 12), fixtureDay(0, 13)),
        ],
      );
      final h = await _providers(groups: repo);
      expect(_stopIds(h), ['dentist', 'pharmacy', 'dinner']);
    });

    test('an id that matches no group adds nothing', () async {
      final (repo, _) = await _group(
        'Family',
        events: [
          _gEvent('g1', 'Group Lunch', fixtureDay(0, 12), fixtureDay(0, 13)),
        ],
      );
      final h = await _providers(
        groups: repo,
        configure: (s) => s.setAssistedGroupId('left-group'),
      );
      expect(_stopIds(h), ['dentist', 'pharmacy', 'dinner']);
    });

    test('today remaining timed events with an address are added', () async {
      final (repo, group) = await _group(
        'Family',
        events: [
          _gEvent('g1', 'Group Lunch', fixtureDay(0, 12), fixtureDay(0, 13)),
          _gEvent('g2', 'Group Done', fixtureDay(0, 6), fixtureDay(0, 7)),
          _gEvent(
            'g3',
            'Group Blank',
            fixtureDay(0, 14),
            fixtureDay(0, 15),
            address: '  ',
          ),
          _gEvent('g4', 'Group Tomorrow', fixtureDay(1, 9), fixtureDay(1, 10)),
          _gEvent('g5', 'Group Retreat', fixtureDay(-1, 9), fixtureDay(2, 9)),
        ],
      );
      final h = await _providers(
        groups: repo,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_stopIds(h), ['dentist', 'pharmacy', 'g1', 'dinner']);
    });

    test(
      'group stops use the default travel mode, no ETA, no calendar',
      () async {
        final (repo, group) = await _group(
          'Family',
          events: [
            _gEvent(
              'g1',
              'Group Lunch',
              fixtureDay(0, 12),
              fixtureDay(0, 13),
              address: ' 77 Lunch Ln ',
            ),
          ],
        );
        final h = await _providers(
          groups: repo,
          events: const [],
          configure: (s) {
            s.setAssistedGroupId(group.id);
            s.setDefaultTravelMode(TravelMode.transit);
          },
        );
        final stop = h.container.read(assistedCareStopsProvider).single;
        expect(stop.eventId, 'g1');
        expect(stop.address, '77 Lunch Ln');
        expect(stop.travelMode, TravelMode.transit);
        expect(stop.etaMinutes, isNull);
        expect(stop.calendarName, '');
      },
    );

    test('events of another group are not added', () async {
      final (repo, group) = await _group('Family');
      await _group(
        'Other',
        into: repo,
        events: [
          _gEvent('o1', 'Other Event', fixtureDay(0, 12), fixtureDay(0, 13)),
        ],
      );
      final h = await _providers(
        groups: repo,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_stopIds(h), ['dentist', 'pharmacy', 'dinner']);
    });
  });

  group('AC-R13 (providers): personal and group stops are merged', () {
    test('a group event before the first personal stop is the first', () async {
      final (repo, group) = await _group(
        'Family',
        events: [
          _gEvent(
            'g1',
            'Early Group Visit',
            fixtureDay(0, 9, 15),
            fixtureDay(0, 9, 40),
          ),
        ],
      );
      final h = await _providers(
        groups: repo,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_stopIds(h), ['g1', 'dentist', 'pharmacy', 'dinner']);
    });

    test('ties order by end, title (case-insensitive), id', () async {
      final (repo, group) = await _group(
        'Family',
        events: [
          _gEvent('g1', 'beta', fixtureDay(0, 9, 45), fixtureDay(0, 10, 30)),
        ],
      );
      final h = await _providers(
        groups: repo,
        events: [todayStop('p1', 9, 45, title: 'Alpha')],
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_stopIds(h), ['p1', 'g1']);
    });
  });

  group('AC-R16 (providers): group stops do not depend on calendar access', () {
    test('with access denied the group stops remain', () async {
      final (repo, group) = await _group(
        'Family',
        events: [
          _gEvent('g1', 'Group Lunch', fixtureDay(0, 12), fixtureDay(0, 13)),
        ],
      );
      final h = await _providers(
        groups: repo,
        calendarPermission: CalendarPermissionState.denied,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_stopIds(h), ['g1']);
    });

    test('with access denied and no group the list is empty', () async {
      final h = await _providers(
        calendarPermission: CalendarPermissionState.denied,
      );
      expect(_stopIds(h), isEmpty);
    });
  });

  group('AC-R17 (providers): with an assisted group the Quick Places are '
      'its shared places', () {
    test('only the group places, not private or other groups', () async {
      final (repo, group) = await _group(
        'Family',
        places: [
          (id: 's1', name: 'Oak Clinic', address: '1 Oak St'),
          (id: 's2', name: 'Pharmacy', address: '2 Elm St'),
        ],
      );
      await _group(
        'Other',
        into: repo,
        places: [(id: 'o1', name: 'Other Place', address: '3 Other St')],
      );
      final h = await _providers(
        groups: repo,
        places: FakePlacesRepository(
          seed: [fxSaved('p1', name: 'Mine', isPinned: true)],
        ),
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_quickNames(h), ['Oak Clinic', 'Pharmacy']);
      final places = h.container.read(assistedCarePlacesProvider);
      expect(places.isGroupSource, isTrue);
      expect(places.groupName, 'Family');
    });
  });

  group('AC-R18 (providers): with no assisted group the Quick Places are '
      'private places', () {
    test('pinned places only when any is pinned', () async {
      final h = await _providers(
        places: FakePlacesRepository(
          seed: [
            fxSaved('p1', name: 'Pinned', isPinned: true),
            fxSaved('p2', name: 'Plain'),
          ],
        ),
      );
      expect(_quickNames(h), ['Pinned']);
      expect(h.container.read(assistedCarePlacesProvider).groupName, isNull);
    });

    test('the saved places when none is pinned', () async {
      final h = await _providers(
        places: FakePlacesRepository(seed: _saved(['Bravo', 'Alpha'])),
      );
      expect(_quickNames(h), ['Alpha', 'Bravo']);
    });

    test('the shared places of the user groups are excluded', () async {
      final (repo, _) = await _group(
        'Family',
        places: [(id: 's1', name: 'Shared Spot', address: '1 S St')],
      );
      final h = await _providers(
        groups: repo,
        places: FakePlacesRepository(
          seed: [fxSaved('p1', name: 'Mine', isPinned: true)],
        ),
      );
      expect(_quickNames(h), ['Mine']);
    });

    test(
      'no group and no private places: none, even with shared ones',
      () async {
        final (repo, _) = await _group(
          'Family',
          places: [(id: 's1', name: 'Shared Spot', address: '1 S St')],
        );
        final h = await _providers(groups: repo);
        expect(_quickNames(h), isEmpty);
      },
    );
  });

  group('AC-R19 (providers): at most four Quick Places, in Places order', () {
    test('private places: the first four A-Z, case-insensitive', () async {
      final h = await _providers(
        places: FakePlacesRepository(
          seed: _saved(['Echo', 'alpha', 'Delta', 'Bravo', 'Charlie']),
        ),
      );
      expect(_quickNames(h), ['alpha', 'Bravo', 'Charlie', 'Delta']);
    });

    test('pinned places in A-Z order, at most four', () async {
      final h = await _providers(
        places: FakePlacesRepository(
          seed: _saved(['E', 'D', 'C', 'B', 'A'], pinned: true),
        ),
      );
      expect(_quickNames(h), ['A', 'B', 'C', 'D']);
    });

    test('group places: the first four by name then id', () async {
      final names = ['Echo', 'Alpha', 'Delta', 'Bravo', 'Charlie'];
      final (repo, group) = await _group(
        'Family',
        places: [
          for (final (i, n) in names.indexed)
            (id: 's$i', name: n, address: '$i G St'),
        ],
      );
      final h = await _providers(
        groups: repo,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_quickNames(h), ['Alpha', 'Bravo', 'Charlie', 'Delta']);
    });

    test(
      'a selected group with no places falls back to private places',
      () async {
        final (repo, group) = await _group('Family');
        final h = await _providers(
          groups: repo,
          places: FakePlacesRepository(
            seed: [fxSaved('p1', name: 'Mine', isPinned: true)],
          ),
          configure: (s) => s.setAssistedGroupId(group.id),
        );
        expect(_quickNames(h), ['Mine']);
        expect(h.container.read(assistedCarePlacesProvider).groupName, isNull);
      },
    );

    test('before the first sync the selected group falls back too', () async {
      final (repo, group) = await _group(
        'Family',
        places: [(id: 's1', name: 'Oak Clinic', address: '1 Oak St')],
      );
      final h = await _providers(
        groups: repo,
        sync: false,
        places: FakePlacesRepository(seed: [fxSaved('p1', name: 'Mine')]),
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_quickNames(h), ['Mine']);
      await h.container.read(groupsNotifierProvider.notifier).syncAll();
      expect(_quickNames(h), ['Oak Clinic']);
    });
  });

  group('AC-R20 (providers): blank-address places are not Quick Places', () {
    test('four usable private places fill the slots', () async {
      final h = await _providers(
        places: FakePlacesRepository(
          seed: [
            fxSaved('b1', name: 'Aaa Blank', address: ' '),
            for (final (i, n) in [
              'Bravo',
              'Charlie',
              'Delta',
              'Echo',
              'Foxtrot',
            ].indexed)
              fxSaved('q$i', name: n, address: '$i Quick St'),
          ],
        ),
      );
      expect(_quickNames(h), ['Bravo', 'Charlie', 'Delta', 'Echo']);
    });
  });

  group('AC-R27 (providers): Assisted Care syncs Groups', () {
    test('ensureSynced loads the group data once per launch', () async {
      final (repo, group) = await _group(
        'Family',
        places: [(id: 's1', name: 'Oak Clinic', address: '1 Oak St')],
      );
      final h = await _providers(
        groups: repo,
        sync: false,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(h.container.read(groupsNotifierProvider).hasSyncedOnce, isFalse);
      final sync = h.container.read(assistedCareSyncProvider.notifier);
      await sync.ensureSynced();
      expect(h.container.read(groupsNotifierProvider).hasSyncedOnce, isTrue);
      expect(_quickNames(h), ['Oak Clinic']);

      // A second call does nothing: new data stays unseen until a refresh.
      await repo.createPlace(
        group.id,
        id: 's2',
        name: 'New Spot',
        address: '2 New St',
      );
      await sync.ensureSynced();
      expect(_quickNames(h), ['Oak Clinic']);
    });

    test('refresh runs a sync that picks up new data', () async {
      final (repo, group) = await _group(
        'Family',
        places: [(id: 's1', name: 'Oak Clinic', address: '1 Oak St')],
      );
      final h = await _providers(
        groups: repo,
        sync: false,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      final sync = h.container.read(assistedCareSyncProvider.notifier);
      await sync.ensureSynced();
      await repo.createPlace(
        group.id,
        id: 's2',
        name: 'New Spot',
        address: '2 New St',
      );
      await sync.refresh();
      expect(_quickNames(h), ['New Spot', 'Oak Clinic']);
    });

    test('a failed sync is swallowed and keeps what is loaded', () async {
      final (repo, group) = await _group(
        'Family',
        places: [(id: 's1', name: 'Oak Clinic', address: '1 Oak St')],
      );
      final h = await _providers(
        groups: repo,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      repo.failNextWith(const AppFailure.offline());
      await h.container.read(assistedCareSyncProvider.notifier).refresh();
      expect(_quickNames(h), ['Oak Clinic']);
    });
  });

  group('AC-R28 (providers): resolving the stored assistedGroupId', () {
    test('an id that matches no group acts as None and is cleared after a '
        'clean sync', () async {
      final (repo, _) = await _group(
        'Family',
        places: [(id: 's1', name: 'Shared Spot', address: '1 S St')],
      );
      final h = await _providers(
        groups: repo,
        sync: false,
        places: FakePlacesRepository(
          seed: [fxSaved('p1', name: 'Mine', isPinned: true)],
        ),
        configure: (s) => s.setAssistedGroupId('left-group'),
      );
      expect(h.container.read(assistedCareGroupProvider), isNull);
      // Not cleared while the groups are unloaded.
      expect(
        h.container.read(settingsNotifierProvider).assistedGroupId,
        'left-group',
      );
      await h.container.read(assistedCareSyncProvider.notifier).ensureSynced();
      expect(_quickNames(h), ['Mine']);
      expect(
        h.container.read(settingsNotifierProvider).assistedGroupId,
        isNull,
      );
    });

    test('an id that matches a group is kept', () async {
      final (repo, group) = await _group('Family');
      final h = await _providers(
        groups: repo,
        sync: false,
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      await h.container.read(assistedCareSyncProvider.notifier).ensureSynced();
      expect(h.container.read(assistedCareGroupProvider)?.id, group.id);
      expect(
        h.container.read(settingsNotifierProvider).assistedGroupId,
        group.id,
      );
    });

    test('a failed sync never clears the id', () async {
      final (repo, _) = await _group('Family');
      final h = await _providers(
        groups: repo,
        sync: false,
        configure: (s) => s.setAssistedGroupId('left-group'),
      );
      repo.failNextWith(const AppFailure.offline());
      await h.container.read(assistedCareSyncProvider.notifier).ensureSynced();
      expect(
        h.container.read(settingsNotifierProvider).assistedGroupId,
        'left-group',
      );
    });
  });

  group('AC-R35 (providers): today follows the injected clock', () {
    test('a group event after local midnight is not today', () async {
      final (repo, group) = await _group(
        'Family',
        events: [
          _gEvent('g1', 'After Midnight', fixtureDay(1, 0), fixtureDay(1, 1)),
          _gEvent(
            'g2',
            'Late Tonight',
            fixtureDay(0, 23, 30),
            fixtureDay(1, 0, 30),
          ),
        ],
      );
      final h = await _providers(
        groups: repo,
        events: const [],
        configure: (s) => s.setAssistedGroupId(group.id),
      );
      expect(_stopIds(h), ['g2']);
    });

    test(
      'a group stop that has ended after the clock moves is dropped',
      () async {
        final (repo, group) = await _group(
          'Family',
          events: [
            _gEvent('g1', 'Group Lunch', fixtureDay(0, 12), fixtureDay(0, 13)),
          ],
        );
        final h = await _providers(
          groups: repo,
          events: const [],
          configure: (s) => s.setAssistedGroupId(group.id),
        );
        expect(_stopIds(h), ['g1']);
        h.refreshNowTo(fixtureDay(0, 13));
        expect(_stopIds(h), isEmpty);
      },
    );
  });

  group('AC-R40: the Events editor group destination is unchanged', () {
    testWidgets('is Family Care with the fallback id when no group is set', (
      tester,
    ) async {
      final h = HomeHarness(events: const []);
      final group = h.events.writableDestinations.last;
      expect(group.isGroup, isTrue);
      expect(group.name, 'Family Care');
      expect(group.id, 'group_family_care');
    });

    testWidgets('uses assistedGroupId as the id but keeps the name', (
      tester,
    ) async {
      final h = HomeHarness(
        events: const [],
        configure: (s) => s.setAssistedGroupId('real-group'),
      );
      final group = h.events.writableDestinations.last;
      expect(group.id, 'real-group');
      expect(group.name, 'Family Care');
    });
  });
}
