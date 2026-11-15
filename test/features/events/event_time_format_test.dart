import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';

/// Builds a UTC instant equal to the given local wall-clock time, so the
/// expected text does not depend on the machine's timezone.
DateTime _at(int hour, int minute, {int day = 15}) =>
    DateTime(2026, 11, day, hour, minute).toUtc();

void main() {
  setUpAll(() => initializeDateFormatting('en_US'));

  final f12 = EventTimeFormat(use24HourTime: false, locale: 'en_US');
  final f24 = EventTimeFormat(use24HourTime: true, locale: 'en_US');

  group('EventTimeFormat.time', () {
    test('12-hour setting formats afternoon time as h:mm PM', () {
      expect(f12.time(_at(14, 5)), '2:05 PM');
    });

    test('12-hour setting formats midnight as 12:00 AM', () {
      expect(f12.time(_at(0, 0)), '12:00 AM');
    });

    test('12-hour setting formats noon as 12:00 PM', () {
      expect(f12.time(_at(12, 0)), '12:00 PM');
    });

    test('12-hour setting formats 23:59 as 11:59 PM', () {
      expect(f12.time(_at(23, 59)), '11:59 PM');
    });

    test('24-hour setting formats afternoon time as HH:mm', () {
      expect(f24.time(_at(14, 5)), '14:05');
    });

    test('24-hour setting formats midnight as 00:00', () {
      expect(f24.time(_at(0, 0)), '00:00');
    });

    test('24-hour setting formats noon as 12:00', () {
      expect(f24.time(_at(12, 0)), '12:00');
    });

    test('12-hour output uses a plain space before the day period', () {
      expect(f12.time(_at(9, 30)), '9:30 AM');
      expect(f12.time(_at(9, 30)).contains('\u202f'), isFalse);
    });
  });

  group('EventTimeFormat.timeRange', () {
    test('12-hour range sharing a day period shows it once', () {
      expect(f12.timeRange(_at(10, 0), _at(11, 30)), '10:00 – 11:30 AM');
    });

    test('12-hour range across noon shows both day periods', () {
      expect(f12.timeRange(_at(11, 0), _at(13, 0)), '11:00 AM – 1:00 PM');
    });

    test('24-hour range uses HH:mm with an en dash', () {
      expect(f24.timeRange(_at(9, 0), _at(17, 45)), '09:00 – 17:45');
    });
  });

  group('EventTimeFormat dates (en_US)', () {
    test('headerDate formats as weekday, month, day', () {
      expect(f12.headerDate(_at(10, 0)), 'Sun, Nov 15');
    });

    test('detailDate includes the year', () {
      expect(f12.detailDate(_at(10, 0)), 'Sun, Nov 15, 2026');
    });

    test('editorDateTime joins month-day and 12-hour time', () {
      expect(f12.editorDateTime(_at(10, 0)), 'Nov 15, 10:00 AM');
    });

    test('editorDateTime joins month-day and 24-hour time', () {
      expect(f24.editorDateTime(_at(22, 15)), 'Nov 15, 22:15');
    });

    test('editorDate is month-day only, without a time (R17)', () {
      expect(f12.editorDate(DateTime(2026, 11, 23)), 'Nov 23');
      expect(f24.editorDate(DateTime(2026, 11, 23)), 'Nov 23');
    });

    test('dateKey formats the local day as yyyy-MM-dd', () {
      expect(EventTimeFormat.dateKey(_at(23, 30, day: 9)), '2026-11-09');
    });
  });
}
