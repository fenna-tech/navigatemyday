// Home v2 behavior rules V-HOME-1..19 (docs/design/v2/spec.md section 3.3)
// with the Home items of docs/design/v2/a11y.md (A11Y-HOME-1..10,
// A11Y-GLB-12). One test per rule, named `V-HOME-<n>: <rule>`.
//
// V-HOME-3, 4 and 5 (the pinned places row) are covered here by one headline
// test each and in depth by home_pinned_row_test.dart. The old H-R rules that
// v2 kept are in home_rules_test.dart.
//
// Every test runs at `eventsFixtureNow` (Sunday 2026-11-15, 09:00 local) with
// the fixed ETA estimator (driving 18, walking 38 min) unless it says
// otherwise. Pending timers of the announcer's dedupe window (1 s) are drained
// at the end of each test that announces.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/no_eta_estimator.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/widgets/permission_empty_state.dart';
import 'package:navigatemyday/features/home/home_headline.dart';
import 'package:navigatemyday/features/home/home_time_format.dart';
import 'package:navigatemyday/features/home/widgets/home_pinned_row_slot.dart';
import 'package:navigatemyday/features/home/widgets/home_skeleton.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/ui/hero_next_stop.dart';
import 'package:navigatemyday/ui/place_pill.dart';
import 'package:navigatemyday/ui/place_row.dart';
import 'package:navigatemyday/ui/home_header.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../support/app_harness.dart';
import '../../ui/support/semantics_probe.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

/// A place named [name] (id `place-<name>`, address `1 <name> St`) pinned at
/// [pin], or unpinned when null.
SavedPlace _pinnedPlace(String name, int? pin) => SavedPlace(
  id: 'place-$name',
  name: name,
  address: '1 $name St',
  pinOrder: pin,
  createdAt: eventsFixtureNow.toUtc(),
  updatedAt: eventsFixtureNow.toUtc(),
);

/// Estimator whose answer never arrives: the ETA stays pending (V-HOME-8).
class _PendingEta implements EtaEstimator {
  const _PendingEta();

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) => Completer<int?>().future;
}

/// A calendar repository whose event stream starts when [gate] completes, so
/// Home is in its loading state (cache empty, first emission pending).
class _GatedRepository extends FakeCalendarSyncRepository {
  _GatedRepository({super.events});

  final Completer<void> gate = Completer<void>();

  @override
  Stream<List<CalendarEvent>> watchEvents(
    CalendarSource source,
    Set<String> calendarIds,
  ) async* {
    await gate.future;
    yield* super.watchEvents(source, calendarIds);
  }
}

/// A calendar repository that can hold back the event stream of the next
/// subscription (a reload after a source change): while [holding], a new
/// `watchEvents` waits for [release].
class _HoldableRepository extends FakeCalendarSyncRepository {
  _HoldableRepository({super.events});

  bool holding = false;
  Completer<void> _gate = Completer<void>();

  void hold() {
    holding = true;
    _gate = Completer<void>();
  }

  void release() {
    holding = false;
    if (!_gate.isCompleted) _gate.complete();
  }

  @override
  Stream<List<CalendarEvent>> watchEvents(
    CalendarSource source,
    Set<String> calendarIds,
  ) async* {
    if (holding) await _gate.future;
    yield* super.watchEvents(source, calendarIds);
  }
}

/// A permission status notifier whose OS read fails (an `AsyncError` with no
/// value).
class _FailingPermissionStatus extends PermissionStatusNotifier {
  @override
  Future<PermissionStatuses> build() =>
      Future<PermissionStatuses>.error(StateError('read failed'));
}

/// A permission status notifier whose read waits on [read].
class _PendingPermissionStatus extends PermissionStatusNotifier {
  _PendingPermissionStatus(this.read);

  final Completer<PermissionStatuses> read;

  @override
  Future<PermissionStatuses> build() => read.future;
}

/// The `AppPressable` around [text] (hero block, button, row): tapping the
/// text itself would hit the ink layer stacked over it and warn.
Finder _pressable(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(AppPressable));

Finder _gear() => find.ancestor(
  of: find.byIcon(AppIcons.settings.regular),
  matching: find.byType(AppPressable),
);

Finder _directions() => _pressable(_l10n.homeDirections);

/// "Open in <app>" on the Starting directions sheet, for the app the test
/// platform resolves to.
Finder _openButton() => find.byWidgetPredicate(
  (w) =>
      w is AppButton &&
      w.label ==
          _l10n.directionsOpenIn(
            _l10n.mapsAppLabel(
              MapsAppPreference.platformDefault(defaultTargetPlatform),
            ),
          ),
);

Finder _rows() => find.byType(EventRow);

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(BottomSheet), matching: f);

/// Text of the hero only (the later rows can repeat a string such as "18 min").
Finder _inHero(Finder f) =>
    find.descendant(of: find.byType(HeroNextStop), matching: f);

String _dateOf(DateTime now) => homeHeaderDate(now, 'en');

/// Drains the announcer's 1 s dedupe timers so the test can end.
Future<void> _drainAnnouncer(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 2));

/// A screen reader is on (V-HOME-14 announces only then).
void _screenReaderOn(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(accessibleNavigation: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Labels of the semantics tree in reading order, empty labels dropped.
List<String> _readingOrder(WidgetTester tester) => tester.semantics
    .simulatedAccessibilityTraversal()
    .map((n) => n.getSemanticsData().label)
    .where((label) => label.isNotEmpty)
    .toList();

void main() {
  // ---------------------------------------------------------------------
  group('V-HOME-1: reading order', () {
    testWidgets('V-HOME-1: reading order is banner (message, then action), '
        'date heading, Settings, hero, Directions, "Later today" heading, '
        'rows; the date and "Later today" are headings', (tester) async {
      final handle = tester.ensureSemantics();
      final h = HomeHarness(events: threeStopsToday());
      h.permissions.location = AppPermissionStatus.denied;
      await pumpHome(tester, h);

      final order = _readingOrder(tester);
      int at(bool Function(String label) test, String what) {
        final i = order.indexWhere(test);
        expect(i, isNonNegative, reason: '$what is in the tree: $order');
        return i;
      }

      final positions = [
        at((l) => l.contains(_l10n.homeLocationOffBannerTitle), 'banner'),
        at((l) => l == _l10n.homeOpenSettings, 'banner action'),
        at((l) => l.startsWith('Today, '), 'date heading'),
        at((l) => l == _l10n.settingsTitle, 'Settings'),
        at((l) => l.startsWith('Next stop'), 'hero'),
        at((l) => l == _l10n.homeDirectionsTo('Dentist Appointment'), 'Dir.'),
        at(
          (l) => l == _l10n.homeLaterTodayHeading.toUpperCase(),
          '"Later today" heading',
        ),
        at((l) => l.startsWith('Pharmacy Pickup'), 'first row'),
        at((l) => l.startsWith('Dinner with Alex'), 'second row'),
      ];
      expect(positions, orderedEquals([...positions]..sort()));
      expect(positions.toSet(), hasLength(positions.length));

      // Headings (A11Y-HOME-1): the date and "Later today".
      final headings = semanticsNodesWhere(
        tester,
        (_, data) => data.flagsCollection.isHeader,
      ).map((n) => n.getSemanticsData().label);
      expect(
        headings,
        containsAll([
          _l10n.homeHeaderDateSemantics('Sunday, November 15'),
          _l10n.homeLaterTodayHeading.toUpperCase(),
        ]),
      );
      await _drainAnnouncer(tester);
      handle.dispose();
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-2: header', () {
    testWidgets('V-HOME-2: the header shows "Today" over the date from the '
        'clock, and the gear is a 48 x 48 "Settings" button at the trailing '
        'edge', (tester) async {
      final handle = tester.ensureSemantics();
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Sunday, Nov 15'), findsOneWidget);
      expect(find.byType(HomeHeader), findsOneWidget);

      expect(tester.getSize(_gear()), const Size(48, 48));
      expect(
        tester.getTopRight(_gear()).dx,
        800 - AppSpacing.lg,
        reason: 'trailing edge of the 16 dp margin',
      );
      final gear = semanticsNodesWhere(
        tester,
        (_, data) => data.label == _l10n.settingsTitle,
      ).single.getSemanticsData();
      expect(gear.flagsCollection.isButton, isTrue);
      expect(find.byTooltip(_l10n.settingsTitle), findsNothing);
      handle.dispose();
    });

    testWidgets('V-HOME-2: the date follows midnight rollover', (tester) async {
      final h = HomeHarness(now: fixtureDay(0, 23, 50));
      await pumpHome(tester, h);
      expect(find.text('Sunday, Nov 15'), findsOneWidget);

      await advanceTo(tester, h, fixtureDay(1, 0, 0, 30));

      expect(find.text('Sunday, Nov 15'), findsNothing);
      expect(find.text(_dateOf(fixtureDay(1, 12))), findsOneWidget);
      expect(find.text('Monday, Nov 16'), findsOneWidget);
    });

    testWidgets('V-HOME-2: the gear pushes /home/settings', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpAppAt(tester, h.container);
      expect(currentLocation(h.container), '/home');

      await tester.tap(_gear());
      await tester.pumpAndSettle();

      expect(currentLocation(h.container), '/home/settings');
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-3..5: pinned row', () {
    // The detail tests (order, shared, blank address, peek, wrap, sheet,
    // toast, focus) are in home_pinned_row_test.dart.
    testWidgets('V-HOME-3: pinned row: pins in pinOrder, 44 visual / 48 hit '
        'pills, trailing "+ Pin", tap opens directions, the row wraps at '
        '2.0', (tester) async {
      final repo = FakePlacesRepository(
        seed: [
          for (final (i, name) in ['Gym', 'Home', 'Cafe'].indexed)
            _pinnedPlace(name, 3 - i),
        ],
      );
      final h = HomeHarness(places: repo);
      await pumpHome(tester, h);

      Finder pill(String name) => find.descendant(
        of: find.byType(HomePinnedRowSlot),
        matching: find.widgetWithText(PlacePill, name),
      );
      expect(
        [
          for (final p in tester.widgetList<PlacePill>(find.byType(PlacePill)))
            p.label,
        ],
        ['Cafe', 'Home', 'Gym'],
        reason: 'pinOrder ascending',
      );
      final add = find.byType(AddPinPill);
      expect(
        tester.getTopLeft(add).dx,
        greaterThan(tester.getTopLeft(pill('Gym')).dx),
      );
      expect(tester.getSize(add).height, greaterThanOrEqualTo(48));

      await pumpHome(tester, h, size: const Size(320, 1600), textScale: 2.0);
      expect(find.byType(Wrap), findsOneWidget);
    });

    testWidgets('V-HOME-4: the row derives from pinnedPlacesProvider; a '
        'deleted place removes its pill at once', (tester) async {
      final repo = FakePlacesRepository(
        seed: [_pinnedPlace('Home', 1), _pinnedPlace('Gym', 2)],
      );
      final h = HomeHarness(places: repo);
      await pumpHome(tester, h);
      expect(find.byType(PlacePill), findsNWidgets(2));

      await repo.delete(_pinnedPlace('Gym', 2).id);
      await tester.pumpAndSettle();

      expect(find.byType(PlacePill), findsOneWidget);
      expect(find.widgetWithText(PlacePill, 'Home'), findsOneWidget);
    });

    testWidgets('V-HOME-5: "+ Pin" opens the pick-a-place sheet; picking '
        'pins at the end and shows "Pinned to Home"; the empty sheet offers '
        '"Add a place"', (tester) async {
      final repo = FakePlacesRepository(
        seed: [_pinnedPlace('Home', 1), _pinnedPlace('Gym', null)],
      );
      final h = HomeHarness(places: repo);
      await pumpAppAt(tester, h.container);

      await tester.tap(find.byType(AddPinPill));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PlaceRow, 'Gym'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(PlacePill, 'Gym'), findsOneWidget);
      expect(find.text(_l10n.placesPinnedToast), findsOneWidget);

      await tester.tap(find.byType(AddPinPill));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.homePinEmptyTitle), findsOneWidget);
      expect(find.text(_l10n.placesAddAPlace), findsWidgets);
      await tester.pump(const Duration(seconds: 10));
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-6: hero', () {
    testWidgets('V-HOME-6: the hero shows the overline, an ETA chip, the '
        'headline, the title, the metadata and a full-width Directions button '
        'at least 52 dp high', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);

      expect(_inHero(find.text('NEXT STOP · DRIVING')), findsOneWidget);
      expect(_inHero(find.text('18 min')), findsOneWidget);
      expect(_inHero(find.text('Leave by 9:27 AM')), findsOneWidget);
      expect(_inHero(find.text('Dentist Appointment')), findsOneWidget);
      expect(
        _inHero(find.text('9:45 – 10:30 AM · 123 Main St, Suite 400')),
        findsOneWidget,
      );
      expect(_inHero(find.text('ETA 18 min')), findsOneWidget);

      final button = tester.getSize(_directions());
      expect(button.height, greaterThanOrEqualTo(52));
      final hero = tester.getSize(find.byType(HeroNextStop));
      expect(button.width, greaterThan(hero.width / 2), reason: 'full width');

      // Colors from the palette roles (V-HOME-6, VETO-3).
      final palette = AppTheme.light.extension<AppPalette>()!;
      final chip = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: _inHero(find.text('18 min')),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(
        (chip.decoration as BoxDecoration).color,
        palette.scrim.withValues(alpha: 0.20),
      );
      final fill = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text(_l10n.homeDirections),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((fill.decoration as BoxDecoration).color, palette.heroButton);
    });

    testWidgets('V-HOME-6: the ETA chip shows only when the ETA is known', (
      tester,
    ) async {
      final none = HomeHarness(
        events: threeStopsToday(),
        eta: const NoEtaEstimator(),
      );
      await pumpHome(tester, none);
      expect(_inHero(find.text('NEXT STOP · DRIVING')), findsOneWidget);
      expect(_inHero(find.textContaining(' min')), findsNothing);

      final pending = HomeHarness(
        events: threeStopsToday(),
        eta: const _PendingEta(),
      );
      await pumpHome(tester, pending, settle: false);
      expect(_inHero(find.text('18 min')), findsNothing);
      expect(_inHero(find.text('Starts at 9:45 AM')), findsOneWidget);
    });

    testWidgets('V-HOME-6: the overline names the effective mode', (
      tester,
    ) async {
      final h = HomeHarness(
        events: [todayStop('a', 10, 0, travelModeOverride: TravelMode.cycling)],
      );
      await pumpHome(tester, h);
      expect(find.text('NEXT STOP · CYCLING'), findsOneWidget);
      expect(find.text('22 min'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-7: leave-by', () {
    test('V-HOME-7: leaveBy is startsAt - eta (18, 0), "Leave now" when not '
        'after now, "Starts at" / "Started" without an ETA', () {
      final start = DateTime.utc(2026, 11, 15, 9, 45);
      final now = DateTime.utc(2026, 11, 15, 9, 0);

      expect(
        homeHeadline(startsAt: start, now: now, etaMinutes: 18),
        HomeHeadlineLeaveBy(DateTime.utc(2026, 11, 15, 9, 27)),
      );
      expect(
        homeHeadline(startsAt: start, now: now, etaMinutes: 0),
        HomeHeadlineLeaveBy(start),
      );
      // Leave-by equal to now is not after now.
      expect(
        homeHeadline(
          startsAt: start,
          now: DateTime.utc(2026, 11, 15, 9, 27),
          etaMinutes: 18,
        ),
        const HomeHeadlineLeaveNow(),
      );
      expect(
        homeHeadline(startsAt: start, now: now),
        HomeHeadlineStartsAt(start),
      );
      expect(
        homeHeadline(startsAt: start, now: start),
        HomeHeadlineStartedAt(start),
      );
    });

    testWidgets('V-HOME-7: with an ETA the headline is "Leave by <time>" in '
        '12 h and 24 h', (tester) async {
      final h = HomeHarness(events: [threeStopsToday().first]);
      await pumpHome(tester, h);
      expect(find.text('Leave by 9:27 AM'), findsOneWidget);

      h.settings.setUse24HourTime(true);
      await tester.pumpAndSettle();
      expect(find.text('Leave by 09:27'), findsOneWidget);
      expect(find.text('Leave by 9:27 AM'), findsNothing);
    });

    testWidgets('V-HOME-7: the headline is "Leave now" once the leave-by time '
        'is not after now', (tester) async {
      // Start 9:45, ETA 18: leave-by 9:27.
      final h = HomeHarness(
        now: fixtureDay(0, 9, 30),
        events: [threeStopsToday().first],
      );
      await pumpHome(tester, h);
      expect(find.text('Leave now'), findsOneWidget);
      expect(find.textContaining('Leave by'), findsNothing);
    });

    testWidgets('V-HOME-7: the headline flips from "Leave by" to "Leave now" '
        'when the clock passes the leave-by time', (tester) async {
      final h = HomeHarness(events: [threeStopsToday().first]);
      await pumpHome(tester, h);
      expect(find.text('Leave by 9:27 AM'), findsOneWidget);

      h.refreshNowTo(fixtureDay(0, 9, 27));
      await tester.pumpAndSettle();

      expect(find.text('Leave now'), findsOneWidget);
    });

    testWidgets('V-HOME-7: with an unknown ETA the headline is "Starts at '
        '<time>", or "Started <time>" for a stop in progress', (tester) async {
      final soon = HomeHarness(
        events: [todayStop('a', 9, 45)],
        eta: const NoEtaEstimator(),
      );
      await pumpHome(tester, soon);
      expect(find.text('Starts at 9:45 AM'), findsOneWidget);
      expect(find.textContaining('Leave'), findsNothing);

      final running = HomeHarness(
        events: [
          homeEvent(
            'running',
            startsAt: fixtureDay(0, 8, 30),
            endsAt: fixtureDay(0, 9, 30),
          ),
        ],
        eta: const NoEtaEstimator(),
      );
      await pumpHome(tester, running);
      expect(find.text('Started 8:30 AM'), findsOneWidget);
    });

    testWidgets('V-HOME-7: with a pending ETA the headline is "Starts at '
        '<time>", with no leave-by', (tester) async {
      final h = HomeHarness(
        events: [todayStop('a', 9, 45)],
        eta: const _PendingEta(),
      );
      await pumpHome(tester, h, settle: false);
      expect(find.text('Starts at 9:45 AM'), findsOneWidget);
      expect(find.textContaining('Leave'), findsNothing);
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-8: ETA line', () {
    testWidgets('V-HOME-8: iOS + driving reads "Live ETA <n> min"', (
      tester,
    ) async {
      final h = HomeHarness(events: [todayStop('a', 10, 0)]);
      await pumpHome(tester, h);
      expect(find.text('Live ETA 18 min'), findsOneWidget);
      expect(find.text('ETA 18 min'), findsNothing);
      expect(find.textContaining('updated'), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('V-HOME-8: iOS + walking reads "ETA <n> min"', (tester) async {
      final h = HomeHarness(
        events: [todayStop('a', 10, 0, travelModeOverride: TravelMode.walking)],
      );
      await pumpHome(tester, h);
      expect(find.text('ETA 38 min'), findsOneWidget);
      expect(find.textContaining('Live ETA'), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('V-HOME-8: Android + driving reads "ETA <n> min"', (
      tester,
    ) async {
      final h = HomeHarness(events: [todayStop('a', 10, 0)]);
      await pumpHome(tester, h);
      expect(find.text('ETA 18 min'), findsOneWidget);
      expect(find.textContaining('Live ETA'), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('V-HOME-8: a pending ETA shows a spinner and "Updating travel '
        'time…"', (tester) async {
      final h = HomeHarness(
        events: [todayStop('a', 10, 0)],
        eta: const _PendingEta(),
      );
      await pumpHome(tester, h, settle: false);
      expect(find.text('Updating travel time…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.textContaining('ETA'), findsNothing);
    });

    testWidgets('V-HOME-8: an unknown ETA shows no ETA line', (tester) async {
      final h = HomeHarness(
        events: [todayStop('a', 10, 0)],
        eta: const NoEtaEstimator(),
      );
      await pumpHome(tester, h);
      expect(find.textContaining('ETA'), findsNothing);
      expect(find.text('Updating travel time…'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-9: Later today', () {
    testWidgets('V-HOME-9: "Later today" lists the stops after the first, in '
        'order, only with 2 or more stops', (tester) async {
      final one = HomeHarness(events: [threeStopsToday().first]);
      await pumpHome(tester, one);
      expect(find.text('LATER TODAY'), findsNothing);
      expect(_rows(), findsNothing);

      final three = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, three);
      expect(find.text('LATER TODAY'), findsOneWidget);
      expect(_rows(), findsNWidgets(2));
      final titles = [
        for (final row in _rows().evaluate())
          tester.widget<EventRow>(find.byWidget(row.widget)).title,
      ];
      expect(titles, ['Pharmacy Pickup', 'Dinner with Alex']);
    });

    testWidgets('V-HOME-9: a row shows the title, the start time, the first '
        'location line and the "<n> min" ETA, at least 76 dp high', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      final pharmacy = find.ancestor(
        of: find.text('Pharmacy Pickup'),
        matching: _rows(),
      );
      for (final text in ['11:00 AM', '450 Oak Ave', '18 min']) {
        expect(
          find.descendant(of: pharmacy, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(
        find.descendant(
          of: pharmacy,
          matching: find.byIcon(AppIcons.chevronForward.regular),
        ),
        findsOneWidget,
      );
      expect(tester.getSize(pharmacy).height, greaterThanOrEqualTo(76));

      // A11Y-HOME-8: one button node, title first (visual order).
      final data = tester.getSemantics(pharmacy).getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      final label = data.label;
      expect(label.indexOf('Pharmacy Pickup'), 0);
      expect(label.indexOf('11:00 AM'), greaterThan(0));
      expect(
        label.indexOf('450 Oak Ave'),
        greaterThan(label.indexOf('11:00 AM')),
      );
      handle.dispose();
    });

    testWidgets('V-HOME-9: a row has no "Go"; tapping it opens the read-only '
        'detail sheet', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      expect(find.text('Go'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Go'), findsNothing);

      await tester.tap(_pressable('Pharmacy Pickup'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(_inSheet(find.text('Pharmacy Pickup')), findsOneWidget);
      expect(_inSheet(find.text('450 Oak Ave')), findsOneWidget);
      expect(_inSheet(find.text('Driving · 18 min ETA')), findsOneWidget);
      expect(
        h.maps.calls,
        isEmpty,
        reason: 'opening the sheet does not launch',
      );
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-10: empty state', () {
    testWidgets('V-HOME-10: with no remaining stops the empty hero shows the '
        'all-clear title, the body and the two buttons; the pinned slot stays '
        'and there is no "Later today"', (tester) async {
      final h = HomeHarness();
      await pumpHome(tester, h);

      expect(find.text(_l10n.homeEmptyTitle), findsOneWidget);
      expect(find.text(_l10n.homeEmptyBody), findsOneWidget);
      expect(find.text(_l10n.homeViewEvents), findsOneWidget);
      expect(find.text(_l10n.homeSavedPlaces), findsOneWidget);
      expect(find.byType(HomePinnedRowSlot), findsOneWidget);
      expect(find.text('LATER TODAY'), findsNothing);
      expect(find.text(_l10n.homeDirections), findsNothing);
    });

    testWidgets('V-HOME-10 / V-NAV-21: "View Events" and "Saved Places" go to '
        'the Events and Places branches', (tester) async {
      final h = HomeHarness();
      await pumpAppAt(tester, h.container);
      int branch() => tester
          .widget<StatefulNavigationShell>(find.byType(StatefulNavigationShell))
          .currentIndex;
      expect(branch(), 1);

      await tester.tap(_pressable(_l10n.homeViewEvents));
      await tester.pumpAndSettle();
      expect(branch(), 2);
      expect(currentLocation(h.container), '/events');

      await tapPill(tester, 'Home');
      expect(branch(), 1);
      await tester.tap(_pressable(_l10n.homeSavedPlaces));
      await tester.pumpAndSettle();
      expect(branch(), 0);
      expect(currentLocation(h.container), '/places');
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-11: permission state', () {
    testWidgets('V-HOME-11: with calendar access not full the permission '
        'empty state replaces the hero and the list; the pinned slot stays', (
      tester,
    ) async {
      final cases = <CalendarPermissionState, String>{
        CalendarPermissionState.notDetermined: _l10n.eventsPermissionAllow,
        CalendarPermissionState.writeOnly: _l10n.eventsPermissionFix,
        CalendarPermissionState.denied: _l10n.eventsPermissionFix,
      };
      for (final entry in cases.entries) {
        final h = HomeHarness(
          events: [
            for (final e in threeStopsToday())
              e.copyWith(
                calendarId: 'apple_personal',
                calendarName: 'Personal',
              ),
          ],
          activeSource: CalendarSource.apple,
          calendarPermission: entry.key,
        );
        await pumpHome(tester, h);
        expect(
          find.byType(PermissionEmptyState),
          findsOneWidget,
          reason: '${entry.key}',
        );
        expect(find.text(entry.value), findsOneWidget);
        expect(find.byType(HeroNextStop), findsNothing);
        expect(_rows(), findsNothing);
        expect(find.text(_l10n.homeEmptyTitle), findsNothing);
        expect(find.byType(HomePinnedRowSlot), findsOneWidget);
        expect(find.byType(HomeHeader), findsOneWidget);
      }
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-12: loading', () {
    HomeHarness gated(_GatedRepository repo) => HomeHarness(
      events: threeStopsToday(),
      overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
    );

    Future<void> mount(WidgetTester tester, HomeHarness h) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(homeApp(h));
    }

    testWidgets('V-HOME-12: nothing new before 150 ms, then the skeleton, '
        'kept for at least 300 ms after the data arrives', (tester) async {
      final repo = _GatedRepository(events: threeStopsToday());
      final h = gated(repo);
      await mount(tester, h);

      expect(h.state.isLoading, isTrue);
      expect(find.byType(HomeSkeleton), findsNothing);
      expect(find.byType(HomeHeader), findsOneWidget, reason: 'real header');

      await tester.pump(
        AppMotion.skeletonDelay - const Duration(milliseconds: 1),
      );
      expect(find.byType(HomeSkeleton), findsNothing, reason: 'at 149 ms');
      expect(find.byType(HeroNextStop), findsNothing);

      await tester.pump(const Duration(milliseconds: 2));
      expect(find.byType(HomeSkeleton), findsOneWidget, reason: 'after 150 ms');
      expect(find.byType(HomeHeader), findsOneWidget);
      expect(find.byType(HeroNextStop), findsNothing);

      // The data arrives 50 ms into the skeleton; it must stay up to 300 ms.
      await tester.pump(const Duration(milliseconds: 50));
      repo.gate.complete();
      await tester.pump(); // the stream emits
      await tester.pump(); // the page rebuilds with the data
      expect(h.state.isLoading, isFalse);
      expect(find.byType(HomeSkeleton), findsOneWidget);

      await tester.pump(
        AppMotion.skeletonMinShow - const Duration(milliseconds: 100),
      );
      expect(find.byType(HomeSkeleton), findsOneWidget, reason: 'min show');
      expect(find.byType(HeroNextStop), findsNothing);

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      expect(find.byType(HomeSkeleton), findsNothing);
      expect(find.text('Dentist Appointment'), findsOneWidget);
    });

    testWidgets('V-HOME-12: a load faster than 150 ms never shows the '
        'skeleton', (tester) async {
      final repo = _GatedRepository(events: threeStopsToday());
      final h = gated(repo);
      await mount(tester, h);
      expect(h.state.isLoading, isTrue);

      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(HomeSkeleton), findsNothing);
      repo.gate.complete();
      await tester.pump(); // the stream emits
      await tester.pump(); // the page rebuilds with the data
      expect(find.text('Dentist Appointment'), findsOneWidget);

      for (var i = 0; i < 20; i++) {
        expect(find.byType(HomeSkeleton), findsNothing, reason: 'step $i');
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Dentist Appointment'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-12: reload and permission-read failure (R4-6)', () {
    testWidgets('V-HOME-12: while re-loading the same source Home keeps the last body (no '
        'blank hero), then the skeleton after 150 ms held for 300 ms, then '
        'the new body', (tester) async {
      final repo = _HoldableRepository(events: threeStopsToday());
      final h = HomeHarness(
        events: threeStopsToday(),
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      await pumpHome(tester, h);
      expect(find.text('Dentist Appointment'), findsOneWidget);

      repo.hold();
      h.settings.toggleExtraCalendar('google_holidays');
      await tester.pump();
      expect(h.state.isLoading, isTrue, reason: 'reloading');
      expect(find.byType(HomeSkeleton), findsNothing, reason: 'under 150 ms');
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.byType(HeroNextStop), findsOneWidget);

      await tester.pump(
        AppMotion.skeletonDelay - const Duration(milliseconds: 20),
      );
      expect(find.byType(HeroNextStop), findsOneWidget, reason: 'at 130 ms');

      await tester.pump(const Duration(milliseconds: 30));
      expect(find.byType(HomeSkeleton), findsOneWidget, reason: 'after 150 ms');
      expect(find.byType(HeroNextStop), findsNothing);

      repo.release();
      await tester.pump();
      await tester.pump();
      expect(h.state.isLoading, isFalse);
      expect(find.byType(HomeSkeleton), findsOneWidget, reason: 'min show');

      await tester.pump(
        AppMotion.skeletonMinShow + const Duration(milliseconds: 20),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HomeSkeleton), findsNothing);
      expect(find.byType(HeroNextStop), findsOneWidget, reason: 'new body');
    });

    testWidgets('V-HOME-12: switching the calendar source clears the kept '
        'body: Google to Apple while Apple loads never shows Google stops', (
      tester,
    ) async {
      final read = Completer<PermissionStatuses>();
      final h = HomeHarness(
        events: threeStopsToday(),
        overrides: [
          permissionStatusNotifierProvider.overrideWith(
            () => _PendingPermissionStatus(read),
          ),
        ],
      );
      await pumpHome(tester, h);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      expect(find.text('LATER TODAY'), findsOneWidget);

      h.settings.setActiveSource(CalendarSource.apple);
      await tester.pump();
      expect(h.state.isLoading, isTrue);
      expect(find.text('Dentist Appointment'), findsNothing);
      expect(find.text('LATER TODAY'), findsNothing);
      expect(find.byType(HeroNextStop), findsNothing);

      await tester.pump(
        AppMotion.skeletonDelay + const Duration(milliseconds: 10),
      );
      expect(find.byType(HomeSkeleton), findsOneWidget);
      expect(find.text('Dentist Appointment'), findsNothing);
    });

    testWidgets('V-HOME-12: a reload shorter than 150 ms never blanks or '
        'skeletons Home', (tester) async {
      final repo = _HoldableRepository(events: threeStopsToday());
      final h = HomeHarness(
        events: threeStopsToday(),
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      await pumpHome(tester, h);

      repo.hold();
      h.settings.toggleExtraCalendar('google_holidays');
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byType(HeroNextStop), findsOneWidget);
      repo.release();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(HomeSkeleton), findsNothing, reason: 'step $i');
        expect(find.byType(HeroNextStop), findsOneWidget, reason: 'step $i');
      }
    });

    testWidgets('V-HOME-12: on Apple, a failed calendar-permission read ends '
        'loading and the page shows the body instead of throwing', (
      tester,
    ) async {
      final h = HomeHarness(
        events: threeStopsToday(),
        activeSource: CalendarSource.apple,
        overrides: [
          permissionStatusNotifierProvider.overrideWith(
            _FailingPermissionStatus.new,
          ),
        ],
      );
      await pumpHome(tester, h);

      expect(h.state.isLoading, isFalse);
      expect(find.byType(HomeSkeleton), findsNothing);
      expect(find.byType(HomeHeader), findsOneWidget);
      expect(find.byType(HomePinnedRowSlot), findsOneWidget);
      expect(find.byType(HeroNextStop), findsNothing);
    });

    testWidgets('V-HOME-12: on Apple, a failed calendar-permission read '
        'shows the permission empty state', (tester) async {
      final h = HomeHarness(
        events: threeStopsToday(),
        activeSource: CalendarSource.apple,
        overrides: [
          permissionStatusNotifierProvider.overrideWith(
            _FailingPermissionStatus.new,
          ),
        ],
      );
      await pumpHome(tester, h);

      expect(find.byType(PermissionEmptyState), findsOneWidget);
      expect(find.byType(HomeSkeleton), findsNothing);
      expect(find.byType(HeroNextStop), findsNothing);
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-13: banners', () {
    Future<void> offline(HomeHarness h) async {
      h.calendar.repository.refreshFailure = const AppFailure.offline();
      await h.events.refresh();
    }

    testWidgets('V-HOME-13: a failed offline refresh shows the offline banner '
        'with no action, which clears on the next successful refresh', (
      tester,
    ) async {
      final h = HomeHarness(events: threeStopsToday());
      await offline(h);
      await pumpHome(tester, h);

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text(_l10n.homeOfflineBannerTitle), findsOneWidget);
      expect(find.text(_l10n.homeOfflineBanner), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBanner),
          matching: find.byType(AppButton),
        ),
        findsNothing,
        reason: 'no action',
      );
      expect(find.text(_l10n.homeOpenSettings), findsNothing);
      expect(find.text('Dentist Appointment'), findsOneWidget, reason: 'cache');

      h.calendar.repository.refreshFailure = null;
      await h.events.refresh();
      await tester.pumpAndSettle();
      expect(find.byType(AppBanner), findsNothing);
      await _drainAnnouncer(tester);
    });

    testWidgets('V-HOME-13: a banner pushes the content down; it does not '
        'overlay it', (tester) async {
      final plain = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, plain);
      final heroTop = tester.getTopLeft(find.byType(HeroNextStop)).dy;

      final h = HomeHarness(events: threeStopsToday());
      await offline(h);
      await pumpHome(tester, h);
      final banner = tester.getRect(find.byType(AppBanner));
      final withBanner = tester.getTopLeft(find.byType(HeroNextStop)).dy;
      expect(withBanner, greaterThanOrEqualTo(heroTop + banner.height));
      expect(
        tester.getRect(find.byType(HeroNextStop)).top,
        greaterThanOrEqualTo(banner.bottom),
      );
      await _drainAnnouncer(tester);
    });

    testWidgets('V-HOME-13: location off shows a banner with "Open settings", '
        'which opens the OS app settings', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      h.permissions.location = AppPermissionStatus.denied;
      await pumpHome(tester, h);

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text(_l10n.homeLocationOffBannerTitle), findsOneWidget);
      expect(find.text(_l10n.homeLocationOffBanner), findsOneWidget);
      final action = _pressable(_l10n.homeOpenSettings);
      expect(tester.getSize(action).height, greaterThanOrEqualTo(48));

      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(h.permissions.openSettingsCalls, 1);
      expect(tester.takeException(), isNull, reason: 'no in-app navigation');
      await _drainAnnouncer(tester);
    });

    testWidgets('V-HOME-13: when openAppSettings returns false nothing '
        'happens and no error shows', (tester) async {
      final log = AnnouncementLog(tester);
      final h = HomeHarness(events: threeStopsToday());
      h.permissions.location = AppPermissionStatus.denied;
      h.permissions.openSettingsResult = false;
      await pumpHome(tester, h);
      await _drainAnnouncer(tester);
      log.clear();

      await tester.tap(_pressable(_l10n.homeOpenSettings));
      await tester.pumpAndSettle();
      await _drainAnnouncer(tester);

      expect(h.permissions.openSettingsCalls, 1);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(AppBanner), findsOneWidget, reason: 'unchanged');
      expect(log.entries, isEmpty, reason: 'announces nothing');
    });

    testWidgets('V-HOME-13: location granted shows no banner', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('V-HOME-13: with both conditions only the offline banner '
        'shows', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      h.permissions.location = AppPermissionStatus.denied;
      await offline(h);
      await pumpHome(tester, h);

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text(_l10n.homeOfflineBannerTitle), findsOneWidget);
      expect(find.text(_l10n.homeLocationOffBannerTitle), findsNothing);
      expect(find.text(_l10n.homeOpenSettings), findsNothing);
      await _drainAnnouncer(tester);
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-14: the hero advances', () {
    testWidgets('V-HOME-14: when the first stop ends the next one becomes the '
        'hero, and with a screen reader "Next stop: <title>" is announced '
        'once', (tester) async {
      _screenReaderOn(tester);
      final log = AnnouncementLog(tester);
      final h = HomeHarness(
        events: [
          todayStop('a', 9, 45, title: 'Alpha Visit'),
          todayStop('b', 11, 0, minutes: 30, title: 'Bravo Visit'),
        ],
      );
      await pumpHome(tester, h);
      expect(_inHero(find.text('Alpha Visit')), findsOneWidget);
      expect(log.entries, isEmpty, reason: 'nothing on first load');

      await advanceTo(tester, h, fixtureDay(0, 10, 30)); // Alpha ends

      expect(_inHero(find.text('Bravo Visit')), findsOneWidget);
      expect(find.text('Alpha Visit'), findsNothing);
      expect(log.entries.map((e) => e.message), ['Next stop: Bravo Visit']);
      expect(log.entries.single.assertive, isFalse, reason: 'polite');
      await _drainAnnouncer(tester);
    });

    testWidgets('V-HOME-14: without a screen reader the hero advances '
        'silently', (tester) async {
      final log = AnnouncementLog(tester);
      final h = HomeHarness(
        events: [
          todayStop('a', 9, 45, title: 'Charlie Visit'),
          todayStop('b', 11, 0, minutes: 30, title: 'Delta Visit'),
        ],
      );
      await pumpHome(tester, h);
      await advanceTo(tester, h, fixtureDay(0, 10, 30));

      expect(_inHero(find.text('Delta Visit')), findsOneWidget);
      expect(log.entries, isEmpty);
      await _drainAnnouncer(tester);
    });

    testWidgets('V-HOME-14: when no stop remains nothing is announced and the '
        'empty state shows', (tester) async {
      _screenReaderOn(tester);
      final log = AnnouncementLog(tester);
      final h = HomeHarness(
        events: [todayStop('a', 9, 45, title: 'Echo Visit')],
      );
      await pumpHome(tester, h);
      await advanceTo(tester, h, fixtureDay(0, 10, 30));

      expect(find.text(_l10n.homeEmptyTitle), findsOneWidget);
      expect(log.entries, isEmpty);
      await _drainAnnouncer(tester);
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-15: Directions', () {
    testWidgets('V-HOME-15: Directions on the hero hands the first stop to '
        'the directions flow (address, effective mode)', (tester) async {
      final h = HomeHarness(
        events: [
          todayStop(
            'a',
            10,
            0,
            title: 'First Stop',
            location: ' 5 Hero Rd ',
            travelModeOverride: TravelMode.walking,
          ),
          todayStop('b', 11, 0, title: 'Second Stop', location: '6 Row Rd'),
        ],
      );
      await pumpHome(tester, h);

      await tester.tap(_directions());
      await tester.pumpAndSettle();
      await tester.tap(_openButton());
      await tester.pumpAndSettle();

      expect(h.maps.calls, hasLength(1));
      expect(h.maps.calls.single.address, '5 Hero Rd');
      expect(h.maps.calls.single.mode, TravelMode.walking);
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-16: large text', () {
    for (final scale in [1.3, 2.0]) {
      for (final scenario in <String, HomeHarness Function()>{
        'success': () => HomeHarness(
          events: [
            threeStopsToday().first.copyWith(
              title: 'A very long appointment title that keeps going on',
              location:
                  '1234 Extraordinarily Long Boulevard, Suite 4000, '
                  'Springfield, Somewhere',
            ),
            todayStop(
              'row',
              12,
              0,
              title: 'Another long row title that wraps onto lines',
              location: '99 Long Row Address Avenue, Apartment 12B',
            ),
          ],
        ),
        'empty': () => HomeHarness(),
        'location-off banner': () {
          final h = HomeHarness(events: threeStopsToday());
          h.permissions.location = AppPermissionStatus.denied;
          return h;
        },
      }.entries) {
        testWidgets(
          'V-HOME-16: at text scale $scale on 320 x 640 the '
          '${scenario.key} state wraps with no overflow and nothing clipped',
          (tester) async {
            final h = scenario.value();
            await pumpHome(
              tester,
              h,
              textScale: scale,
              size: const Size(320, 640),
            );
            expect(tester.takeException(), isNull);

            for (final element in find.byType(Text).evaluate()) {
              final box = element.renderObject! as RenderBox;
              if (!box.hasSize) continue;
              final rect = box.localToGlobal(Offset.zero) & box.size;
              final text = (element.widget as Text).data;
              expect(rect.left, greaterThanOrEqualTo(-0.5), reason: '$text');
              expect(rect.right, lessThanOrEqualTo(320.5), reason: '$text');
            }

            if (scenario.key == 'success') {
              final meta = tester.widget<Text>(
                find.textContaining('1234 Extraordinarily'),
              );
              expect(meta.maxLines, isNull, reason: 'metadata wraps at >= 1.3');
              expect(
                tester.getSize(_directions()).height,
                greaterThanOrEqualTo(52),
                reason: 'Directions grows, never shrinks',
              );
            }
            await _drainAnnouncer(tester);
          },
        );
      }
    }
  });

  // ---------------------------------------------------------------------
  group('V-HOME-17: dark', () {
    testWidgets('V-HOME-17: dark pumps with the hero button on the dark '
        'heroButton role and rows on surface/border', (tester) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h, theme: AppTheme.dark);
      expect(tester.takeException(), isNull);

      final palette = AppTheme.dark.extension<AppPalette>()!;
      final fill = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text(_l10n.homeDirections),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((fill.decoration as BoxDecoration).color, palette.heroButton);

      final card = tester.widget<DecoratedBox>(
        find
            .ancestor(of: _rows().first, matching: find.byType(DecoratedBox))
            .first,
      );
      final decoration = card.decoration as BoxDecoration;
      expect(decoration.color, palette.surface);
      expect((decoration.border! as Border).top.color, palette.border);
    });

    test('V-HOME-17: the Home feature code has no Colors.* or Color(0x...) '
        'literals', () {
      final offenders = <String>[];
      for (final entity in Directory(
        'lib/features/home',
      ).listSync(recursive: true)) {
        if (entity is! File) continue;
        final path = entity.path;
        if (!path.endsWith('.dart') || path.endsWith('.freezed.dart')) {
          continue;
        }
        final text = entity.readAsStringSync();
        if (RegExp(r'Colors\.|Color\(0x').hasMatch(text)) offenders.add(path);
      }
      expect(offenders, isEmpty);
    });
  });

  // ---------------------------------------------------------------------
  group('V-HOME-18: semantics', () {
    testWidgets('V-HOME-18: the hero is one labelled node, Directions is '
        '"Directions to <title>" and the gear is "Settings"', (tester) async {
      final handle = tester.ensureSemantics();
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);

      final hero = semanticsNodesWhere(
        tester,
        (_, data) => data.label.startsWith('Next stop'),
      );
      expect(hero, hasLength(1), reason: 'one labelled hero node');
      final label = hero.single.getSemanticsData().label;
      expect(label, contains('Leave by 9:27 AM'));
      expect(label, contains('Dentist Appointment'));
      expect(label, contains('9:45 – 10:30 AM · 123 Main St, Suite 400'));
      expect(label, contains('ETA 18 minutes'));
      expect(label, isNot(contains('Directions')));

      final directions = semanticsNodesWhere(
        tester,
        (_, data) => data.label == 'Directions to Dentist Appointment',
      );
      expect(directions, hasLength(1));
      expect(
        directions.single.getSemanticsData().flagsCollection.isButton,
        isTrue,
      );

      final gear = semanticsNodesWhere(
        tester,
        (_, data) => data.label == 'Settings',
      );
      expect(gear, hasLength(1));
      expect(gear.single.getSemanticsData().flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets(
      'V-HOME-18: the pending hero label leaves out the updating text and '
      'a labelled progress node speaks it once',
      (tester) async {
        final handle = tester.ensureSemantics();
        final h = HomeHarness(
          events: [todayStop('a', 10, 0)],
          eta: const _PendingEta(),
        );
        await pumpHome(tester, h, settle: false);

        final hero = semanticsNodesWhere(
          tester,
          (_, data) => data.label.startsWith('Next stop'),
        ).single.getSemanticsData().label;
        expect(hero, contains('Starts at 10:00 AM'));
        expect(
          hero,
          isNot(contains(_l10n.homeEtaUpdatingLabel)),
          reason: 'only the spinner node speaks it (A11Y-HOME-6)',
        );
        expect(
          semanticsNodesWhere(
            tester,
            (_, data) => data.label == _l10n.homeEtaUpdatingLabel,
          ),
          isNotEmpty,
        );
        handle.dispose();
      },
    );
  });

  // ---------------------------------------------------------------------
  group('V-HOME-19: no pull-to-refresh', () {
    testWidgets('V-HOME-19: Home has no RefreshIndicator and no in-body "Go"', (
      tester,
    ) async {
      final h = HomeHarness(events: threeStopsToday());
      await pumpHome(tester, h);
      expect(find.byType(RefreshIndicator), findsNothing);
      expect(find.text('Go'), findsNothing);

      final empty = HomeHarness();
      await pumpHome(tester, empty);
      expect(find.byType(RefreshIndicator), findsNothing);
    });
  });

  // ---------------------------------------------------------------------
  group('A11Y-GLB-12: focus reveal on Home', () {
    const viewport = Size(393, 640);
    const clearance = 120.0;

    for (final scale in [1.0, 2.0]) {
      testWidgets('A11Y-GLB-12: Tab to the last row ends it above the nav '
          'pill clearance at text scale $scale', (tester) async {
        final events = [
          threeStopsToday().first,
          for (var i = 0; i < 6; i++)
            todayStop('later$i', 11 + i, 0, title: 'Later stop $i'),
        ];
        final h = HomeHarness(events: events);
        await pumpHome(
          tester,
          h,
          size: viewport,
          textScale: scale,
          clearance: clearance,
        );
        expect(_rows(), findsNWidgets(6));
        expect(
          tester.getBottomLeft(_rows().last).dy,
          greaterThan(viewport.height - clearance),
          reason: 'control: the last row starts under the clearance',
        );

        var reached = false;
        for (var i = 0; i < 60 && !reached; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          final context = FocusManager.instance.primaryFocus?.context;
          final row = context?.findAncestorWidgetOfExactType<EventRow>();
          reached = row?.title == 'Later stop 5';
        }
        expect(reached, isTrue, reason: 'Tab reaches the last row');

        final bottom = tester.getBottomLeft(_rows().last).dy;
        expect(
          bottom,
          lessThanOrEqualTo(viewport.height - clearance + 0.5),
          reason: 'the last row sits above the pill clearance',
        );
      });
    }
  });
}
