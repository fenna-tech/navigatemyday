// homeHeadline and isLiveEta (V-HOME-7, V-HOME-8).
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/home/home_headline.dart';

void main() {
  final start = DateTime.utc(2026, 11, 17, 15, 0);

  group('homeHeadline with an ETA (V-HOME-7)', () {
    test('is LeaveBy(start - eta) while that instant is ahead', () {
      final h = homeHeadline(
        startsAt: start,
        now: DateTime.utc(2026, 11, 17, 14, 0),
        etaMinutes: 18,
      );
      expect(h, HomeHeadlineLeaveBy(DateTime.utc(2026, 11, 17, 14, 42)));
    });

    test('is LeaveNow when the leave time equals now', () {
      final h = homeHeadline(
        startsAt: start,
        now: DateTime.utc(2026, 11, 17, 14, 42),
        etaMinutes: 18,
      );
      expect(h, const HomeHeadlineLeaveNow());
    });

    test('is LeaveNow when the leave time is before now', () {
      final h = homeHeadline(
        startsAt: start,
        now: DateTime.utc(2026, 11, 17, 14, 50),
        etaMinutes: 18,
      );
      expect(h, const HomeHeadlineLeaveNow());
    });

    test('is LeaveNow after the start too', () {
      final h = homeHeadline(
        startsAt: start,
        now: DateTime.utc(2026, 11, 17, 15, 30),
        etaMinutes: 18,
      );
      expect(h, const HomeHeadlineLeaveNow());
    });

    test('an ETA of 0 leaves at the start time', () {
      expect(
        homeHeadline(
          startsAt: start,
          now: DateTime.utc(2026, 11, 17, 14, 59),
          etaMinutes: 0,
        ),
        HomeHeadlineLeaveBy(start),
      );
      expect(
        homeHeadline(startsAt: start, now: start, etaMinutes: 0),
        const HomeHeadlineLeaveNow(),
      );
    });
  });

  group('homeHeadline without an ETA (V-HOME-7)', () {
    test('is StartsAt before the start', () {
      expect(
        homeHeadline(startsAt: start, now: DateTime.utc(2026, 11, 17, 14)),
        HomeHeadlineStartsAt(start),
      );
    });

    test('is StartedAt at and after the start', () {
      expect(
        homeHeadline(startsAt: start, now: start),
        HomeHeadlineStartedAt(start),
      );
      expect(
        homeHeadline(startsAt: start, now: DateTime.utc(2026, 11, 17, 16)),
        HomeHeadlineStartedAt(start),
      );
    });
  });

  group('isLiveEta (V-HOME-8)', () {
    test('is true only on iOS when driving', () {
      for (final platform in TargetPlatform.values) {
        for (final mode in TravelMode.values) {
          expect(
            isLiveEta(platform: platform, mode: mode),
            platform == TargetPlatform.iOS && mode == TravelMode.driving,
            reason: '${platform.name} ${mode.name}',
          );
        }
      }
    });
  });
}
