import 'package:navigatemyday/data/events/events_repository.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';

/// [EventsRepository] that keeps events in memory only.
///
/// Production default: starts empty unless [initialEvents] are given.
class InMemoryEventsRepository implements EventsRepository {
  InMemoryEventsRepository([Iterable<CalendarEvent> initialEvents = const []])
    : _events = List<CalendarEvent>.of(initialEvents);

  final List<CalendarEvent> _events;

  @override
  List<CalendarEvent> loadEvents() => List<CalendarEvent>.unmodifiable(_events);

  @override
  void addEvent(CalendarEvent event) => _events.add(event);

  @override
  bool updateEvent(CalendarEvent event) {
    final index = _events.indexWhere((e) => e.id == event.id);
    if (index == -1) return false;
    _events[index] = event;
    return true;
  }

  @override
  bool deleteEvent(String id) {
    final index = _events.indexWhere((e) => e.id == id);
    if (index == -1) return false;
    _events.removeAt(index);
    return true;
  }
}
