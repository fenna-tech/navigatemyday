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

    test('places timed events at +45 min, +2 h and +4 h from now (Q14)', () {
      final events = buildSampleEvents(now);
      final nowUtc = now.toUtc();
      expect(events[0].startsAt, nowUtc.add(const Duration(minutes: 45)));
      expect(events[1].startsAt, nowUtc.add(const Duration(hours: 2)));
      expect(events[3].startsAt, nowUtc.add(const Duration(hours: 4)));
      expect(
        events[0].endsAt.difference(events[0].startsAt),
        const Duration(minutes: 45),
      );
    });

    test('places the all-day holiday tomorrow with an exclusive end', () {
      final events = buildSampleEvents(now);
      expect(events[2].startsAt, DateTime(2026, 11, 16));
      expect(events[2].endsAt, DateTime(2026, 11, 17));
    });

    test('rolls over month end for the all-day holiday on the last day', () {
      final events = buildSampleEvents(DateTime(2026, 11, 30, 23));
      expect(events[2].startsAt, DateTime(2026, 12, 1));
      expect(events[2].endsAt, DateTime(2026, 12, 2));
      // Timed samples follow now past midnight.
      expect(
        events[0].startsAt,
        DateTime(2026, 11, 30, 23).toUtc().add(const Duration(minutes: 45)),
      );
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
