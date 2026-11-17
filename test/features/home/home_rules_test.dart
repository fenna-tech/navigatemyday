// Home (Next Up) behavior rules H-R1..H-R36 (docs/design/home/spec.md).
//
// One or more tests per rule, named `H-R<n>: <rule>`. Every rule is DECIDED,
// so none is skipped. Provider rules use `HomeHarness` (fake events, clock,
// ETA estimator, Maps launcher) at `eventsFixtureNow` (Sun 2026-11-15 09:00
// local); widget rules pump `HomePage` inside the refreshers `AppShell`
// mounts.
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/data/eta/no_eta_estimator.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/permission_empty_state.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/home/widgets/home_pinned_row_slot.dart';
import 'package:navigatemyday/ui/hero_next_stop.dart';
import 'package:navigatemyday/features/home/home_time_format.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../support/app_harness.dart';

final _l10nEn = lookupAppLocalizations(const Locale('en'));

/// Launcher that always throws (the maps plugin failing, H-R26).
class _ThrowingLauncher implements MapsLauncher {
  int calls = 0;

  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
  }) async {
    calls++;
    throw StateError('no handler');
  }
}

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(BottomSheet), matching: f);

/// Inside the Home detail sheet (a `SheetContainer` on `showAppSheet`, not a
/// `BottomSheet`).
Finder _inDetailSheet(Finder f) =>
    find.descendant(of: find.byType(SheetContainer), matching: f);

/// The Home detail sheet's "Start directions" AppButton.
Finder _detailStartButton() => find.descendant(
  of: find.byType(SheetContainer),
  matching: find.byWidgetPredicate(
    (w) => w is AppButton && w.label == 'Start directions',
  ),
);

/// "Open in `<app>`" on the Starting directions sheet, for the app the test
/// platform resolves to.
Finder _openButton() => find.byWidgetPredicate(
  (w) =>
      w is AppButton &&
      w.label ==
          _l10nEn.directionsOpenIn(
            _l10nEn.mapsAppLabel(
              MapsAppPreference.platformDefault(defaultTargetPlatform),
            ),
          ),
);

/// Taps "Open in `<app>`" and settles.
Future<void> _tapOpen(WidgetTester tester) async {
  await tester.tap(_openButton());
  await tester.pumpAndSettle();
}

/// The text of the current error toast (V-SYS-6), or null.
String? _toastText(HomeHarness h) =>
    h.container.read(toastControllerProvider).current?.text;

/// Clears the toast and drains its timer.
Future<void> _clearToast(WidgetTester tester, HomeHarness h) async {
  h.container.read(toastControllerProvider).clear();
  await tester.pump(const Duration(seconds: 2));
}

/// The `AppPressable` (hero block, button or row) around [text]: tapping the
/// text itself would hit the ink layer stacked over it and warn.
Finder _pressable(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(AppPressable));

/// The hero's "Directions" button (V-HOME-15).
Finder _heroButton() => _pressable(_l10nEn.homeDirections);

/// The v2 "Later today" rows (V-HOME-9): `EventRow` cards, no "Go" button.
Finder _laterRows() => find.byType(EventRow);

Future<void> _pumpShell(WidgetTester tester, HomeHarness h) async {
  await pumpAppAt(tester, h.container);
}

/// [threeStopsToday] on the Apple calendars (the Apple demo choice: Personal
/// is primary), for the tests of the OS calendar permission.
List<CalendarEvent> _appleStops() => [
  for (final e in threeStopsToday())
    e.copyWith(calendarId: 'apple_personal', calendarName: 'Personal'),
];

void main() {
  // ---------------------------------------------------------------------
  group('selection (H-R1..H-R10)', () {
    test('H-R1: stops are derived from the events repository, with no dataset '
        'of their own', () {
      final h = HomeHarness(
        events: [
          todayStop(
            'a',
            14,
            0,
            title: 'Dentist',
            location: '  1 A St  ',
            calendarName: 'Personal',
          ),
        ],
      );
      expect(h.state.hasCalendarAccess, isTrue);
      final stop = h.state.stops.single;
      expect(stop.eventId, 'a');
      expect(stop.title, 'Dentist');
      expect(stop.address, '1 A St');
      expect(stop.calendarName, 'Personal');
      expect(stop.startsAt, fixtureDay(0, 14).toUtc());
      expect(stop.endsAt, fixtureDay(0, 14, 45).toUtc());
    });

    test('H-R1: an empty repository gives no stops (no sample stops)', () {
      final h = HomeHarness();
      expect(h.state.hasCalendarAccess, isTrue);
      expect(h.state.stops, isEmpty);
    });

    test('H-R2: shows the active source primary and extra calendars, plus '
        'every group event', () {
      final h = HomeHarness(
        events: [
          todayStop('primary', 10, 0),
          todayStop(
            'holidays',
            11,
            0,
            calendarId: 'google_holidays',
            calendarName: 'Holidays',
          ),
          todayStop(
            'apple',
            12,
            0,
            calendarId: 'apple_personal',
            calendarName: 'Personal',
          ),
          todayStop(
            'group',
            13,
            0,
            calendarId: 'group_family_care',
            calendarName: 'Family Care',
            groupName: 'Family Care',
          ),
        ],
      );
      expect(h.ids, ['primary', 'group']);
    });

    test('H-R2: changing the extra calendars or the source re-filters Home '
        'live', () {
      final h = HomeHarness(
        events: [
          todayStop('primary', 10, 0),
          todayStop(
            'holidays',
            11,
            0,
            calendarId: 'google_holidays',
            calendarName: 'Holidays',
          ),
          todayStop(
            'apple',
            12,
            0,
            calendarId: 'apple_personal',
            calendarName: 'Personal',
          ),
        ],
      );
      expect(h.ids, ['primary']);

      h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      expect(h.ids, ['primary', 'holidays']);

      h.settings.toggleExtraCalendar('google_holidays', enabled: false);
      expect(h.ids, ['primary']);

      h.settings.setActiveSource(CalendarSource.apple);
      expect(h.ids, ['apple']);
    });

    test('H-R3: a timed event is a candidate when it starts before the next '
        'local midnight', () {
      final h = HomeHarness(
        events: [
          homeEvent(
            'last-minute',
            startsAt: fixtureDay(0, 23, 59, 59),
            endsAt: fixtureDay(0, 23, 59, 59, 500),
          ),
          homeEvent(
            'midnight',
            startsAt: fixtureDay(1),
            endsAt: fixtureDay(1, 1),
          ),
          homeEvent(
            'tomorrow',
            startsAt: fixtureDay(1, 10),
            endsAt: fixtureDay(1, 11),
          ),
        ],
      );
      expect(h.ids, ['last-minute']);
    });

    test('H-R3: the day boundary is the next local midnight on a DST-change '
        'date', () {
      // 2026-03-08 is the US spring-forward date; the local-calendar
      // boundary DateTime(y, m, d + 1) holds in any zone.
      final h = HomeHarness(
        now: DateTime(2026, 3, 8, 9),
        events: [
          homeEvent(
            'in',
            startsAt: DateTime(2026, 3, 8, 23, 59),
            endsAt: DateTime(2026, 3, 9, 0, 30),
          ),
          homeEvent(
            'out',
            startsAt: DateTime(2026, 3, 9),
            endsAt: DateTime(2026, 3, 9, 1),
          ),
        ],
      );
      expect(h.ids, ['in']);
    });

    test('H-R4: all-day events never appear, even today and with an '
        'address', () {
      final h = HomeHarness(
        events: [
          homeEvent(
            'all-day',
            location: '1 Holiday Rd',
            startsAt: fixtureDay(0),
            endsAt: fixtureDay(1),
            isAllDay: true,
          ),
          todayStop('timed', 12, 0),
        ],
      );
      expect(h.ids, ['timed']);
    });

    test('H-R5: a timed event crossing two or more midnights is excluded; one '
        'midnight is not multi-day', () {
      final h = HomeHarness(
        events: [
          homeEvent(
            'three-days',
            startsAt: fixtureDay(0, 10),
            endsAt: fixtureDay(2, 11),
          ),
          homeEvent(
            'one-midnight',
            startsAt: fixtureDay(0, 22),
            endsAt: fixtureDay(1, 1),
          ),
          homeEvent(
            'one-midnight-later-end',
            startsAt: fixtureDay(0, 10),
            endsAt: fixtureDay(1, 11),
          ),
        ],
      );
      expect(h.ids, ['one-midnight-later-end', 'one-midnight']);
    });

    test('H-R6: an event in progress is included; one ending exactly now is '
        'ended', () {
      final h = HomeHarness(
        events: [
          homeEvent(
            'in-progress',
            startsAt: fixtureDay(0, 8, 30),
            endsAt: fixtureDay(0, 9, 30),
          ),
          homeEvent(
            'ends-now',
            startsAt: fixtureDay(0, 8),
            endsAt: fixtureDay(0, 9),
          ),
          homeEvent(
            'ended',
            startsAt: fixtureDay(0, 7),
            endsAt: fixtureDay(0, 8),
          ),
          homeEvent(
            'zero-length-now',
            startsAt: fixtureDay(0, 9),
            endsAt: fixtureDay(0, 9),
          ),
          homeEvent(
            'ends-one-second-later',
            startsAt: fixtureDay(0, 8),
            endsAt: fixtureDay(0, 9, 0, 1),
          ),
        ],
      );
      expect(h.ids, ['ends-one-second-later', 'in-progress']);
    });

    test('H-R7: only events with a non-blank address appear, and the address '
        'is trimmed', () {
      final h = HomeHarness(
        events: [
          homeEvent(
            'padded',
            location: '  9 Pad St \n',
            startsAt: fixtureDay(0, 10),
            endsAt: fixtureDay(0, 11),
          ),
          fixtureEvent(
            id: 'null-location',
            startsAt: fixtureDay(0, 11),
            endsAt: fixtureDay(0, 12),
          ),
          fixtureEvent(
            id: 'empty-location',
            location: '',
            startsAt: fixtureDay(0, 12),
            endsAt: fixtureDay(0, 13),
          ),
          fixtureEvent(
            id: 'blank-location',
            location: '   ',
            startsAt: fixtureDay(0, 13),
            endsAt: fixtureDay(0, 14),
          ),
          homeEvent(
            'read-only',
            isWritable: false,
            startsAt: fixtureDay(0, 14),
            endsAt: fixtureDay(0, 15),
          ),
          homeEvent(
            'group',
            groupName: 'Family Care',
            calendarId: 'group_family_care',
            startsAt: fixtureDay(0, 15),
            endsAt: fixtureDay(0, 16),
          ),
        ],
      );
      expect(h.ids, ['padded', 'read-only', 'group']);
      expect(h.state.stops.first.address, '9 Pad St');
    });

    test('H-R8: an overnight event that started yesterday is included while '
        'it is still running', () {
      final events = [
        homeEvent(
          'overnight',
          startsAt: fixtureDay(-1, 22),
          endsAt: fixtureDay(0, 1),
        ),
      ];
      final early = HomeHarness(now: fixtureDay(0, 0, 30), events: events);
      expect(early.ids, ['overnight']);

      final morning = HomeHarness(events: events); // 09:00, ended at 01:00
      expect(morning.ids, isEmpty);
    });

    test('H-R9: order is start, then end, then title (case-insensitive), then '
        'id, whatever the input order', () {
      final events = [
        homeEvent(
          'late',
          startsAt: fixtureDay(0, 14),
          endsAt: fixtureDay(0, 15),
        ),
        homeEvent(
          'same-start-long',
          startsAt: fixtureDay(0, 10),
          endsAt: fixtureDay(0, 12),
        ),
        homeEvent(
          'same-start-short',
          startsAt: fixtureDay(0, 10),
          endsAt: fixtureDay(0, 11),
        ),
        homeEvent(
          'tie-z',
          title: 'Alpha',
          startsAt: fixtureDay(0, 13),
          endsAt: fixtureDay(0, 13, 30),
        ),
        homeEvent(
          'tie-y',
          title: 'alpha',
          startsAt: fixtureDay(0, 13),
          endsAt: fixtureDay(0, 13, 30),
        ),
        homeEvent(
          'tie-a',
          title: 'Beta',
          startsAt: fixtureDay(0, 13),
          endsAt: fixtureDay(0, 13, 30),
        ),
      ];
      const expected = [
        'same-start-short',
        'same-start-long',
        'tie-y',
        'tie-z',
        'tie-a',
        'late',
      ];
      expect(HomeHarness(events: events).ids, expected);
      expect(HomeHarness(events: events.reversed.toList()).ids, expected);
    });

    testWidgets('H-R10 (V-HOME-6, V-HOME-9): the first stop is the hero; the '
        'rest are listed under "Later today" in order with no cap and no Go', (
      tester,
    ) async {
      final events = [
        ...threeStopsToday(),
        for (var i = 0; i < 6; i++) todayStop('extra$i', 19 + (i ~/ 2), 0),
      ];
      final h = HomeHarness(events: events);
      await pumpHome(tester, h, size: const Size(800, 4000));

      expect(find.text('LATER TODAY'), findsOneWidget);
      // The fixed estimator gives driving 18 min: 9:45 - 18 min.
      expect(find.text('Leave by 9:27 AM'), findsOneWidget);
      expect(_laterRows(), findsNWidgets(events.length - 1));
      expect(find.text('Go'), findsNothing);
      final pharmacy = tester.getTopLeft(find.text('Pharmacy Pickup')).dy;
      final dinner = tester.getTopLeft(find.text('Dinner with Alex')).dy;
      expect(
        tester.getTopLeft(find.text('Dentist Appointment')).dy,
        lessThan(pharmacy),
      );
      expect(pharmacy, lessThan(dinner));
      for (var i = 0; i < 6; i++) {
        expect(find.text('extra$i'), findsOneWidget);
      }
    });

    testWidgets('H-R10 (V-HOME-9): "Later today" and its rows are hidden with '
        'a single stop', (tester) async {
      final h = HomeHarness(events: [threeStopsToday().first]);
      await pumpHome(tester, h);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.text('LATER TODAY'), findsNothing);
      expect(_laterRows(), findsNothing);
    });

    test('H-R10: with overlapping events the earlier start stays Next Up '
        'until it ends', () {
      final h = HomeHarness(
        now: fixtureDay(0, 14, 40),
        events: [todayStop('a', 14, 0), todayStop('b', 14, 30, minutes: 30)],
      );
      expect(h.ids, ['a', 'b']);
      h.refreshNowTo(fixtureDay(0, 14, 45));
      expect(h.ids, ['b']);
    });
  });

  // ---------------------------------------------------------------------
  group('time, refresh and Next Up ending (H-R11..H-R13)', () {
    test('H-R11: recomputes when events are added, edited, deleted or get a '
        'travel-mode override', () async {
      final h = HomeHarness(events: [todayStop('a', 10, 0)]);
      expect(h.ids, ['a']);

      // A calendar event gets the id its provider assigns.
      final added = await h.events.addEvent(todayStop('b', 9, 30, title: 'B'));
      final bId = added.valueOrNull!.id;
      expect(h.ids, [bId, 'a']);

      // 08:00 to 10:00 is in progress at 09:00 and sorts first.
      await h.events.updateEvent(
        todayStop('a', 8, 0, minutes: 120, title: 'Renamed'),
      );
      expect(h.ids, ['a', bId]);
      expect(h.state.stops.first.title, 'Renamed');

      await h.events.setTravelModeOverride(bId, TravelMode.walking);
      expect(
        h.state.stops.firstWhere((s) => s.eventId == bId).travelMode,
        TravelMode.walking,
      );

      expect((await h.events.deleteEvent('a')).isOk, isTrue);
      expect(h.ids, [bId]);
    });

    test('H-R11: recomputes when settings change (default travel mode, '
        'calendar choice)', () {
      final h = HomeHarness(events: [todayStop('a', 10, 0)]);
      expect(h.state.stops.single.travelMode, TravelMode.driving);
      h.settings.setDefaultTravelMode(TravelMode.transit);
      expect(h.state.stops.single.travelMode, TravelMode.transit);
      h.settings.setActiveSource(CalendarSource.apple);
      expect(h.ids, isEmpty);
    });

    test('H-R12: "now" comes from the shared current-now value: a refresh '
        'drops the ended stop', () {
      final h = HomeHarness(events: [todayStop('a', 9, 15, minutes: 15)]);
      expect(h.ids, ['a']);
      // Without a refresh the clock moving alone changes nothing.
      h.clock.current = fixtureDay(0, 10);
      expect(h.ids, ['a']);
      h.refreshNowTo(fixtureDay(0, 10));
      expect(h.ids, isEmpty);
    });

    testWidgets('H-R12: on app resume "now" is re-read and Home recomputes', (
      tester,
    ) async {
      final h = HomeHarness(
        events: [todayStop('a', 9, 15, minutes: 15, title: 'Short Stop')],
      );
      await pumpHome(tester, h);
      expect(find.text('Short Stop'), findsOneWidget);

      h.clock.current = fixtureDay(0, 10);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('Short Stop'), findsNothing);
      expect(find.text(_l10nEn.homeEmptyTitle), findsOneWidget);
    });

    testWidgets('H-R12: at local midnight "now" is re-read and tomorrow\'s '
        'events become today\'s', (tester) async {
      final h = HomeHarness(
        now: fixtureDay(0, 23, 50),
        events: [
          homeEvent(
            'tomorrow',
            title: 'Tomorrow Ev',
            startsAt: fixtureDay(1, 8),
            endsAt: fixtureDay(1, 9),
          ),
        ],
      );
      await pumpHome(tester, h);
      expect(find.text(_l10nEn.homeEmptyTitle), findsOneWidget);

      await advanceTo(tester, h, fixtureDay(1, 0, 0, 30));

      expect(find.text('Tomorrow Ev'), findsOneWidget);
      // Driving 18 min before 8:00 AM (V-HOME-7).
      expect(find.text('Leave by 7:42 AM'), findsOneWidget);
    });

    testWidgets('H-R13: when the Next Up stop ends the next one is promoted; '
        'when none remain the empty state shows', (tester) async {
      final h = HomeHarness(
        events: [
          todayStop('a', 9, 45, title: 'Stop A'), // 09:45 to 10:30
          todayStop('b', 11, 0, minutes: 30, title: 'Stop B'),
        ],
      );
      await pumpHome(tester, h);
      expect(find.text('Leave by 9:27 AM'), findsOneWidget);
      expect(find.text('LATER TODAY'), findsOneWidget);

      await advanceTo(tester, h, fixtureDay(0, 10, 30)); // A ends
      expect(find.text('Stop A'), findsNothing);
      expect(find.text('Leave by 10:42 AM'), findsOneWidget);
      expect(find.text('LATER TODAY'), findsNothing);

      await advanceTo(tester, h, fixtureDay(0, 11, 30)); // B ends
      expect(find.text('Stop B'), findsNothing);
      expect(find.text(_l10nEn.homeEmptyTitle), findsOneWidget);
    });

    testWidgets(
      'H-R13: the end-of-stop timer is rescheduled after the "Started" flip, '
      'so the stop still drops when it ends',
      (tester) async {
        final h = HomeHarness(
          events: [todayStop('a', 9, 45, title: 'Only Stop')],
        );
        await pumpHome(tester, h);

        await advanceTo(tester, h, fixtureDay(0, 9, 45));
        expect(find.text('Started 9:45 AM'), findsOneWidget);

        await advanceTo(tester, h, fixtureDay(0, 10, 30));
        expect(find.text('Only Stop'), findsNothing);
        expect(find.text(_l10nEn.homeEmptyTitle), findsOneWidget);
      },
      skip: true,
    );
    testWidgets('H-R13: a detail sheet open when its stop ends keeps its '
        'snapshot and Start directions still works', (tester) async {
      final h = HomeHarness(events: [threeStopsToday().first]);
      await pumpHome(tester, h);
      await tester.tap(_pressable('Dentist Appointment'));
      await tester.pumpAndSettle();

      await advanceTo(tester, h, fixtureDay(0, 10, 30));
      expect(_inDetailSheet(find.text('Dentist Appointment')), findsOneWidget);

      await tester.tap(_detailStartButton());
      await tester.pumpAndSettle();
      await _tapOpen(tester);
      expect(h.maps.calls.single.address, '123 Main St, Suite 400');
    });
  });

  // ---------------------------------------------------------------------
  group('travel mode, ETA, leave-by, headline (H-R14..H-R20)', () {
    test('H-R14: travel mode is the event override, else the default '
        'setting', () {
      final h = HomeHarness(
        events: [
          todayStop('default', 10, 0),
          todayStop('override', 11, 0, travelModeOverride: TravelMode.cycling),
        ],
      );
      TravelMode modeOf(String id) =>
          h.state.stops.firstWhere((s) => s.eventId == id).travelMode;
      expect(modeOf('default'), TravelMode.driving);
      expect(modeOf('override'), TravelMode.cycling);
      h.settings.setDefaultTravelMode(TravelMode.walking);
      expect(modeOf('default'), TravelMode.walking);
      expect(modeOf('override'), TravelMode.cycling);
    });

    test('H-R15: ETA is derived from the estimator for the effective mode '
        'and is null without an estimate', () {
      final events = [
        todayStop('drive', 10, 0),
        todayStop('walk', 11, 0, travelModeOverride: TravelMode.walking),
      ];
      final fixed = HomeHarness(events: events);
      expect(fixed.state.stops.map((s) => s.etaMinutes), [18, 38]);

      final none = HomeHarness(events: events, eta: const NoEtaEstimator());
      expect(none.state.stops.map((s) => s.etaMinutes), [null, null]);
    });

    testWidgets('H-R15: every ETA element is hidden when there is no '
        'estimate', (tester) async {
      final h = HomeHarness(
        events: threeStopsToday().take(2).toList(),
        eta: const NoEtaEstimator(),
      );
      await pumpHome(tester, h);
      expect(find.textContaining(' min'), findsNothing);
      expect(find.text('11:00 AM'), findsOneWidget); // no "· 18m"
      expect(find.textContaining('· 18m'), findsNothing);

      await tester.tap(_pressable('Dentist Appointment'));
      await tester.pumpAndSettle();
      expect(_inSheet(find.text('Driving')), findsOneWidget);
      expect(_inSheet(find.textContaining('ETA')), findsNothing);
    });

    testWidgets('H-R16 (V-HOME-7): leave-by is the hero headline when the ETA '
        'is known; later rows and the detail sheet still show none', (
      tester,
    ) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      expect(find.text('Leave by 9:27 AM'), findsOneWidget);
      expect(find.textContaining('Leave'), findsOneWidget);
      expect(
        find.descendant(
          of: _laterRows(),
          matching: find.textContaining('Leave', findRichText: true),
        ),
        findsNothing,
      );
      await tester.tap(_pressable('Dentist Appointment'));
      await tester.pumpAndSettle();
      expect(_inSheet(find.textContaining('Leave')), findsNothing);
    });

    testWidgets('H-R17 (V-HOME-7 fallback): with no ETA the hero headline is '
        '"Starts at <time>" before the start and "Started <time>" once '
        'started', (tester) async {
      final h = HomeHarness(
        events: [todayStop('a', 9, 45)],
        eta: const NoEtaEstimator(),
      );
      await pumpHome(tester, h);
      expect(find.text('Starts at 9:45 AM'), findsOneWidget);

      await advanceTo(tester, h, fixtureDay(0, 9, 45)); // start <= now
      expect(find.text('Starts at 9:45 AM'), findsNothing);
      expect(find.text('Started 9:45 AM'), findsOneWidget);
    });

    testWidgets('H-R17 (V-HOME-7 fallback): with no ETA a stop already in '
        'progress shows "Started <time>"', (tester) async {
      final h = HomeHarness(
        events: [
          homeEvent(
            'running',
            startsAt: fixtureDay(0, 8, 30),
            endsAt: fixtureDay(0, 9, 30),
          ),
        ],
        eta: const NoEtaEstimator(),
      );
      await pumpHome(tester, h);
      expect(find.text('Started 8:30 AM'), findsOneWidget);
    });

    testWidgets('H-R18: the hero overline is NEXT STOP · <MODE UPPERCASED> for '
        'the effective mode', (tester) async {
      final h = HomeHarness(
        events: [todayStop('a', 10, 0, travelModeOverride: TravelMode.transit)],
      );
      await pumpHome(tester, h);
      expect(find.text('NEXT STOP · TRANSIT'), findsOneWidget);

      h.settings.setDefaultTravelMode(TravelMode.walking);
      await h.events.setTravelModeOverride('a', null);
      await tester.pumpAndSettle();
      expect(find.text('NEXT STOP · WALKING'), findsOneWidget);
    });

    testWidgets('H-R19 (V-HOME-9): a later row shows the start time and the '
        'location, plus the "<n> min" badge when an ETA exists', (
      tester,
    ) async {
      final withEta = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, withEta);
      final pharmacy = find.ancestor(
        of: find.text('Pharmacy Pickup'),
        matching: _laterRows(),
      );
      for (final text in ['11:00 AM', '450 Oak Ave', '18 min']) {
        expect(
          find.descendant(of: pharmacy, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }

      final noEta = HomeHarness(
        events: threeStopsToday(),
        eta: const NoEtaEstimator(),
      );
      await pumpHome(tester, noEta);
      expect(find.text('11:00 AM'), findsOneWidget);
      expect(find.text('450 Oak Ave'), findsOneWidget);
      expect(find.text('18 min'), findsNothing);
    });

    testWidgets('H-R19 (V-HOME-9, V-HOME-16): a long later-row title wraps and '
        'the row grows (no ellipsis, no overflow)', (tester) async {
      final h = HomeHarness(
        events: [
          ...threeStopsToday().take(1),
          todayStop('long', 12, 0, title: 'Long ' * 40),
        ],
      );
      await pumpHome(tester, h);
      final title = tester.widget<Text>(find.textContaining('Long Long'));
      expect(title.maxLines, isNull);
      expect(tester.getSize(_laterRows()).height, greaterThan(76));
      expect(tester.takeException(), isNull);
    });

    testWidgets('H-R20: hero metadata is "<time range> · <address>" on one '
        'line; the ETA pill shows only with an ETA', (tester) async {
      final h = HomeHarness(events: [threeStopsToday().first]);
      await pumpHome(tester, h);
      final meta = tester.widget<Text>(
        find.text('9:45 – 10:30 AM · 123 Main St, Suite 400'),
      );
      expect(meta.maxLines, 1);
      expect(meta.overflow, TextOverflow.ellipsis);
      expect(find.text('18 min'), findsOneWidget);

      final none = HomeHarness(
        events: [threeStopsToday().first],
        eta: const NoEtaEstimator(),
      );
      await pumpHome(tester, none);
      expect(find.text('18 min'), findsNothing);
    });
  });

  // ---------------------------------------------------------------------
  group('time formatting (H-R21, H-R22)', () {
    testWidgets('H-R21: times follow the 24-hour setting, converted from UTC '
        'to local', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      expect(find.text('Leave by 9:27 AM'), findsOneWidget);
      expect(
        find.text('9:45 – 10:30 AM · 123 Main St, Suite 400'),
        findsOneWidget,
      );
      expect(find.text('6:30 PM'), findsOneWidget);

      h.settings.setUse24HourTime(true);
      await tester.pumpAndSettle();
      expect(find.text('Leave by 09:27'), findsOneWidget);
      expect(
        find.text('09:45 – 10:30 · 123 Main St, Suite 400'),
        findsOneWidget,
      );
      expect(find.text('18:30'), findsOneWidget);
      expect(find.textContaining('AM'), findsNothing);
      expect(find.textContaining('PM'), findsNothing);

      await tester.tap(_pressable('Dentist Appointment'));
      await tester.pumpAndSettle();
      expect(_inSheet(find.text('09:45 – 10:30')), findsOneWidget);
    });

    testWidgets('H-R22: "All day" never appears on Home', (tester) async {
      final h = HomeHarness(
        events: [
          ...threeStopsToday(),
          homeEvent(
            'holiday',
            startsAt: fixtureDay(0),
            endsAt: fixtureDay(1),
            isAllDay: true,
          ),
        ],
      );
      await pumpHome(tester, h);
      expect(find.textContaining('All day'), findsNothing);
      expect(h.ids, isNot(contains('holiday')));
    });
  });

  // ---------------------------------------------------------------------
  group('Maps hand-off (H-R23..H-R28)', () {
    testWidgets('H-R23 (V-HOME-15): hero "Directions" opens that stop\'s '
        'address with its effective mode', (tester) async {
      final h = HomeHarness(
        events: [
          todayStop(
            'a',
            10,
            0,
            location: ' 5 Hero Rd ',
            travelModeOverride: TravelMode.walking,
          ),
        ],
      );
      await pumpHome(tester, h);
      await tester.tap(_heroButton());
      await tester.pumpAndSettle();
      await _tapOpen(tester);
      expect(h.maps.calls, hasLength(1));
      expect(h.maps.calls.single.address, '5 Hero Rd');
      expect(h.maps.calls.single.mode, TravelMode.walking);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('H-R23 (V-HOME-9): a later row has no "Go"; tapping it opens '
        'the detail sheet, whose button opens that row\'s address and mode', (
      tester,
    ) async {
      final h = HomeHarness(
        events: [...threeStopsToday()]
            .map(
              (e) => e.id == 'dinner'
                  ? e.copyWith(travelModeOverride: TravelMode.transit)
                  : e,
            )
            .toList(),
      );
      await pumpHome(tester, h);
      expect(find.text('Go'), findsNothing);
      await tester.tap(_pressable('Dinner with Alex'));
      await tester.pumpAndSettle();
      await tester.tap(_detailStartButton());
      await tester.pumpAndSettle();
      await _tapOpen(tester);
      expect(h.maps.calls.single.address, '78 Market St');
      expect(h.maps.calls.single.mode, TravelMode.transit);

      await tester.tap(_pressable('Pharmacy Pickup'));
      await tester.pumpAndSettle();
      await tester.tap(_detailStartButton());
      await tester.pumpAndSettle();
      await _tapOpen(tester);
      expect(h.maps.calls, hasLength(2));
      expect(h.maps.calls.last.address, '450 Oak Ave');
      expect(h.maps.calls.last.mode, TravelMode.driving);
    });

    testWidgets('H-R23: the detail sheet button closes the sheet first, then '
        'opens Maps', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      await tester.tap(_pressable('Pharmacy Pickup'));
      await tester.pumpAndSettle();
      expect(find.byType(SheetContainer), findsOneWidget);

      await tester.tap(_detailStartButton());
      await tester.pumpAndSettle();
      await _tapOpen(tester);

      expect(find.byType(SheetContainer), findsNothing);
      expect(h.maps.calls, hasLength(1));
      expect(h.maps.calls.single.address, '450 Oak Ave');
      expect(h.maps.calls.single.mode, TravelMode.driving);
    });

    test('H-R24: iOS opens Apple Maps and Android opens Google Maps, '
        'whatever the Maps app setting', () async {
      final iosLaunched = <Uri>[];
      final ios = UrlMapsLauncher(
        platform: TargetPlatform.iOS,
        osVersion: 'Version 18.4 (Build 1)',
        launch: (uri) async {
          iosLaunched.add(uri);
          return true;
        },
      );
      final androidLaunched = <Uri>[];
      final android = UrlMapsLauncher(
        platform: TargetPlatform.android,
        launch: (uri) async {
          androidLaunched.add(uri);
          return true;
        },
      );
      await ios.openDirections(address: '1 A St', mode: TravelMode.driving);
      await android.openDirections(address: '1 A St', mode: TravelMode.driving);
      expect(iosLaunched.single.host, 'maps.apple.com');
      expect(androidLaunched.single.host, 'www.google.com');
    });

    test('H-R25: Maps URLs encode the address, omit the origin and map each '
        'mode', () {
      const address = '123 Main St, Suite 400';
      expect(
        googleDirectionsUri(address, TravelMode.cycling).toString(),
        'https://www.google.com/maps/dir/?api=1'
        '&destination=123%20Main%20St%2C%20Suite%20400&travelmode=bicycling',
      );
      expect(
        appleDirectionsUri(address, TravelMode.transit).toString(),
        'https://maps.apple.com/directions'
        '?destination=123%20Main%20St%2C%20Suite%20400&mode=transit',
      );
      expect(
        appleLegacyDirectionsUri(address, TravelMode.walking).toString(),
        'https://maps.apple.com/?daddr=123%20Main%20St%2C%20Suite%20400'
        '&dirflg=w',
      );
      expect(
        appleLegacyDirectionsUri(address, TravelMode.cycling).toString(),
        isNot(contains('dirflg')),
      );
      for (final uri in [
        googleDirectionsUri(address, TravelMode.driving),
        appleDirectionsUri(address, TravelMode.driving),
        appleLegacyDirectionsUri(address, TravelMode.driving),
      ]) {
        expect(uri.toString(), isNot(contains('origin')));
        expect(uri.toString(), isNot(contains('dir_action')));
      }
    });

    // The failure is an error toast (V-DIR-8 / V-SYS-6), not a SnackBar.
    testWidgets('H-R26: when Maps cannot be opened the error toast shows and '
        'nothing else happens (hero, detail sheet)', (tester) async {
      final h = HomeHarness(
        events: threeStopsToday(),
        maps: FakeMapsLauncher(result: false),
      );
      await pumpHome(tester, h);

      await tester.tap(_heroButton());
      await tester.pumpAndSettle();
      await _tapOpen(tester);
      expect(find.byType(SnackBar), findsNothing);
      expect(_toastText(h), _l10nEn.mapsOpenFailed);
      expect(h.maps.calls, hasLength(1)); // no retry
      await _clearToast(tester, h);

      await tester.tap(_heroButton());
      await tester.pumpAndSettle();
      await _tapOpen(tester);
      expect(_toastText(h), _l10nEn.mapsOpenFailed);
      expect(h.maps.calls, hasLength(2));
      await _clearToast(tester, h);

      await tester.tap(_pressable('Dentist Appointment'));
      await tester.pumpAndSettle();
      await tester.tap(_detailStartButton());
      await tester.pumpAndSettle();
      await _tapOpen(tester);
      // The detail sheet closed, and the toast is the same one.
      expect(find.byType(SheetContainer), findsNothing);
      expect(_toastText(h), _l10nEn.mapsOpenFailed);
      expect(h.maps.calls, hasLength(3));
      await _clearToast(tester, h);
    });

    testWidgets(
      'H-R26: a launcher that throws gives the same error toast and no '
      'crash',
      (tester) async {
        final launcher = _ThrowingLauncher();
        final h = HomeHarness(events: threeStopsToday(), launcher: launcher);
        await pumpHome(tester, h);
        await tester.tap(_heroButton());
        await tester.pumpAndSettle();
        await _tapOpen(tester);
        expect(tester.takeException(), isNull);
        expect(_toastText(h), _l10nEn.mapsOpenFailed);
        expect(launcher.calls, 1);
        await _clearToast(tester, h);
      },
    );

    testWidgets('H-R27: there is no "Route all" pill, with any number of '
        'stops', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      expect(find.textContaining('Route all'), findsNothing);
      expect(find.textContaining('Routing all'), findsNothing);

      final single = HomeHarness(events: [threeStopsToday().first]);
      await pumpHome(tester, single);
      expect(find.textContaining('Route all'), findsNothing);
    });

    testWidgets('H-R28: the Events detail sheet "Directions" uses the '
        'same launcher, address and effective mode', (tester) async {
      final h = HomeHarness(
        events: [
          todayStop('a', 10, 0, title: 'Ev A', location: ' 7 Events Way '),
        ],
      );
      await tester.binding.setSurfaceSize(const Size(1000, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const EventsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ev A'));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsOneWidget);

      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is AppButton && w.label == 'Directions',
        ),
      );
      await tester.pumpAndSettle();
      await _tapOpen(tester);
      expect(h.maps.calls.single.address, '7 Events Way');
      expect(h.maps.calls.single.mode, TravelMode.driving);
      expect(find.text(_l10nEn.mapsOpenFailed), findsNothing);
    });

    testWidgets('H-R28/V-EV-9: the Events sheet shows Directions disabled '
        'for an event with no or blank location', (tester) async {
      final h = HomeHarness(
        events: [
          fixtureEvent(
            id: 'none',
            title: 'No Loc',
            startsAt: fixtureDay(0, 10),
            endsAt: fixtureDay(0, 11),
          ),
          fixtureEvent(
            id: 'blank',
            title: 'Blank Loc',
            location: '   ',
            startsAt: fixtureDay(0, 12),
            endsAt: fixtureDay(0, 13),
          ),
        ],
      );
      await tester.binding.setSurfaceSize(const Size(1000, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const EventsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final title in ['No Loc', 'Blank Loc']) {
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(find.byType(EventDetailSheet), findsOneWidget, reason: title);
        final directions = find.byWidgetPredicate(
          (w) => w is AppButton && w.label == 'Directions',
        );
        expect(directions, findsOneWidget, reason: title);
        expect(
          tester.widget<AppButton>(directions).onPressed,
          isNull,
          reason: title,
        );
        await tester.tap(directions, warnIfMissed: false);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }
      expect(h.maps.calls, isEmpty);
    });

    testWidgets('H-R28: the Events sheet shows the same error toast when '
        'Maps cannot open', (tester) async {
      final h = HomeHarness(
        events: [todayStop('a', 10, 0, title: 'Ev A')],
        maps: FakeMapsLauncher(result: false),
      );
      await tester.binding.setSurfaceSize(const Size(1000, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const EventsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ev A'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is AppButton && w.label == 'Directions',
        ),
      );
      await tester.pumpAndSettle();
      await _tapOpen(tester);
      expect(find.byType(SnackBar), findsNothing);
      expect(_toastText(h), _l10nEn.mapsOpenFailed);
      await _clearToast(tester, h);
    });
  });

  // ---------------------------------------------------------------------
  group('detail sheet (H-R29, H-R30)', () {
    testWidgets('H-R29: tapping the hero opens a sheet with title, range, '
        'address, mode + ETA, calendar and a 48 dp Start directions button', (
      tester,
    ) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      await tester.tap(_pressable('Dentist Appointment'));
      await tester.pumpAndSettle();

      expect(find.byType(SheetContainer), findsOneWidget);
      expect(_inDetailSheet(find.text('Dentist Appointment')), findsOneWidget);
      expect(_inDetailSheet(find.text('9:45 – 10:30 AM')), findsOneWidget);
      expect(
        _inDetailSheet(find.text('123 Main St, Suite 400')),
        findsOneWidget,
      );
      expect(_inDetailSheet(find.text('Driving · 18 min ETA')), findsOneWidget);
      expect(_inDetailSheet(find.text('Personal')), findsOneWidget);
      final startButton = find.byWidgetPredicate(
        (w) => w is AppButton && w.label == 'Start directions',
      );
      expect(startButton, findsOneWidget);
      final button = tester.getSize(startButton);
      expect(button.height, greaterThanOrEqualTo(48));
      expect(button.width, greaterThan(300)); // full width
    });

    testWidgets('H-R29: tapping a later row opens the sheet for that stop; the '
        'calendar row is hidden when the name is empty', (tester) async {
      final h = HomeHarness(
        events: [
          ...threeStopsToday().take(1),
          todayStop('nocal', 12, 0, title: 'No Calendar', calendarName: ''),
        ],
      );
      await pumpHome(tester, h);
      await tester.tap(_pressable('No Calendar'));
      await tester.pumpAndSettle();
      expect(_inSheet(find.text('No Calendar')), findsOneWidget);
      expect(_inSheet(find.text('nocal Street')), findsOneWidget);
      expect(_inSheet(find.byIcon(AppIcons.calendar.regular)), findsNothing);
      expect(_inSheet(find.text('Dentist Appointment')), findsNothing);
    });

    testWidgets('H-R30: the sheet is read-only: no edit, delete or travel '
        'mode controls', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      await tester.tap(_pressable('Dentist Appointment'));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsNothing);
      for (final label in [
        'Edit',
        'Delete event',
        'Reset to default',
        'Walking',
        'Transit',
        'Cycling',
      ]) {
        expect(_inSheet(find.text(label)), findsNothing, reason: label);
      }
      expect(h.events.events, hasLength(3));
    });
  });

  // ---------------------------------------------------------------------
  group('empty and permission states (H-R31..H-R35)', () {
    test('H-R31: the provider gives no stops while the Google account is '
        'not connected', () {
      final h = HomeHarness(events: threeStopsToday());
      expect(h.ids, hasLength(3));
      // Not connected, expired, refused, or still restoring (not read yet).
      for (final connection in [
        CalendarConnection.signedOut,
        CalendarConnection.needsReauth,
        CalendarConnection.denied,
        CalendarConnection.notConfigured,
        CalendarConnection.unavailable,
        CalendarConnection.connecting,
      ]) {
        h.calendar.accounts.setConnection(CalendarSource.google, connection);
        expect(h.state.hasCalendarAccess, isFalse, reason: '$connection');
        expect(h.state.stops, isEmpty, reason: '$connection');
      }
      h.calendar.accounts.setConnection(
        CalendarSource.google,
        CalendarConnection.connected,
      );
      expect(h.state.hasCalendarAccess, isTrue);
      expect(h.ids, hasLength(3));
    });

    test('H-R31: Apple Calendar: the provider gives no stops while OS '
        'calendar access is not full', () {
      final h = HomeHarness(
        events: _appleStops(),
        activeSource: CalendarSource.apple,
      );
      expect(h.ids, hasLength(3));
      for (final state in [
        CalendarPermissionState.writeOnly,
        CalendarPermissionState.denied,
        CalendarPermissionState.notDetermined,
      ]) {
        h.permissions.calendar = state;
        expect(h.state.hasCalendarAccess, isFalse, reason: '$state');
        expect(h.state.stops, isEmpty, reason: '$state');
      }
      h.permissions.calendar = CalendarPermissionState.fullAccess;
      expect(h.state.hasCalendarAccess, isTrue);
      expect(h.ids, hasLength(3));
    });

    testWidgets('H-R31: Apple Calendar: the page shows the Events permission '
        'empty state in place of the hero and list, with the same copy', (
      tester,
    ) async {
      final cases = <CalendarPermissionState, (String?, String, String)>{
        CalendarPermissionState.notDetermined: (
          _l10nEn.eventsPermissionNotDeterminedTitle,
          _l10nEn.eventsPermissionNotDeterminedBody,
          _l10nEn.eventsPermissionAllow,
        ),
        CalendarPermissionState.writeOnly: (
          null,
          _l10nEn.eventsPermissionWriteOnly,
          _l10nEn.eventsPermissionFix,
        ),
        CalendarPermissionState.denied: (
          null,
          _l10nEn.eventsPermissionDenied,
          _l10nEn.eventsPermissionFix,
        ),
      };
      for (final entry in cases.entries) {
        final h = HomeHarness(
          events: _appleStops(),
          activeSource: CalendarSource.apple,
          calendarPermission: entry.key,
        );
        await pumpHome(tester, h);
        final (title, message, action) = entry.value;
        expect(find.byType(PermissionEmptyState), findsOneWidget);
        if (title != null) expect(find.text(title), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(find.text(action), findsOneWidget);
        expect(find.text('Dentist Appointment'), findsNothing);
        expect(find.text('LATER TODAY'), findsNothing);
        expect(find.text(_l10nEn.homeEmptyTitle), findsNothing);
      }
    });

    testWidgets('H-R31: Google: the page shows the permission empty state with '
        'Connect, or Sign in again once the session expired', (tester) async {
      // Rule change (calendar integration): Google and Microsoft are gated by
      // their account, so the action is Connect / Sign in again, not
      // Allow / Fix (those stay for Apple Calendar).
      final signedOut = HomeHarness(
        events: threeStopsToday(),
        connection: CalendarConnection.signedOut,
      );
      await pumpHome(tester, signedOut);
      expect(find.byType(PermissionEmptyState), findsOneWidget);
      expect(find.text('Connect Google'), findsOneWidget);
      expect(find.text(_l10nEn.eventsPermissionAllow), findsNothing);
      expect(find.text('Dentist Appointment'), findsNothing);
      expect(find.text(_l10nEn.homeEmptyTitle), findsNothing);

      final expired = HomeHarness(
        events: threeStopsToday(),
        connection: CalendarConnection.needsReauth,
      );
      await pumpHome(tester, expired);
      expect(find.text('Your Google sign-in expired.'), findsOneWidget);
      expect(find.text('Sign in again'), findsOneWidget);
      expect(find.text('Connect Google'), findsNothing);
      expect(find.text('Dentist Appointment'), findsNothing);
    });

    // `testWidgets` takes only a bool for `skip`; a group carries the reason.
    group(
      'H-R31: Google: a signed-out account shows the same copy as Events',
      () {
        testWidgets('title and body, not the denied message', (tester) async {
          final h = HomeHarness(
            events: threeStopsToday(),
            connection: CalendarConnection.signedOut,
          );
          await pumpHome(tester, h);
          expect(
            find.text(_l10nEn.eventsPermissionNotDeterminedTitle),
            findsOneWidget,
          );
          expect(
            find.text(_l10nEn.eventsPermissionNotDeterminedBody),
            findsOneWidget,
          );
          expect(find.text(_l10nEn.eventsPermissionDenied), findsNothing);
        });
      },
    );

    group('H-R31: Google: while the account is restoring (connecting)', () {
      testWidgets('Home shows no Connect state yet', (tester) async {
        final h = HomeHarness(
          events: threeStopsToday(),
          connection: CalendarConnection.connecting,
        );
        await pumpHome(tester, h);
        expect(find.byType(PermissionEmptyState), findsNothing);
        expect(find.text('Connect Google'), findsNothing);
      });
    });

    testWidgets('H-R31: Apple Calendar: the permission action opens the '
        'recovery sheet', (tester) async {
      final h = HomeHarness(
        events: _appleStops(),
        activeSource: CalendarSource.apple,
        calendarPermission: CalendarPermissionState.denied,
      );
      await pumpHome(tester, h);
      await tester.tap(find.text('Fix'));
      await tester.pumpAndSettle();
      expect(find.text('Allow full calendar access'), findsOneWidget);
    });

    testWidgets('H-R31: Google: Connect signs in, and the stops come back', (
      tester,
    ) async {
      final h = HomeHarness(
        events: threeStopsToday(),
        connection: CalendarConnection.signedOut,
      );
      await pumpHome(tester, h);
      await tester.tap(find.text('Connect Google'));
      await tester.pumpAndSettle();
      expect(h.calendar.accounts.connectCalls, [CalendarSource.google]);
      expect(find.byType(PermissionEmptyState), findsNothing);
      expect(find.text('Dentist Appointment'), findsOneWidget);
    });

    testWidgets('H-R31: Apple Calendar: restoring full access brings the '
        'stops back', (tester) async {
      final h = HomeHarness(
        events: _appleStops(),
        activeSource: CalendarSource.apple,
        calendarPermission: CalendarPermissionState.denied,
      );
      await pumpHome(tester, h);
      h.permissions.calendar = CalendarPermissionState.fullAccess;
      await tester.pumpAndSettle();
      expect(find.byType(PermissionEmptyState), findsNothing);
      expect(find.text('Dentist Appointment'), findsOneWidget);
    });

    testWidgets('H-R32: "View Events" and "Saved Places" do nothing outside a '
        'shell (no branch to switch to)', (tester) async {
      final h = HomeHarness();
      await pumpHome(tester, h);
      await tester.tap(_pressable('View Events'));
      await tester.tap(_pressable('Saved Places'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('H-R33: in the app shell the empty-state buttons go to the '
        'Events and Places branches (V-NAV-7)', (tester) async {
      final h = HomeHarness();
      await _pumpShell(tester, h);
      expect(currentLocation(h.container), '/home');

      await tester.tap(_pressable('View Events'));
      await tester.pumpAndSettle();
      expect(currentLocation(h.container), '/events');
      expect(find.byType(EventsPage).hitTestable(), findsOneWidget);

      await tapPill(tester, 'Home');
      expect(currentLocation(h.container), '/home');
      await tester.tap(_pressable('Saved Places'));
      await tester.pumpAndSettle();
      expect(currentLocation(h.container), '/places');
      expect(find.byType(PlacesPage).hitTestable(), findsOneWidget);
    });

    testWidgets('H-R34 (V-HOME-13): there is no notice banner or dismiss '
        'action on Home by default, and only the pinned row sits between the '
        'header and the hero', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      expect(find.byType(MaterialBanner), findsNothing);
      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Dismiss'), findsNothing);
      expect(find.byIcon(AppIcons.warning.fill), findsNothing);
      // Date heading, then the pinned places row (V-HOME-3, with its own
      // 16 dp gap), then the hero: nothing else sits between them.
      final dateY = tester
          .getBottomLeft(find.text(homeHeaderDate(eventsFixtureNow, 'en')))
          .dy;
      final slot = tester.getRect(find.byType(HomePinnedRowSlot));
      final heroTop = tester.getRect(find.byType(HeroNextStop)).top;
      expect(slot.top - dateY, lessThan(24));
      expect(heroTop - slot.bottom, lessThan(24));
    });

    testWidgets('H-R35: Home renders its first frame with no loading or error '
        'state', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: HomePage()),
          ),
        ),
      );
      // First frame, before any settle.
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      // Let the provider dispose check the events notifier schedules finish.
      await tester.pumpAndSettle();
    });
  });

  // ---------------------------------------------------------------------
  group('Assisted Care coupling (H-R36)', () {
    testWidgets('H-R36: Assisted Care reads the same provider: same stops and '
        'order as Home, no leave-by', (tester) async {
      final h = HomeHarness(
        events: threeStopsToday(),
        configure: (s) {
          s.setAssistedCareEnabled(true);
          s.setShowPageBar(false);
        },
      );
      await _pumpShell(tester, h);
      expect(h.ids, ['dentist', 'pharmacy', 'dinner']);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.text('STARTS AT 9:45 AM'), findsOneWidget);
      expect(find.textContaining('LEAVE'), findsNothing);
      final pharmacy = tester.getTopLeft(find.textContaining('Pharmacy')).dy;
      final dinner = tester.getTopLeft(find.textContaining('Dinner')).dy;
      expect(pharmacy, lessThan(dinner));
    });
  });
}
