import 'package:flutter/foundation.dart';

import 'package:navigatemyday/data/events/models/calendar_event.dart';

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
