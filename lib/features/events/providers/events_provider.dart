import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/events/events_repository.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

part 'events_provider.g.dart';

/// Whether [event] belongs in the Events list and on Home (R9, D1, H-R2):
/// every group event (one with a `groupName`), plus events on [choice]'s
/// primary or extra calendars.
bool isEventVisible(CalendarEvent event, CalendarChoice choice) {
  if (event.groupName != null) return true;
  return event.calendarId == choice.primaryId ||
      choice.extraIds.contains(event.calendarId);
}

/// Events state: the stored events (unmodifiable, insertion order), plus the
/// derived views and mutations the Events screens use.
///
/// Events come from [eventsRepositoryProvider]. "Now" comes from
/// [currentNowProvider], refreshed on app resume and at local midnight
/// (R28); the notifier rebuilds when it changes. ETAs are derived on
/// read from [etaEstimatorProvider] ([etaMinutes]), never stored.
///
/// The getters ([events], [groupedEvents], [etaMinutes], ...) read the
/// snapshot taken by the last build or `_reload` (`state`), not the
/// repository; every mutation reloads that snapshot before notifying.
///
/// Listeners are notified on every successful mutation and on every settings
/// change (R7): the notifier listens to [settingsNotifierProvider] and
/// reloads, and likewise when the calendar catalog finishes loading.
@riverpod
class Events extends _$Events {
  late EventsRepository _repository;
  late EtaEstimator _eta;
  late DateTime _now;

  @override
  List<CalendarEvent> build() {
    _repository = ref.watch(eventsRepositoryProvider);
    _eta = ref.watch(etaEstimatorProvider);
    _now = ref.watch(currentNowProvider);

    ref.listen(settingsNotifierProvider, (_, _) => _reload());
    ref.listen(calendarsBySourceProvider, (_, _) => _reload());

    return _repository.loadEvents();
  }

  /// The current settings, read at use (not watched: changes reload).
  AppSettings get _settings => ref.read(settingsNotifierProvider);

  /// The calendars of the active source from the catalog; empty until loaded.
  List<CalendarInfo> get activeCalendars =>
      ref.read(calendarsBySourceProvider).of(_settings.activeSource);

  void _reload() {
    state = _repository.loadEvents();
  }

  DateTime get now => _now;
  List<CalendarEvent> get events => state;

  /// ETA in minutes to [location] using [mode] from [etaEstimatorProvider];
  /// null when the location is missing or blank, or when the estimator has no
  /// estimate (R19, R43).
  int? etaMinutesFor({required String? location, required TravelMode mode}) {
    if (location == null || location.trim().isEmpty) return null;
    return _eta.estimateMinutes(destination: location, mode: mode);
  }

  /// [event]'s ETA, derived on read for its effective travel mode (override,
  /// else the default setting) and its location; never stored (R19, R20,
  /// D9).
  int? etaMinutes(CalendarEvent event) =>
      etaMinutesFor(location: event.location, mode: effectiveTravelMode(event));

  /// Chronological events grouped by local day within the window
  /// [today 00:00, today + 31 days 00:00) (local), i.e. through today + 30
  /// days 23:59:59.999 (R1, R2, R4, D2).
  ///
  /// An event is listed when it overlaps the window. All-day events (local
  /// dates, exclusive end, R16) are listed under every window day they
  /// cover, and so are timed events that cross two or more local midnights
  /// (D2 follow-up). A timed event crossing at most one midnight is listed
  /// once, under the local date of max(start, today 00:00): one that started
  /// before today and is still running shows under today, and one that
  /// crosses one midnight shows only under its start day. Events that
  /// already finished today stay listed.
  /// Timed instants are compared as instants and converted to local only for
  /// the day key and header (R42). Within a day the order is R3's, with
  /// all-day events always first ([_allDayFirst]).
  List<EventDayGroup> get groupedEvents {
    final localNow = _now.toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final windowEnd = DateTime(today.year, today.month, today.day + 31);

    final visibleEvents = state.where(_isVisible).toList();
    visibleEvents.sort((a, b) {
      final startComparison = a.startsAt.compareTo(b.startsAt);
      if (startComparison != 0) return startComparison;
      if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
      return a.endsAt.compareTo(b.endsAt);
    });

    final eventsByDay = <DateTime, List<CalendarEvent>>{};
    for (final event in visibleEvents) {
      for (final day in _listedDays(event, today, windowEnd)) {
        eventsByDay.putIfAbsent(day, () => <CalendarEvent>[]).add(event);
      }
    }

    final days = eventsByDay.keys.toList()..sort();
    final groups = <EventDayGroup>[
      for (final day in days)
        EventDayGroup(
          dateKey: EventTimeFormat.dateKey(day),
          headerLabel: _formatHeaderLabel(day, today),
          events: List<CalendarEvent>.unmodifiable(
            _allDayFirst(eventsByDay[day]!),
          ),
        ),
    ];

    return List<EventDayGroup>.unmodifiable(groups);
  }

  /// [dayEvents] (already in R3 order) with every all-day event moved ahead
  /// of the timed ones, keeping the order within each part. All-day events
  /// always sort first within their day (R3, R16), including ahead of a
  /// timed event that started on an earlier day and is listed under this one.
  static List<CalendarEvent> _allDayFirst(List<CalendarEvent> dayEvents) => [
    ...dayEvents.where((e) => e.isAllDay),
    ...dayEvents.where((e) => !e.isAllDay),
  ];

  /// The local days (00:00) in [[today], [windowEnd]) under which [event] is
  /// listed (R2, R4, D2).
  Iterable<DateTime> _listedDays(
    CalendarEvent event,
    DateTime today,
    DateTime windowEnd,
  ) sync* {
    if (event.isAllDay) {
      // Local dates with an exclusive end: every day d with d < endsAt,
      // starting at the start date. A zero-length event covers its start day.
      final start = event.startsAt;
      final startDay = DateTime(start.year, start.month, start.day);
      final end = event.endsAt.isAfter(startDay)
          ? event.endsAt
          : DateTime(startDay.year, startDay.month, startDay.day + 1);
      var day = startDay.isBefore(today) ? today : startDay;
      while (day.isBefore(end) && day.isBefore(windowEnd)) {
        yield day;
        day = DateTime(day.year, day.month, day.day + 1);
      }
      return;
    }

    // Timed: the local days whose [00:00, next 00:00) overlaps
    // [startsAt, endsAt). An end exactly at 00:00 does not cover that day; a
    // zero-length event covers its start day.
    final localStart = event.startsAt.toLocal();
    final startDay = DateTime(
      localStart.year,
      localStart.month,
      localStart.day,
    );
    final coveredDays = <DateTime>[startDay];
    var nextDay = DateTime(startDay.year, startDay.month, startDay.day + 1);
    // Stops at the window end once the count is known (long events).
    while (event.endsAt.isAfter(nextDay) &&
        (coveredDays.length < 3 || nextDay.isBefore(windowEnd))) {
      coveredDays.add(nextDay);
      nextDay = DateTime(nextDay.year, nextDay.month, nextDay.day + 1);
    }

    // Two or more midnights crossed (three or more days covered): listed on
    // every window day it covers, like an all-day event (D2 follow-up).
    if (coveredDays.length >= 3) {
      for (final day in coveredDays) {
        if (!day.isBefore(today) && day.isBefore(windowEnd)) yield day;
      }
      return;
    }

    // At most one midnight crossed: listed once, under max(start date, today).
    final startsInWindow =
        !event.startsAt.isBefore(today) && event.startsAt.isBefore(windowEnd);
    final runningAtToday =
        event.startsAt.isBefore(today) && event.endsAt.isAfter(today);
    if (startsInWindow) {
      yield startDay;
    } else if (runningAtToday) {
      yield today;
    }
  }

  /// Whether [event] belongs in the list (R9, D1); see [isEventVisible].
  bool _isVisible(CalendarEvent event) =>
      isEventVisible(event, _settings.activeChoice);

  /// The active source's primary calendar, then its extra calendars in the
  /// source's calendar order: the calendars the list shows (R9, R33).
  List<CalendarInfo> get _visibleCalendars {
    final choice = _settings.activeChoice;
    final calendars = activeCalendars;
    return [
      ...calendars.where((c) => c.id == choice.primaryId),
      ...calendars.where(
        (c) => c.id != choice.primaryId && choice.extraIds.contains(c.id),
      ),
    ];
  }

  /// Returns the active travel mode for the event, prioritizing event override.
  TravelMode effectiveTravelMode(CalendarEvent event) {
    return event.travelModeOverride ?? _settings.defaultTravelMode;
  }

  /// Sets ([mode]) or clears (null) the event's travel mode override and
  /// notifies; a no-op for an unknown id. The ETA follows on read (R19).
  void setTravelModeOverride(String eventId, TravelMode? mode) {
    final matches = _repository.loadEvents().where((e) => e.id == eventId);
    if (matches.isEmpty) return;

    _repository.updateEvent(matches.first.copyWith(travelModeOverride: mode));
    _reload();
  }

  /// Adds a new calendar event and notifies listeners.
  void addEvent(CalendarEvent event) {
    _repository.addEvent(event);
    _reload();
  }

  /// Updates an existing calendar event matching by id.
  void updateEvent(CalendarEvent updated) {
    if (_repository.updateEvent(updated)) {
      _reload();
    }
  }

  /// Deletes an event by id. Returns false if event does not exist or !isWritable.
  bool deleteEvent(String id) {
    final matches = _repository.loadEvents().where((e) => e.id == id);
    if (matches.isEmpty || !matches.first.isWritable) {
      return false;
    }
    _repository.deleteEvent(id);
    _reload();
    return true;
  }

  /// Replaces the entire list of events.
  void setEvents(List<CalendarEvent> events) {
    for (final event in _repository.loadEvents()) {
      _repository.deleteEvent(event.id);
    }
    events.forEach(_repository.addEvent);
    _reload();
  }

  /// Formats the time range according to 12-hour/24-hour preferences or all-day.
  String formatTimeRange(CalendarEvent event) {
    if (event.isAllDay) {
      return 'All day';
    }

    return timeFormat.timeRange(event.startsAt, event.endsAt);
  }

  /// Date/time formatter for the current locale and 24-hour setting.
  EventTimeFormat get timeFormat =>
      EventTimeFormat(use24HourTime: _settings.use24HourTime);

  /// Editor destinations (R33, D1): the writable calendars among the ones
  /// the list shows (primary first, then extras), followed by the group.
  List<({String id, String name, bool isGroup})> get writableDestinations {
    final destinations = <({String id, String name, bool isGroup})>[];

    for (final calendar in _visibleCalendars) {
      if (calendar.isWritable) {
        destinations.add((
          id: calendar.id,
          name: calendar.name,
          isGroup: false,
        ));
      }
    }

    destinations.add((
      id: _settings.assistedGroupId ?? 'group_family_care',
      name: 'Family Care',
      isGroup: true,
    ));

    return List.unmodifiable(destinations);
  }

  /// [date] and [today] are local.
  String _formatHeaderLabel(DateTime date, DateTime today) {
    final dDate = DateTime(date.year, date.month, date.day);
    final dToday = DateTime(today.year, today.month, today.day);
    final dTomorrow = DateTime(today.year, today.month, today.day + 1);

    final dateFormatted = timeFormat.headerDate(dDate);

    if (dDate == dToday) {
      return 'Today · $dateFormatted';
    } else if (dDate == dTomorrow) {
      return 'Tomorrow · $dateFormatted';
    } else {
      return dateFormatted;
    }
  }
}
