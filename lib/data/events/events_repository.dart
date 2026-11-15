import 'package:navigatemyday/features/events/models/calendar_event.dart';

/// Source of calendar events for the Events feature.
///
/// Synchronous for now so `EventsController` keeps its current synchronous
/// behavior; provider-backed implementations come later.
abstract interface class EventsRepository {
  /// All stored events, in insertion order. The returned list is unmodifiable.
  List<CalendarEvent> loadEvents();

  /// Appends [event].
  void addEvent(CalendarEvent event);

  /// Replaces the event with the same id. Returns false for an unknown id.
  bool updateEvent(CalendarEvent event);

  /// Removes the event with [id]. Returns false for an unknown id.
  bool deleteEvent(String id);
}
