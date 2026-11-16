import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/cupertino.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../fixtures/places_fixtures.dart';

/// Assisted Care (tab 0 replacement) reads Home's stops provider (H-R36):
/// same selection and order (plus the assisted group's events), no leave-by,
/// directions open through the Maps launcher (M8).
Future<HomeHarness> _pump(
  WidgetTester tester, {
  List<CalendarEvent>? events,
  void Function(SettingsNotifier s)? configure,
  CalendarPermissionState calendarPermission =
      CalendarPermissionState.fullAccess,
  FakePlacesRepository? places,
  FakeGroupsRepository? groups,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final h = HomeHarness(
    places: places,
    groups: groups,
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
        home: const AppShell(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (groups != null) {
    // AppShell does not sync Groups itself in this mode (the Places tab is
    // not mounted); load the seeded groups as a sync would.
    await h.container.read(groupsNotifierProvider.notifier).syncAll();
    await tester.pumpAndSettle();
  }
  return h;
}

/// Names of the Quick places cards, top to bottom then left to right.
List<String> _quickPlaceNames(WidgetTester tester, Iterable<String> names) {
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
        expect(find.text('SAVED PLACES'), findsOneWidget);
        expect(find.textContaining('CARE GROUP'), findsNothing);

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
      await _pump(tester, calendarPermission: CalendarPermissionState.denied);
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

    testWidgets('AC-R9: tapping Take me there opens directions, no stub '
        'SnackBar', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.text('Take me there'));
      await tester.pump();

      expect(find.textContaining('Starting directions'), findsNothing);
      expect(h.maps.calls, hasLength(1));
      expect(h.maps.calls.single.address, '123 Main St, Suite 400');
    });

    testWidgets('AC-R25: tapping a quick place card opens directions, no stub '
        'SnackBar', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.text('Home'));
      await tester.pump();

      expect(find.textContaining('Starting directions'), findsNothing);
      expect(h.maps.calls, hasLength(1));
    });

    group('Quick places (P-R54, P-R55)', () {
      Finder iconIn(String place, IconData icon) => find.descendant(
        of: find
            .ancestor(of: find.text(place), matching: find.byType(InkWell))
            .first,
        matching: find.byIcon(icon),
      );

      testWidgets(
        'P-R54: with the legacy sample places only the pinned one is a quick place',
        (tester) async {
          await _pump(tester);
          expect(find.text('Home'), findsOneWidget);
          expect(find.text('Gym'), findsNothing);
          expect(find.text('Oak Clinic'), findsNothing);
          expect(find.text('Downtown Pharmacy'), findsNothing);
        },
      );

      testWidgets(
        'P-R54: with no pinned and no shared places the first 4 of all show, in Places-page order (A-Z)',
        (tester) async {
          final names = ['Echo', 'Alpha', 'Delta', 'Bravo', 'Charlie'];
          await _pump(
            tester,
            places: FakePlacesRepository(
              seed: [
                for (final (i, name) in names.indexed)
                  fxSaved(
                    'q$i',
                    name: name,
                    address: '$i Quick St',
                    minutesAgo: i,
                  ),
              ],
            ),
          );
          expect(_quickPlaceNames(tester, names), [
            'Alpha',
            'Bravo',
            'Charlie',
            'Delta',
          ]);
          expect(find.text('Echo'), findsNothing);
        },
      );

      testWidgets(
        'P-R54/AC-R18: with no assisted group only the pinned private places show, in A-Z order; shared and unpinned ones are left out',
        (tester) async {
          final groups = FakeGroupsRepository.empty();
          await fxAddGroup(
            groups,
            'Family',
            places: [
              (id: 's1', name: 'Dentist', address: '1 D St'),
              (id: 's2', name: 'Acme Clinic', address: '2 A St'),
              (id: 's3', name: 'Clinic', address: '3 C St'),
            ],
          );
          await _pump(
            tester,
            groups: groups,
            places: FakePlacesRepository(
              seed: [
                fxSaved('p1', name: 'Zed', isPinned: true),
                fxSaved('p2', name: 'Beta', isPinned: true),
                fxSaved('p3', name: 'Plain'),
              ],
            ),
          );
          expect(
            _quickPlaceNames(tester, [
              'Zed',
              'Beta',
              'Plain',
              'Dentist',
              'Acme Clinic',
              'Clinic',
            ]),
            ['Beta', 'Zed'],
          );
          expect(find.text('Acme Clinic'), findsNothing);
          expect(find.text('Dentist'), findsNothing);
          expect(find.text('Plain'), findsNothing);
        },
      );

      testWidgets(
        'P-R54: icons follow the category, then the name heuristics, else the map pin',
        (tester) async {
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
          expect(iconIn('Nest', CupertinoIcons.house_fill), findsOneWidget);
          expect(
            iconIn('Oak Clinic', CupertinoIcons.bandage_fill),
            findsOneWidget,
          );
          expect(
            iconIn('Downtown Gym', CupertinoIcons.bolt_fill),
            findsOneWidget,
          );
          expect(
            iconIn('Office', CupertinoIcons.briefcase_fill),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'AC-R21: with no places at all the page hides the places heading and shows no cards',
        (tester) async {
          await _pump(tester, places: FakePlacesRepository());
          expect(find.text('Your next stop'), findsOneWidget);
          expect(find.text('SAVED PLACES'), findsNothing);
          expect(find.text('Home'), findsNothing);
        },
      );

      testWidgets(
        'P-R55/AC-R25: tapping a shared quick place (assisted group) opens its address in Maps',
        (tester) async {
          final groups = FakeGroupsRepository.empty();
          final group = await fxAddGroup(
            groups,
            'Family',
            places: [(id: 's1', name: 'Acme Clinic', address: '2 A St')],
          );
          final h = await _pump(
            tester,
            groups: groups,
            places: FakePlacesRepository(),
            configure: (s) => s.setAssistedGroupId(group.id),
          );
          await tester.tap(find.text('Acme Clinic'));
          await tester.pump();
          expect(find.textContaining('Starting directions'), findsNothing);
          expect(h.maps.calls.single.address, '2 A St');
        },
      );
    });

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
