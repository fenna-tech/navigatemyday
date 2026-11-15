import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';

void main() {
  test('FixedClock.now always returns the pinned instant', () {
    final pinned = DateTime(2026, 11, 15, 8, 30);
    final clock = FixedClock(pinned);
    expect(clock.now(), pinned);
    expect(clock.now(), pinned);
  });

  test('SystemClock.now returns a time between two wall-clock reads', () {
    final before = DateTime.now();
    final value = const SystemClock().now();
    final after = DateTime.now();
    expect(value.isBefore(before), isFalse);
    expect(value.isAfter(after), isFalse);
  });
}
