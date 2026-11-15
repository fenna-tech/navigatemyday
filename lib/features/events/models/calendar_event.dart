import 'package:flutter/foundation.dart';

import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

/// Sentinel object to distinguish omitted copyWith parameters from explicit nulls.
const Object _sentinel = Object();

/// Immutable model representing a single calendar appointment or reminder.
@immutable
class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    this.location,
    required this.startsAt,
    required this.endsAt,
    this.isAllDay = false,
    required this.calendarId,
    required this.calendarName,
    required this.colorValue,
    this.isWritable = true,
    this.groupName,
    this.etaMinutes,
    this.travelModeOverride,
  });

  final String id;
  final String title;
  final String? location;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isAllDay;
  final String calendarId;
  final String calendarName;
  final int colorValue;
  final bool isWritable;
  final String? groupName;
  final int? etaMinutes;
  final TravelMode? travelModeOverride;

  CalendarEvent copyWith({
    String? id,
    String? title,
    Object? location = _sentinel,
    DateTime? startsAt,
    DateTime? endsAt,
    bool? isAllDay,
    String? calendarId,
    String? calendarName,
    int? colorValue,
    bool? isWritable,
    Object? groupName = _sentinel,
    Object? etaMinutes = _sentinel,
    Object? travelModeOverride = _sentinel,
  }) {
    return CalendarEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      location: identical(location, _sentinel)
          ? this.location
          : location as String?,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      isAllDay: isAllDay ?? this.isAllDay,
      calendarId: calendarId ?? this.calendarId,
      calendarName: calendarName ?? this.calendarName,
      colorValue: colorValue ?? this.colorValue,
      isWritable: isWritable ?? this.isWritable,
      groupName: identical(groupName, _sentinel)
          ? this.groupName
          : groupName as String?,
      etaMinutes: identical(etaMinutes, _sentinel)
          ? this.etaMinutes
          : etaMinutes as int?,
      travelModeOverride: identical(travelModeOverride, _sentinel)
          ? this.travelModeOverride
          : travelModeOverride as TravelMode?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CalendarEvent &&
        other.id == id &&
        other.title == title &&
        other.location == location &&
        other.startsAt == startsAt &&
        other.endsAt == endsAt &&
        other.isAllDay == isAllDay &&
        other.calendarId == calendarId &&
        other.calendarName == calendarName &&
        other.colorValue == colorValue &&
        other.isWritable == isWritable &&
        other.groupName == groupName &&
        other.etaMinutes == etaMinutes &&
        other.travelModeOverride == travelModeOverride;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        location,
        startsAt,
        endsAt,
        isAllDay,
        calendarId,
        calendarName,
        colorValue,
        isWritable,
        groupName,
        etaMinutes,
        travelModeOverride,
      );

  @override
  String toString() {
    return 'CalendarEvent(id: $id, title: $title, startsAt: $startsAt, '
        'calendarName: $calendarName, isWritable: $isWritable)';
  }
}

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
  int get hashCode =>
      Object.hash(dateKey, headerLabel, Object.hashAll(events));

  @override
  String toString() {
    return 'EventDayGroup(dateKey: $dateKey, headerLabel: $headerLabel, count: ${events.length})';
  }
}

/// Controller managing calendar events, day groupings, and itinerary mutations.
class EventsController extends ChangeNotifier {
  EventsController({
    required this.settingsController,
    DateTime? now,
    List<CalendarEvent>? initialEvents,
  })  : _now = now ?? DateTime.now() {
    _events = initialEvents != null
        ? List<CalendarEvent>.from(initialEvents)
        : _buildSampleEvents(_now);
    settingsController.addListener(_onSettingsChanged);
  }

  final SettingsController settingsController;
  final DateTime _now;
  late List<CalendarEvent> _events;

  DateTime get now => _now;
  List<CalendarEvent> get events => List<CalendarEvent>.unmodifiable(_events);

  void _onSettingsChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    settingsController.removeListener(_onSettingsChanged);
    super.dispose();
  }

  /// Builds storyboard sample events relative to the specified date.
  static List<CalendarEvent> _buildSampleEvents(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return [
      CalendarEvent(
        id: 'sample-dentist',
        title: 'Dentist Appointment',
        location: '123 Main St, Suite 400',
        startsAt: DateTime(today.year, today.month, today.day, 14, 0),
        endsAt: DateTime(today.year, today.month, today.day, 14, 45),
        isAllDay: false,
        calendarId: 'google_primary',
        calendarName: 'Primary calendar',
        colorValue: 0xFF2563EB,
        isWritable: true,
        etaMinutes: 18,
      ),
      CalendarEvent(
        id: 'sample-care-team',
        title: 'Care Team Check-in',
        location: 'Oak Clinic',
        startsAt: DateTime(today.year, today.month, today.day, 16, 0),
        endsAt: DateTime(today.year, today.month, today.day, 16, 30),
        isAllDay: false,
        calendarId: 'group_family_care',
        calendarName: 'Family Care',
        groupName: 'Family Care',
        colorValue: 0xFF0D9488,
        isWritable: true,
        etaMinutes: 12,
      ),
      CalendarEvent(
        id: 'sample-us-holidays',
        title: 'US Holidays',
        location: null,
        startsAt: DateTime(today.year, today.month, today.day + 1, 0, 0),
        endsAt: DateTime(today.year, today.month, today.day + 1, 23, 59, 59),
        isAllDay: true,
        calendarId: 'google_holidays',
        calendarName: 'US Holidays',
        colorValue: 0xFF7C3AED,
        isWritable: false,
      ),
      CalendarEvent(
        id: 'sample-pt',
        title: 'Physical Therapy',
        location: '123 Main St, Boston',
        startsAt: DateTime(today.year, today.month, today.day + 2, 10, 0),
        endsAt: DateTime(today.year, today.month, today.day + 2, 11, 0),
        isAllDay: false,
        calendarId: 'google_primary',
        calendarName: 'Primary calendar',
        colorValue: 0xFF2563EB,
        isWritable: true,
        etaMinutes: 20,
      ),
    ];
  }

  /// Chronological events grouped by day within [today 00:00, today + 30 days].
  List<EventDayGroup> get groupedEvents {
    final today = DateTime(_now.year, _now.month, _now.day);
    final rangeStart = today;
    final rangeEnd =
        DateTime(today.year, today.month, today.day + 30, 23, 59, 59, 999);

    final filteredEvents = _events.where((event) {
      return !event.startsAt.isBefore(rangeStart) &&
          !event.startsAt.isAfter(rangeEnd);
    }).toList()
      ..sort((a, b) {
        final startComparison = a.startsAt.compareTo(b.startsAt);
        if (startComparison != 0) return startComparison;
        if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
        return a.endsAt.compareTo(b.endsAt);
      });

    final groupsMap = <String, List<CalendarEvent>>{};
    for (final event in filteredEvents) {
      final key = _formatDateKey(event.startsAt);
      groupsMap.putIfAbsent(key, () => <CalendarEvent>[]).add(event);
    }

    final groups = <EventDayGroup>[];
    for (final entry in groupsMap.entries) {
      final firstDate = entry.value.first.startsAt;
      final headerLabel = _formatHeaderLabel(firstDate, today);
      groups.add(EventDayGroup(
        dateKey: entry.key,
        headerLabel: headerLabel,
        events: List<CalendarEvent>.unmodifiable(entry.value),
      ));
    }

    return List<EventDayGroup>.unmodifiable(groups);
  }

  /// Returns the active travel mode for the event, prioritizing event override.
  TravelMode effectiveTravelMode(CalendarEvent event) {
    return event.travelModeOverride ?? settingsController.defaultTravelMode;
  }

  /// Sets or clears travel mode override and recalculates ETA based on location.
  void setTravelModeOverride(String eventId, TravelMode? mode) {
    final index = _events.indexWhere((e) => e.id == eventId);
    if (index == -1) return;

    final event = _events[index];
    final effectiveMode = mode ?? settingsController.defaultTravelMode;
    final int? calculatedEta;

    if (event.location == null || event.location!.trim().isEmpty) {
      calculatedEta = null;
    } else {
      switch (effectiveMode) {
        case TravelMode.driving:
          calculatedEta = 18;
        case TravelMode.walking:
          calculatedEta = 38;
        case TravelMode.transit:
          calculatedEta = 24;
        case TravelMode.cycling:
          calculatedEta = 22;
      }
    }

    _events[index] = event.copyWith(
      travelModeOverride: mode,
      etaMinutes: calculatedEta,
    );
    notifyListeners();
  }

  /// Adds a new calendar event and notifies listeners.
  void addEvent(CalendarEvent event) {
    _events.add(event);
    notifyListeners();
  }

  /// Updates an existing calendar event matching by id.
  void updateEvent(CalendarEvent updated) {
    final index = _events.indexWhere((e) => e.id == updated.id);
    if (index != -1) {
      _events[index] = updated;
      notifyListeners();
    }
  }

  /// Deletes an event by id. Returns false if event does not exist or !isWritable.
  bool deleteEvent(String id) {
    final index = _events.indexWhere((e) => e.id == id);
    if (index == -1) {
      return false;
    }
    final event = _events[index];
    if (!event.isWritable) {
      return false;
    }
    _events.removeAt(index);
    notifyListeners();
    return true;
  }

  /// Replaces the entire list of events.
  void setEvents(List<CalendarEvent> events) {
    _events = List<CalendarEvent>.from(events);
    notifyListeners();
  }

  /// Restores default sample events anchored relative to current now date.
  void restoreSampleEvents() {
    _events = _buildSampleEvents(_now);
    notifyListeners();
  }

  /// Formats the time range according to 12-hour/24-hour preferences or all-day.
  String formatTimeRange(CalendarEvent event) {
    if (event.isAllDay) {
      return 'All day';
    }

    if (settingsController.use24HourTime) {
      final start = _format24(event.startsAt);
      final end = _format24(event.endsAt);
      return '$start – $end';
    }

    return _format12Range(event.startsAt, event.endsAt);
  }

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

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _formatEeeMmmD(DateTime dt) {
    final weekday = _weekdays[dt.weekday - 1];
    final month = _months[dt.month - 1];
    return '$weekday, $month ${dt.day}';
  }

  static String _formatHeaderLabel(DateTime date, DateTime today) {
    final dDate = DateTime(date.year, date.month, date.day);
    final dToday = DateTime(today.year, today.month, today.day);
    final dTomorrow = DateTime(today.year, today.month, today.day + 1);

    final dateFormatted = _formatEeeMmmD(dDate);

    if (dDate == dToday) {
      return 'Today · $dateFormatted';
    } else if (dDate == dTomorrow) {
      return 'Tomorrow · $dateFormatted';
    } else {
      return dateFormatted;
    }
  }

  static String _format24(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String _format12Range(DateTime start, DateTime end) {
    final startPeriod = start.hour >= 12 ? 'PM' : 'AM';
    final endPeriod = end.hour >= 12 ? 'PM' : 'AM';

    final startHour = start.hour % 12 == 0 ? 12 : start.hour % 12;
    final endHour = end.hour % 12 == 0 ? 12 : end.hour % 12;

    final startMinute = start.minute.toString().padLeft(2, '0');
    final endMinute = end.minute.toString().padLeft(2, '0');

    if (startPeriod == endPeriod) {
      return '$startHour:$startMinute – $endHour:$endMinute $endPeriod';
    } else {
      return '$startHour:$startMinute $startPeriod – $endHour:$endMinute $endPeriod';
    }
  }
}
