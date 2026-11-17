import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/calendar_choice_codec.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';

void main() {
  group('encodeDefaultCalendarIds / decodeDefaultCalendarIds', () {
    test('round trip, sorted by source name', () {
      const ids = {
        CalendarSource.microsoft: 'ms-1',
        CalendarSource.apple: 'a-1',
      };
      final text = encodeDefaultCalendarIds(ids);
      expect(text, '{"apple":"a-1","microsoft":"ms-1"}');
      expect(decodeDefaultCalendarIds(text), ids);
    });

    test('empty ids are not stored', () {
      expect(
        encodeDefaultCalendarIds({
          CalendarSource.google: '',
          CalendarSource.apple: 'a-1',
        }),
        '{"apple":"a-1"}',
      );
      expect(encodeDefaultCalendarIds(const {}), '{}');
    });

    test('unknown sources, non-strings and empty ids are dropped', () {
      expect(
        decodeDefaultCalendarIds(
          '{"yahoo":"x","google":7,"apple":"","microsoft":null,"x":"y"}',
        ),
        isEmpty,
      );
    });

    test('unreadable text and wrong shapes read as none', () {
      for (final bad in ['{nope', '', '[]', '"google"', '3', 'null']) {
        expect(decodeDefaultCalendarIds(bad), isEmpty, reason: bad);
      }
    });
  });

  group('backfillDefaultCalendarIds', () {
    test('takes each non-empty primary, ignores extras', () {
      expect(
        backfillDefaultCalendarIds(
          '{"google":{"primaryId":"g","extraIds":["x"]},'
          '"microsoft":{"primaryId":"","extraIds":["y"]}}',
        ),
        '{"google":"g"}',
      );
    });

    test('unreadable choices give an empty object', () {
      for (final bad in ['{nope', '', '[]', 'null', '{}']) {
        expect(backfillDefaultCalendarIds(bad), '{}', reason: bad);
      }
    });
  });

  group('AppSettings.storedDefaultCalendarId', () {
    test('returns the stored id or an empty string', () {
      final settings = AppSettings.initial(
        platform: TargetPlatform.iOS,
        use24HourTime: false,
      ).copyWith(defaultCalendarIds: {CalendarSource.google: 'g'});
      expect(settings.storedDefaultCalendarId(CalendarSource.google), 'g');
      expect(settings.storedDefaultCalendarId(CalendarSource.apple), '');
    });
  });
}
