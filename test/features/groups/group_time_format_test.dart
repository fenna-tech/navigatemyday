import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/groups/group_time_format.dart';

void main() {
  GroupTimeFormat f12() =>
      GroupTimeFormat(use24HourTime: false, locale: 'en_US');
  GroupTimeFormat f24() =>
      GroupTimeFormat(use24HourTime: true, locale: 'en_US');

  group('G-R23 dateKey', () {
    test('is a zero-padded local yyyy-MM-dd', () {
      expect(GroupTimeFormat.dateKey(DateTime(2026, 3, 4)), '2026-03-04');
    });

    test('uses the device-local day of a UTC instant', () {
      final local = DateTime(2026, 3, 4, 23, 30);
      expect(GroupTimeFormat.dateKey(local.toUtc()), '2026-03-04');
    });
  });

  group('G-R18 eventRange', () {
    final now = DateTime(2026, 11, 15, 9);

    test('a single event today shows the time range only (12-hour)', () {
      expect(
        f12().eventRange(
          DateTime(2026, 11, 15, 10),
          DateTime(2026, 11, 15, 11, 30),
          now: now,
        ),
        '10:00 – 11:30 AM',
      );
    });

    test('a range across AM and PM shows both markers', () {
      expect(
        f12().eventRange(
          DateTime(2026, 11, 15, 11),
          DateTime(2026, 11, 15, 13, 30),
          now: now,
        ),
        '11:00 AM – 1:30 PM',
      );
    });

    test('midnight hour reads 12:05 AM', () {
      expect(
        f12().eventRange(
          DateTime(2026, 11, 15, 0, 5),
          DateTime(2026, 11, 15, 1),
          now: now,
        ),
        '12:05 – 1:00 AM',
      );
    });

    test('the 24-hour setting is honored', () {
      expect(
        f24().eventRange(
          DateTime(2026, 11, 15, 14, 5),
          DateTime(2026, 11, 15, 15, 30),
          now: now,
        ),
        '14:05 – 15:30',
      );
    });

    test('a UTC instant is shown in device-local time', () {
      final start = DateTime(2026, 11, 15, 14, 5).toUtc();
      final end = DateTime(2026, 11, 15, 15, 5).toUtc();
      expect(f12().eventRange(start, end, now: now), '2:05 – 3:05 PM');
    });

    test('an event on another day shows its date before the range', () {
      expect(
        f12().eventRange(
          DateTime(2026, 11, 16, 14, 5),
          DateTime(2026, 11, 16, 15, 5),
          now: now,
        ),
        'Mon, Nov 16, 2:05 – 3:05 PM',
      );
    });

    test('a range spanning days shows both dates and times', () {
      expect(
        f12().eventRange(
          DateTime(2026, 11, 16, 10),
          DateTime(2026, 11, 17, 11),
          now: now,
        ),
        'Nov 16, 10:00 AM – Nov 17, 11:00 AM',
      );
    });
  });

  test('G-R17 dayLabel is the short weekday and date', () {
    expect(f12().dayLabel(DateTime(2026, 11, 15, 8)), 'Sun, Nov 15');
  });

  test('time follows the 24-hour setting', () {
    expect(f12().time(DateTime(2026, 11, 15, 13, 5)), '1:05 PM');
    expect(f24().time(DateTime(2026, 11, 15, 13, 5)), '13:05');
  });
}
