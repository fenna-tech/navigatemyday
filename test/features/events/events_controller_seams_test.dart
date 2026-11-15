import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

CalendarEvent _event(String id) => CalendarEvent(
  id: id,
  title: id,
  startsAt: DateTime(2026, 11, 15, 9).toUtc(),
  endsAt: DateTime(2026, 11, 15, 10).toUtc(),
  calendarId: 'cal',
  calendarName: 'Cal',
  colorValue: 0xFF000000,
);

EventsController _controller({
  List<CalendarEvent>? initialEvents,
  InMemoryEventsRepository? repository,
}) => EventsController(
  settingsController: SettingsController(),
  now: DateTime(2026, 11, 15, 8),
  initialEvents: initialEvents,
  repository: repository,
);

void main() {
  group('EventsController.etaMinutesFor', () {
    test('null location returns null', () {
      expect(
        _controller().etaMinutesFor(location: null, mode: TravelMode.driving),
        isNull,
      );
    });

    test('empty location returns null', () {
      expect(
        _controller().etaMinutesFor(location: '', mode: TravelMode.driving),
        isNull,
      );
    });

    test('whitespace location returns null', () {
      expect(
        _controller().etaMinutesFor(
          location: ' \t\n ',
          mode: TravelMode.walking,
        ),
        isNull,
      );
    });

    test('non-blank location returns the fixed estimate for the mode', () {
      expect(
        _controller().etaMinutesFor(location: 'Oak', mode: TravelMode.walking),
        38,
      );
    });
  });

  group('EventsController constructor', () {
    test('passing both initialEvents and repository trips the assert', () {
      expect(
        () => _controller(
          initialEvents: [_event('a')],
          repository: InMemoryEventsRepository(),
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('initialEvents alone seeds the events', () {
      expect(_controller(initialEvents: [_event('a')]).events, [_event('a')]);
    });

    test('repository alone supplies the events', () {
      final repo = InMemoryEventsRepository([_event('r')]);
      expect(_controller(repository: repo).events, [_event('r')]);
    });
  });

  group('EventsController.setEvents', () {
    test('replaces existing contents with the given events', () {
      final c = _controller(initialEvents: [_event('a'), _event('b')]);
      c.setEvents([_event('c')]);
      expect(c.events.map((e) => e.id), ['c']);
    });

    test('with an empty list clears all events', () {
      final c = _controller(initialEvents: [_event('a')]);
      c.setEvents([]);
      expect(c.events, isEmpty);
    });

    test('notifies listeners', () {
      final c = _controller(initialEvents: [_event('a')]);
      var count = 0;
      c.addListener(() => count++);
      c.setEvents([_event('b')]);
      expect(count, 1);
    });
  });
}
