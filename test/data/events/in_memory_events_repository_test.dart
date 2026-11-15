import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';

CalendarEvent _event(String id, {String title = 'Event'}) => CalendarEvent(
  id: id,
  title: title,
  startsAt: DateTime(2026, 11, 15, 9).toUtc(),
  endsAt: DateTime(2026, 11, 15, 10).toUtc(),
  calendarId: 'cal',
  calendarName: 'Cal',
  colorValue: 0xFF000000,
);

void main() {
  group('InMemoryEventsRepository', () {
    test('loadEvents with no initial events returns empty list', () {
      expect(InMemoryEventsRepository().loadEvents(), isEmpty);
    });

    test('loadEvents with initial events returns them in order', () {
      final repo = InMemoryEventsRepository([_event('a'), _event('b')]);
      expect(repo.loadEvents().map((e) => e.id), ['a', 'b']);
    });

    test('loadEvents returns an unmodifiable list', () {
      final repo = InMemoryEventsRepository([_event('a')]);
      expect(() => repo.loadEvents().add(_event('x')), throwsUnsupportedError);
    });

    test('constructor copies the initial events', () {
      final source = [_event('a')];
      final repo = InMemoryEventsRepository(source);
      source.add(_event('b'));
      expect(repo.loadEvents().map((e) => e.id), ['a']);
    });

    test('addEvent appends the event at the end', () {
      final repo = InMemoryEventsRepository([_event('a')]);
      repo.addEvent(_event('b'));
      expect(repo.loadEvents().map((e) => e.id), ['a', 'b']);
    });

    test('updateEvent with known id replaces the event and returns true', () {
      final repo = InMemoryEventsRepository([_event('a'), _event('b')]);
      final result = repo.updateEvent(_event('a', title: 'New'));
      expect(result, isTrue);
      expect(repo.loadEvents().first.title, 'New');
      expect(repo.loadEvents().map((e) => e.id), ['a', 'b']);
    });

    test('updateEvent with unknown id returns false and changes nothing', () {
      final repo = InMemoryEventsRepository([_event('a')]);
      expect(repo.updateEvent(_event('zzz', title: 'New')), isFalse);
      expect(repo.loadEvents(), [_event('a')]);
    });

    test('deleteEvent with known id removes the event and returns true', () {
      final repo = InMemoryEventsRepository([_event('a'), _event('b')]);
      expect(repo.deleteEvent('a'), isTrue);
      expect(repo.loadEvents().map((e) => e.id), ['b']);
    });

    test('deleteEvent with unknown id returns false and changes nothing', () {
      final repo = InMemoryEventsRepository([_event('a')]);
      expect(repo.deleteEvent('zzz'), isFalse);
      expect(repo.loadEvents().length, 1);
    });
  });
}
