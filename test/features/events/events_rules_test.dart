// Rule tests for the Events feature (docs/design/events/spec.md, section 2).
//
// These pin the CURRENT behavior of the legacy implementation (M2 step 2).
// Rules whose spec says "CURRENT CODE DIFFERS" are tested for the decided
// target behavior and skipped; today's behavior is pinned separately in the
// "current behavior (legacy)" group so the refactor shows when it changes.
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/sample_events.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_row_card.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

import '../../fixtures/events_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';

final _l10nEn = lookupAppLocalizations(const Locale('en'));

/// Clock whose time a test can move (app resume, midnight).
class _MutableClock implements Clock {
  _MutableClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

/// Estimator with distinct values per mode so a test can tell its answer from
/// the fixed table (driving 7, walking 9, transit 11, cycling 13), recording
/// every call.
class _StubEtaEstimator implements EtaEstimator {
  final List<({String destination, TravelMode mode})> calls = [];

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) {
    calls.add((destination: destination, mode: mode));
    return SynchronousFuture<int?>(switch (mode) {
      TravelMode.driving => 7,
      TravelMode.walking => 9,
      TravelMode.transit => 11,
      TravelMode.cycling => 13,
    });
  }
}

/// Estimator that never has an answer (the production "no estimate" shape).
class _NullEtaEstimator implements EtaEstimator {
  const _NullEtaEstimator();

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) => SynchronousFuture<int?>(null);
}

class _Harness {
  /// [eta] overrides the estimator. By default the harness uses the fixed
  /// table explicitly (as the demo flavor and tests do, D9); [useDefaultEta]
  /// leaves `etaEstimatorProvider` un-overridden, i.e. the non-demo default.
  _Harness({
    List<CalendarEvent>? initial,
    DateTime? now,
    Clock? clock,
    EtaEstimator? eta,
    bool useDefaultEta = false,
    FakeMapsLauncher? maps,
    FakeAddressSearch? search,
  }) : maps = maps ?? FakeMapsLauncher(),
       search = search ?? FakeAddressSearch() {
    final clock0 = clock ?? FixedClock(now ?? eventsFixtureNow);
    container = ProviderContainer(
      overrides: [
        // The four legacy sample places and a deterministic address search.
        ...fxPlacesOverrides(search: search),
        ...fxSettingsOverrides(
          settings: fxDemoSettings(),
          permissions: permissions,
        ),
        mapsLauncherProvider.overrideWithValue(this.maps),
        clockProvider.overrideWithValue(clock0),
        if (!useDefaultEta)
          etaEstimatorProvider.overrideWithValue(
            eta ?? const FixedEtaEstimator(),
          ),
        // Calendar events come from the sync repository, group events from
        // the local list. No initial list: the storyboard sample events.
        ...(calendar = fxCalendar(
          events: initial ?? buildSampleEvents(clock0.now()),
        )).overrides,
      ],
    );
    // Keeps the events state alive for the test, as AppShell does.
    container.listen(eventsProvider, (_, _) {});
    addTearDown(container.dispose);
  }

  final FakeMapsLauncher maps;
  final FakeAddressSearch search;
  final FakePermissionService permissions = FakePermissionService();
  late final ProviderContainer container;
  late final FxCalendar calendar;

  SettingsNotifier get settings =>
      container.read(settingsNotifierProvider.notifier);

  /// Lets the calendar catalog and the permission statuses load.
  Future<void> ready() => fxSettleSettings(container);

  Events get events => container.read(eventsProvider.notifier);

  /// Calls [onChange] on every events notification (the old
  /// controller's `addListener`).
  void listen(void Function() onChange) {
    container.listen(eventsProvider, (_, _) => onChange());
  }
}

/// The sample dentist visit on the Apple primary calendar.
final CalendarEvent _appleDentist = fixtureEvent(
  id: 'apple-dentist',
  title: 'Dentist Appointment',
  startsAt: fixtureDay(0, 9, 45),
  endsAt: fixtureDay(0, 10, 30),
  calendarId: 'apple_personal',
  calendarName: 'Personal',
);

final AppPalette _palette = AppTheme.light.extension<AppPalette>()!;

/// [wide] widens the surface: the editor's date picker header Row overflows
/// 390 logical px under the test font (Ahem is far wider than the real font),
/// which pushes its Done button off screen. A test-environment artifact.
Future<void> _pumpPage(
  WidgetTester tester,
  _Harness h, {
  bool wide = false,
}) async {
  tester.view.physicalSize = wide
      ? const Size(2400, 2532)
      : const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // The shell mounts NowRefresher (R28); mount it here as well.
        home: const NowRefresher(child: EventsPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _tapIcon(WidgetTester tester, IconData icon) async {
  await tester.tap(find.byIcon(icon));
  await tester.pumpAndSettle();
}

Finder _inEditor(Finder f) =>
    find.descendant(of: find.byType(EventEditorSheet), matching: f);

Finder _inDetail(Finder f) =>
    find.descendant(of: find.byType(EventDetailSheet), matching: f);

Future<void> _openEditorFor(WidgetTester tester, String rowTitle) async {
  await _tapText(tester, rowTitle);
  await _tapText(tester, 'Edit');
}

Future<void> _createViaUi(
  WidgetTester tester, {
  required String title,
  String? location,
  String? destination,
  String? mode,
}) async {
  await _tapIcon(tester, AppIcons.add.regular);
  await tester.enterText(find.byType(TextField).first, title);
  if (location != null) {
    await tester.enterText(find.byType(TextField).at(1), location);
  }
  await tester.pumpAndSettle();
  if (destination != null) {
    await _tapText(tester, 'Destination');
    await _tapText(tester, destination);
  }
  if (mode != null) {
    await _tapText(tester, mode);
  }
  await _tapText(tester, 'Save');
}

Color _chipBorderColor(WidgetTester tester, String label) {
  final container = tester.widget<Container>(
    find.ancestor(of: find.text(label), matching: find.byType(Container)).first,
  );
  final deco = container.decoration! as BoxDecoration;
  return (deco.border! as Border).top.color;
}

List<String> _ids(Events c) =>
    c.groupedEvents.expand((g) => g.events).map((e) => e.id).toList();

CalendarEvent _byId(Events c, String id) =>
    c.events.firstWhere((e) => e.id == id);

Future<void> _pumpRow(
  WidgetTester tester,
  CalendarEvent event, {
  TravelMode mode = TravelMode.driving,
  int? etaMinutes,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: EventRowCard(
          event: event,
          effectiveMode: mode,
          timeRangeText: '10:00 – 11:00 AM',
          etaMinutes: etaMinutes,
          onTap: () {},
        ),
      ),
    ),
  );
}

void main() {
  group('Window, grouping, sorting', () {
    test(
      'R1: lists events starting in [today 00:00, today+30 23:59:59.999]',
      () {
        final h = _Harness(
          initial: [
            todayMidnightEvent,
            finishedEarlierTodayEvent,
            windowEndEvent,
            afterWindowEvent,
          ],
        );
        expect(_ids(h.events), [
          'today-midnight',
          'finished-earlier-today',
          'window-end',
        ]);
      },
    );

    test('R2: lists events overlapping the window, spanning events started before today', () {
      final h = _Harness(
        initial: [
          multiDayStartedYesterdayEvent,
          beforeWindowEvent,
          overnightEvent,
        ],
      );
      final ids = _ids(h.events);
      expect(ids, contains('multi-day-started-yesterday'));
      expect(ids, contains('before-window'));
      expect(ids.where((i) => i == 'overnight'), hasLength(1));
    });

    test('R3: sorts by start, then all-day first, then end', () {
      final early = fixtureEvent(
        id: 'early',
        startsAt: fixtureDay(2, 23, 0),
        endsAt: fixtureDay(2, 23, 30),
      );
      final h = _Harness(
        initial: [
          timedSameStartEvent,
          sameStartLongEvent,
          allDaySameStartEvent,
          sameStartShortEvent,
          early,
        ],
      );
      expect(_ids(h.events), [
        'early',
        'all-day-same-start',
        'timed-same-start',
        'same-start-short',
        'same-start-long',
      ]);
    });

    test('R3: within a day all-day events sort first, ahead of a timed event that started the day before', () {
      final h = _Harness(
        initial: [
          inProgressStartedYesterdayEvent,
          fixtureEvent(
            id: 'all-day-today',
            startsAt: fixtureDay(0),
            endsAt: fixtureDay(1),
            isAllDay: true,
          ),
          fixtureEvent(
            id: 'timed-today',
            startsAt: fixtureDay(0, 9, 30),
            endsAt: fixtureDay(0, 10, 0),
          ),
        ],
      );
      final today = h.events.groupedEvents.first;
      expect(today.dateKey, '2026-11-15');
      expect(today.events.map((e) => e.id), [
        'all-day-today',
        'in-progress-yesterday',
        'timed-today',
      ]);
    });

    test('R4: groups by local date, repeating all-day and multi-day events on every spanned day', () {
      final h = _Harness(initial: [multiDayFutureAllDayEvent, overnightEvent]);
      final keys = {
        for (final g in h.events.groupedEvents)
          g.dateKey: g.events.map((e) => e.id).toList(),
      };
      expect(keys['2026-11-16'], contains('multi-day-future'));
      expect(keys['2026-11-17'], contains('multi-day-future'));
      expect(keys['2026-11-18'], contains('multi-day-future'));
      // Timed event crossing midnight is listed once, on its start day.
      expect(keys['2026-11-15'], ['overnight']);
      expect(keys['2026-11-16'], isNot(contains('overnight')));
    });

    test('R4: a timed event crossing one midnight is listed once, under its start day', () {
      final h = _Harness(initial: [oneMidnightTimedEvent, overnightEvent]);
      final days = {
        for (final g in h.events.groupedEvents)
          g.dateKey: g.events.map((e) => e.id).toList(),
      };
      expect(days['2026-11-16'], ['one-midnight']);
      expect(
        days.values.expand((v) => v).where((i) => i == 'one-midnight'),
        hasLength(1),
      );
      expect(days['2026-11-17'], isNull);
    });

    test('R4: a timed event crossing two midnights is listed on every day it covers', () {
      final h = _Harness(initial: [multiDayTimedEvent]);
      final keys = h.events.groupedEvents.map((g) => g.dateKey).toList();
      expect(keys, ['2026-11-16', '2026-11-17', '2026-11-18']);
    });

    test(
      'R5: header label is Today/Tomorrow plus EEE, MMM d, else EEE, MMM d',
      () {
        final h = _Harness(
          initial: [
            fixtureEvent(
              id: 'a',
              startsAt: fixtureDay(0, 14, 0),
              endsAt: fixtureDay(0, 15, 0),
            ),
            fixtureEvent(
              id: 'b',
              startsAt: fixtureDay(1, 14, 0),
              endsAt: fixtureDay(1, 15, 0),
            ),
            fixtureEvent(
              id: 'c',
              startsAt: fixtureDay(2, 14, 0),
              endsAt: fixtureDay(2, 15, 0),
            ),
            fixtureEvent(
              id: 'd',
              startsAt: fixtureDay(30, 14, 0),
              endsAt: fixtureDay(30, 15, 0),
            ),
          ],
        );
        expect(h.events.groupedEvents.map((g) => g.headerLabel), [
          'Today · Sun, Nov 15',
          'Tomorrow · Mon, Nov 16',
          'Tue, Nov 17',
          'Tue, Dec 15',
        ]);
      },
    );

    testWidgets(
      'R6: with no events shows the empty state with icon and both messages',
      (tester) async {
        final h = _Harness(initial: const []);
        expect(h.events.groupedEvents, isEmpty);
        await _pumpPage(tester, h);
        expect(find.byIcon(AppIcons.calendar.regular), findsOneWidget);
        expect(find.text('No events scheduled'), findsOneWidget);
        expect(
          find.text(
            'Your upcoming appointments for the next 30 days will appear here.',
          ),
          findsOneWidget,
        );
      },
    );

    test(
      'R7: returns unmodifiable lists and notifies on mutations and settings',
      () async {
        final h = _Harness(initial: [locatedEvent]);
        expect(() => h.events.events.add(locatedEvent), throwsUnsupportedError);
        final groups = h.events.groupedEvents;
        expect(() => groups.add(groups.first), throwsUnsupportedError);
        expect(
          () => groups.first.events.add(locatedEvent),
          throwsUnsupportedError,
        );

        var notifications = 0;
        h.listen(() => notifications++);
        Future<void> expectNotified(Future<Object?> Function() change) async {
          final before = notifications;
          await change();
          expect(notifications, greaterThan(before));
        }

        // Calendar events are written at the provider; the saved event comes
        // back with the provider's id, and the cache stream republishes.
        late CalendarEvent saved;
        await expectNotified(() async {
          final result = await h.events.addEvent(noLocationEvent);
          saved = (result as Ok<CalendarEvent, AppFailure>).value;
          return result;
        });
        await expectNotified(
          () => h.events.updateEvent(saved.copyWith(title: 'x')),
        );
        await expectNotified(
          () => h.events.setTravelModeOverride('located', TravelMode.walking),
        );
        await expectNotified(() => h.events.deleteEvent(saved.id));
        final beforeSettings = notifications;
        h.settings.setUse24HourTime(true);
        expect(notifications, greaterThan(beforeSettings));
      },
    );
  });

  group('Calendar source and selection', () {
    testWidgets('R8: header shows the active source short label as a badge', (
      tester,
    ) async {
      final h = _Harness(initial: const []);
      await _pumpPage(tester, h);
      expect(find.text('Google'), findsOneWidget);
      h.settings.setActiveSource(CalendarSource.apple);
      await tester.pumpAndSettle();
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('Google'), findsNothing);
    });

    test('R9: lists only active source primary/extra calendars plus all group events', () {
      final h = _Harness(
        initial: [
          appleEvent,
          googleHolidaysEvent,
          googlePrimaryEvent,
          groupLocatedEvent,
        ],
      );
      expect(_ids(h.events), ['google-primary-event', 'group-located']);
      h.settings.setActiveSource(CalendarSource.apple);
      expect(_ids(h.events), ['apple-event', 'group-located']);
      h.settings.setActiveSource(CalendarSource.google);
      h.settings.toggleExtraCalendar('google_family', enabled: false);
      h.settings.setPrimaryCalendar('google_family');
      expect(_ids(h.events), ['group-located']);
    });
  });

  group('Time formatting', () {
    test('R10: formatTimeRange returns All day for any all-day event', () {
      final h = _Harness(initial: const []);
      expect(h.events.formatTimeRange(allDayExclusiveEndEvent), 'All day');
      expect(h.events.formatTimeRange(allDaySameStartEvent), 'All day');
      h.settings.setUse24HourTime(true);
      expect(h.events.formatTimeRange(allDaySameStartEvent), 'All day');
    });

    test(
      'R11: 12-hour range shows the meridiem once when shared, else twice',
      () {
        final h = _Harness(initial: const []);
        CalendarEvent at(int sh, int sm, int eh, int em, {int endDay = 0}) =>
            fixtureEvent(
              id: 'x',
              startsAt: fixtureDay(1, sh, sm),
              endsAt: fixtureDay(1 + endDay, eh, em),
            );
        expect(h.events.formatTimeRange(at(9, 0, 9, 45)), '9:00 – 9:45 AM');
        expect(
          h.events.formatTimeRange(at(11, 30, 12, 15)),
          '11:30 AM – 12:15 PM',
        );
        expect(h.events.formatTimeRange(at(0, 0, 0, 30)), '12:00 – 12:30 AM');
        expect(h.events.formatTimeRange(at(12, 0, 13, 0)), '12:00 – 1:00 PM');
        expect(h.events.formatTimeRange(at(14, 5, 15, 5)), '2:05 – 3:05 PM');
        // Overnight: the end date is not indicated.
        expect(h.events.formatTimeRange(overnightEvent), '10:00 PM – 1:00 AM');
      },
    );

    test('R12: 24-hour range is zero-padded HH:mm – HH:mm', () {
      final h = _Harness(initial: const []);
      h.settings.setUse24HourTime(true);
      expect(
        h.events.formatTimeRange(
          fixtureEvent(
            id: 'x',
            startsAt: fixtureDay(1, 9, 5),
            endsAt: fixtureDay(1, 14, 45),
          ),
        ),
        '09:05 – 14:45',
      );
      expect(h.events.formatTimeRange(overnightEvent), '22:00 – 01:00');
    });

    testWidgets(
      'R13: detail sheet shows EEE, MMM d, yyyy of start date plus time range',
      (tester) async {
        final h = _Harness(
          initial: [...storyboardSampleEvents().take(1), multiDayTimedEvent],
        );
        await _pumpPage(tester, h);

        await _tapText(tester, 'Dentist Appointment');
        // Sample dentist is seeded 45 minutes after now (09:00).
        expect(
          find.text('Sun, Nov 15, 2026 · 9:45 – 10:30 AM'),
          findsOneWidget,
        );
        await _tapText(tester, 'Close');

        await _tapText(tester, 'Trip');
        // Multi-day event: only the start date is shown.
        expect(
          find.text('Mon, Nov 16, 2026 · 10:00 – 11:00 AM'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'R14: editor shows MMM d, time per 24-hour setting and picker uses the same',
      (tester) async {
        final h = _Harness(initial: const []);
        await _pumpPage(tester, h, wide: true);

        await _tapIcon(tester, AppIcons.add.regular);
        expect(find.text('Nov 15, 10:00 AM'), findsOneWidget);
        expect(find.text('Nov 15, 10:45 AM'), findsOneWidget);
        await _tapText(tester, 'Starts');
        expect(
          tester
              .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
              .use24hFormat,
          isFalse,
        );
        await _tapText(tester, 'Done');
        await _tapText(tester, 'Cancel');

        h.settings.setUse24HourTime(true);
        await tester.pumpAndSettle();
        await _tapIcon(tester, AppIcons.add.regular);
        expect(find.text('Nov 15, 10:00'), findsOneWidget);
        expect(find.text('Nov 15, 10:45'), findsOneWidget);
        await _tapText(tester, 'Ends');
        expect(
          tester
              .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
              .use24hFormat,
          isTrue,
        );
      },
    );

    testWidgets(
      'R15: row subtitle is time range plus location when non-blank, else time range only, one line',
      (tester) async {
        final h = _Harness(
          initial: [storyboardSampleEvents().first, blankLocationEvent],
        );
        await _pumpPage(tester, h);
        final withLocation = find.text(
          '9:45 – 10:30 AM · 123 Main St, Suite 400',
        );
        expect(withLocation, findsOneWidget);
        final text = tester.widget<Text>(withLocation);
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
        expect(find.text('10:00 – 11:00 AM'), findsOneWidget);
      },
    );
  });

  group('All-day', () {
    test('R16: all-day events use local start date and exclusive end date, one day ends next day', () {
      final h = _Harness(initial: null);
      // US Holidays is on the Holidays calendar, hidden unless chosen (R9).
      h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      final holidays = _byId(h.events, 'sample-us-holidays');
      expect(holidays.isAllDay, isTrue);
      expect(holidays.startsAt, fixtureDay(1));
      expect(holidays.endsAt, fixtureDay(2));
      expect(h.events.formatTimeRange(holidays), 'All day');
    });

    testWidgets(
      'R17: editor for an existing all-day event shows date-only pickers, no toggle, and stays all-day',
      (tester) async {
        final h = _Harness(initial: [writableAllDayEvent]);
        await _pumpPage(tester, h);
        await _openEditorFor(tester, 'Writable All Day');

        expect(_inEditor(find.text('All day')), findsNothing);
        expect(_inEditor(find.byType(Switch)), findsNothing);
        expect(_inEditor(find.byType(CupertinoSwitch)), findsNothing);
        // Start and last day covered (inclusive end label, D3 follow-up).
        expect(find.text('Nov 23'), findsNWidgets(2));
        expect(find.textContaining('12:00 AM'), findsNothing);

        await _tapText(tester, 'Save');
        final saved = _byId(h.events, 'writable-all-day');
        expect(saved.isAllDay, isTrue);
        expect(saved.startsAt, writableAllDayEvent.startsAt);
        expect(saved.endsAt, writableAllDayEvent.endsAt);
      },
    );
    testWidgets(
      'R17: all-day pickers are date-only and moving the start past the end keeps whole days',
      (tester) async {
        final h = _Harness(initial: [writableAllDayEvent]);
        await _pumpPage(tester, h, wide: true);
        await _openEditorFor(tester, 'Writable All Day');

        await _tapText(tester, 'Starts');
        final picker = tester.widget<CupertinoDatePicker>(
          find.byType(CupertinoDatePicker),
        );
        expect(picker.mode, CupertinoDatePickerMode.date);
        picker.onDateTimeChanged(DateTime(2026, 11, 26, 13, 0));
        await tester.pump();
        await _tapText(tester, 'Done');
        // One-day span kept: the last day covered is the new start day
        // (stored end, exclusive, is the day after).
        expect(find.text('Nov 26'), findsNWidgets(2));
        expect(find.text('Nov 27'), findsNothing);

        await _tapText(tester, 'Save');
        final saved = _byId(h.events, 'writable-all-day');
        expect(saved.isAllDay, isTrue);
        expect(saved.startsAt, DateTime(2026, 11, 26));
        expect(saved.endsAt, DateTime(2026, 11, 27));
      },
    );

    testWidgets(
      'R17/R32: picking an all-day start on the stored end moves the end to start + 1 day, never zero days',
      (tester) async {
        final h = _Harness(initial: [writableAllDayEvent]);
        await _pumpPage(tester, h, wide: true);
        await _openEditorFor(tester, 'Writable All Day');

        // Nov 24 is the stored (exclusive) end of the Nov 23 event.
        await _tapText(tester, 'Starts');
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .onDateTimeChanged(DateTime(2026, 11, 24));
        await tester.pump();
        await _tapText(tester, 'Done');
        expect(find.text('Nov 24'), findsNWidgets(2));

        await _tapText(tester, 'Save');
        final saved = _byId(h.events, 'writable-all-day');
        expect(saved.startsAt, DateTime(2026, 11, 24));
        expect(saved.endsAt, DateTime(2026, 11, 25));
      },
    );

    testWidgets(
      'R17/R32: picking an all-day start past the end keeps a multi-day span',
      (tester) async {
        final h = _Harness(
          initial: [
            fixtureEvent(
              id: 'three-day',
              title: 'Three Day',
              startsAt: fixtureDay(8),
              endsAt: fixtureDay(11),
              isAllDay: true,
            ),
          ],
        );
        await _pumpPage(tester, h, wide: true);
        await _openEditorFor(tester, 'Three Day');
        expect(find.text('Nov 23'), findsOneWidget);
        expect(find.text('Nov 25'), findsOneWidget);

        await _tapText(tester, 'Starts');
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .onDateTimeChanged(DateTime(2026, 11, 26));
        await tester.pump();
        await _tapText(tester, 'Done');
        expect(find.text('Nov 26'), findsOneWidget);
        expect(find.text('Nov 28'), findsOneWidget);

        await _tapText(tester, 'Save');
        final saved = _byId(h.events, 'three-day');
        expect(saved.startsAt, DateTime(2026, 11, 26));
        expect(saved.endsAt, DateTime(2026, 11, 29));
      },
    );

    testWidgets(
      'R17: the all-day end picker shows the last day, cannot go before the start, and saves an exclusive end',
      (tester) async {
        final h = _Harness(initial: [writableAllDayEvent]);
        await _pumpPage(tester, h, wide: true);
        await _openEditorFor(tester, 'Writable All Day');

        await _tapText(tester, 'Ends');
        final picker = tester.widget<CupertinoDatePicker>(
          find.byType(CupertinoDatePicker),
        );
        expect(picker.mode, CupertinoDatePickerMode.date);
        expect(picker.initialDateTime, DateTime(2026, 11, 23));
        expect(picker.minimumDate, DateTime(2026, 11, 23));
        picker.onDateTimeChanged(DateTime(2026, 11, 25));
        await tester.pump();
        await _tapText(tester, 'Done');
        expect(find.text('Nov 23'), findsOneWidget);
        expect(find.text('Nov 25'), findsOneWidget);

        await _tapText(tester, 'Save');
        final saved = _byId(h.events, 'writable-all-day');
        expect(saved.startsAt, DateTime(2026, 11, 23));
        expect(saved.endsAt, DateTime(2026, 11, 26));
      },
    );

    testWidgets(
      'R17/R32: an all-day last day before the start moves the start to that day',
      (tester) async {
        final h = _Harness(initial: [writableAllDayEvent]);
        await _pumpPage(tester, h, wide: true);
        await _openEditorFor(tester, 'Writable All Day');

        await _tapText(tester, 'Ends');
        // Bypasses the picker's minimum date, as a defensive check.
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .onDateTimeChanged(DateTime(2026, 11, 21));
        await tester.pump();
        await _tapText(tester, 'Done');
        expect(find.text('Nov 21'), findsNWidgets(2));

        await _tapText(tester, 'Save');
        final saved = _byId(h.events, 'writable-all-day');
        expect(saved.startsAt, DateTime(2026, 11, 21));
        expect(saved.endsAt, DateTime(2026, 11, 22));
      },
    );

    testWidgets(
      'R17/R31: saving an all-day event whose end equals its start ends it the next day',
      (tester) async {
        final h = _Harness(
          initial: [
            fixtureEvent(
              id: 'zero-day',
              title: 'Zero Day',
              startsAt: fixtureDay(8),
              endsAt: fixtureDay(8),
              isAllDay: true,
            ),
          ],
        );
        await _pumpPage(tester, h);
        await _openEditorFor(tester, 'Zero Day');
        // The last day shown is never before the start day.
        expect(find.text('Nov 23'), findsNWidgets(2));
        await _tapText(tester, 'Save');
        final saved = _byId(h.events, 'zero-day');
        expect(saved.startsAt, fixtureDay(8));
        expect(saved.endsAt, fixtureDay(9));
      },
    );

    testWidgets(
      'R17/R31: saving an all-day event whose end is before its start ends it the next day at midnight',
      (tester) async {
        final h = _Harness(
          initial: [
            fixtureEvent(
              id: 'all-day-end-before-start',
              title: 'Backwards All Day',
              startsAt: fixtureDay(8),
              endsAt: fixtureDay(7),
              isAllDay: true,
            ),
          ],
        );
        await _pumpPage(tester, h);
        await _openEditorFor(tester, 'Backwards All Day');
        await _tapText(tester, 'Save');
        final saved = _byId(h.events, 'all-day-end-before-start');
        expect(saved.startsAt, fixtureDay(8));
        expect(saved.endsAt, fixtureDay(9));
      },
    );
  });

  group('Travel mode and ETA', () {
    test('R18: effective mode is the override, else the default setting', () {
      final h = _Harness(
        initial: [
          locatedEvent,
          locatedEvent.copyWith(
            id: 'cycling',
            travelModeOverride: TravelMode.cycling,
          ),
        ],
      );
      expect(
        h.events.effectiveTravelMode(_byId(h.events, 'located')),
        TravelMode.driving,
      );
      h.settings.setDefaultTravelMode(TravelMode.walking);
      expect(
        h.events.effectiveTravelMode(_byId(h.events, 'located')),
        TravelMode.walking,
      );
      expect(
        h.events.effectiveTravelMode(_byId(h.events, 'cycling')),
        TravelMode.cycling,
      );
    });

    test('R19: setTravelModeOverride stores the mode, null clears, unknown id is a no-op, and the derived ETA follows', () async {
      final h = _Harness(
        initial: [
          locatedEvent,
          noLocationEvent,
          blankLocationEvent,
          readOnlyLocatedEvent,
        ],
      );
      var notifications = 0;
      h.listen(() => notifications++);

      final beforeUnknown = notifications;
      await h.events.setTravelModeOverride('nope', TravelMode.walking);
      expect(notifications, beforeUnknown);

      for (final entry in {
        TravelMode.driving: 18,
        TravelMode.walking: 38,
        TravelMode.transit: 24,
        TravelMode.cycling: 22,
      }.entries) {
        final before = notifications;
        await h.events.setTravelModeOverride('located', entry.key);
        expect(notifications, greaterThan(before), reason: entry.key.name);
        final e = _byId(h.events, 'located');
        expect(e.travelModeOverride, entry.key);
        expect(h.events.etaMinutes(e), entry.value, reason: entry.key.name);
      }

      // Null clears the override; ETA is for the default mode.
      h.settings.setDefaultTravelMode(TravelMode.walking);
      await h.events.setTravelModeOverride('located', null);
      var e = _byId(h.events, 'located');
      expect(e.travelModeOverride, isNull);
      expect(h.events.etaMinutes(e), 38);

      // Blank or missing location: ETA is null.
      await h.events.setTravelModeOverride('no-location', TravelMode.transit);
      expect(h.events.etaMinutes(_byId(h.events, 'no-location')), isNull);
      await h.events.setTravelModeOverride(
        'blank-location',
        TravelMode.transit,
      );
      expect(h.events.etaMinutes(_byId(h.events, 'blank-location')), isNull);

      // Works on read-only events.
      await h.events.setTravelModeOverride(
        'read-only-located',
        TravelMode.transit,
      );
      e = _byId(h.events, 'read-only-located');
      expect(e.travelModeOverride, TravelMode.transit);
      expect(h.events.etaMinutes(e), 24);
    });

    testWidgets(
      'R22: row badge priority is read-only, then group, then ETA, else none',
      (tester) async {
        await _pumpRow(tester, readOnlyLocatedEvent, etaMinutes: 18);
        expect(find.byIcon(AppIcons.lock.regular), findsOneWidget);
        expect(find.text('Read-only'), findsOneWidget);
        expect(find.text('18m'), findsNothing);
        expect(find.text('Group'), findsNothing);

        await _pumpRow(tester, groupLocatedEvent, etaMinutes: 12);
        expect(find.text('Group'), findsOneWidget);
        expect(find.text('12m'), findsNothing);
        expect(find.text('Read-only'), findsNothing);

        await _pumpRow(
          tester,
          locatedEvent,
          mode: TravelMode.walking,
          etaMinutes: 18,
        );
        expect(find.text('18m'), findsOneWidget);
        expect(find.byIcon(AppIcons.walk.regular), findsOneWidget);
        expect(find.text('Group'), findsNothing);
        await _pumpRow(tester, locatedEvent, etaMinutes: 18);
        expect(find.byIcon(AppIcons.car.regular), findsOneWidget);

        await _pumpRow(tester, noLocationEvent);
        expect(find.text('Read-only'), findsNothing);
        expect(find.text('Group'), findsNothing);
        expect(find.textContaining(RegExp(r'^\d+m$')), findsNothing);
        expect(find.byIcon(AppIcons.lock.regular), findsNothing);
      },
    );

    testWidgets(
      'R23: detail shows location or No location, and ETA with effective mode label',
      (tester) async {
        final h = _Harness(
          initial: [storyboardSampleEvents().first, noLocationEvent],
        );
        await _pumpPage(tester, h);

        await _tapText(tester, 'Dentist Appointment');
        expect(find.text('123 Main St, Suite 400'), findsOneWidget);
        expect(find.text('18 min driving'), findsOneWidget);
        await _tapText(tester, 'Walking');
        expect(find.text('38 min walking'), findsOneWidget);
        await _tapText(tester, 'Close');

        await _tapText(tester, 'No Location Event');
        final noLocation = tester.widget<Text>(find.text('No location'));
        expect(noLocation.style!.color, _palette.mutedForeground);
        expect(find.textContaining(' min '), findsNothing);
      },
    );

    testWidgets(
      'R24: mode picker selects override or default, tapping sets override, Reset clears it',
      (tester) async {
        final h = _Harness(initial: [storyboardSampleEvents().first]);
        await _pumpPage(tester, h);
        await _tapText(tester, 'Dentist Appointment');

        for (final mode in TravelMode.values) {
          expect(find.text(mode.label), findsOneWidget);
        }
        // No override: the effective default (Driving) is selected.
        expect(_chipBorderColor(tester, 'Driving'), _palette.primary);
        expect(_chipBorderColor(tester, 'Walking'), _palette.border);
        expect(find.text('Reset to default'), findsNothing);

        await _tapText(tester, 'Walking');
        expect(_chipBorderColor(tester, 'Walking'), _palette.primary);
        expect(_chipBorderColor(tester, 'Driving'), _palette.border);
        expect(find.text('Reset to default'), findsOneWidget);

        // Choosing the default explicitly still creates an override.
        await _tapText(tester, 'Driving');
        expect(
          _byId(h.events, 'sample-dentist').travelModeOverride,
          TravelMode.driving,
        );
        expect(find.text('Reset to default'), findsOneWidget);

        await _tapText(tester, 'Reset to default');
        expect(_byId(h.events, 'sample-dentist').travelModeOverride, isNull);
        expect(find.text('Reset to default'), findsNothing);
      },
    );

    testWidgets(
      'R25: Start directions opens Maps via the shared launcher and nothing else happens',
      (tester) async {
        final h = _Harness(initial: [storyboardSampleEvents().first]);
        await _pumpPage(tester, h);
        await _tapText(tester, 'Dentist Appointment');
        final before = h.events.events;

        await tester.tap(find.text('Start directions'));
        await tester.pump();

        expect(h.maps.calls, hasLength(1));
        expect(h.maps.calls.single.address, '123 Main St, Suite 400');
        expect(h.maps.calls.single.mode, TravelMode.driving);
        expect(find.text(_l10nEn.mapsOpenFailed), findsNothing);
        expect(find.byType(EventDetailSheet), findsOneWidget);
        expect(h.events.events, before);
      },
    );

    testWidgets(
      'R25: Start directions shows a failure SnackBar when Maps cannot open (H-R28)',
      (tester) async {
        final h = _Harness(
          initial: [storyboardSampleEvents().first],
          maps: FakeMapsLauncher(result: false),
        );
        await _pumpPage(tester, h);
        await _tapText(tester, 'Dentist Appointment');

        await tester.tap(find.text('Start directions'));
        await tester.pump();

        expect(find.text(_l10nEn.mapsOpenFailed), findsOneWidget);
        expect(find.byType(EventDetailSheet), findsOneWidget);
      },
    );

    testWidgets(
      'R25: Start directions uses the travel-mode override as the Maps mode (H-R28)',
      (tester) async {
        final h = _Harness(initial: [storyboardSampleEvents().first]);
        await _pumpPage(tester, h);
        await _tapText(tester, 'Dentist Appointment');
        await tester.tap(find.text('Walking'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Start directions'));
        await tester.pump();

        expect(h.maps.calls.single.mode, TravelMode.walking);
      },
    );
  });

  group('Permissions and banner', () {
    testWidgets(
      'R26: Apple Calendar: non-full OS access replaces the list and banner with a permission empty state carrying Fix or Allow',
      (tester) async {
        // Apple Calendar is gated by the OS permission (Google and Microsoft
        // by their account, see the Connect tests in
        // events_calendar_access_test.dart).
        final h = _Harness(initial: [_appleDentist]);
        h.settings.setActiveSource(CalendarSource.apple);
        h.permissions.calendar = CalendarPermissionState.writeOnly;
        await _pumpPage(tester, h);
        expect(find.text('Dentist Appointment'), findsNothing);
        // Exactly one occurrence: the empty state, no separate banner.
        expect(
          find.text('Write-only calendar access. Cannot read upcoming events.'),
          findsOneWidget,
        );
        expect(find.text('Fix'), findsOneWidget);

        h.permissions.calendar = CalendarPermissionState.denied;
        await tester.pumpAndSettle();
        expect(find.text('Dentist Appointment'), findsNothing);
        expect(
          find.text('Calendar access denied. Tap Fix to enable access.'),
          findsOneWidget,
        );
        expect(find.text('Fix'), findsOneWidget);

        h.permissions.calendar = CalendarPermissionState.notDetermined;
        await tester.pumpAndSettle();
        expect(find.text('Dentist Appointment'), findsNothing);
        expect(find.text('Allow calendar access'), findsOneWidget);
        expect(
          find.text(
            'NavigateMyDay needs your calendar to show upcoming events.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Calendar access denied. Tap Fix to enable access.'),
          findsNothing,
        );
        expect(find.text('Allow'), findsOneWidget);
        expect(find.text('Fix'), findsNothing);

        await tester.tap(find.text('Allow'));
        await tester.pumpAndSettle();
        expect(find.byType(PermissionRecoverySheet), findsOneWidget);
      },
    );

    testWidgets(
      'R26: Apple Calendar: Fix opens the recovery sheet and full access brings the list back',
      (tester) async {
        final h = _Harness(initial: [_appleDentist]);
        h.settings.setActiveSource(CalendarSource.apple);
        h.permissions.calendar = CalendarPermissionState.denied;
        await _pumpPage(tester, h);
        await tester.tap(find.text('Fix'));
        await tester.pumpAndSettle();
        expect(find.byType(PermissionRecoverySheet), findsOneWidget);

        h.permissions.calendar = CalendarPermissionState.fullAccess;
        await tester.pumpAndSettle();
        expect(find.text('Fix'), findsNothing);
        expect(find.text('Dentist Appointment'), findsOneWidget);
      },
    );
  });

  group('Create, edit, delete', () {
    testWidgets(
      'R27: new event defaults to next whole hour of now with 45 minutes duration',
      (tester) async {
        final h = _Harness(initial: const []);
        await _pumpPage(tester, h);
        await _tapIcon(tester, AppIcons.add.regular);
        expect(find.text('Nov 15, 10:00 AM'), findsOneWidget);
        expect(find.text('Nov 15, 10:45 AM'), findsOneWidget);

        // 23:xx rolls over to the next day 00:00.
        final late = _Harness(
          initial: const [],
          now: DateTime(2026, 11, 15, 23, 30),
        );
        await _pumpPage(tester, late);
        await _tapIcon(tester, AppIcons.add.regular);
        expect(find.text('Nov 16, 12:00 AM'), findsOneWidget);
        expect(find.text('Nov 16, 12:45 AM'), findsOneWidget);

        // The editors watch the auto-dispose places provider: unmount them
        // here and let the provider's dispose timers fire before the test ends.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1));
      },
    );

    testWidgets(
      'R29: save requires a trimmed non-blank title, shows error, clears on keystroke',
      (tester) async {
        final h = _Harness(initial: const []);
        await _pumpPage(tester, h);
        await _tapIcon(tester, AppIcons.add.regular);

        Color titleBorder() {
          final container = tester.widget<Container>(
            find
                .ancestor(
                  of: find.byType(TextField).first,
                  matching: find.byType(Container),
                )
                .first,
          );
          return ((container.decoration! as BoxDecoration).border! as Border)
              .top
              .color;
        }

        expect(titleBorder(), _palette.border);
        await _tapText(tester, 'Save');
        expect(find.text('Event title is required'), findsOneWidget);
        expect(titleBorder(), _palette.error);
        expect(find.byType(EventEditorSheet), findsOneWidget);
        expect(h.events.events, isEmpty);

        await tester.enterText(find.byType(TextField).first, 'a');
        await tester.pump();
        expect(find.text('Event title is required'), findsNothing);

        await tester.enterText(find.byType(TextField).first, '   ');
        await _tapText(tester, 'Save');
        expect(find.text('Event title is required'), findsOneWidget);
        expect(h.events.events, isEmpty);

        await tester.enterText(find.byType(TextField).first, '  Lunch  ');
        await _tapText(tester, 'Save');
        expect(find.byType(EventEditorSheet), findsNothing);
        expect(h.events.events.single.title, 'Lunch');
      },
    );

    testWidgets('R30: location is stored null when blank, trimmed otherwise', (
      tester,
    ) async {
      final h = _Harness(initial: const []);
      await _pumpPage(tester, h);
      await _createViaUi(tester, title: 'Blank', location: '   ');
      await _createViaUi(tester, title: 'Real', location: ' 12 Elm St ');
      await _createViaUi(tester, title: 'None');
      expect(_titleLookup(h, 'Blank').location, isNull);
      expect(_titleLookup(h, 'Real').location, '12 Elm St');
      expect(_titleLookup(h, 'None').location, isNull);
    });

    testWidgets(
      'R31: save moves an end before start to start + 45 min, equal start and end allowed',
      (tester) async {
        final h = _Harness(initial: [endBeforeStartEvent, zeroDurationEvent]);
        await _pumpPage(tester, h);

        await _openEditorFor(tester, 'End Before Start');
        await _tapText(tester, 'Save');
        expect(
          _byId(h.events, 'end-before-start').endsAt,
          endBeforeStartEvent.startsAt.add(const Duration(minutes: 45)),
        );
        await _tapText(tester, 'Close');

        await _openEditorFor(tester, 'Zero Duration');
        await _tapText(tester, 'Save');
        final zero = _byId(h.events, 'zero-duration');
        expect(zero.endsAt, zero.startsAt);
      },
    );

    testWidgets(
      'R32: picker changes apply on save only and Cancel reverts them',
      (tester) async {
        final h = _Harness(initial: const []);
        await _pumpPage(tester, h, wide: true);
        await _tapIcon(tester, AppIcons.add.regular);
        await _tapText(tester, 'Starts');
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .onDateTimeChanged(DateTime(2026, 11, 15, 11, 0));
        await tester.pump();
        await tester.tap(find.text('Cancel').last);
        await tester.pumpAndSettle();
        expect(find.text('Nov 15, 10:00 AM'), findsOneWidget);
        expect(find.text('Nov 15, 10:45 AM'), findsOneWidget);
      },
    );

    testWidgets(
      'R32: Done applies the picked time to the editor with start/end coupling, and the event changes only on Save',
      (tester) async {
        final h = _Harness(initial: [locatedEvent]);
        await _pumpPage(tester, h, wide: true);
        await _openEditorFor(tester, 'Located Event');
        expect(find.text('Nov 22, 10:00 AM'), findsOneWidget);
        expect(find.text('Nov 22, 11:00 AM'), findsOneWidget);

        // Start moved past the end: end keeps the previous 1 hour duration.
        await _tapText(tester, 'Starts');
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .onDateTimeChanged(DateTime(2026, 11, 22, 12, 0));
        await tester.pump();
        // Still a draft in the picker: the editor labels are unchanged.
        expect(find.text('Nov 22, 10:00 AM'), findsOneWidget);
        await _tapText(tester, 'Done');
        expect(find.text('Nov 22, 12:00 PM'), findsOneWidget);
        expect(find.text('Nov 22, 1:00 PM'), findsOneWidget);
        // Not saved yet.
        expect(_byId(h.events, 'located').startsAt, locatedEvent.startsAt);

        // End moved before the start: start becomes end - 45 minutes.
        await _tapText(tester, 'Ends');
        tester
            .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
            .onDateTimeChanged(DateTime(2026, 11, 22, 11, 0));
        await tester.pump();
        await _tapText(tester, 'Done');
        expect(find.text('Nov 22, 10:15 AM'), findsOneWidget);
        expect(find.text('Nov 22, 11:00 AM'), findsOneWidget);

        await _tapText(tester, 'Save');
        final saved = _byId(h.events, 'located');
        expect(saved.startsAt, DateTime(2026, 11, 22, 10, 15).toUtc());
        expect(saved.endsAt, DateTime(2026, 11, 22, 11, 0).toUtc());
      },
    );

    testWidgets('R32: Cancel in the editor discards applied picker changes', (
      tester,
    ) async {
      final h = _Harness(initial: [locatedEvent]);
      await _pumpPage(tester, h, wide: true);
      await _openEditorFor(tester, 'Located Event');
      await _tapText(tester, 'Starts');
      tester
          .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
          .onDateTimeChanged(DateTime(2026, 11, 22, 12, 0));
      await tester.pump();
      await _tapText(tester, 'Done');
      await tester.tap(_inEditor(find.text('Cancel')));
      await tester.pumpAndSettle();
      expect(find.byType(EventEditorSheet), findsNothing);
      expect(_byId(h.events, 'located'), locatedEvent);
    });

    test('R33: destinations are the primary and extra writable calendars then the group', () async {
      final h = _Harness(initial: const []);
      await h.ready();
      h.settings.toggleExtraCalendar('google_family', enabled: false);
      var d = h.events.writableDestinations;
      expect(d.map((e) => e.id), ['google_primary', 'group_family_care']);
      expect(d.last.isGroup, isTrue);
      expect(d.last.name, 'Family Care');

      h.settings.setAssistedGroupId('group-42');
      d = h.events.writableDestinations;
      expect(d.last.id, 'group-42');
    });

    test(
      'R33: Apple source lists the primary (Personal) before extras (Work)',
      () async {
        final h = _Harness(initial: const []);
        await h.ready();
        h.settings.setActiveSource(CalendarSource.apple);
        final d = h.events.writableDestinations;
        expect(d.map((e) => e.name), ['Personal', 'Work', 'Family Care']);
        expect(d.map((e) => e.isGroup), [false, false, true]);
      },
    );

    testWidgets(
      'R34: initial destination is the event own calendar; a new event gets the first',
      (tester) async {
        final familyEvent = fixtureEvent(
          id: 'family',
          title: 'Family Event',
          startsAt: fixtureDay(1, 10, 0),
          endsAt: fixtureDay(1, 11, 0),
          calendarId: 'google_family',
          calendarName: 'Family',
        );
        final unlistedEvent = fixtureEvent(
          id: 'unlisted',
          title: 'Unlisted Event',
          startsAt: fixtureDay(2, 10, 0),
          endsAt: fixtureDay(2, 11, 0),
          calendarId: 'google_holidays',
          calendarName: 'Holidays',
        );
        final h = _Harness(
          initial: [groupLocatedEvent, familyEvent, unlistedEvent],
        );
        // Show the read-only Holidays calendar (R9) so the unlisted event,
        // whose calendar is not a destination, can be opened from the list.
        h.settings.toggleExtraCalendar('google_holidays', enabled: true);
        await _pumpPage(tester, h);

        Future<void> expectDestination(String row, String name) async {
          await _openEditorFor(tester, row);
          expect(_inEditor(find.text(name)), findsOneWidget, reason: row);
          await _tapText(tester, 'Cancel');
          await _tapText(tester, 'Close');
        }

        await expectDestination('Group Located', 'Family Care');
        await _openEditorFor(tester, 'Group Located');
        expect(_inEditor(find.text('Group')), findsOneWidget);
        await _tapText(tester, 'Cancel');
        await _tapText(tester, 'Close');
        // Editing offers only the event's own destination (it never moves
        // between calendars), so the other calendars are not listed.
        await expectDestination('Family Event', 'Family');
        await _openEditorFor(tester, 'Family Event');
        expect(_inEditor(find.text('Primary')), findsNothing);
        await _tapText(tester, 'Cancel');
        await _tapText(tester, 'Close');
        // An event on a calendar that is not a list destination keeps its own
        // (it used to fall back to the first destination).
        await expectDestination('Unlisted Event', 'Holidays');

        // New event: first destination.
        await _tapIcon(tester, AppIcons.add.regular);
        expect(_inEditor(find.text('Primary')), findsOneWidget);
      },
    );

    testWidgets(
      'R35: new event gets a provider id (calendar) or a generated id (group), writable, destination color/group',
      (tester) async {
        final h = _Harness(initial: const []);
        await _pumpPage(tester, h);

        await _createViaUi(tester, title: 'Plain');
        var e = _titleLookup(h, 'Plain');
        // A calendar event gets the id its provider assigns (the fake's).
        expect(e.id, startsWith('demo-google-'));
        expect(e.isWritable, isTrue);
        expect(e.calendarId, 'google_primary');
        expect(e.calendarName, 'Primary');
        expect(e.colorValue, 0xFF2563EB);
        expect(e.groupName, isNull);
        expect(e.travelModeOverride, isNull);

        await _createViaUi(
          tester,
          title: 'Family cal',
          location: '5 Elm St',
          destination: 'Family',
          mode: 'Walking',
        );
        e = _titleLookup(h, 'Family cal');
        expect(e.id, startsWith('demo-google-'));
        expect(e.calendarId, 'google_family');
        expect(e.colorValue, 0xFF8B5CF6);
        expect(e.travelModeOverride, TravelMode.walking);
        expect(e.groupName, isNull);

        await _createViaUi(
          tester,
          title: 'Group ev',
          location: '5 Elm St',
          destination: 'Family Care',
        );
        e = _titleLookup(h, 'Group ev');
        // A group event stays local, with an id generated in the app.
        expect(e.id, startsWith('event-'));
        expect(e.calendarId, 'group_family_care');
        expect(e.groupName, 'Family Care');
        expect(e.colorValue, 0xFF0D9488);
      },
    );

    testWidgets(
      'R36: editing keeps id, isAllDay, isWritable and destination (events never move calendars)',
      (tester) async {
        final h = _Harness(initial: [groupLocatedEvent]);
        await _pumpPage(tester, h);

        await _openEditorFor(tester, 'Group Located');
        await tester.enterText(find.byType(TextField).first, 'Renamed');
        await _tapText(tester, 'Save');
        var e = _byId(h.events, 'group-located');
        expect(e.title, 'Renamed');
        expect(e.id, 'group-located');
        expect(e.isAllDay, isFalse);
        expect(e.isWritable, isTrue);
        expect(e.groupName, 'Family Care');
        await _tapText(tester, 'Close');

        // Rule change (calendar integration): the editor offers only the
        // event's own destination, so a group event cannot be moved to a
        // calendar (it used to be able to, clearing its group).
        await _openEditorFor(tester, 'Renamed');
        expect(_inEditor(find.text('Family Care')), findsOneWidget);
        expect(_inEditor(find.text('Primary')), findsNothing);
        await _tapText(tester, 'Save');
        e = _byId(h.events, 'group-located');
        expect(e.groupName, 'Family Care');
        expect(e.calendarId, 'group_family_care');

        // updateEvent with an unknown id changes nothing and fails.
        var notified = false;
        h.listen(() => notified = true);
        final result = await h.events.updateEvent(
          groupLocatedEvent.copyWith(id: 'unknown'),
        );
        expect(result, isA<Err<CalendarEvent, AppFailure>>());
        expect(notified, isFalse);
        expect(h.events.events.where((x) => x.id == 'unknown'), isEmpty);
      },
    );

    testWidgets('R37: Edit shows only for writable events, else Read-only', (
      tester,
    ) async {
      final h = _Harness(initial: storyboardSampleEvents());
      // US Holidays is on the Holidays calendar, hidden unless chosen (R9).
      h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      await _pumpPage(tester, h);

      await _tapText(tester, 'Dentist Appointment');
      expect(_inDetail(find.text('Edit')), findsOneWidget);
      expect(_inDetail(find.text('Read-only')), findsNothing);
      await _tapText(tester, 'Close');

      await _tapText(tester, 'US Holidays');
      expect(_inDetail(find.text('Edit')), findsNothing);
      expect(_inDetail(find.text('Read-only')), findsOneWidget);
    });

    testWidgets(
      'R38: delete refuses unknown and read-only events, and asks for confirmation first',
      (tester) async {
        final h = _Harness(initial: [storyboardSampleEvents().first]);
        await _pumpPage(tester, h);
        await _tapText(tester, 'Dentist Appointment');
        await _tapText(tester, 'Delete event');
        // Not deleted yet: a confirmation is pending.
        expect(h.events.events.any((e) => e.id == 'sample-dentist'), isTrue);
      },
    );

    testWidgets(
      'R38: the confirmation names the event; Cancel keeps it, Delete removes it and closes the sheet',
      (tester) async {
        final h = _Harness(initial: [storyboardSampleEvents().first]);
        await _pumpPage(tester, h);
        await _tapText(tester, 'Dentist Appointment');
        await _tapText(tester, 'Delete event');

        expect(find.text('Delete event?'), findsOneWidget);
        expect(
          find.text('This removes "Dentist Appointment" from your calendar.'),
          findsOneWidget,
        );
        final deleteText = tester.widget<DefaultTextStyle>(
          find
              .ancestor(
                of: find.text('Delete'),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        );
        expect(deleteText.style.color, _palette.error);

        await _tapText(tester, 'Cancel');
        expect(find.text('Delete event?'), findsNothing);
        expect(find.byType(EventDetailSheet), findsOneWidget);
        expect(h.events.events, hasLength(1));

        await _tapText(tester, 'Delete event');
        await _tapText(tester, 'Delete');
        expect(h.events.events, isEmpty);
        expect(find.byType(EventDetailSheet), findsNothing);
      },
    );

    testWidgets(
      'R39: detail sheet renders nothing when its event no longer exists',
      (tester) async {
        final h = _Harness(initial: [locatedEvent]);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: h.container,
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: EventDetailSheet(eventId: 'nope')),
            ),
          ),
        );
        expect(find.text('Close'), findsNothing);
        expect(find.text('Start directions'), findsNothing);

        // Deleted while open.
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: h.container,
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: EventDetailSheet(eventId: 'located')),
            ),
          ),
        );
        expect(find.text('Close'), findsOneWidget);
        await h.events.deleteEvent('located');
        await tester.pumpAndSettle();
        expect(find.text('Close'), findsNothing);
        expect(find.text('Start directions'), findsNothing);
      },
    );

    testWidgets(
      'R40: group-destination events are a local-only tag stored in the controller',
      (tester) async {
        // Only the local half is observable: the events notifier/EventEditorSheet
        // take no groups notifier or client, so "nothing is sent" has no seam.
        final h = _Harness(initial: const []);
        await _pumpPage(tester, h);
        await _createViaUi(tester, title: 'Shared', destination: 'Family Care');
        final e = _titleLookup(h, 'Shared');
        expect(e.groupName, 'Family Care');
        expect(e.calendarId, 'group_family_care');
        expect(find.text('Group'), findsOneWidget);
      },
    );

    testWidgets(
      'R41: saved place fills location and is selected, search suggests from 2 chars',
      (tester) async {
        final h = _Harness(initial: const []);
        await _pumpPage(tester, h);
        await _tapIcon(tester, AppIcons.add.regular);

        await _tapText(tester, 'Saved places');
        expect(_chipBorderColor(tester, 'Home'), _palette.border);
        await _tapText(tester, 'Home');
        expect(_chipBorderColor(tester, 'Home'), _palette.primary);
        expect(_chipBorderColor(tester, 'Gym'), _palette.border);
        expect(find.text('Address: 742 Evergreen Ter'), findsOneWidget);

        await _tapText(tester, 'Search');
        final field = tester.widget<TextField>(find.byType(TextField).at(1));
        expect(field.controller!.text, '742 Evergreen Ter');

        await tester.enterText(find.byType(TextField).at(1), 'o');
        await tester.pump();
        expect(find.byIcon(AppIcons.place.regular), findsNothing);
        await tester.enterText(find.byType(TextField).at(1), 'Oak');
        await tester.pump();
        // The saved address matches at once; provider suggestions follow the
        // 300 ms debounce (P-R52).
        expect(find.text('450 Oak Ave'), findsOneWidget);
        expect(find.text('450 Oak Ave, Boston, MA'), findsNothing);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(find.text('450 Oak Ave'), findsOneWidget);
        expect(find.text('450 Oak Ave, Boston, MA'), findsOneWidget);
        await tester.tap(find.text('450 Oak Ave, Boston, MA'));
        await tester.pump();
        expect(
          tester
              .widget<TextField>(find.byType(TextField).at(1))
              .controller!
              .text,
          '450 Oak Ave, Boston, MA',
        );
      },
    );
  });

  group('Events Search tab attribution', () {
    Future<void> openSearch(WidgetTester tester, _Harness h, String q) async {
      await _pumpPage(tester, h);
      await _tapIcon(tester, AppIcons.add.regular);
      await _tapText(tester, 'Search');
      await tester.enterText(find.byType(TextField).at(1), q);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
    }

    testWidgets('saved-place matches only show no Google attribution', (
      tester,
    ) async {
      final h = _Harness(
        initial: const [],
        search: FakeAddressSearch(addresses: const []),
      );
      await openSearch(tester, h, 'Evergreen');
      expect(find.text('742 Evergreen Ter'), findsOneWidget);
      expect(find.text('Powered by Google'), findsNothing);
    });

    testWidgets('no results show no Google attribution', (tester) async {
      final h = _Harness(initial: const []);
      await openSearch(tester, h, 'zzzzqq');
      expect(find.text('Powered by Google'), findsNothing);
    });

    testWidgets('a Google result shows the attribution', (tester) async {
      final h = _Harness(initial: const []);
      await openSearch(tester, h, 'Oak');
      expect(find.text('450 Oak Ave, Boston, MA'), findsOneWidget);
      expect(find.text('Powered by Google'), findsOneWidget);
    });
  });

  group('Cross-cutting date handling', () {
    test('R42: timed startsAt/endsAt are stored as UTC', () {
      final h = _Harness(initial: null);
      final timed = h.events.events.where((e) => !e.isAllDay).toList();
      expect(timed, isNotEmpty);
      for (final e in timed) {
        expect(e.startsAt.isUtc, isTrue, reason: e.id);
        expect(e.endsAt.isUtc, isTrue, reason: e.id);
      }
    });
  });

  // Behavior decided on 2026-11-15 (D9 ETA, R28 clock), built in diff 4.
  // They assert through the Riverpod surface (provider overrides) and the
  // page, not through stored fields.
  group('decided changes (D9 ETA, R28 clock)', () {
    CalendarEvent located(String id, String title, {int day = 0}) =>
        fixtureEvent(
          id: id,
          title: title,
          location: '1 Test Rd',
          startsAt: fixtureDay(day, 10),
          endsAt: fixtureDay(day, 11),
        );

    final badge = find.textContaining(RegExp(r'^\d+m$'));

    testWidgets(
      'R19: ETA is derived from the estimator for override ?? default mode and the location, not stored',
      (tester) async {
        final stub = _StubEtaEstimator();
        final h = _Harness(
          initial: [
            located('a', 'Alpha'),
            fixtureEvent(
              id: 'blank',
              title: 'Blank',
              location: '  ',
              startsAt: fixtureDay(0, 12),
              endsAt: fixtureDay(0, 13),
            ),
          ],
          eta: stub,
        );
        await _pumpPage(tester, h);

        // Default mode (driving): the estimator's value, not the stored 99.
        expect(find.text('7m'), findsOneWidget);
        expect(find.text('99m'), findsNothing);
        expect(badge, findsOneWidget); // blank location: no ETA
        expect(
          stub.calls.any(
            (c) => c.destination == '1 Test Rd' && c.mode == TravelMode.driving,
          ),
          isTrue,
        );

        h.events.setTravelModeOverride('a', TravelMode.walking);
        await tester.pumpAndSettle();
        expect(find.text('9m'), findsOneWidget);
        expect(find.byIcon(AppIcons.walk.regular), findsOneWidget);

        h.events.setTravelModeOverride('a', null);
        await tester.pumpAndSettle();
        expect(find.text('7m'), findsOneWidget);
      },
    );

    testWidgets(
      'R20: row ETA follows the default mode when it changes and has no override',
      (tester) async {
        final h = _Harness(
          initial: [
            located('a', 'Alpha'),
            located(
              'b',
              'Beta',
              day: 1,
            ).copyWith(travelModeOverride: TravelMode.cycling),
          ],
          eta: _StubEtaEstimator(),
        );
        await _pumpPage(tester, h);
        expect(find.text('7m'), findsOneWidget);
        expect(find.text('13m'), findsOneWidget);

        h.settings.setDefaultTravelMode(TravelMode.walking);
        await tester.pumpAndSettle();
        expect(find.text('9m'), findsOneWidget); // follows the new default
        expect(find.text('7m'), findsNothing);
        expect(find.text('13m'), findsOneWidget); // override unchanged
        expect(find.byIcon(AppIcons.walk.regular), findsOneWidget);
      },
    );

    testWidgets(
      'R21: sample events carry no hard-coded ETA; the demo shows fixed-table values',
      (tester) async {
        final h = _Harness(initial: null); // fixed table, as in the demo
        await _pumpPage(tester, h);
        expect(find.text('18m'), findsWidgets); // default mode driving
        expect(find.text('20m'), findsNothing); // old hard-coded PT value
        expect(find.text('12m'), findsNothing); // old hard-coded care-team
      },
    );

    test('R43: outside the demo flavor the default estimator returns null for every input', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final eta = container.read(etaEstimatorProvider);
      for (final mode in TravelMode.values) {
        expect(
          await eta.estimateMinutes(destination: '10 Test Street', mode: mode),
          isNull,
          reason: mode.name,
        );
        expect(
          await eta.estimateMinutes(
            origin: '1 A St',
            destination: '10 Test Street',
            mode: mode,
          ),
          isNull,
          reason: mode.name,
        );
      }
    });

    testWidgets(
      'R43 (R22, R23): with the default estimator no ETA badge appears on rows or in the detail sheet',
      (tester) async {
        final h = _Harness(
          initial: [located('a', 'Alpha')],
          useDefaultEta: true,
        );
        await _pumpPage(tester, h);
        expect(badge, findsNothing);

        await _tapText(tester, 'Alpha');
        expect(_inDetail(find.textContaining(' min ')), findsNothing);
        expect(find.text('1 Test Rd'), findsOneWidget); // location still shown
      },
    );

    testWidgets(
      'R22: an event whose estimator answer is null shows no ETA badge on the row or in the detail sheet',
      (tester) async {
        final h = _Harness(
          initial: [located('a', 'Alpha')],
          eta: const _NullEtaEstimator(),
        );
        await _pumpPage(tester, h);
        expect(badge, findsNothing);
        await _tapText(tester, 'Alpha');
        expect(_inDetail(find.textContaining(' min ')), findsNothing);
      },
    );

    testWidgets(
      'R28: on app resume now is re-read from the clock; window, Today/Tomorrow labels and editor defaults follow',
      (tester) async {
        final clock = _MutableClock(eventsFixtureNow);
        final h = _Harness(
          clock: clock,
          initial: [
            located('d0', 'Today ev'),
            located('d1', 'Next ev', day: 1),
            located('d2', 'Later ev', day: 2),
          ],
        );
        await _pumpPage(tester, h);
        expect(find.text('Today · Sun, Nov 15'), findsOneWidget);
        expect(find.text('Today ev'), findsOneWidget);

        clock.current = DateTime(2026, 11, 16, 9);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(find.text('Today · Mon, Nov 16'), findsOneWidget);
        expect(find.text('Tomorrow · Tue, Nov 17'), findsOneWidget);
        expect(find.text('Today ev'), findsNothing); // before the new window

        await _tapIcon(tester, AppIcons.add.regular);
        expect(find.text('Nov 16, 10:00 AM'), findsOneWidget);
      },
    );

    testWidgets(
      'R28: at local midnight now is re-read from the clock and the labels roll over',
      (tester) async {
        final clock = _MutableClock(DateTime(2026, 11, 15, 23, 59));
        final h = _Harness(
          clock: clock,
          initial: [
            located('d0', 'Today ev'),
            located('d1', 'Next ev', day: 1),
          ],
        );
        await _pumpPage(tester, h);
        expect(find.text('Today · Sun, Nov 15'), findsOneWidget);

        clock.current = DateTime(2026, 11, 16, 0, 0, 30);
        await tester.pump(const Duration(minutes: 2));
        await tester.pumpAndSettle();

        expect(find.text('Today · Mon, Nov 16'), findsOneWidget);
        expect(find.text('Today ev'), findsNothing);
      },
    );

    test(
      'R28: without a resume or local midnight, now does not change',
      () async {
        final container = ProviderContainer(
          overrides: [
            ...fxSettingsOverrides(settings: fxDemoSettings()),
            ...fxCalendarOverrides(),
          ],
        );
        addTearDown(container.dispose);
        container.listen(eventsProvider, (_, _) {});
        final controller = container.read(eventsProvider.notifier);
        final first = controller.now;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(controller.now, first);
      },
    );
  });

  group('current behavior (legacy)', () {
    testWidgets('R37: Edit shows only for writable events, else Read-only', (
      tester,
    ) async {
      final h = _Harness(initial: storyboardSampleEvents());
      // US Holidays is on the Holidays calendar, hidden unless chosen (R9).
      h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      await _pumpPage(tester, h);

      await _tapText(tester, 'Dentist Appointment');
      expect(_inDetail(find.text('Edit')), findsOneWidget);
      expect(_inDetail(find.text('Read-only')), findsNothing);
      await _tapText(tester, 'Close');

      await _tapText(tester, 'US Holidays');
      expect(_inDetail(find.text('Edit')), findsNothing);
      expect(_inDetail(find.text('Read-only')), findsOneWidget);
    });

    test('R38: deleteEvent refuses unknown (notFound) and read-only (forbidden), removes writable', () async {
      final h = _Harness(initial: [locatedEvent, readOnlyLocatedEvent]);
      // Let the refresh the notifier starts when built finish first.
      await h.ready();
      var notifications = 0;
      h.listen(() => notifications++);

      final unknown = await h.events.deleteEvent('nope');
      expect(unknown, isA<Err<void, AppFailure>>());
      expect((unknown as Err<void, AppFailure>).error, isA<NotFoundFailure>());
      final readOnly = await h.events.deleteEvent('read-only-located');
      expect(
        (readOnly as Err<void, AppFailure>).error,
        isA<ForbiddenFailure>(),
      );
      expect(h.events.events, hasLength(2));
      expect(notifications, 0);

      expect(
        await h.events.deleteEvent('located'),
        isA<Ok<void, AppFailure>>(),
      );
      expect(h.events.events.map((e) => e.id), ['read-only-located']);
      expect(notifications, greaterThan(0));
    });

    test('R42: all-day events are local dates (D3)', () {
      final h = _Harness(initial: null);
      h.settings.toggleExtraCalendar('google_holidays', enabled: true);
      final allDay = h.events.events.where((e) => e.isAllDay).toList();
      expect(allDay, isNotEmpty);
      for (final e in allDay) {
        expect(e.startsAt.isUtc, isFalse, reason: e.id);
        expect(e.endsAt.isUtc, isFalse, reason: e.id);
      }
    });
  });
}

CalendarEvent _titleLookup(_Harness h, String title) =>
    h.events.events.firstWhere((e) => e.title == title);
