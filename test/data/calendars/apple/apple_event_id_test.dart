import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/apple/apple_event_id.dart';

void main() {
  final start = DateTime.utc(2026, 11, 20, 14, 30);

  test('builds a plain id for a single event', () {
    expect(AppleEventId.build('ABC'), 'apple:ABC');
  });

  test('builds an id with the occurrence start in UTC for a recurring one', () {
    expect(
      AppleEventId.build('ABC', occurrenceStart: start),
      'apple:ABC@2026-11-20T14:30:00.000Z',
    );
    // A local DateTime is converted to UTC first.
    expect(
      AppleEventId.build('ABC', occurrenceStart: start.toLocal()),
      'apple:ABC@2026-11-20T14:30:00.000Z',
    );
  });

  test('parses both forms back', () {
    expect(AppleEventId.tryParse('apple:ABC'), const AppleEventId('ABC'));
    expect(
      AppleEventId.tryParse('apple:ABC@2026-11-20T14:30:00.000Z'),
      AppleEventId('ABC', start),
    );
  });

  test('keeps colons in the identifier', () {
    final id = AppleEventId.build('1A2B:3C4D', occurrenceStart: start);
    final parsed = AppleEventId.tryParse(id)!;
    expect(parsed.eventIdentifier, '1A2B:3C4D');
    expect(parsed.occurrenceStartUtc, start);
  });

  test(
    'an @ that is not followed by a UTC timestamp stays in the identifier',
    () {
      expect(AppleEventId.tryParse('apple:a@b')?.eventIdentifier, 'a@b');
      // A timestamp without a zone is not trusted as an occurrence.
      expect(
        AppleEventId.tryParse('apple:a@2026-11-20T14:30:00')
            ?.occurrenceStartUtc,
        isNull,
      );
    },
  );

  test('rejects ids of other providers and empty ones', () {
    expect(AppleEventId.tryParse('google:cal:ev'), isNull);
    expect(AppleEventId.tryParse('ms:ev'), isNull);
    expect(AppleEventId.tryParse('apple:'), isNull);
    expect(AppleEventId.tryParse(''), isNull);
  });

  test('round-trips through toString', () {
    final id = AppleEventId('X:1', start);
    expect(AppleEventId.tryParse(id.toString()), id);
  });
}
