// Rule tests for the Events list (docs/design/v2/spec.md section 5.3 and
// 10.3): one test per rule, named `V-EV-<n>: <rule>` for V-EV-1..5 and
// V-EV-19..25, with the Events items of docs/design/v2/a11y.md (A11Y-EV-1..4,
// A11Y-EV-12, A11Y-SYS-1..5). Then the old rules that v2 kept for the list
// and its data (R1-R7, R9-R15, R19-R22, R26-R28, section 5.4), named
// `R<n>: <rule>`.
//
// V-EV-6..18 (detail sheet and editor) are in events_detail_rules_test.dart
// and events_editor_rules_test.dart. The depth behind the headline tests here
// is in events_page_test.dart (list, banners, skeleton, actions, focus),
// events_pending_delete_test.dart (the state), events_sync_status_test.dart
// and event_delete_flow_test.dart (toast and Undo timing).
//
// Every test runs at `eventsFixtureNow` (Sunday 2026-11-15, 09:00 local) with
// the fixed ETA estimator (driving 18, walking 38) unless it says otherwise.
import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/event_delete_flow.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/events/widgets/events_skeleton.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/home_fixtures.dart';
import '../../support/app_harness.dart';
import '../../ui/support/semantics_probe.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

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

final CalendarEvent _dentist = fixtureEvent(
  id: 'dentist',
  title: 'Dentist Appointment',
  location: '123 Main St, Suite 400',
  startsAt: fixtureDay(0, 9, 45),
  endsAt: fixtureDay(0, 10, 30),
  calendarName: 'Personal',
);
final CalendarEvent _pharmacy = fixtureEvent(
  id: 'pharmacy',
  title: 'Pharmacy Pickup',
  location: '450 Oak Ave',
  startsAt: fixtureDay(0, 11),
  endsAt: fixtureDay(0, 11, 30),
);

HomeHarness _harness(
  List<CalendarEvent> events, {
  MutableClock? clock,
  DateTime? now,
  EtaEstimator? eta,
  List<Override> overrides = const [],
}) => HomeHarness(
  events: events,
  clock: clock,
  now: now,
  eta: eta,
  overrides: overrides,
);

List<String> _ids(Events c) =>
    c.groupedEvents.expand((g) => g.events).map((e) => e.id).toList();

Finder _row(String id) => find.byKey(ValueKey<String>('event-row-$id'));

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is AppButton && w.label == label,
  description: 'AppButton "$label"',
);

Finder _inEditor(Finder f) =>
    find.descendant(of: find.byType(EventEditorSheet), matching: f);

Duration _ms(int ms) => Duration(milliseconds: ms);

/// A test that clears the announcer's static timers (banners and toasts
/// announce) before the framework checks for pending timers.
void _t(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    A11yAnnouncer.reset();
    await body(tester);
    A11yAnnouncer.reset();
  });
}

/// Taps the "+" action of the title bar (its press ink sits over the icon).
Future<void> _tapAdd(WidgetTester tester) => tester.tap(
  find.ancestor(
    of: find.byIcon(AppIcons.add.regular),
    matching: find.byType(AppPressable),
  ),
);

/// paused -> resumed through the states the OS reports.
void _resumeApp(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

/// Mounts the page with `NowRefresher` above it, as `AppShell` does (R28).
Future<void> _pumpWithRefresher(
  WidgetTester tester,
  HomeHarness h, {
  Size size = const Size(800, 1400),
}) => pumpEventsPage(
  tester,
  h.container,
  size: size,
  page: const NowRefresher(child: EventsPage()),
);

List<String> _readingOrder(WidgetTester tester) => tester.semantics
    .simulatedAccessibilityTraversal()
    .map((n) => n.getSemanticsData().label)
    .where((label) => label.isNotEmpty)
    .toList();

void main() {
  // =====================================================================
  // V-EV rules
  // =====================================================================
  group('V-EV list rules', () {
    _t('V-EV-1: the window, the day groups with Today and Tomorrow, '
        'all-day first, multi-day repeats, the calendar selection and "now" '
        'are unchanged', (tester) async {
      final clock = MutableClock(eventsFixtureNow);
      final h = _harness([
        fixtureEvent(
          id: 'timed',
          title: 'Timed today',
          startsAt: fixtureDay(0, 14),
          endsAt: fixtureDay(0, 15),
        ),
        fixtureEvent(
          id: 'all-day',
          title: 'All day today',
          startsAt: fixtureDay(0),
          endsAt: fixtureDay(1),
          isAllDay: true,
        ),
        multiDayFutureAllDayEvent,
        windowEndEvent,
        afterWindowEvent,
        appleEvent,
        groupLocatedEvent,
      ], clock: clock);
      await pumpEventsPage(tester, h.container);

      // The window: today to today + 30 days (the first excluded day is +31).
      expect(_row('window-end'), findsOneWidget);
      expect(_row('after-window'), findsNothing);
      // Calendar selection: the Apple calendar is not the active source's.
      expect(_row('apple-event'), findsNothing);
      expect(_row('group-located'), findsOneWidget, reason: 'group events');
      // Day groups.
      expect(find.text('Today · Sun, Nov 15'), findsOneWidget);
      expect(find.text('Tomorrow · Mon, Nov 16'), findsOneWidget);
      expect(find.text('Tue, Nov 17'), findsOneWidget);
      // Multi-day all-day: tomorrow, +2 and +3.
      expect(find.text('Retreat'), findsNWidgets(3));
      // All-day before timed within today.
      expect(
        tester.getTopLeft(_row('all-day')).dy,
        lessThan(tester.getTopLeft(_row('timed')).dy),
      );

      // "Now" follows the clock: the list rolls over at the next local day.
      clock.current = DateTime(2026, 11, 16, 9);
      h.refreshNowTo(clock.current);
      await tester.pumpAndSettle();
      expect(find.text('Today · Mon, Nov 16'), findsOneWidget);
      expect(find.text('Timed today'), findsNothing);
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-2: a row shows the time range, the title, the location when '
        'present and one trailing badge: read-only, then Group, then the ETA, '
        'else nothing; a tap opens the detail', (tester) async {
      final h = _harness([
        _dentist,
        fixtureEvent(
          id: 'locked',
          title: 'Subscribed',
          location: '1 Subscribed Way',
          startsAt: fixtureDay(0, 12),
          endsAt: fixtureDay(0, 13),
          isWritable: false,
        ),
        fixtureEvent(
          id: 'grouped',
          title: 'Team',
          location: 'Oak Clinic',
          startsAt: fixtureDay(0, 14),
          endsAt: fixtureDay(0, 15),
          calendarId: 'group_family_care',
          groupName: 'Family Care',
        ),
        fixtureEvent(
          id: 'plain',
          title: 'No place',
          startsAt: fixtureDay(0, 16),
          endsAt: fixtureDay(0, 17),
        ),
      ]);
      await pumpEventsPage(tester, h.container);

      Finder inRow(String id, Finder f) =>
          find.descendant(of: _row(id), matching: f);
      // Time, title, location.
      expect(inRow('dentist', find.text('9:45 – 10:30 AM')), findsOneWidget);
      expect(
        inRow('dentist', find.text('Dentist Appointment')),
        findsOneWidget,
      );
      expect(
        inRow('dentist', find.text('123 Main St, Suite 400')),
        findsOneWidget,
      );
      // Badges.
      expect(
        inRow('dentist', find.text(_l10n.eventEtaMinutesShort(18))),
        findsOneWidget,
      );
      expect(
        inRow('dentist', find.byIcon(AppIcons.car.regular)),
        findsOneWidget,
      );
      expect(inRow('locked', find.text(_l10n.uiReadOnly)), findsOneWidget);
      expect(
        inRow('locked', find.byIcon(AppIcons.lock.regular)),
        findsOneWidget,
      );
      expect(
        inRow('locked', find.textContaining(_l10n.eventEtaMinutesShort(18))),
        findsNothing,
        reason: 'read-only beats the ETA',
      );
      expect(
        inRow('grouped', find.text(_l10n.eventRowGroupBadge)),
        findsOneWidget,
      );
      expect(
        inRow('grouped', find.textContaining(' min')),
        findsNothing,
        reason: 'Group beats the ETA',
      );
      expect(
        [
          for (final icon in tester.widgetList<Icon>(
            inRow('plain', find.byType(Icon)),
          ))
            icon.icon,
        ],
        [AppIcons.chevronForward.regular],
        reason: 'no badge: the chevron only',
      );
      expect(inRow('plain', find.textContaining(' min')), findsNothing);
      // No source badge in the header.
      expect(find.text('Google'), findsNothing);

      await tester.tap(_row('dentist'));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailSheet), findsOneWidget);
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-2: the time range follows the 24-hour setting', (tester) async {
      final h = _harness([_dentist]);
      h.settings.setUse24HourTime(true);
      await pumpEventsPage(tester, h.container);
      expect(find.text('09:45 – 10:30'), findsOneWidget);
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-3: "+" is a 48 dp button that opens the create editor with the '
        'next whole hour as start and 45 minutes after it as end', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = _harness(const []);
      await pumpEventsPage(tester, h.container);

      final add = tester.getSemantics(
        find.bySemanticsLabel(_l10n.eventsAddEventLabel),
      );
      expect(add.rect.width, greaterThanOrEqualTo(48));
      expect(add.rect.height, greaterThanOrEqualTo(48));

      await _tapAdd(tester);
      await tester.pumpAndSettle();

      expect(find.byType(EventEditorSheet), findsOneWidget);
      expect(find.text(_l10n.eventEditorNewTitle), findsOneWidget);
      expect(_inEditor(find.text('10:00 AM')), findsOneWidget);
      expect(_inEditor(find.text('10:45 AM')), findsOneWidget);
      expect(_inEditor(find.text('Sun, Nov 15')), findsNWidgets(2));
      handle.dispose();
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-4: pull to refresh runs the sync and shows "Updating events…" '
        'meanwhile; the list has the custom action "Refresh"; a failure '
        'shows the sync-failed banner', (tester) async {
      final handle = tester.ensureSemantics();
      final repo = ScriptedCalendarSyncRepository(events: [_dentist]);
      final h = HomeHarness(
        events: [_dentist],
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      await pumpEventsPage(tester, h.container);
      final before = repo.refreshes.length;
      repo.refreshGate = Completer<void>();

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(_l10n.eventsRefreshing), findsOneWidget);
      repo.failuresByCalendar = {'c': const AppFailure.server()};
      repo.refreshGate!.complete();
      await tester.pumpAndSettle();

      expect(repo.refreshes.length, before + 1);
      expect(find.text(_l10n.eventsRefreshing), findsNothing);
      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text(_l10n.eventsSyncFailed), findsOneWidget);
      final labels = [
        for (final n in semanticsNodesWhere(tester, (_, d) => true))
          for (final id in n.getSemanticsData().customSemanticsActionIds ?? [])
            CustomSemanticsAction.getAction(id)!.label,
      ];
      expect(labels, contains(_l10n.eventsRefreshAction));
      handle.dispose();
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-5: the skeleton shows only while the cache is empty and the '
        'first sync is pending: 150 ms delay, 300 ms minimum', (tester) async {
      final repo = ScriptedCalendarSyncRepository(events: [_dentist])
        ..streamGate = Completer<void>();
      final h = HomeHarness(
        events: [_dentist],
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(eventsApp(h.container));

      expect(h.events.isFirstLoad, isTrue);
      await tester.pump(AppMotion.skeletonDelay - _ms(1));
      expect(find.byType(EventsSkeleton), findsNothing, reason: 'at 149 ms');
      await tester.pump(_ms(2));
      expect(find.byType(EventsSkeleton), findsOneWidget, reason: 'at 151 ms');

      await tester.pump(_ms(50));
      repo.streamGate!.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(EventsSkeleton), findsOneWidget, reason: 'min show');
      await tester.pump(AppMotion.skeletonMinShow - _ms(100));
      expect(find.byType(EventsSkeleton), findsOneWidget, reason: 'at 299 ms');
      await tester.pump(_ms(150));
      expect(find.byType(EventsSkeleton), findsNothing);
      expect(find.text('Dentist Appointment'), findsOneWidget);

      // With cached data the list shows at once, whatever the sync does.
      repo.refreshGate = Completer<void>();
      unawaited(h.events.refresh());
      await tester.pump();
      expect(h.events.isRefreshing, isTrue);
      expect(h.events.isFirstLoad, isFalse);
      expect(find.byType(EventsSkeleton), findsNothing);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      repo.refreshGate!.complete();
      await tester.pumpAndSettle();
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-19: Delete in the detail asks to confirm; on confirm both '
        'sheets close, the event leaves the state at once and the toast '
        '"Event deleted" shows a 48 dp Undo', (tester) async {
      final log = AnnouncementLog(tester);
      final handle = tester.ensureSemantics();
      final repo = ScriptedCalendarSyncRepository(events: [_dentist]);
      final h = HomeHarness(
        events: [_dentist],
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      await pumpEventsPage(tester, h.container);
      await tester.tap(_row('dentist'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(_button(_l10n.eventDetailDelete));
      await tester.tap(_button(_l10n.eventDetailDelete));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.eventsDeleteConfirmTitle), findsOneWidget);
      expect(repo.deleteCalls, isEmpty);

      await tester.tap(_button(_l10n.eventsDeleteConfirmAction));
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailSheet), findsNothing);
      expect(find.text(_l10n.eventsDeleteConfirmTitle), findsNothing);
      expect(
        h.container.read(eventsProvider).any((e) => e.id == 'dentist'),
        isFalse,
      );
      expect(_row('dentist'), findsNothing);
      expect(find.text(_l10n.eventDeletedToast), findsOneWidget);
      expect(
        tester.getSize(_button(_l10n.eventUndoAction)).height,
        greaterThanOrEqualTo(48),
      );
      expect(repo.deleteCalls, isEmpty, reason: 'delayed, not sent yet');
      expect(
        log.entries.map((e) => e.message),
        contains(_l10n.eventDeletedAnnouncement),
      );
      final labels = [
        for (final n in semanticsNodesWhere(tester, (_, d) => true))
          for (final id in n.getSemanticsData().customSemanticsActionIds ?? [])
            CustomSemanticsAction.getAction(id)!.label,
      ];
      expect(labels, contains(_l10n.eventsUndoDeleteAction));
      handle.dispose();
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-20: the hiding lives in the Events state (list, Home and the '
        'reminder plan read it), Undo returns every field and focuses the '
        'row, otherwise the toast end commits; a failed commit restores the '
        'event and shows the error toast', (tester) async {
      final repo = ScriptedCalendarSyncRepository(
        events: [_dentist, _pharmacy],
      );
      final h = HomeHarness(
        events: [_dentist, _pharmacy],
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      await pumpEventsPage(tester, h.container);
      expect(h.ids, containsAll(['dentist', 'pharmacy']));

      startEventDelete(h.container, _l10n, _dentist);
      await tester.pump();
      expect(h.ids, ['pharmacy'], reason: 'Home reads the same state');
      expect(_row('dentist'), findsNothing);

      await tester.pump(_ms(500));
      await tester.tap(_button(_l10n.eventUndoAction));
      await tester.pumpAndSettle();
      expect(h.events.events.firstWhere((e) => e.id == 'dentist'), _dentist);
      expect(
        FocusManager.instance.primaryFocus!.context!
            .findAncestorWidgetOfExactType<EventRow>()
            ?.title,
        'Dentist Appointment',
      );
      expect(repo.deleteCalls, isEmpty);

      startEventDelete(h.container, _l10n, _pharmacy);
      await tester.pump(const Duration(seconds: 6));
      expect(repo.deleteCalls.map((e) => e.id), ['pharmacy']);

      repo.writeFailure = const AppFailure.server();
      startEventDelete(h.container, _l10n, _dentist);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(AppMotion.fast + _ms(50));
      await tester.pump(AppMotion.medium);
      expect(
        h.container.read(eventsProvider).any((e) => e.id == 'dentist'),
        isTrue,
      );
      expect(find.text(_l10n.eventDeleteFailed), findsOneWidget);
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-21: the offline warning and the sync-failed banner: at most '
        'one, Retry runs refresh() and the banner clears on success', (
      tester,
    ) async {
      final repo = ScriptedCalendarSyncRepository(events: [_dentist])
        ..failuresByCalendar = {
          'a': const AppFailure.offline(),
          'b': const AppFailure.server(),
        };
      final h = HomeHarness(
        events: [_dentist],
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      await pumpEventsPage(tester, h.container);
      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text(_l10n.eventsSyncFailed), findsOneWidget);
      expect(find.text(_l10n.eventsOffline), findsNothing);
      final before = repo.refreshes.length;

      repo.failuresByCalendar = null;
      await tester.tap(_button(_l10n.eventsSyncRetry));
      await tester.pumpAndSettle();
      expect(repo.refreshes.length, before + 1);
      expect(find.byType(AppBanner), findsNothing);

      repo.failuresByCalendar = {'a': const AppFailure.offline()};
      await h.events.refresh();
      await tester.pumpAndSettle();
      expect(find.byType(AppBanner), findsOneWidget);
      expect(
        find.text(_l10n.eventsOffline),
        findsNothing,
        reason: 'with last sync',
      );
      expect(find.textContaining('Offline · Last updated'), findsOneWidget);
      await drainEventsTimers(tester, h.container);
    });

    testWidgets('V-EV-22: a reminder tap (/events/:id) opens that event\'s '
        'detail sheet over the Events branch', (tester) async {
      A11yAnnouncer.reset();
      final h = _harness([_dentist, _pharmacy]);
      await pumpAppAt(tester, h.container);

      await goTo(tester, h.container, AppRoutes.eventReminder('pharmacy'));

      expect(find.byType(EventDetailSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(EventDetailSheet),
          matching: find.text('Pharmacy Pickup'),
        ),
        findsOneWidget,
      );
      expect(currentLocation(h.container), startsWith(AppRoutes.events));
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-23: the editor header: Cancel and Save are 48 high text '
        'buttons on one row with the title between; from 1.3 the title moves '
        'under the buttons', (tester) async {
      late HomeHarness h;
      Future<void> openAt(double scale) async {
        h = _harness(const []);
        await pumpEventsPage(
          tester,
          h.container,
          size: const Size(800, 2400),
          textScale: scale,
        );
        await _tapAdd(tester);
        await tester.pumpAndSettle();
      }

      await openAt(1.0);
      var cancel = tester.getRect(_button(_l10n.commonCancel));
      var save = tester.getRect(_button(_l10n.commonSave));
      var title = tester.getRect(
        _inEditor(find.text(_l10n.eventEditorNewTitle)),
      );
      expect(cancel.height, greaterThanOrEqualTo(48));
      expect(save.height, greaterThanOrEqualTo(48));
      expect(cancel.top, save.top, reason: 'one row');
      expect(cancel.left, lessThan(save.left));
      expect(title.center.dx, greaterThan(cancel.center.dx));
      expect(title.center.dx, lessThan(save.center.dx));
      expect(
        title.top,
        lessThan(cancel.bottom),
        reason: 'between the buttons, not under them',
      );

      await openAt(2.0);
      cancel = tester.getRect(_button(_l10n.commonCancel));
      save = tester.getRect(_button(_l10n.commonSave));
      title = tester.getRect(_inEditor(find.text(_l10n.eventEditorNewTitle)));
      expect(cancel.top, save.top, reason: 'the buttons stay on one row');
      expect(title.top, greaterThanOrEqualTo(cancel.bottom));
      expect(tester.takeException(), isNull);
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-24: day headers are headings, rows read the title first, '
        'Save exposes its disabled state and the editor is a modal route '
        'named by its title', (tester) async {
      final handle = tester.ensureSemantics();
      final h = _harness([_dentist, pastWindowAllDayEvent]);
      await pumpEventsPage(tester, h.container);

      final headings = semanticsNodesWhere(
        tester,
        (_, d) => d.flagsCollection.isHeader,
      ).map((n) => n.getSemanticsData().label);
      expect(headings, contains('Today · Sun, Nov 15'));
      expect(
        tester
            .getSemantics(
              find.bySemanticsLabel(RegExp('^Dentist Appointment, ')),
            )
            .label,
        'Dentist Appointment, 9:45 – 10:30 AM, 123 Main St, Suite 400, '
        '18 minutes by car',
      );
      expect(
        _readingOrder(tester)
            .indexWhere((l) => l.startsWith('Dentist Appointment, ')),
        isNonNegative,
      );

      await _tapAdd(tester);
      await tester.pumpAndSettle();
      final route = tester
          .getSemantics(find.byType(SheetContainer))
          .getSemanticsData();
      expect(route.label, _l10n.eventEditorNewTitle);
      expect(route.flagsCollection.namesRoute, isTrue);
      expect(route.flagsCollection.scopesRoute, isTrue);
      final save = tester
          .getSemantics(_button(_l10n.commonSave))
          .getSemanticsData();
      expect(save.flagsCollection.isEnabled, Tristate.isFalse);
      expect(save.hint, _l10n.eventEditorSaveHint);

      await tester.enterText(find.byType(TextField).first, 'Lunch');
      await tester.pump();
      expect(
        tester
            .getSemantics(_button(_l10n.commonSave))
            .getSemanticsData()
            .flagsCollection
            .isEnabled,
        Tristate.isTrue,
      );
      handle.dispose();
      await drainEventsTimers(tester, h.container);
    });

    _t('V-EV-25: the permission empty state replaces the list without a '
        'banner (R26) and "No events scheduled" shows for an empty list '
        '(R6)', (tester) async {
      final repo = ScriptedCalendarSyncRepository()
        ..failuresByCalendar = {'c': const AppFailure.offline()};
      final h = HomeHarness(
        events: [_dentist.copyWith(calendarId: 'apple_personal')],
        activeSource: CalendarSource.apple,
        calendarPermission: CalendarPermissionState.denied,
        overrides: [calendarSyncRepositoryProvider.overrideWithValue(repo)],
      );
      await pumpEventsPage(tester, h.container);

      expect(find.text(_l10n.eventsPermissionDenied), findsOneWidget);
      expect(find.text(_l10n.eventsPermissionFix), findsOneWidget);
      expect(find.byType(AppBanner), findsNothing);
      expect(_row('dentist'), findsNothing);

      h.permissions.calendar = CalendarPermissionState.fullAccess;
      await tester.pumpAndSettle();
      expect(find.text(_l10n.eventsPermissionDenied), findsNothing);
      expect(find.text(_l10n.eventsEmptyTitle), findsOneWidget);
      expect(find.text(_l10n.eventsEmptyBody), findsOneWidget);
      await drainEventsTimers(tester, h.container);
    });
  });

  // =====================================================================
  // A11Y rules for the list
  // =====================================================================
  group('A11Y-EV list rules', () {
    _t('A11Y-EV-2: a row is one button of at least 76 dp that reads '
        '"<title>, <time>, <location>, <n> minutes by <mode>" with a read-only '
        'or Group suffix', (tester) async {
      final handle = tester.ensureSemantics();
      final h = _harness([
        _dentist,
        fixtureEvent(
          id: 'locked',
          title: 'Subscribed',
          startsAt: fixtureDay(0, 12),
          endsAt: fixtureDay(0, 13),
          isWritable: false,
        ),
      ]);
      await pumpEventsPage(tester, h.container);

      final dentist = tester.getSemantics(
        find.bySemanticsLabel(RegExp('^Dentist Appointment, ')),
      );
      expect(dentist.flagsCollection.isButton, isTrue);
      expect(dentist.rect.height, greaterThanOrEqualTo(76));
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(RegExp('^Subscribed, ')))
            .label,
        'Subscribed, 12:00 – 1:00 PM, ${_l10n.uiReadOnly}',
      );
      handle.dispose();
      await drainEventsTimers(tester, h.container);
    });
  });

  // =====================================================================
  // Old rules kept for the list and its data (spec 5.4)
  // =====================================================================
  group('Window, grouping, sorting', () {
    test(
      'R1: lists events starting in [today 00:00, today+30 23:59:59.999]',
      () {
        final h = _harness([
          todayMidnightEvent,
          finishedEarlierTodayEvent,
          windowEndEvent,
          afterWindowEvent,
        ]);
        expect(_ids(h.events), [
          'today-midnight',
          'finished-earlier-today',
          'window-end',
        ]);
      },
    );

    test('R2: lists events overlapping the window, spanning events started '
        'before today', () {
      final h = _harness([
        multiDayStartedYesterdayEvent,
        beforeWindowEvent,
        overnightEvent,
      ]);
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
      final h = _harness([
        timedSameStartEvent,
        sameStartLongEvent,
        allDaySameStartEvent,
        sameStartShortEvent,
        early,
      ]);
      expect(_ids(h.events), [
        'early',
        'all-day-same-start',
        'timed-same-start',
        'same-start-short',
        'same-start-long',
      ]);
    });

    test('R3: within a day all-day events sort first, ahead of a timed event '
        'that started the day before', () {
      final h = _harness([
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
      ]);
      final today = h.events.groupedEvents.first;
      expect(today.dateKey, '2026-11-15');
      expect(today.events.map((e) => e.id), [
        'all-day-today',
        'in-progress-yesterday',
        'timed-today',
      ]);
    });

    test('R4: groups by local date, repeating all-day and multi-day events '
        'on every spanned day', () {
      final h = _harness([multiDayFutureAllDayEvent, overnightEvent]);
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

    test('R4: a timed event crossing one midnight is listed once, under its '
        'start day', () {
      final h = _harness([oneMidnightTimedEvent, overnightEvent]);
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

    test('R4: a timed event crossing two midnights is listed on every day '
        'it covers', () {
      final h = _harness([multiDayTimedEvent]);
      final keys = h.events.groupedEvents.map((g) => g.dateKey).toList();
      expect(keys, ['2026-11-16', '2026-11-17', '2026-11-18']);
    });

    test('R5: header label is Today/Tomorrow plus EEE, MMM d, else EEE, '
        'MMM d', () {
      final h = _harness([
        for (final (id, day) in [('a', 0), ('b', 1), ('c', 2), ('d', 30)])
          fixtureEvent(
            id: id,
            startsAt: fixtureDay(day, 14, 0),
            endsAt: fixtureDay(day, 15, 0),
          ),
      ]);
      expect(h.events.groupedEvents.map((g) => g.headerLabel), [
        'Today · Sun, Nov 15',
        'Tomorrow · Mon, Nov 16',
        'Tue, Nov 17',
        'Tue, Dec 15',
      ]);
    });

    _t('R5: the page shows the same labels in its day headers', (tester) async {
      final h = _harness([
        for (final (id, day) in [('a', 0), ('b', 1), ('c', 2)])
          fixtureEvent(
            id: id,
            startsAt: fixtureDay(day, 14, 0),
            endsAt: fixtureDay(day, 15, 0),
          ),
      ]);
      await pumpEventsPage(tester, h.container);
      for (final label in const [
        'Today · Sun, Nov 15',
        'Tomorrow · Mon, Nov 16',
        'Tue, Nov 17',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
    });

    _t('R6: with no events shows the empty state with icon and both '
        'messages', (tester) async {
      final h = _harness(const []);
      expect(h.events.groupedEvents, isEmpty);
      await pumpEventsPage(tester, h.container);
      expect(find.byIcon(AppIcons.calendar.regular), findsOneWidget);
      expect(find.text('No events scheduled'), findsOneWidget);
      expect(
        find.text(
          'Your upcoming appointments for the next 30 days will appear here.',
        ),
        findsOneWidget,
      );
    });

    test('R7: returns unmodifiable lists and notifies on mutations and '
        'settings', () async {
      final h = _harness([locatedEvent]);
      expect(() => h.events.events.add(locatedEvent), throwsUnsupportedError);
      final groups = h.events.groupedEvents;
      expect(() => groups.add(groups.first), throwsUnsupportedError);
      expect(
        () => groups.first.events.add(locatedEvent),
        throwsUnsupportedError,
      );

      var notifications = 0;
      h.container.listen(eventsProvider, (_, _) => notifications++);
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
    });
  });

  group('Calendar source and selection', () {
    test('R9: lists only active source primary/extra calendars plus all '
        'group events', () {
      final h = _harness([
        appleEvent,
        googleHolidaysEvent,
        googlePrimaryEvent,
        groupLocatedEvent,
      ]);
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
      final h = _harness(const []);
      expect(h.events.formatTimeRange(allDayExclusiveEndEvent), 'All day');
      expect(h.events.formatTimeRange(allDaySameStartEvent), 'All day');
      h.settings.setUse24HourTime(true);
      expect(h.events.formatTimeRange(allDaySameStartEvent), 'All day');
    });

    _t('R10: the row of an all-day event shows "All day"', (tester) async {
      final h = _harness([allDayExclusiveEndEvent]);
      await pumpEventsPage(tester, h.container);
      expect(
        find.descendant(
          of: _row('all-day-exclusive'),
          matching: find.text(_l10n.eventsAllDay),
        ),
        findsOneWidget,
      );
    });

    test('R11: 12-hour range shows the meridiem once when shared, else '
        'twice', () {
      final h = _harness(const []);
      CalendarEvent at(int sh, int sm, int eh, int em) => fixtureEvent(
        id: 'x',
        startsAt: fixtureDay(1, sh, sm),
        endsAt: fixtureDay(1, eh, em),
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
    });

    test('R12: 24-hour range is zero-padded HH:mm – HH:mm', () {
      final h = _harness(const []);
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

    _t('R13: the detail sheet shows EEE, MMM d, yyyy of the start date plus '
        'the time range', (tester) async {
      final h = _harness([_dentist, multiDayTimedEvent]);
      await pumpEventsPage(tester, h.container);

      await tester.tap(_row('dentist'));
      await tester.pumpAndSettle();
      expect(find.text('Sun, Nov 15, 2026 · 9:45 – 10:30 AM'), findsOneWidget);
      await tester.tap(find.byTooltip(_l10n.commonClose));
      await tester.pumpAndSettle();

      await tester.tap(_row('multi-day-timed').first);
      await tester.pumpAndSettle();
      // Multi-day event: only the start date is shown.
      expect(find.text('Mon, Nov 16, 2026 · 10:00 – 11:00 AM'), findsOneWidget);
      await drainEventsTimers(tester, h.container);
    });

    _t('R14: the editor shows the start and end time per the 24-hour '
        'setting', (tester) async {
      final h = _harness(const []);
      await pumpEventsPage(tester, h.container);

      await _tapAdd(tester);
      await tester.pumpAndSettle();
      expect(_inEditor(find.text('10:00 AM')), findsOneWidget);
      expect(_inEditor(find.text('10:45 AM')), findsOneWidget);
      await tester.tap(_button(_l10n.commonCancel));
      await tester.pumpAndSettle();

      h.settings.setUse24HourTime(true);
      await tester.pumpAndSettle();
      await _tapAdd(tester);
      await tester.pumpAndSettle();
      expect(_inEditor(find.text('10:00')), findsOneWidget);
      expect(_inEditor(find.text('10:45')), findsOneWidget);
      await drainEventsTimers(tester, h.container);
    });

    _t('R15: a row shows the time range and the location on their own '
        'lines; a blank location shows none', (tester) async {
      final h = _harness([_dentist, blankLocationEvent]);
      await pumpEventsPage(tester, h.container);

      final withLocation = find.descendant(
        of: _row('dentist'),
        matching: find.text('123 Main St, Suite 400'),
      );
      expect(withLocation, findsOneWidget);
      expect(
        tester.getTopLeft(withLocation).dy,
        greaterThan(
          tester
              .getTopLeft(
                find.descendant(
                  of: _row('dentist'),
                  matching: find.text('9:45 – 10:30 AM'),
                ),
              )
              .dy,
        ),
      );
      final blank = find.descendant(
        of: _row('blank-location'),
        matching: find.byType(Text),
      );
      // Time and title only (the blank location is not shown).
      expect(blank, findsNWidgets(2));
      expect(find.text('10:00 – 11:00 AM'), findsOneWidget);
    });
  });

  group('Travel mode and ETA', () {
    test('R19: setTravelModeOverride stores the mode, null clears, an unknown '
        'id is a no-op, and the derived ETA follows', () async {
      final h = _harness([
        locatedEvent,
        noLocationEvent,
        blankLocationEvent,
        readOnlyLocatedEvent,
      ]);
      // Let the refresh that starts when the notifier is built finish (it
      // publishes when it starts and ends).
      await pumpEventQueue();
      var notifications = 0;
      h.container.listen(eventsProvider, (_, _) => notifications++);
      CalendarEvent byId(String id) =>
          h.events.events.firstWhere((e) => e.id == id);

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
        final e = byId('located');
        expect(e.travelModeOverride, entry.key);
        expect(h.events.etaMinutes(e), entry.value, reason: entry.key.name);
      }

      // Null clears the override; ETA is for the default mode.
      h.settings.setDefaultTravelMode(TravelMode.walking);
      await h.events.setTravelModeOverride('located', null);
      var e = byId('located');
      expect(e.travelModeOverride, isNull);
      expect(h.events.etaMinutes(e), 38);

      // Blank or missing location: ETA is null.
      await h.events.setTravelModeOverride('no-location', TravelMode.transit);
      expect(h.events.etaMinutes(byId('no-location')), isNull);
      await h.events.setTravelModeOverride(
        'blank-location',
        TravelMode.transit,
      );
      expect(h.events.etaMinutes(byId('blank-location')), isNull);

      // Works on read-only events.
      await h.events.setTravelModeOverride(
        'read-only-located',
        TravelMode.transit,
      );
      e = byId('read-only-located');
      expect(e.travelModeOverride, TravelMode.transit);
      expect(h.events.etaMinutes(e), 24);
    });

    _t('R19: the row ETA is derived from the estimator for override ?? '
        'default mode and the location, not stored', (tester) async {
      final stub = _StubEtaEstimator();
      final h = _harness([
        _located('a', 'Alpha'),
        fixtureEvent(
          id: 'blank',
          title: 'Blank',
          location: '  ',
          startsAt: fixtureDay(0, 12),
          endsAt: fixtureDay(0, 13),
        ),
      ], eta: stub);
      await pumpEventsPage(tester, h.container);

      // Default mode (driving): the estimator's value.
      expect(find.text('7 min'), findsOneWidget);
      expect(_etaBadges, findsOneWidget, reason: 'blank location: no ETA');
      expect(
        stub.calls.any(
          (c) => c.destination == '1 Test Rd' && c.mode == TravelMode.driving,
        ),
        isTrue,
      );

      await h.events.setTravelModeOverride('a', TravelMode.walking);
      await tester.pumpAndSettle();
      expect(find.text('9 min'), findsOneWidget);
      expect(find.byIcon(AppIcons.walk.regular), findsOneWidget);

      await h.events.setTravelModeOverride('a', null);
      await tester.pumpAndSettle();
      expect(find.text('7 min'), findsOneWidget);
    });

    _t('R20: the row ETA follows the default mode when it changes and has '
        'no override', (tester) async {
      final h = _harness([
        _located('a', 'Alpha'),
        _located(
          'b',
          'Beta',
          day: 1,
        ).copyWith(travelModeOverride: TravelMode.cycling),
      ], eta: _StubEtaEstimator());
      await pumpEventsPage(tester, h.container);
      expect(find.text('7 min'), findsOneWidget);
      expect(find.text('13 min'), findsOneWidget);

      h.settings.setDefaultTravelMode(TravelMode.walking);
      await tester.pumpAndSettle();
      expect(find.text('9 min'), findsOneWidget); // follows the new default
      expect(find.text('7 min'), findsNothing);
      expect(find.text('13 min'), findsOneWidget); // override unchanged
      expect(find.byIcon(AppIcons.walk.regular), findsOneWidget);
    });

    _t('R21: sample events carry no hard-coded ETA; the demo shows '
        'fixed-table values', (tester) async {
      final h = _harness(storyboardSampleEvents());
      await pumpEventsPage(tester, h.container);
      expect(find.text('18 min'), findsWidgets); // default mode driving
      expect(find.text('20 min'), findsNothing); // old hard-coded PT value
      expect(find.text('12 min'), findsNothing); // old hard-coded care-team
    });

    _t('R22: the trailing badge is read-only, then group, then the ETA, '
        'else none', (tester) async {
      final h = _harness([
        readOnlyLocatedEvent,
        groupLocatedEvent,
        locatedEvent.copyWith(travelModeOverride: TravelMode.walking),
        noLocationEvent,
      ]);
      await pumpEventsPage(tester, h.container);
      Finder inRow(String id, Finder f) =>
          find.descendant(of: _row(id), matching: f);

      expect(
        inRow('read-only-located', find.byIcon(AppIcons.lock.regular)),
        findsOneWidget,
      );
      expect(
        inRow('read-only-located', find.text('Read-only')),
        findsOneWidget,
      );
      expect(
        inRow('read-only-located', find.textContaining(' min')),
        findsNothing,
      );
      expect(inRow('group-located', find.text('Group')), findsOneWidget);
      expect(inRow('group-located', find.textContaining(' min')), findsNothing);
      expect(inRow('located', find.text('38 min')), findsOneWidget);
      expect(
        inRow('located', find.byIcon(AppIcons.walk.regular)),
        findsOneWidget,
      );
      expect(inRow('no-location', find.textContaining(' min')), findsNothing);
      expect(inRow('no-location', find.text('Read-only')), findsNothing);
      expect(inRow('no-location', find.text('Group')), findsNothing);
      expect(
        inRow('no-location', find.byIcon(AppIcons.lock.regular)),
        findsNothing,
      );
    });

    _t('R22: an event whose estimator answer is null shows no ETA badge '
        '(default estimator or no estimate)', (tester) async {
      final h = _harness([
        _located('a', 'Alpha'),
      ], eta: const _NullEtaEstimator());
      await pumpEventsPage(tester, h.container);
      expect(_etaBadges, findsNothing);
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('1 Test Rd'), findsOneWidget, reason: 'location stays');
    });
  });

  group('Permissions', () {
    _t('R26: Apple Calendar: non-full OS access replaces the list and banner '
        'with a permission empty state carrying Fix or Allow', (tester) async {
      final h = HomeHarness(
        events: [_dentist.copyWith(calendarId: 'apple_personal')],
        activeSource: CalendarSource.apple,
        calendarPermission: CalendarPermissionState.writeOnly,
      );
      await pumpEventsPage(tester, h.container);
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
        find.text('NavigateMyDay needs your calendar to show upcoming events.'),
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
      await drainEventsTimers(tester, h.container);
    });

    _t('R26: Apple Calendar: Fix opens the recovery sheet and full access '
        'brings the list back', (tester) async {
      final h = HomeHarness(
        events: [_dentist.copyWith(calendarId: 'apple_personal')],
        activeSource: CalendarSource.apple,
        calendarPermission: CalendarPermissionState.denied,
      );
      await pumpEventsPage(tester, h.container);
      await tester.tap(find.text('Fix'));
      await tester.pumpAndSettle();
      expect(find.byType(PermissionRecoverySheet), findsOneWidget);

      h.permissions.calendar = CalendarPermissionState.fullAccess;
      await tester.pumpAndSettle();
      expect(find.text('Fix'), findsNothing);
      expect(find.text('Dentist Appointment'), findsOneWidget);
      await drainEventsTimers(tester, h.container);
    });
  });

  group('Create defaults and the clock', () {
    _t('R27: a new event defaults to the next whole hour of now with 45 '
        'minutes duration', (tester) async {
      final h = _harness(const []);
      await pumpEventsPage(tester, h.container);
      await _tapAdd(tester);
      await tester.pumpAndSettle();
      expect(_inEditor(find.text('10:00 AM')), findsOneWidget);
      expect(_inEditor(find.text('10:45 AM')), findsOneWidget);
      expect(_inEditor(find.text('Sun, Nov 15')), findsNWidgets(2));

      // 23:xx rolls over to the next day 00:00.
      final late = _harness(const [], now: DateTime(2026, 11, 15, 23, 30));
      await pumpEventsPage(tester, late.container);
      await _tapAdd(tester);
      await tester.pumpAndSettle();
      expect(_inEditor(find.text('12:00 AM')), findsOneWidget);
      expect(_inEditor(find.text('12:45 AM')), findsOneWidget);
      expect(_inEditor(find.text('Mon, Nov 16')), findsNWidgets(2));
      await drainEventsTimers(tester, late.container);
    });

    _t('R28: on app resume now is re-read from the clock; window, '
        'Today/Tomorrow labels and editor defaults follow', (tester) async {
      final clock = MutableClock(eventsFixtureNow);
      final h = _harness([
        _located('d0', 'Today ev'),
        _located('d1', 'Next ev', day: 1),
        _located('d2', 'Later ev', day: 2),
      ], clock: clock);
      await _pumpWithRefresher(tester, h);
      expect(find.text('Today · Sun, Nov 15'), findsOneWidget);
      expect(find.text('Today ev'), findsOneWidget);

      clock.current = DateTime(2026, 11, 16, 9);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      _resumeApp(tester);
      await tester.pumpAndSettle();

      expect(find.text('Today · Mon, Nov 16'), findsOneWidget);
      expect(find.text('Tomorrow · Tue, Nov 17'), findsOneWidget);
      expect(find.text('Today ev'), findsNothing); // before the new window

      await _tapAdd(tester);
      await tester.pumpAndSettle();
      expect(_inEditor(find.text('Mon, Nov 16')), findsNWidgets(2));
      await drainEventsTimers(tester, h.container);
    });

    _t('R28: at local midnight now is re-read from the clock and the labels '
        'roll over', (tester) async {
      final clock = MutableClock(DateTime(2026, 11, 15, 23, 59));
      final h = _harness([
        _located('d0', 'Today ev'),
        _located('d1', 'Next ev', day: 1),
      ], clock: clock);
      await _pumpWithRefresher(tester, h);
      expect(find.text('Today · Sun, Nov 15'), findsOneWidget);

      clock.current = DateTime(2026, 11, 16, 0, 0, 30);
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();

      expect(find.text('Today · Mon, Nov 16'), findsOneWidget);
      expect(find.text('Today ev'), findsNothing);
      await drainEventsTimers(tester, h.container);
    });

    test(
      'R28: without a resume or local midnight, now does not change',
      () async {
        final h = _harness(const []);
        final first = h.events.now;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(h.events.now, first);
      },
    );
  });
}

Finder get _etaBadges => find.textContaining(RegExp(r'^\d+ min$'));

CalendarEvent _located(String id, String title, {int day = 0}) => fixtureEvent(
  id: id,
  title: title,
  location: '1 Test Rd',
  startsAt: fixtureDay(day, 10),
  endsAt: fixtureDay(day, 11),
);
