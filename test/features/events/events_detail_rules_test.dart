// Rule tests for the Events detail sheet: docs/design/v2/spec.md section 5.3
// (V-EV-6..V-EV-10), the old rules R13, R18, R23-R25 and R37-R39 as changed
// in section 5.4, and the accessibility rules A11Y-EV-5, A11Y-EV-6 and
// A11Y-EV-13 (docs/design/v2/a11y.md section 4.4).
//
// The delete flow is covered here only up to "the sheet closes, the event is
// hidden and the Undo toast shows"; the Undo internals are tested elsewhere.
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/no_eta_estimator.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/maps/maps_app_preference.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/event_leave_by.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../support/app_harness.dart';
import '../../ui/support/semantics_probe.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

// --------------------------------------------------------------------------
// Fixtures
// --------------------------------------------------------------------------

/// 09:45 to 10:30 today at a fixed-table address; "now" is 09:00, so the
/// driving ETA of 18 minutes gives a leave-by of 09:27.
CalendarEvent get _dentist => fixtureEvent(
  id: 'dentist',
  title: 'Dentist Appointment',
  location: '123 Main St, Suite 400',
  startsAt: fixtureDay(0, 9, 45),
  endsAt: fixtureDay(0, 10, 30),
  calendarName: 'Personal',
);

/// Starts at 09:10: with an 18 minute ETA the leave-by (08:52) is already
/// past "now" (09:00).
CalendarEvent get _lateEvent => fixtureEvent(
  id: 'late',
  title: 'Late Event',
  location: '9 Late Lane',
  startsAt: fixtureDay(0, 9, 10),
  endsAt: fixtureDay(0, 10, 0),
);

CalendarEvent get _holiday => fixtureEvent(
  id: 'holiday',
  title: 'US Holiday',
  location: '1 Subscribed Way',
  startsAt: fixtureDay(1, 10, 0),
  endsAt: fixtureDay(1, 11, 0),
  isWritable: false,
  calendarId: 'google_holidays',
  calendarName: 'Holidays',
);

// --------------------------------------------------------------------------
// Harness
// --------------------------------------------------------------------------

final List<HomeHarness> _live = <HomeHarness>[];

HomeHarness _harness({
  List<CalendarEvent>? events,
  FakeMapsLauncher? maps,
  EtaEstimator? eta,
  void Function(SettingsNotifier settings)? configure,
}) {
  final h = HomeHarness(
    events: events ?? [_dentist],
    maps: maps,
    eta: eta,
    configure: configure,
  );
  _live.add(h);
  return h;
}

ToastController _toasts(HomeHarness h) =>
    h.container.read(toastControllerProvider);

/// A widget test that leaves no timer behind: the toast countdown and the
/// announcer's dedupe timers are cleared before the framework checks them
/// (it checks before `addTearDown` callbacks run).
void _widgets(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  String? skip,
}) {
  if (skip != null) {
    test(description, () {}, skip: skip);
    return;
  }
  testWidgets(description, (tester) async {
    _live.clear();
    A11yAnnouncer.reset();
    try {
      await body(tester);
    } finally {
      for (final h in _live) {
        h.container.read(toastControllerProvider).clear();
      }
      _live.clear();
      A11yAnnouncer.reset();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }
  });
}

/// [_widgets] with the semantics tree on.
void _a11y(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  _widgets(description, (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await body(tester);
    } finally {
      handle.dispose();
    }
  });
}

/// Pumps the Events page on a phone-sized surface with the toast host the app
/// mounts above its navigator.
Future<void> _pump(
  WidgetTester tester,
  HomeHarness h, {
  double textScale = 1.0,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final toasts = _toasts(h);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) =>
            ToastHost(controller: toasts, child: child!),
        home: const NowRefresher(child: EventsPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _row(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(EventRow)).first;

Future<void> _openDetail(WidgetTester tester, String title) async {
  await tester.tap(_row(title));
  await tester.pumpAndSettle();
  expect(find.byType(EventDetailSheet), findsOneWidget);
}

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<AppButton>(_button(label)).onPressed != null;

/// Taps text inside the detail sheet (the label's own box is not the hit
/// target of a segment, so the hit-test warning is silenced).
Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(_t(text));
  await tester.tap(_t(text), warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.ensureVisible(_button(label));
  await tester.tap(_button(label));
  await tester.pumpAndSettle();
}

/// The "Open in <app>" button of the Starting directions sheet (the app the
/// test platform resolves to: Apple Maps on iOS, Google Maps elsewhere).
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

/// Directions on the detail sheet, then "Open in <app>" on the Starting
/// directions sheet.
Future<void> _directionsThenOpen(WidgetTester tester) async {
  await _tapButton(tester, 'Directions');
  expect(find.text(_l10n.directionsSheetTitle), findsOneWidget);
  await tester.tap(_openButton());
  await tester.pumpAndSettle();
}

/// The `Close` icon button of the sheet.
Finder get _close => find.byTooltip('Close');

Future<void> _tapClose(WidgetTester tester) async {
  await tester.tap(_close, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Finder _inDetail(Finder f) =>
    find.descendant(of: find.byType(EventDetailSheet), matching: f);

/// Text inside the detail sheet (the list behind it repeats titles, places
/// and ETA badges).
Finder _t(String text) => _inDetail(find.text(text));

Finder _tc(String text) => _inDetail(find.textContaining(text));

SemanticsData _data(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder).getSemanticsData();

Future<void> _checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

CalendarEvent _byId(HomeHarness h, String id) =>
    h.events.events.firstWhere((e) => e.id == id);

/// [labels] in reading order (top to bottom, then left to right).
List<String> _readingOrder(WidgetTester tester, List<String> labels) {
  final sorted = [...labels]
    ..sort((a, b) {
      final pa = tester.getTopLeft(_t(a));
      final pb = tester.getTopLeft(_t(b));
      final byRow = pa.dy.compareTo(pb.dy);
      return byRow != 0 ? byRow : pa.dx.compareTo(pb.dx);
    });
  return sorted;
}

/// A surface wide enough for the 4-segment control to stay one row; under
/// the test font (Ahem) it stacks into a radio list at phone width.
const Size _wide = Size(800, 1200);

void main() {
  // ---------------------------------------------------------------------
  group('V-EV-6: detail sheet', () {
    _widgets('V-EV-6: shows the title with a 48 dp Close, the info rows, the '
        'travel card, the mode override, Directions, Edit and Delete', (
      tester,
    ) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      expect(_inDetail(_t('Dentist Appointment')), findsOneWidget);
      // Info rows: date and time, location, calendar name.
      expect(_t('Sun, Nov 15, 2026 · 9:45 – 10:30 AM'), findsOneWidget);
      expect(_t('123 Main St, Suite 400'), findsOneWidget);
      expect(_t('Personal'), findsOneWidget);
      // Travel card, mode override, actions.
      expect(_t('18 min'), findsOneWidget);
      expect(_t('Travel mode for this event'), findsWidgets);
      for (final mode in ['Drive', 'Transit', 'Walk', 'Bike']) {
        expect(_t(mode), findsOneWidget, reason: mode);
      }
      for (final label in ['Directions', 'Edit', 'Delete']) {
        expect(_button(label), findsOneWidget, reason: label);
      }
      final close = tester.getSize(_close);
      expect(close.width, greaterThanOrEqualTo(48));
      expect(close.height, greaterThanOrEqualTo(48));

      await _tapClose(tester);
      expect(find.byType(EventDetailSheet), findsNothing);
    });

    _widgets('V-EV-6: the route /events/:id opens the detail of that event on '
        'the Events branch', (tester) async {
      final h = _harness();
      await pumpAppAt(tester, h.container, location: AppRoutes.events);
      expect(find.byType(EventDetailSheet), findsNothing);

      await goTo(tester, h.container, AppRoutes.eventReminder('dentist'));

      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(_inDetail(_t('Dentist Appointment')), findsOneWidget);
      expect(currentLocation(h.container), AppRoutes.events);
      await _tapClose(tester);
      expect(find.byType(EventDetailSheet), findsNothing);
      // Leave the app mounted state clean for the timer check.
      _toasts(h).clear();
    });

    _widgets('V-EV-6/R39: a sheet for an id that does not exist renders '
        'nothing and closes', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      final context = tester.element(find.byType(EventsPage));

      showEventDetail(context, 'nope');
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailSheet), findsNothing);
      expect(find.byTooltip('Close'), findsNothing);
      expect(_button('Directions'), findsNothing);
      expect(find.byType(EventsPage), findsOneWidget);
    });

    _widgets('R39: an event deleted from under an open detail makes it render '
        'nothing and close', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      await h.calendar.repository.deleteEvent(_dentist);
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailSheet), findsNothing);
      expect(find.text('Dentist Appointment'), findsNothing);
    });

    _a11y('V-EV-6: Close stays visible after scrolling the sheet at text '
        'scale 2.0', (tester) async {
      final h = _harness();
      await _pump(tester, h, textScale: 2.0);
      await _openDetail(tester, 'Dentist Appointment');

      // Traversal order stays title, Close, then the info rows (A11Y-EV-5).
      final ordered =
          semanticsNodesWhere(tester, (_, d) {
            final name = d.label.isEmpty ? d.tooltip : d.label;
            return name == 'Dentist Appointment' ||
                name == 'Close' ||
                name == 'Sun, Nov 15, 2026 · 9:45 – 10:30 AM';
          }).map((n) {
            final d = n.getSemanticsData();
            return d.label.isEmpty ? d.tooltip : d.label;
          }).toList();
      final title = ordered.lastIndexOf('Dentist Appointment');
      expect(ordered.indexOf('Close'), greaterThan(title));
      expect(
        ordered.indexOf('Sun, Nov 15, 2026 · 9:45 – 10:30 AM'),
        greaterThan(ordered.indexOf('Close')),
      );

      // Scroll the body to the bottom so Edit and Delete are in view.
      await tester.ensureVisible(_button('Delete'));
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        _inDetail(find.byType(Scrollable)).first,
      );
      expect(
        scrollable.position.pixels,
        greaterThan(0),
        reason: 'the body must scroll at 2.0 for this test to mean anything',
      );

      // Close is still on screen and inside the sheet's visible area.
      final screen = Offset.zero & tester.view.physicalSize;
      final closeRect = tester.getRect(_close);
      final viewport = tester.getRect(_inDetail(find.byType(Scrollable)).first);
      expect(screen.contains(closeRect.center), isTrue);
      expect(
        closeRect.bottom,
        lessThanOrEqualTo(viewport.top),
        reason: 'Close sits in the pinned header above the scrolling body',
      );
      expect(
        tester.getRect(_t('Dentist Appointment')).bottom,
        lessThanOrEqualTo(viewport.top),
      );

      await tester.tap(_close);
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsNothing);
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-7: travel card and leave-by', () {
    final start = DateTime(2026, 11, 15, 9, 45);
    final now = DateTime(2026, 11, 15, 9, 0);

    test('V-EV-7: leaveByFor is null without an ETA, whatever the times', () {
      expect(leaveByFor(startsAt: start, etaMinutes: null, now: now), isNull);
      expect(
        leaveByFor(startsAt: now, etaMinutes: null, now: start),
        isNull,
        reason: 'even for an event in the past',
      );
    });

    test('V-EV-7: leaveByFor is the start minus the ETA while that is after '
        'now', () {
      expect(
        leaveByFor(startsAt: start, etaMinutes: 18, now: now),
        LeaveByAt(DateTime(2026, 11, 15, 9, 27)),
      );
    });

    test('V-EV-7: leaveByFor is LeaveNow when the leave-by is not after now '
        '(equal or earlier)', () {
      expect(
        leaveByFor(startsAt: start, etaMinutes: 45, now: now),
        const LeaveNow(),
        reason: 'exactly now is not after now',
      );
      expect(
        leaveByFor(startsAt: start, etaMinutes: 90, now: now),
        const LeaveNow(),
      );
    });

    _widgets('V-EV-7: the card shows the effective mode icon, "<n> min" and '
        '"Leave by <time>" (start minus ETA)', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      expect(_inDetail(find.byIcon(AppIcons.car.regular)), findsOneWidget);
      expect(_t('18 min'), findsOneWidget);
      expect(_t('Leave by 9:27 AM'), findsOneWidget);
    });

    _widgets('V-EV-7: the leave-by follows the 24-hour setting', (
      tester,
    ) async {
      final h = _harness(configure: (s) => s.setUse24HourTime(true));
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      expect(_t('Leave by 09:27'), findsOneWidget);
      expect(_t('Leave by 9:27 AM'), findsNothing);
    });

    _widgets('V-EV-7: the card follows the mode override (icon, minutes and '
        'leave-by)', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      await _tapText(tester, 'Walk');

      expect(_inDetail(find.byIcon(AppIcons.walk.regular)), findsOneWidget);
      expect(_t('38 min'), findsOneWidget);
      // 09:45 - 38 min = 09:07, still after now (09:00).
      expect(_t('Leave by 9:07 AM'), findsOneWidget);
    });

    _widgets('V-EV-7: without an ETA the card shows only the mode, no minutes '
        'and no leave-by', (tester) async {
      final h = _harness(eta: const NoEtaEstimator());
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      expect(_tc(' min'), findsNothing);
      expect(_tc('Leave'), findsNothing);
      expect(_inDetail(find.byIcon(AppIcons.car.regular)), findsOneWidget);
    });

    _widgets('V-EV-7: a leave-by that is not after now reads "Leave now"', (
      tester,
    ) async {
      final h = _harness(events: [_lateEvent]);
      await _pump(tester, h);
      await _openDetail(tester, 'Late Event');

      expect(_t('18 min'), findsOneWidget);
      expect(_t('Leave now'), findsOneWidget);
      expect(_tc('Leave by'), findsNothing);
    });

    _widgets('V-EV-7: an all-day event with a location and an ETA shows the '
        'minutes but no "Leave by" or "Leave now"', (tester) async {
      CalendarEvent allDay(String id, String title, int day) => fixtureEvent(
        id: id,
        title: title,
        location: '1 Town Hall Sq',
        startsAt: fixtureDay(day),
        endsAt: fixtureDay(day + 1),
        isAllDay: true,
      );
      final h = _harness(
        events: [
          allDay('all-day-today', 'Fair Today', 0),
          allDay('all-day-tomorrow', 'Fair Tomorrow', 1),
        ],
      );
      await _pump(tester, h);

      for (final title in const ['Fair Today', 'Fair Tomorrow']) {
        await _openDetail(tester, title);
        expect(_t('18 min'), findsOneWidget, reason: title);
        expect(_tc('Leave by'), findsNothing, reason: title);
        expect(_t('Leave now'), findsNothing, reason: title);
        await _tapClose(tester);
      }
    });

    _widgets('V-EV-7: group events show the card like any event', (
      tester,
    ) async {
      final h = _harness(events: [groupLocatedEvent]);
      await _pump(tester, h);
      await _openDetail(tester, 'Group Located');

      expect(_t('18 min'), findsOneWidget);
      expect(_tc('Leave'), findsOneWidget);
      expect(_inDetail(find.byIcon(AppIcons.car.regular)), findsOneWidget);
    });

    _widgets('R23: the detail shows the location only when there is one, and '
        'the ETA of the effective mode', (tester) async {
      final h = _harness(events: [_dentist, noLocationEvent]);
      await _pump(tester, h);

      await _openDetail(tester, 'Dentist Appointment');
      expect(_t('123 Main St, Suite 400'), findsOneWidget);
      expect(_inDetail(find.byIcon(AppIcons.pin.regular)), findsOneWidget);
      expect(_t('18 min'), findsOneWidget);
      await _tapText(tester, 'Walk');
      expect(_t('38 min'), findsOneWidget);
      await _tapClose(tester);

      await _openDetail(tester, 'No Location Event');
      expect(_inDetail(find.byIcon(AppIcons.pin.regular)), findsNothing);
      expect(_tc(' min'), findsNothing);
      expect(_tc('Leave'), findsNothing);
    });

    _widgets('R13: the detail shows the start date plus the time range, '
        '"All day" for an all-day event, and only the start date of a '
        'multi-day event', (tester) async {
      final h = _harness(
        events: [_dentist, multiDayTimedEvent, writableAllDayEvent],
      );
      await _pump(tester, h);

      await _openDetail(tester, 'Dentist Appointment');
      expect(_t('Sun, Nov 15, 2026 · 9:45 – 10:30 AM'), findsOneWidget);
      await _tapClose(tester);

      await _openDetail(tester, 'Trip');
      expect(_t('Mon, Nov 16, 2026 · 10:00 – 11:00 AM'), findsOneWidget);
      await _tapClose(tester);

      await _openDetail(tester, 'Writable All Day');
      expect(_t('Mon, Nov 23, 2026 · All day'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-8: mode override', () {
    test('R18: the effective mode is the override, else the default '
        'setting', () {
      final h = _harness(
        events: [
          locatedEvent,
          locatedEvent.copyWith(
            id: 'cycling',
            travelModeOverride: TravelMode.cycling,
          ),
        ],
      );
      expect(
        h.events.effectiveTravelMode(_byId(h, 'located')),
        TravelMode.driving,
      );
      h.settings.setDefaultTravelMode(TravelMode.walking);
      expect(
        h.events.effectiveTravelMode(_byId(h, 'located')),
        TravelMode.walking,
      );
      expect(
        h.events.effectiveTravelMode(_byId(h, 'cycling')),
        TravelMode.cycling,
      );
    });

    for (final size in [_wide, const Size(390, 844)]) {
      _widgets('V-EV-8: the segments are in the order Drive, Transit, Walk, '
          'Bike (${size.width.toInt()} dp wide)', (tester) async {
        final h = _harness();
        await _pump(tester, h, size: size);
        await _openDetail(tester, 'Dentist Appointment');

        expect(_readingOrder(tester, ['Bike', 'Walk', 'Transit', 'Drive']), [
          'Drive',
          'Transit',
          'Walk',
          'Bike',
        ]);
      });
    }

    _a11y('V-EV-8: the selected segment is the effective default when there '
        'is no override, then the override', (tester) async {
      final h = _harness(
        configure: (s) => s.setDefaultTravelMode(TravelMode.transit),
      );
      await _pump(tester, h, size: _wide);
      await _openDetail(tester, 'Dentist Appointment');

      bool selected(String label) =>
          _data(tester, _t(label)).flagsCollection.isSelected.name == 'isTrue';

      expect(selected('Transit'), isTrue);
      expect(selected('Drive'), isFalse);
      expect(selected('Walk'), isFalse);

      await _tapText(tester, 'Bike');
      expect(selected('Bike'), isTrue);
      expect(selected('Transit'), isFalse);
    });

    _widgets('V-EV-8/R24: tapping a segment sets the override, even when it '
        'equals the default; Reset to default shows only with an override and '
        'clears it', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');
      expect(_t('Reset to default'), findsNothing);
      expect(_byId(h, 'dentist').travelModeOverride, isNull);

      await _tapText(tester, 'Walk');
      expect(_byId(h, 'dentist').travelModeOverride, TravelMode.walking);
      expect(_t('Reset to default'), findsOneWidget);

      // Choosing the default (Drive) explicitly still creates an override.
      await _tapText(tester, 'Drive');
      expect(_byId(h, 'dentist').travelModeOverride, TravelMode.driving);
      expect(_t('Reset to default'), findsOneWidget);

      await _tapText(tester, 'Reset to default');
      expect(_byId(h, 'dentist').travelModeOverride, isNull);
      expect(_t('Reset to default'), findsNothing);
    });

    _widgets('V-EV-8: the caption names the default mode and keeps naming it '
        'while an override is set', (tester) async {
      final h = _harness(
        configure: (s) => s.setDefaultTravelMode(TravelMode.walking),
      );
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');
      const caption = 'Default is Walk. Pick another mode to override it here.';
      expect(_t(caption), findsOneWidget);

      await _tapText(tester, 'Bike');
      expect(_t(caption), findsOneWidget);
      expect(
        _t('Default is Bike. Pick another mode to override it here.'),
        findsNothing,
      );
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-9: Directions', () {
    for (final walk in [false, true]) {
      _widgets(
        'V-EV-9/R25: Directions hands the trimmed address and the effective '
        'mode (${walk ? 'walking override' : 'driving default'}) to Maps and '
        'changes nothing',
        (tester) async {
          final h = _harness(
            events: [_dentist.copyWith(location: ' 123 Main St, Suite 400 ')],
          );
          await _pump(tester, h);
          await _openDetail(tester, 'Dentist Appointment');
          if (walk) await _tapText(tester, 'Walk');
          final before = h.events.events;

          await _directionsThenOpen(tester);

          expect(h.maps.calls, hasLength(1));
          expect(h.maps.calls.single.address, '123 Main St, Suite 400');
          expect(
            h.maps.calls.single.mode,
            walk ? TravelMode.walking : TravelMode.driving,
          );
          expect(h.events.events, before);
        },
      );
    }

    _widgets('V-DIR-8: a Maps launch that fails from Events shows the error '
        'toast, not a SnackBar', (tester) async {
      final h = _harness(maps: FakeMapsLauncher(result: false));
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      await _directionsThenOpen(tester);

      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(AppToast), findsOneWidget);
      expect(_toasts(h).current?.text, _l10n.mapsOpenFailed);
    });

    _widgets('V-EV-9/R23: Directions is shown but disabled when the location '
        'is missing or blank, and does nothing', (tester) async {
      final h = _harness(events: [noLocationEvent, blankLocationEvent]);
      await _pump(tester, h);

      for (final title in ['No Location Event', 'Blank Location']) {
        await _openDetail(tester, title);
        expect(_button('Directions'), findsOneWidget, reason: title);
        expect(_enabled(tester, 'Directions'), isFalse, reason: title);
        await tester.tap(_button('Directions'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(h.maps.calls, isEmpty, reason: title);
        await _tapClose(tester);
      }
    });

    _widgets('V-EV-9: Directions is enabled for a read-only event that has a '
        'location', (tester) async {
      final h = _harness(
        events: [_holiday],
        configure: (s) =>
            s.toggleExtraCalendar('google_holidays', enabled: true),
      );
      await _pump(tester, h);
      await _openDetail(tester, 'US Holiday');

      expect(_enabled(tester, 'Directions'), isTrue);
      await _tapButton(tester, 'Directions');
      expect(find.text(_l10n.directionsSheetTitle), findsOneWidget);
      await tester.tap(_openButton());
      await tester.pumpAndSettle();
      expect(h.maps.calls.single.address, '1 Subscribed Way');
    });

    _widgets('V-EV-9: Directions opens the Starting directions sheet above the '
        'detail sheet, and its Cancel returns to the detail', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      await _tapButton(tester, 'Directions');

      expect(find.text(_l10n.directionsSheetTitle), findsOneWidget);
      expect(_t('Dentist Appointment'), findsOneWidget);
      expect(_button('Delete'), findsOneWidget);

      await _tapButton(tester, _l10n.commonCancel);

      expect(find.text(_l10n.directionsSheetTitle), findsNothing);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(h.maps.calls, isEmpty);
    });
  });

  // ---------------------------------------------------------------------
  group('V-EV-10: read-only events', () {
    Future<HomeHarness> openHoliday(WidgetTester tester) async {
      final h = _harness(
        events: [_holiday],
        configure: (s) =>
            s.toggleExtraCalendar('google_holidays', enabled: true),
      );
      await _pump(tester, h);
      await _openDetail(tester, 'US Holiday');
      return h;
    }

    _widgets('V-EV-10/R37: Edit and Delete are shown disabled, not hidden, '
        'with the note "Read-only calendar"', (tester) async {
      await openHoliday(tester);

      expect(_button('Edit'), findsOneWidget);
      expect(_button('Delete'), findsOneWidget);
      expect(_enabled(tester, 'Edit'), isFalse);
      expect(_enabled(tester, 'Delete'), isFalse);
      expect(_t('Read-only calendar'), findsOneWidget);
    });

    _widgets('V-EV-10: tapping the disabled Edit and Delete opens nothing', (
      tester,
    ) async {
      final h = await openHoliday(tester);

      await tester.ensureVisible(_button('Edit'));
      await tester.tap(_button('Edit'), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(_button('Delete'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(EventEditorSheet), findsNothing);
      expect(find.byType(SheetWithActions), findsNothing);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(h.events.events, hasLength(1));
    });

    _widgets('V-EV-10: the mode override still works on a read-only event', (
      tester,
    ) async {
      final h = await openHoliday(tester);

      await _tapText(tester, 'Transit');

      expect(_byId(h, 'holiday').travelModeOverride, TravelMode.transit);
      expect(_t('24 min'), findsOneWidget);
      expect(_t('Reset to default'), findsOneWidget);
    });

    _widgets('R37: a writable event shows no read-only note and its Edit and '
        'Delete are enabled', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      expect(_enabled(tester, 'Edit'), isTrue);
      expect(_enabled(tester, 'Delete'), isTrue);
      expect(_t('Read-only calendar'), findsNothing);
    });

    test('R38: deleteEvent refuses an unknown id (notFound) and a read-only '
        'event (forbidden), and removes a writable one', () async {
      final h = _harness(events: [locatedEvent, readOnlyLocatedEvent]);
      await h.ready();

      final unknown = await h.events.deleteEvent('nope');
      expect((unknown as Err<void, AppFailure>).error, isA<NotFoundFailure>());
      final readOnly = await h.events.deleteEvent('read-only-located');
      expect(
        (readOnly as Err<void, AppFailure>).error,
        isA<ForbiddenFailure>(),
      );
      expect(h.events.events, hasLength(2));

      expect(
        await h.events.deleteEvent('located'),
        isA<Ok<void, AppFailure>>(),
      );
      expect(h.events.events.map((e) => e.id), ['read-only-located']);
    });
  });

  // ---------------------------------------------------------------------
  group('R38: delete from the detail', () {
    _widgets('R38: Delete asks first with a sheet that names the event; '
        'Keep (Cancel) leaves the event and the detail alone', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      await _tapButton(tester, 'Delete');

      expect(find.text('Delete event?'), findsOneWidget);
      expect(
        find.text('This removes "Dentist Appointment" from your calendar.'),
        findsOneWidget,
      );
      // Nothing is deleted while the question is open.
      expect(h.events.events, hasLength(1));
      expect(h.events.pendingDeleteId, isNull);

      await tester.tap(_button('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Delete event?'), findsNothing);
      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(h.events.events, hasLength(1));
      expect(h.events.pendingDeleteId, isNull);
      expect(_toasts(h).current, isNull);
    });

    _widgets('R38: confirming closes the sheet, removes the event at once and '
        'shows the "Event deleted" toast with Undo', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      await _tapButton(tester, 'Delete');
      await tester.tap(_button('Delete event'));
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailSheet), findsNothing);
      expect(find.text('Dentist Appointment'), findsNothing);
      expect(h.events.events, isEmpty);
      expect(_toasts(h).current?.text, 'Event deleted');
      expect(_toasts(h).current?.actionLabel, 'Undo');
      expect(find.text('Event deleted'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------
  group('A11Y-EV-5: detail semantics', () {
    _a11y('A11Y-EV-5: the sheet names its route with the event title, Close '
        'is a 48 x 48 button and the info rows read as text', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      final routeNames = semanticsNodesWhere(
        tester,
        (_, d) =>
            d.flagsCollection.namesRoute &&
            d.flagsCollection.scopesRoute &&
            d.label == 'Dentist Appointment',
      );
      expect(routeNames, hasLength(1));

      final close = _data(tester, _inDetail(find.byType(IconButton)));
      // The tooltip is the accessible name of an IconButton.
      expect(close.label.isEmpty ? close.tooltip : close.label, 'Close');
      expect(close.flagsCollection.isButton, isTrue);
      final rect = tester.getRect(_close);
      expect(rect.width, greaterThanOrEqualTo(48));
      expect(rect.height, greaterThanOrEqualTo(48));

      // Info rows are text; their icons and the calendar dot are excluded.
      for (final text in [
        'Sun, Nov 15, 2026 · 9:45 – 10:30 AM',
        '123 Main St, Suite 400',
        'Personal',
      ]) {
        expect(semanticsNodesLabelled(tester, text), isNotEmpty, reason: text);
      }
      expect(
        semanticsNodesWhere(tester, (_, d) => d.flagsCollection.isImage),
        isEmpty,
      );
    });

    _a11y('A11Y-EV-5: the travel card is one node: "18 minutes by car, leave '
        'by 9:27 AM"', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');

      final nodes = semanticsNodesLabelled(tester, 'minutes by car');
      expect(nodes, hasLength(1));
      expect(
        nodes.single.getSemanticsData().label,
        '18 minutes by car, leave by 9:27 AM',
      );
      // The visible words are inside that node, not separate ones.
      expect(semanticsNodesLabelled(tester, 'Leave by'), isEmpty);
      expect(
        semanticsNodesWhere(tester, (_, d) => d.label == '18 min'),
        isEmpty,
      );
    });

    _a11y('A11Y-EV-5: the card speaks "leave now" and, without an ETA, only '
        'the mode', (tester) async {
      final late = _harness(events: [_lateEvent]);
      await _pump(tester, late);
      await _openDetail(tester, 'Late Event');
      expect(
        semanticsNodesLabelled(
          tester,
          'minutes by car',
        ).single.getSemanticsData().label,
        '18 minutes by car, leave now',
      );
      await _tapClose(tester);

      final none = _harness(eta: const NoEtaEstimator());
      await _pump(tester, none);
      await _openDetail(tester, 'Dentist Appointment');
      expect(semanticsNodesLabelled(tester, 'minutes'), isEmpty);
      expect(
        semanticsNodesWhere(tester, (_, d) => d.label == 'Drive'),
        isNotEmpty,
        reason: 'the mode is the card (and the Drive segment)',
      );
    });

    _a11y('A11Y-EV-5: the mode segmented is a radio group "Travel mode for '
        'this event" with Drive, Transit, Walk and Bike; Reset to default is '
        'a button; the caption stays text', (tester) async {
      final h = _harness();
      await _pump(tester, h, size: _wide);
      await _openDetail(tester, 'Dentist Appointment');

      final groups = semanticsNodesWhere(
        tester,
        (_, d) => d.role == SemanticsRole.radioGroup,
      );
      expect(groups, hasLength(1));
      expect(
        groups.single.getSemanticsData().label,
        'Travel mode for this event',
      );
      for (final mode in ['Drive', 'Transit', 'Walk', 'Bike']) {
        final data = _data(tester, _t(mode));
        expect(data.flagsCollection.isButton, isTrue, reason: mode);
        expect(
          data.flagsCollection.isInMutuallyExclusiveGroup,
          isTrue,
          reason: mode,
        );
      }

      await _tapText(tester, 'Walk');
      await tester.ensureVisible(_t('Reset to default'));
      final reset = _data(tester, _t('Reset to default'));
      expect(reset.flagsCollection.isButton, isTrue);
      expect(
        semanticsNodesLabelled(
          tester,
          'Default is Drive. Pick another mode to override it here.',
        ),
        isNotEmpty,
      );
      expect(
        _data(
          tester,
          _t('Default is Drive. Pick another mode to override it here.'),
        ).flagsCollection.isButton,
        isFalse,
      );
    });

    _a11y('A11Y-EV-5: the detail meets the tap target, label and contrast '
        'guidelines', (tester) async {
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');
      await _checkGuidelines(tester);
    });

    _a11y('A11Y-EV-5: at text scale 2.0 the sheet scrolls, nothing overflows '
        'and every action stays reachable', (tester) async {
      final h = _harness();
      await _pump(tester, h, textScale: 2.0);
      await _openDetail(tester, 'Dentist Appointment');
      // Checked before scrolling: a target the pinned header half-covers
      // reports its clipped sliver to the tap-target guideline.
      await _checkGuidelines(tester);

      for (final label in ['Directions', 'Edit', 'Delete']) {
        await tester.ensureVisible(_button(label));
        await tester.pumpAndSettle();
        final rect = tester.getRect(_button(label));
        expect(rect.top, greaterThanOrEqualTo(0), reason: label);
        expect(rect.bottom, lessThanOrEqualTo(844), reason: label);
      }
      // Under large text the mode control may become a radio list.
      for (final mode in ['Drive', 'Transit', 'Walk', 'Bike']) {
        expect(_t(mode), findsOneWidget, reason: mode);
      }
      expect(tester.takeException(), isNull);
    });
  });

  // ---------------------------------------------------------------------
  group('A11Y-EV-6: disabled reasons', () {
    _a11y('A11Y-EV-6: Edit and Delete on a read-only event are disabled with '
        'the hint "Read-only calendar"', (tester) async {
      final h = _harness(
        events: [_holiday],
        configure: (s) =>
            s.toggleExtraCalendar('google_holidays', enabled: true),
      );
      await _pump(tester, h);
      await _openDetail(tester, 'US Holiday');

      for (final label in ['Edit', 'Delete']) {
        final data = _data(tester, _button(label));
        expect(data.flagsCollection.isEnabled.name, 'isFalse', reason: label);
        expect(data.hint, 'Read-only calendar', reason: label);
      }
      // A writable event has no such hint.
      await _tapClose(tester);
    });

    _a11y('A11Y-EV-6: Directions without a location is disabled with the '
        'hint "Add a location to get directions"', (tester) async {
      final h = _harness(events: [noLocationEvent]);
      await _pump(tester, h);
      await _openDetail(tester, 'No Location Event');

      final data = _data(tester, _button('Directions'));
      expect(data.flagsCollection.isEnabled.name, 'isFalse');
      expect(data.hint, 'Add a location to get directions');
      // Edit and Delete of a writable event carry no hint.
      expect(_data(tester, _button('Edit')).hint, isEmpty);
      expect(_data(tester, _button('Delete')).hint, isEmpty);
    });
  });

  // ---------------------------------------------------------------------
  group('A11Y-EV-13: removed while open', () {
    _a11y('A11Y-EV-13: an event deleted from under an open detail closes it '
        'and announces "This event was removed" politely, once', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');
      log.clear();

      await h.calendar.repository.deleteEvent(_dentist);
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailSheet), findsNothing);
      final removed = log.entries
          .where((e) => e.message == 'This event was removed')
          .toList();
      expect(removed, hasLength(1));
      expect(removed.single.assertive, isFalse);
    });

    _a11y('A11Y-EV-13/V-EV-6: an event removed while the editor is open '
        'above the detail closes only the detail; the editor keeps its text '
        'and the announcement is made once', (tester) async {
      final log = AnnouncementLog(tester);
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');
      await _tapButton(tester, 'Edit');
      expect(find.byType(EventEditorSheet), findsOneWidget);
      final titleField = find.descendant(
        of: find.byType(EventEditorSheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(titleField.first, 'Dentist moved');
      await tester.pump();
      log.clear();

      await h.calendar.repository.deleteEvent(_dentist);
      await tester.pumpAndSettle();

      // The editor stays open with the user's edits.
      expect(find.byType(EventEditorSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(EventEditorSheet),
          matching: find.text('Dentist moved'),
        ),
        findsOneWidget,
      );
      // The detail's route is gone: no leftover sheet and only the editor's
      // scrim remains.
      expect(find.byType(EventDetailSheet, skipOffstage: false), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is ModalBarrier && w.dismissible,
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      final removed = log.entries
          .where((e) => e.message == 'This event was removed')
          .toList();
      expect(removed, hasLength(1));
      expect(removed.single.assertive, isFalse);

      // Closing the editor returns to the list with no route left behind.
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.byType(EventEditorSheet), findsNothing);
      expect(navigator.canPop(), isFalse);
    });

    _a11y('A11Y-EV-13: our own delete does not announce "This event was '
        'removed"; only the toast announcement is made', (tester) async {
      final log = AnnouncementLog(tester);
      final h = _harness();
      await _pump(tester, h);
      await _openDetail(tester, 'Dentist Appointment');
      log.clear();

      await _tapButton(tester, 'Delete');
      await tester.tap(_button('Delete event'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(EventDetailSheet), findsNothing);
      final messages = log.entries.map((e) => e.message).toList();
      expect(messages, isNot(contains('This event was removed')));
      expect(messages, contains('Event deleted. Undo is available.'));
    });
  });
}
