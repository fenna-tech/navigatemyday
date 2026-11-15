import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/events/events_repository.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

part 'events_provider.g.dart';

/// Events state: the stored events (unmodifiable, insertion order), plus the
/// derived views and mutations the Events screens use.
///
/// Events come from [eventsRepositoryProvider]. "Now" comes from
/// [sessionNowProvider], read once (R28, pinned as-is). ETAs come from
/// [etaEstimatorProvider].
///
/// Listeners are notified on every successful mutation and on every
/// [SettingsController] notification (R7); the notifier listens to the
/// controller itself so the notification is synchronous, as before.
@riverpod
class Events extends _$Events {
  late SettingsController _settings;
  late EventsRepository _repository;
  late EtaEstimator _eta;
  late DateTime _now;

  @override
  List<CalendarEvent> build() {
    _settings = ref.watch(settingsControllerProvider);
    _repository = ref.watch(eventsRepositoryProvider);
    _eta = ref.watch(etaEstimatorProvider);
    _now = ref.watch(sessionNowProvider);

    final settings = _settings;
    settings.addListener(_onSettingsChanged);
    ref.onDispose(() => settings.removeListener(_onSettingsChanged));

    return _repository.loadEvents();
  }

  void _onSettingsChanged() {
    _reload();
  }

  void _reload() {
    state = _repository.loadEvents();
  }

  DateTime get now => _now;
  List<CalendarEvent> get events => state;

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

    final filteredEvents = state.where((event) {
      return _isVisible(event) &&
          !event.startsAt.isBefore(rangeStart) &&
          !event.startsAt.isAfter(rangeEnd);
    }).toList();
    filteredEvents.sort((a, b) {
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

  /// Whether [event] belongs in the list (R9, D1): every group event (one
  /// with a `groupName`), plus events on the active source's primary or
  /// extra calendars.
  bool _isVisible(CalendarEvent event) {
    if (event.groupName != null) return true;
    final choice = _settings.activeChoice;
    return event.calendarId == choice.primaryId ||
        choice.extraIds.contains(event.calendarId);
  }

  /// The active source's primary calendar, then its extra calendars in the
  /// source's calendar order: the calendars the list shows (R9, R33).
  List<CalendarInfo> get _visibleCalendars {
    final choice = _settings.activeChoice;
    final calendars = _settings.activeCalendars;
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

  /// Sets or clears travel mode override and recalculates ETA based on location.
  void setTravelModeOverride(String eventId, TravelMode? mode) {
    final matches = _repository.loadEvents().where((e) => e.id == eventId);
    if (matches.isEmpty) return;

    final event = matches.first;
    final effectiveMode = mode ?? _settings.defaultTravelMode;
    _repository.updateEvent(
      event.copyWith(
        travelModeOverride: mode,
        etaMinutes: etaMinutesFor(
          location: event.location,
          mode: effectiveMode,
        ),
      ),
    );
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

  /// No callers (dead API, pending deletion approval). Sample events now live
  /// in `lib/data/fakes/` only, so this just re-reads the repository and
  /// notifies.
  void restoreSampleEvents() {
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
