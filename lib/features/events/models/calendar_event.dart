import 'package:flutter/foundation.dart';

import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/events/events_repository.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

export 'package:navigatemyday/data/events/models/calendar_event.dart';

/// Immutable grouping of calendar events for a specific calendar date.
@immutable
class EventDayGroup {
  const EventDayGroup({
    required this.dateKey,
    required this.headerLabel,
    required this.events,
  });

  final String dateKey;
  final String headerLabel;
  final List<CalendarEvent> events;

  EventDayGroup copyWith({
    String? dateKey,
    String? headerLabel,
    List<CalendarEvent>? events,
  }) {
    return EventDayGroup(
      dateKey: dateKey ?? this.dateKey,
      headerLabel: headerLabel ?? this.headerLabel,
      events: events ?? this.events,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EventDayGroup &&
        runtimeType == other.runtimeType &&
        dateKey == other.dateKey &&
        headerLabel == other.headerLabel &&
        listEquals(events, other.events);
  }

  @override
  int get hashCode => Object.hash(dateKey, headerLabel, Object.hashAll(events));

  @override
  String toString() {
    return 'EventDayGroup(dateKey: $dateKey, headerLabel: $headerLabel, count: ${events.length})';
  }
}

/// Controller managing calendar events, day groupings, and itinerary mutations.
///
/// Events come from [EventsRepository] (default: an empty
/// [InMemoryEventsRepository], or one seeded with [initialEvents]). "Now" is
/// read once from [Clock] at construction unless [now] is given (R28, pinned
/// as-is). ETAs come from [EtaEstimator] (default: [FixedEtaEstimator]).
class EventsController extends ChangeNotifier {
  EventsController({
    required this.settingsController,
    DateTime? now,
    List<CalendarEvent>? initialEvents,
    EventsRepository? repository,
    Clock clock = const SystemClock(),
    this._eta = const FixedEtaEstimator(),
  }) : assert(
         initialEvents == null || repository == null,
         'Pass either initialEvents or repository, not both.',
       ),
       _repository =
           repository ?? InMemoryEventsRepository(initialEvents ?? const []),
       _now = now ?? clock.now() {
    settingsController.addListener(_onSettingsChanged);
  }

  final SettingsController settingsController;
  final EventsRepository _repository;
  final EtaEstimator _eta;
  final DateTime _now;

  DateTime get now => _now;
  List<CalendarEvent> get events => _repository.loadEvents();

  void _onSettingsChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    settingsController.removeListener(_onSettingsChanged);
    super.dispose();
  }

  /// ETA in minutes to [location] using [mode]; null when the location is
  /// missing or blank (R19, R35).
  int? etaMinutesFor({required String? location, required TravelMode mode}) {
    if (location == null || location.trim().isEmpty) return null;
    return _eta.estimateMinutes(destination: location, mode: mode);
  }

  /// Chronological events grouped by local day within
  /// [today 00:00, today + 30 days] (local). Stored instants are compared as
  /// instants and converted to local only for the day key and header (R42).
  List<EventDayGroup> get groupedEvents {
    final localNow = _now.toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final rangeStart = today;
    final rangeEnd = DateTime(
      today.year,
      today.month,
      today.day + 30,
      23,
      59,
      59,
      999,
    );

    final filteredEvents =
        _repository.loadEvents().where((event) {
          return !event.startsAt.isBefore(rangeStart) &&
              !event.startsAt.isAfter(rangeEnd);
        }).toList()..sort((a, b) {
          final startComparison = a.startsAt.compareTo(b.startsAt);
          if (startComparison != 0) return startComparison;
          if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
          return a.endsAt.compareTo(b.endsAt);
        });

    final groupsMap = <String, List<CalendarEvent>>{};
    for (final event in filteredEvents) {
      final key = EventTimeFormat.dateKey(event.startsAt);
      groupsMap.putIfAbsent(key, () => <CalendarEvent>[]).add(event);
    }

    final groups = <EventDayGroup>[];
    for (final entry in groupsMap.entries) {
      final firstDate = entry.value.first.startsAt.toLocal();
      final headerLabel = _formatHeaderLabel(firstDate, today);
      groups.add(
        EventDayGroup(
          dateKey: entry.key,
          headerLabel: headerLabel,
          events: List<CalendarEvent>.unmodifiable(entry.value),
        ),
      );
    }

    return List<EventDayGroup>.unmodifiable(groups);
  }

  /// Returns the active travel mode for the event, prioritizing event override.
  TravelMode effectiveTravelMode(CalendarEvent event) {
    return event.travelModeOverride ?? settingsController.defaultTravelMode;
  }

  /// Sets or clears travel mode override and recalculates ETA based on location.
  void setTravelModeOverride(String eventId, TravelMode? mode) {
    final matches = _repository.loadEvents().where((e) => e.id == eventId);
    if (matches.isEmpty) return;

    final event = matches.first;
    final effectiveMode = mode ?? settingsController.defaultTravelMode;
    _repository.updateEvent(
      event.copyWith(
        travelModeOverride: mode,
        etaMinutes: etaMinutesFor(
          location: event.location,
          mode: effectiveMode,
        ),
      ),
    );
    notifyListeners();
  }

  /// Adds a new calendar event and notifies listeners.
  void addEvent(CalendarEvent event) {
    _repository.addEvent(event);
    notifyListeners();
  }

  /// Updates an existing calendar event matching by id.
  void updateEvent(CalendarEvent updated) {
    if (_repository.updateEvent(updated)) {
      notifyListeners();
    }
  }

  /// Deletes an event by id. Returns false if event does not exist or !isWritable.
  bool deleteEvent(String id) {
    final matches = _repository.loadEvents().where((e) => e.id == id);
    if (matches.isEmpty || !matches.first.isWritable) {
      return false;
    }
    _repository.deleteEvent(id);
    notifyListeners();
    return true;
  }

  /// Replaces the entire list of events.
  void setEvents(List<CalendarEvent> events) {
    for (final event in _repository.loadEvents()) {
      _repository.deleteEvent(event.id);
    }
    events.forEach(_repository.addEvent);
    notifyListeners();
  }

  /// No callers (dead API, pending deletion approval). Sample events now live
  /// in `lib/data/fakes/` only, so this just re-reads the repository and
  /// notifies.
  void restoreSampleEvents() {
    notifyListeners();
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
      EventTimeFormat(use24HourTime: settingsController.use24HourTime);

  /// Returns writable calendars for the active calendar source plus Family Care.
  List<({String id, String name, bool isGroup})> get writableDestinations {
    final destinations = <({String id, String name, bool isGroup})>[];

    for (final calendar in settingsController.activeCalendars) {
      if (calendar.isWritable) {
        destinations.add((
          id: calendar.id,
          name: calendar.name,
          isGroup: false,
        ));
      }
    }

    destinations.add((
      id: settingsController.assistedGroupId ?? 'group_family_care',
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
