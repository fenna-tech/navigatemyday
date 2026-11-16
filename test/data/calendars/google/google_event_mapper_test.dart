import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/google/google_event_id.dart';
import 'package:navigatemyday/data/calendars/google/google_event_mapper.dart';
import 'package:navigatemyday/data/calendars/google/models/google_dtos.dart';
import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';

const _calendar = CalendarInfo(
  id: 'me@gmail.com',
  name: 'Me',
  accountLabel: 'me@gmail.com',
  colorValue: 0xFF123456,
);

GoogleEventDto _dto(Map<String, dynamic> json) => GoogleEventDto.fromJson(json);

void main() {
  group('colorFromHex', () {
    test('maps #rrggbb to an opaque ARGB int', () {
      expect(GoogleEventMapper.colorFromHex('#9fc6e7'), 0xFF9FC6E7);
      expect(GoogleEventMapper.colorFromHex(' 9FC6E7 '), 0xFF9FC6E7);
    });

    test('falls back for null, empty and malformed values', () {
      for (final bad in [null, '', '#abc', '#12345g', '#1234567']) {
        expect(GoogleEventMapper.colorFromHex(bad), 0xFF6A6F63, reason: '$bad');
      }
    });
  });

  group('calendarFromDto', () {
    GoogleCalendarListEntryDto entry(Map<String, dynamic> json) =>
        GoogleCalendarListEntryDto.fromJson(json);

    test('uses summaryOverride, then summary, then the id', () {
      String name(Map<String, dynamic> json) =>
          GoogleEventMapper.calendarFromDto(
            entry({'id': 'c', ...json}),
            accountLabel: 'a',
          )!.name;
      expect(name({'summary': 'S', 'summaryOverride': 'O'}), 'O');
      expect(name({'summary': 'S'}), 'S');
      expect(name({}), 'c');
    });

    test('writable only for owner and writer', () {
      bool writable(String? role) => GoogleEventMapper.calendarFromDto(
        entry({'id': 'c', 'accessRole': role}),
        accountLabel: 'a',
      )!.isWritable;
      expect(writable('owner'), isTrue);
      expect(writable('writer'), isTrue);
      expect(writable('reader'), isFalse);
      expect(writable('freeBusyReader'), isFalse);
      expect(writable(null), isFalse);
    });

    test('skips entries without id and deleted or hidden ones', () {
      for (final json in <Map<String, dynamic>>[
        {'summary': 'no id'},
        {'id': ''},
        {'id': 'c', 'deleted': true},
        {'id': 'c', 'hidden': true},
      ]) {
        expect(
          GoogleEventMapper.calendarFromDto(entry(json), accountLabel: 'a'),
          isNull,
          reason: '$json',
        );
      }
    });
  });

  group('eventFromDto', () {
    test('timed event with an offset becomes UTC instants', () {
      final event = GoogleEventMapper.eventFromDto(
        _dto({
          'id': 'ev1',
          'summary': 'Dentist',
          'location': ' 1 Main St ',
          'start': {'dateTime': '2026-10-24T09:00:00-07:00'},
          'end': {'dateTime': '2026-10-24T10:00:00-07:00'},
        }),
        _calendar,
      )!;
      expect(event.id, 'google:me@gmail.com:ev1');
      expect(event.title, 'Dentist');
      expect(event.location, '1 Main St');
      expect(event.isAllDay, isFalse);
      expect(event.startsAt, DateTime.utc(2026, 10, 24, 16));
      expect(event.startsAt.isUtc, isTrue);
      expect(event.endsAt, DateTime.utc(2026, 10, 24, 17));
      expect(event.calendarId, 'me@gmail.com');
      expect(event.calendarName, 'Me');
      expect(event.colorValue, 0xFF123456);
      expect(event.isWritable, isTrue);
    });

    test('accepts fractional seconds and Z', () {
      final event = GoogleEventMapper.eventFromDto(
        _dto({
          'id': 'ev1',
          'start': {'dateTime': '2026-10-24T16:00:00.500Z'},
          'end': {'dateTime': '2026-10-24T17:00:00Z'},
        }),
        _calendar,
      )!;
      expect(event.startsAt, DateTime.utc(2026, 10, 24, 16, 0, 0, 500));
    });

    test('all-day event keeps local dates and the exclusive end', () {
      final event = GoogleEventMapper.eventFromDto(
        _dto({
          'id': 'ev2',
          'summary': 'Holiday',
          'location': '',
          'start': {'date': '2026-10-24'},
          'end': {'date': '2026-10-25'},
        }),
        _calendar,
      )!;
      expect(event.isAllDay, isTrue);
      expect(event.startsAt, DateTime(2026, 10, 24));
      expect(event.endsAt, DateTime(2026, 10, 25));
      expect(event.startsAt.isUtc, isFalse);
      expect(event.location, isNull);
    });

    test('multi-day all-day event spans its exclusive end', () {
      final event = GoogleEventMapper.eventFromDto(
        _dto({
          'id': 'ev3',
          'start': {'date': '2026-12-30'},
          'end': {'date': '2027-01-02'},
        }),
        _calendar,
      )!;
      expect(event.startsAt, DateTime(2026, 12, 30));
      expect(event.endsAt, DateTime(2027, 1, 2));
    });

    test('a missing title is an empty string', () {
      final event = GoogleEventMapper.eventFromDto(
        _dto({
          'id': 'ev1',
          'start': {'dateTime': '2026-10-24T16:00:00Z'},
          'end': {'dateTime': '2026-10-24T17:00:00Z'},
        }),
        _calendar,
      )!;
      expect(event.title, '');
    });

    test('returns null for unusable items', () {
      final cases = <String, Map<String, dynamic>>{
        'no id': {
          'start': {'date': '2026-10-24'},
          'end': {'date': '2026-10-25'},
        },
        'cancelled': {
          'id': 'x',
          'status': 'cancelled',
          'start': {'date': '2026-10-24'},
          'end': {'date': '2026-10-25'},
        },
        'no start': {
          'id': 'x',
          'end': {'date': '2026-10-25'},
        },
        'no end': {
          'id': 'x',
          'start': {'date': '2026-10-24'},
        },
        'bad date': {
          'id': 'x',
          'start': {'date': '2026-02-30'},
          'end': {'date': '2026-03-01'},
        },
        'date and dateTime mixed': {
          'id': 'x',
          'start': {'date': '2026-10-24'},
          'end': {'dateTime': '2026-10-25T00:00:00Z'},
        },
        'dateTime without offset': {
          'id': 'x',
          'start': {'dateTime': '2026-10-24T09:00:00'},
          'end': {'dateTime': '2026-10-24T10:00:00'},
        },
        'garbage dateTime': {
          'id': 'x',
          'start': {'dateTime': 'tomorrow'},
          'end': {'dateTime': 'later'},
        },
        'empty start': {
          'id': 'x',
          'start': <String, dynamic>{},
          'end': <String, dynamic>{},
        },
      };
      for (final entry in cases.entries) {
        expect(
          GoogleEventMapper.eventFromDto(_dto(entry.value), _calendar),
          isNull,
          reason: entry.key,
        );
      }
    });
  });

  test('removedId names only cancelled items', () {
    expect(
      GoogleEventMapper.removedId(
        _dto({'id': 'a', 'status': 'cancelled'}),
        'me@gmail.com',
      ),
      'google:me@gmail.com:a',
    );
    expect(
      GoogleEventMapper.removedId(
        _dto({'id': 'a', 'status': 'confirmed'}),
        'me@gmail.com',
      ),
      isNull,
    );
  });

  group('write bodies', () {
    CalendarEvent timed({String? location}) => CalendarEvent(
      id: 'google:me@gmail.com:ev1',
      title: 'Dentist',
      location: location,
      startsAt: DateTime.utc(2026, 10, 24, 16),
      endsAt: DateTime.utc(2026, 10, 24, 17, 30),
      calendarId: 'me@gmail.com',
      calendarName: 'Me',
      colorValue: 0xFF123456,
    );

    CalendarEvent allDay() => CalendarEvent(
      id: 'google:me@gmail.com:ev2',
      title: 'Trip',
      startsAt: DateTime(2026, 10, 4),
      endsAt: DateTime(2026, 10, 6),
      isAllDay: true,
      calendarId: 'me@gmail.com',
      calendarName: 'Me',
      colorValue: 0xFF123456,
    );

    test('create sends title, location, start and end, never notes', () {
      expect(GoogleEventMapper.createBody(timed(location: ' Clinic ')), {
        'summary': 'Dentist',
        'location': 'Clinic',
        'start': {'dateTime': '2026-10-24T16:00:00Z'},
        'end': {'dateTime': '2026-10-24T17:30:00Z'},
      });
      final noLocation = GoogleEventMapper.createBody(timed());
      expect(noLocation.containsKey('location'), isFalse);
      expect(noLocation.containsKey('description'), isFalse);
    });

    test('create all-day sends dates', () {
      expect(GoogleEventMapper.createBody(allDay()), {
        'summary': 'Trip',
        'start': {'date': '2026-10-04'},
        'end': {'date': '2026-10-06'},
      });
    });

    test('patch clears the other time key and an empty location', () {
      final timedBody = GoogleEventMapper.patchBody(timed());
      expect(timedBody, {
        'summary': 'Dentist',
        'location': '',
        'start': {'dateTime': '2026-10-24T16:00:00Z', 'date': null},
        'end': {'dateTime': '2026-10-24T17:30:00Z', 'date': null},
      });
      expect(timedBody.containsKey('description'), isFalse);
      expect(GoogleEventMapper.patchBody(allDay())['start'], {
        'date': '2026-10-04',
        'dateTime': null,
      });
    });

    test('formatInstant keeps real fractions only', () {
      expect(
        GoogleEventMapper.formatInstant(DateTime.utc(2026, 1, 2, 3, 4, 5)),
        '2026-01-02T03:04:05Z',
      );
      expect(
        GoogleEventMapper.formatInstant(DateTime.utc(2026, 1, 2, 3, 4, 5, 250)),
        '2026-01-02T03:04:05.250Z',
      );
    });
  });

  group('GoogleEventId', () {
    test('builds and parses', () {
      final id = GoogleEventId.build(
        'en.usa#holiday@group.v.calendar.google.com',
        'abc_20261024',
      );
      expect(
        id,
        'google:en.usa#holiday@group.v.calendar.google.com:abc_20261024',
      );
      final parsed = GoogleEventId.tryParse(id)!;
      expect(parsed.calendarId, 'en.usa#holiday@group.v.calendar.google.com');
      expect(parsed.eventId, 'abc_20261024');
    });

    test('rejects other providers and malformed ids', () {
      for (final bad in [
        'ms:abc',
        'apple:abc',
        'google:',
        'google:abc',
        'google:a:',
        'google::b',
        'plain',
      ]) {
        expect(GoogleEventId.tryParse(bad), isNull, reason: bad);
      }
    });
  });
}
