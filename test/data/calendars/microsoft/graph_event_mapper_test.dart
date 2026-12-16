import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/microsoft/graph_event_mapper.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';

GraphEventChange read(Map<String, dynamic> json) => GraphEventMapper.fromJson(
  json,
  calendarId: 'cal-1',
  calendarName: 'Work',
  colorValue: 0xFF112233,
  isWritable: true,
);

CalendarEvent upsert(Map<String, dynamic> json) {
  final change = read(json);
  expect(change, isA<GraphUpsert>());
  return (change as GraphUpsert).event;
}

Map<String, dynamic> timed({
  String start = '2026-10-24T16:00:00.0000000',
  String end = '2026-10-24T17:30:00.0000000',
}) => {
  'id': 'AAMk1',
  'subject': 'Standup',
  'isAllDay': false,
  'start': {'dateTime': start, 'timeZone': 'UTC'},
  'end': {'dateTime': end, 'timeZone': 'UTC'},
  'location': {'displayName': ' Room 4 '},
};

void main() {
  group('timed events', () {
    test('7-digit fractions without an offset are UTC instants', () {
      final event = upsert(timed());
      expect(event.id, 'ms:AAMk1');
      expect(event.title, 'Standup');
      expect(event.startsAt, DateTime.utc(2026, 10, 24, 16));
      expect(event.endsAt, DateTime.utc(2026, 10, 24, 17, 30));
      expect(event.startsAt.isUtc, isTrue);
      expect(event.isAllDay, isFalse);
      expect(event.location, 'Room 4');
      expect(event.calendarId, 'cal-1');
      expect(event.calendarName, 'Work');
      expect(event.colorValue, 0xFF112233);
      expect(event.isWritable, isTrue);
    });

    test('an explicit Z or offset is honoured', () {
      expect(
        upsert(timed(start: '2026-10-24T16:00:00Z')).startsAt,
        DateTime.utc(2026, 10, 24, 16),
      );
      expect(
        upsert(timed(start: '2026-10-24T16:00:00+02:00')).startsAt,
        DateTime.utc(2026, 10, 24, 14),
      );
    });

    test('empty location is null and a missing subject is empty', () {
      final json = timed()
        ..['location'] = {'displayName': ''}
        ..remove('subject');
      final event = upsert(json);
      expect(event.location, isNull);
      expect(event.title, '');
    });

    test('notes are never read', () {
      final json = timed()
        ..['bodyPreview'] = 'secret'
        ..['body'] = {'content': 'secret'};
      expect(upsert(json).toString(), isNot(contains('secret')));
    });
  });

  group('all-day events', () {
    Map<String, dynamic> allDay(String start, String end) => {
      'id': 'AAMk2',
      'subject': 'Holiday',
      'isAllDay': true,
      'start': {'dateTime': start, 'timeZone': 'UTC'},
      'end': {'dateTime': end, 'timeZone': 'UTC'},
    };

    test('the date part becomes a local date, end stays exclusive', () {
      final event = upsert(
        allDay('2026-10-24T00:00:00.0000000', '2026-10-25T00:00:00.0000000'),
      );
      expect(event.isAllDay, isTrue);
      expect(event.startsAt, DateTime(2026, 10, 24));
      expect(event.endsAt, DateTime(2026, 10, 25));
      expect(event.startsAt.isUtc, isFalse);
    });

    test('a midnight west of UTC, read in UTC, keeps its date', () {
      // Toronto (UTC-4 in October): local midnight is 04:00 UTC the same
      // day. The all-day tests here hold for device zones from UTC-10 to
      // UTC+7 (CI runs in UTC).
      final event = upsert(
        allDay('2026-10-24T04:00:00.0000000', '2026-10-25T04:00:00.0000000'),
      );
      expect(event.startsAt, DateTime(2026, 10, 24));
      expect(event.endsAt, DateTime(2026, 10, 25));
    });

    test('a midnight east of UTC, read in UTC, rounds to the next day', () {
      // Berlin (UTC+2): local midnight on Oct 24 is 22:00 UTC on Oct 23.
      final event = upsert(
        allDay('2026-10-23T22:00:00.0000000', '2026-10-24T22:00:00.0000000'),
      );
      expect(event.startsAt, DateTime(2026, 10, 24));
      expect(event.endsAt, DateTime(2026, 10, 25));
    });

    test('rounding up crosses month and year ends', () {
      // Berlin (UTC+1): midnight on Jan 1 is 23:00 UTC on Dec 31.
      final event = upsert(
        allDay('2026-12-31T23:00:00.0000000', '2027-01-01T23:00:00.0000000'),
      );
      expect(event.startsAt, DateTime(2027, 1, 1));
      expect(event.endsAt, DateTime(2027, 1, 2));
    });

    test('multi-day', () {
      final event = upsert(
        allDay('2026-12-30T00:00:00.0000000', '2027-01-03T00:00:00.0000000'),
      );
      expect(event.startsAt, DateTime(2026, 12, 30));
      expect(event.endsAt, DateTime(2027, 1, 3));
    });
  });

  group('removals and skips', () {
    test('@removed is a removal', () {
      final change = read({
        'id': 'AAMk3',
        '@removed': {'reason': 'deleted'},
      });
      expect(change, isA<GraphRemoval>());
      expect((change as GraphRemoval).eventId, 'ms:AAMk3');
    });

    test('isCancelled is a removal', () {
      final change = read(timed()..['isCancelled'] = true);
      expect(change, isA<GraphRemoval>());
      expect((change as GraphRemoval).eventId, 'ms:AAMk1');
    });

    test('no id, no start, unreadable times, wrong shapes are skipped', () {
      expect(read({'subject': 'x'}), isA<GraphSkipped>());
      expect(read({'id': ''}), isA<GraphSkipped>());
      expect(read(timed()..remove('start')), isA<GraphSkipped>());
      expect(read(timed()..['end'] = 'later'), isA<GraphSkipped>());
      expect(read(timed(start: 'not a date')), isA<GraphSkipped>());
      expect(read(timed(start: '2026-13-40T10:00:00')), isA<GraphSkipped>());
      expect(read(timed(start: '2026-10-24')), isA<GraphSkipped>());
      expect(read({'id': 7}), isA<GraphSkipped>());
    });
  });

  group('colorFromHex', () {
    test('parses #rrggbb and rrggbb as opaque ARGB', () {
      expect(GraphEventMapper.colorFromHex('#ff8800'), 0xFFFF8800);
      expect(GraphEventMapper.colorFromHex('FF8800'), 0xFFFF8800);
      expect(GraphEventMapper.colorFromHex(' #00AAff '), 0xFF00AAFF);
    });

    test('empty, null and malformed fall back to neutral grey', () {
      for (final value in [null, '', '#', '#fff', '#gg0000', 'red']) {
        expect(
          GraphEventMapper.colorFromHex(value),
          0xFF8E8E93,
          reason: '$value',
        );
      }
    });
  });

  group('toJson', () {
    CalendarEvent timedEvent({String? location}) => CalendarEvent(
      id: 'ms:AAMk1',
      title: 'Standup',
      location: location,
      startsAt: DateTime.utc(2026, 10, 24, 16),
      endsAt: DateTime.utc(2026, 10, 24, 17, 30, 5),
      calendarId: 'cal-1',
      calendarName: 'Work',
      colorValue: 0xFF112233,
    );

    CalendarEvent allDayEvent() => CalendarEvent(
      id: 'ms:AAMk2',
      title: 'Holiday',
      startsAt: DateTime(2026, 10, 24),
      endsAt: DateTime(2026, 10, 26),
      isAllDay: true,
      calendarId: 'cal-1',
      calendarName: 'Work',
      colorValue: 0xFF112233,
    );

    test('timed: UTC wall time and zone, only modeled fields', () {
      final json = GraphEventMapper.toJson(
        timedEvent(location: 'Room 4'),
        forUpdate: false,
        allDayTimeZone: 'Europe/Berlin',
      );
      expect(json, {
        'subject': 'Standup',
        'isAllDay': false,
        'start': {'dateTime': '2026-10-24T16:00:00', 'timeZone': 'UTC'},
        'end': {'dateTime': '2026-10-24T17:30:05', 'timeZone': 'UTC'},
        'location': {'displayName': 'Room 4'},
      });
      expect(json.containsKey('body'), isFalse);
    });

    test('all-day: midnight dates in the given zone', () {
      final json = GraphEventMapper.toJson(
        allDayEvent(),
        forUpdate: false,
        allDayTimeZone: 'Europe/Berlin',
      );
      expect(json['isAllDay'], isTrue);
      expect(json['start'], {
        'dateTime': '2026-10-24T00:00:00',
        'timeZone': 'Europe/Berlin',
      });
      expect(json['end'], {
        'dateTime': '2026-10-26T00:00:00',
        'timeZone': 'Europe/Berlin',
      });
    });

    test('create omits an empty location, update clears it', () {
      final create = GraphEventMapper.toJson(
        timedEvent(),
        forUpdate: false,
        allDayTimeZone: 'UTC',
      );
      final update = GraphEventMapper.toJson(
        timedEvent(),
        forUpdate: true,
        allDayTimeZone: 'UTC',
      );
      expect(create.containsKey('location'), isFalse);
      expect(update['location'], {'displayName': ''});
    });
  });
}
