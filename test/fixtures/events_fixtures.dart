import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_router.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/models/sync_outcome.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/sample_events.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';

/// Fixed "now" used by every Events test: Sunday 2026-11-15, 09:00 local.
final DateTime eventsFixtureNow = DateTime(2026, 11, 15, 9, 0);

/// Local midnight of [eventsFixtureNow].
final DateTime eventsFixtureToday = DateTime(2026, 11, 15);

/// Builds a day relative to [eventsFixtureToday] at the given time.
DateTime fixtureDay(
  int dayOffset, [
  int hour = 0,
  int minute = 0,
  int second = 0,
  int millisecond = 0,
]) => DateTime(2026, 11, 15 + dayOffset, hour, minute, second, millisecond);

/// Builds a [CalendarEvent] with sensible defaults (writable, Google primary).
///
/// [startsAt] and [endsAt] are given in local time (usually [fixtureDay]).
/// Timed events are stored as the equivalent UTC instants (R42); all-day
/// events stay local calendar dates with an exclusive end (R16, D3).
CalendarEvent fixtureEvent({
  required String id,
  String? title,
  String? location,
  required DateTime startsAt,
  required DateTime endsAt,
  bool isAllDay = false,
  String calendarId = 'google_primary',
  String calendarName = 'Primary',
  int colorValue = 0xFF2563EB,
  bool isWritable = true,
  String? groupName,
  TravelMode? travelModeOverride,
  double? latitude,
  double? longitude,
}) {
  return CalendarEvent(
    id: id,
    title: title ?? id,
    location: location,
    startsAt: isAllDay ? startsAt : startsAt.toUtc(),
    endsAt: isAllDay ? endsAt : endsAt.toUtc(),
    isAllDay: isAllDay,
    calendarId: calendarId,
    calendarName: calendarName,
    colorValue: colorValue,
    isWritable: isWritable,
    groupName: groupName,
    travelModeOverride: travelModeOverride,
    latitude: latitude,
    longitude: longitude,
  );
}

/// Timed event starting exactly at today 00:00.
CalendarEvent get todayMidnightEvent => fixtureEvent(
  id: 'today-midnight',
  startsAt: fixtureDay(0, 0, 0),
  endsAt: fixtureDay(0, 0, 30),
);

/// Timed event earlier today that has already finished at [eventsFixtureNow].
CalendarEvent get finishedEarlierTodayEvent => fixtureEvent(
  id: 'finished-earlier-today',
  startsAt: fixtureDay(0, 6, 0),
  endsAt: fixtureDay(0, 7, 0),
);

/// Last instant of the 30-day window (today + 30 days, 23:59:59.999).
CalendarEvent get windowEndEvent => fixtureEvent(
  id: 'window-end',
  startsAt: fixtureDay(30, 23, 59, 59, 999),
  endsAt: fixtureDay(31, 0, 30),
);

/// First instant after the window (today + 31 days, 00:00).
CalendarEvent get afterWindowEvent => fixtureEvent(
  id: 'after-window',
  startsAt: fixtureDay(31, 0, 0),
  endsAt: fixtureDay(31, 1, 0),
);

/// Last instant before the window (yesterday 23:59:59.999).
CalendarEvent get beforeWindowEvent => fixtureEvent(
  id: 'before-window',
  startsAt: fixtureDay(-1, 23, 59, 59, 999),
  endsAt: fixtureDay(0, 0, 30),
);

/// All-day multi-day event that started yesterday and ends tomorrow
/// (Google-style exclusive end: day after tomorrow 00:00).
CalendarEvent get multiDayStartedYesterdayEvent => fixtureEvent(
  id: 'multi-day-started-yesterday',
  title: 'Conference',
  startsAt: fixtureDay(-1),
  endsAt: fixtureDay(2),
  isAllDay: true,
);

/// All-day multi-day event starting tomorrow, spanning tomorrow, +2 and +3
/// (exclusive end +4 00:00).
CalendarEvent get multiDayFutureAllDayEvent => fixtureEvent(
  id: 'multi-day-future',
  title: 'Retreat',
  startsAt: fixtureDay(1),
  endsAt: fixtureDay(4),
  isAllDay: true,
);

/// Timed event that crosses midnight: today 22:00 to tomorrow 01:00.
CalendarEvent get overnightEvent => fixtureEvent(
  id: 'overnight',
  title: 'Night Shift',
  startsAt: fixtureDay(0, 22, 0),
  endsAt: fixtureDay(1, 1, 0),
);

/// Timed event that crosses two local midnights: day +1 10:00 to day +3
/// 11:00 (D2 follow-up: listed on days +1, +2 and +3).
CalendarEvent get multiDayTimedEvent => fixtureEvent(
  id: 'multi-day-timed',
  title: 'Trip',
  startsAt: fixtureDay(1, 10, 0),
  endsAt: fixtureDay(3, 11, 0),
);

/// All-day event tomorrow with Google-style exclusive end (+2 00:00).
CalendarEvent get allDayExclusiveEndEvent => fixtureEvent(
  id: 'all-day-exclusive',
  title: 'Birthday',
  startsAt: fixtureDay(1),
  endsAt: fixtureDay(2),
  isAllDay: true,
);

/// All-day event (writable): a local date at 00:00 with an exclusive end
/// (D3), same start as [timedSameStartEvent] (day +3 at 00:00).
CalendarEvent get allDaySameStartEvent => fixtureEvent(
  id: 'all-day-same-start',
  title: 'All Day Same Start',
  startsAt: fixtureDay(3),
  endsAt: fixtureDay(4),
  isAllDay: true,
);

/// Timed event with the same start as [allDaySameStartEvent], shorter end.
CalendarEvent get timedSameStartEvent => fixtureEvent(
  id: 'timed-same-start',
  title: 'Timed Same Start',
  startsAt: fixtureDay(3, 0, 0),
  endsAt: fixtureDay(3, 1, 0),
);

/// Two timed events with identical start and different ends.
CalendarEvent get sameStartShortEvent => fixtureEvent(
  id: 'same-start-short',
  startsAt: fixtureDay(4, 9, 0),
  endsAt: fixtureDay(4, 9, 30),
);

CalendarEvent get sameStartLongEvent => fixtureEvent(
  id: 'same-start-long',
  startsAt: fixtureDay(4, 9, 0),
  endsAt: fixtureDay(4, 10, 30),
);

/// Timed event with whitespace-only location.
CalendarEvent get blankLocationEvent => fixtureEvent(
  id: 'blank-location',
  title: 'Blank Location',
  location: '   ',
  startsAt: fixtureDay(5, 10, 0),
  endsAt: fixtureDay(5, 11, 0),
);

/// Writable timed event without any location.
CalendarEvent get noLocationEvent => fixtureEvent(
  id: 'no-location',
  title: 'No Location Event',
  startsAt: fixtureDay(5, 12, 0),
  endsAt: fixtureDay(5, 13, 0),
);

/// Read-only event with a location.
CalendarEvent get readOnlyLocatedEvent => fixtureEvent(
  id: 'read-only-located',
  title: 'Read Only Located',
  location: '1 Subscribed Way',
  startsAt: fixtureDay(6, 10, 0),
  endsAt: fixtureDay(6, 11, 0),
  isWritable: false,
);

/// Group event (local tag) with a location.
CalendarEvent get groupLocatedEvent => fixtureEvent(
  id: 'group-located',
  title: 'Group Located',
  location: 'Oak Clinic',
  startsAt: fixtureDay(6, 14, 0),
  endsAt: fixtureDay(6, 15, 0),
  calendarId: 'group_family_care',
  calendarName: 'Family Care',
  colorValue: 0xFF0D9488,
  groupName: 'Family Care',
);

/// Writable timed event with a location (fixed-table ETA: driving 18).
CalendarEvent get locatedEvent => fixtureEvent(
  id: 'located',
  title: 'Located Event',
  location: '10 Test Street',
  startsAt: fixtureDay(7, 10, 0),
  endsAt: fixtureDay(7, 11, 0),
);

/// Writable all-day event (for editor tests).
CalendarEvent get writableAllDayEvent => fixtureEvent(
  id: 'writable-all-day',
  title: 'Writable All Day',
  startsAt: fixtureDay(8),
  endsAt: fixtureDay(9),
  isAllDay: true,
);

/// Writable event whose end is before its start (bad data).
CalendarEvent get endBeforeStartEvent => fixtureEvent(
  id: 'end-before-start',
  title: 'End Before Start',
  startsAt: fixtureDay(9, 10, 0),
  endsAt: fixtureDay(9, 9, 0),
);

/// Writable event with equal start and end (zero duration).
CalendarEvent get zeroDurationEvent => fixtureEvent(
  id: 'zero-duration',
  title: 'Zero Duration',
  startsAt: fixtureDay(10, 10, 0),
  endsAt: fixtureDay(10, 10, 0),
);

/// Timed event that crosses exactly one midnight with a later end time than
/// start time: day +1 10:00 to day +2 11:00 (listed once, on day +1).
CalendarEvent get oneMidnightTimedEvent => fixtureEvent(
  id: 'one-midnight',
  title: 'Overnight Stay',
  startsAt: fixtureDay(1, 10, 0),
  endsAt: fixtureDay(2, 11, 0),
);

/// Timed event that started yesterday 20:00 and ends today 10:00 (still
/// running at [eventsFixtureNow]).
CalendarEvent get inProgressStartedYesterdayEvent => fixtureEvent(
  id: 'in-progress-yesterday',
  title: 'Overnight Watch',
  startsAt: fixtureDay(-1, 20, 0),
  endsAt: fixtureDay(0, 10, 0),
);

/// All-day event with zero length (start == end).
CalendarEvent get zeroLengthAllDayEvent => fixtureEvent(
  id: 'zero-length-all-day',
  title: 'Zero Length',
  startsAt: fixtureDay(2),
  endsAt: fixtureDay(2),
  isAllDay: true,
);

/// All-day event that ended before today (exclusive end = today 00:00).
CalendarEvent get endedAllDayEvent => fixtureEvent(
  id: 'ended-all-day',
  title: 'Ended',
  startsAt: fixtureDay(-3),
  endsAt: fixtureDay(0),
  isAllDay: true,
);

/// All-day event running past the window end: day +29 to day +34 (exclusive).
CalendarEvent get pastWindowAllDayEvent => fixtureEvent(
  id: 'past-window-all-day',
  title: 'Long Holiday',
  startsAt: fixtureDay(29),
  endsAt: fixtureDay(34),
  isAllDay: true,
);

/// Event on an Apple calendar (not part of the default Google source).
CalendarEvent get appleEvent => fixtureEvent(
  id: 'apple-event',
  title: 'Apple Event',
  startsAt: fixtureDay(1, 10, 0),
  endsAt: fixtureDay(1, 11, 0),
  calendarId: 'apple_work',
  calendarName: 'Work',
);

/// Event on a Google calendar that is neither primary nor an extra.
CalendarEvent get googleHolidaysEvent => fixtureEvent(
  id: 'google-holidays-event',
  title: 'Google Holidays Event',
  startsAt: fixtureDay(1, 10, 0),
  endsAt: fixtureDay(1, 11, 0),
  calendarId: 'google_holidays',
  calendarName: 'Holidays',
  isWritable: false,
);

/// Event on the Google primary calendar.
CalendarEvent get googlePrimaryEvent => fixtureEvent(
  id: 'google-primary-event',
  title: 'Google Primary Event',
  startsAt: fixtureDay(1, 12, 0),
  endsAt: fixtureDay(1, 13, 0),
);

/// The storyboard sample events (from `lib/data/fakes/`) relative to
/// [eventsFixtureNow].
List<CalendarEvent> storyboardSampleEvents() =>
    buildSampleEvents(eventsFixtureNow);

// ---------------------------------------------------------------------------
// Events v2 list, pending delete and sync status (R6-5a)
// ---------------------------------------------------------------------------

/// A writable timed event today at [hour]:[minute] with every field set, so a
/// test can tell that Undo restores all of them (V-EV-20).
CalendarEvent pendingDeleteFixtureEvent({
  String id = 'pd-dentist',
  String title = 'Dentist Appointment',
  int hour = 10,
}) => fixtureEvent(
  id: id,
  title: title,
  location: '123 Main St, Suite 400',
  startsAt: fixtureDay(0, hour),
  endsAt: fixtureDay(0, hour + 1),
  calendarName: 'Personal',
  colorValue: 0xFF123456,
  travelModeOverride: TravelMode.walking,
);

/// A [FakeCalendarSyncRepository] a test can steer:
///
/// - [streamGate]: the cache stream emits only after it completes (the first
///   load is pending).
/// - [refreshGate]: [refresh] waits for it (a refresh is in flight).
/// - [failuresByCalendar]: when set, [refresh] reports exactly these failures
///   (mixed kinds per calendar) instead of one failure for every calendar.
/// - [deleteGate]: [deleteEvent] waits for it (a commit is in flight).
/// - [lagDeletes]: [deleteEvent] answers `Ok` but the cache keeps the event
///   until [applyDeletes] (the source has not dropped it yet).
/// - [deleteError]: [deleteEvent] throws it (a broken repository).
/// - [writeFailure] (inherited): every write returns it.
class ScriptedCalendarSyncRepository extends FakeCalendarSyncRepository {
  ScriptedCalendarSyncRepository({super.events, super.clock});

  Completer<void>? streamGate;
  Completer<void>? refreshGate;
  Completer<void>? deleteGate;
  Map<String, AppFailure>? failuresByCalendar;
  bool lagDeletes = false;
  Object? deleteError;

  /// Events passed to [deleteEvent], in order.
  final List<CalendarEvent> deleteCalls = [];

  final List<CalendarEvent> _lagged = [];

  @override
  Stream<List<CalendarEvent>> watchEvents(
    CalendarSource source,
    Set<String> calendarIds,
  ) async* {
    final gate = streamGate;
    if (gate != null) await gate.future;
    yield* super.watchEvents(source, calendarIds);
  }

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) async {
    final gate = refreshGate;
    if (gate != null) await gate.future;
    final scripted = failuresByCalendar;
    if (scripted != null) {
      refreshes.add((source: source, calendarIds: Set.of(calendarIds)));
      return SyncOutcome(
        failures: scripted,
        anySucceeded: false,
        lastSuccessAt: null,
      );
    }
    return super.refresh(source, calendarIds, nowUtc: nowUtc);
  }

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) async {
    deleteCalls.add(event);
    final gate = deleteGate;
    if (gate != null) await gate.future;
    final error = deleteError;
    if (error != null) throw error;
    if (writeFailure != null) return super.deleteEvent(event);
    if (lagDeletes) {
      _lagged.add(event);
      return const Ok<void, AppFailure>(null);
    }
    return super.deleteEvent(event);
  }

  /// Drops the events whose delete was answered under [lagDeletes] from the
  /// cache, so the stream emits without them.
  Future<void> applyDeletes() async {
    final lagged = List<CalendarEvent>.of(_lagged);
    _lagged.clear();
    for (final event in lagged) {
      await super.deleteEvent(event);
    }
  }
}

/// `MaterialApp` for [EventsPage] over [container], as the shell mounts it:
/// the root navigator key (sheets and the delete-flow announcements use it),
/// the app's `ToastHost` over the toast controller of [container], and an
/// optional [NavPillClearance].
///
/// [persistentToasts] is the "Always show navigation" setting (V-SYS-6).
Widget eventsApp(
  ProviderContainer container, {
  double textScale = 1.0,
  ThemeData? theme,
  double clearance = 0,
  bool persistentToasts = false,
  Widget page = const EventsPage(),
}) {
  Widget body = page;
  if (clearance > 0) {
    body = NavPillClearance(extent: clearance, child: body);
  }
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      navigatorKey: rootNavigatorKey,
      theme: theme ?? AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: ToastHost(
          controller: container.read(toastControllerProvider),
          bottomClearance: clearance,
          persistentTasks: persistentToasts,
          child: child!,
        ),
      ),
      home: Scaffold(body: body),
    ),
  );
}

/// Pumps [eventsApp] on a phone-sized surface and settles (or pumps one
/// second when [settle] is false, for a page that never settles).
Future<void> pumpEventsPage(
  WidgetTester tester,
  ProviderContainer container, {
  double textScale = 1.0,
  ThemeData? theme,
  Size size = const Size(800, 1400),
  double clearance = 0,
  bool persistentToasts = false,
  bool settle = true,
  Widget page = const EventsPage(),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  // Unmount any earlier tree first (a test may pump several).
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    eventsApp(
      container,
      textScale: textScale,
      theme: theme,
      clearance: clearance,
      persistentToasts: persistentToasts,
      page: page,
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Ends a test that showed toasts or announcements: drops the toast queue and
/// the announcer's dedupe timers so no timer is pending.
Future<void> drainEventsTimers(
  WidgetTester tester,
  ProviderContainer container,
) async {
  container.read(toastControllerProvider).clear();
  await tester.pump(const Duration(seconds: 2));
  A11yAnnouncer.reset();
}
