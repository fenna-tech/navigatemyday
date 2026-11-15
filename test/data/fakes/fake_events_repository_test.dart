import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_events_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/sample_events.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';

CalendarEvent _extra() => CalendarEvent(
  id: 'extra',
  title: 'Extra',
  startsAt: DateTime(2026, 11, 20, 9).toUtc(),
  endsAt: DateTime(2026, 11, 20, 10).toUtc(),
  calendarId: 'cal',
  calendarName: 'Cal',
  colorValue: 0xFF000000,
);

void main() {
  final now = DateTime(2026, 11, 15, 8, 30);

  group('buildSampleEvents', () {
    test('returns 4 events with unique ids', () {
      final events = buildSampleEvents(now);
      expect(events, hasLength(4));
      expect(events.map((e) => e.id).toSet(), hasLength(4));
    });

    test('places events relative to now: today, today, +1 day, +2 days', () {
      final events = buildSampleEvents(now);
      expect(events.map((e) => e.startsAt.toLocal().day), [15, 15, 16, 17]);
      expect(events[0].startsAt, DateTime(2026, 11, 15, 14).toUtc());
    });

    test('rolls over month end when now is the last day of month', () {
      final events = buildSampleEvents(DateTime(2026, 11, 30, 23));
      expect(events[2].startsAt, DateTime(2026, 12, 1));
      expect(events[3].startsAt, DateTime(2026, 12, 2, 10).toUtc());
    });

    test('holiday event is all-day and read-only', () {
      final holiday = buildSampleEvents(now)
          .firstWhere((e) => e.id == 'sample-us-holidays');
      expect(holiday.isAllDay, isTrue);
      expect(holiday.isWritable, isFalse);
    });
  });

  group('FakeEventsRepository', () {
    test('loadEvents returns the sample events for the clock date', () {
      final repo = FakeEventsRepository(clock: FixedClock(now));
      expect(repo.loadEvents(), buildSampleEvents(now));
    });

    test('addEvent appends to the sample events', () {
      final repo = FakeEventsRepository(clock: FixedClock(now));
      repo.addEvent(_extra());
      expect(repo.loadEvents(), hasLength(5));
      expect(repo.loadEvents().last.id, 'extra');
    });

    test('updateEvent with known id replaces and returns true', () {
      final repo = FakeEventsRepository(clock: FixedClock(now));
      final updated = repo.loadEvents().first.copyWith(title: 'Changed');
      expect(repo.updateEvent(updated), isTrue);
      expect(repo.loadEvents().first.title, 'Changed');
    });

    test('updateEvent with unknown id returns false', () {
      final repo = FakeEventsRepository(clock: FixedClock(now));
      expect(repo.updateEvent(_extra()), isFalse);
      expect(repo.loadEvents(), hasLength(4));
    });

    test('deleteEvent with known id removes it and returns true', () {
      final repo = FakeEventsRepository(clock: FixedClock(now));
      expect(repo.deleteEvent('sample-pt'), isTrue);
      expect(repo.loadEvents(), hasLength(3));
    });

    test('deleteEvent with unknown id returns false', () {
      final repo = FakeEventsRepository(clock: FixedClock(now));
      expect(repo.deleteEvent('nope'), isFalse);
      expect(repo.loadEvents(), hasLength(4));
    });
  });
}
