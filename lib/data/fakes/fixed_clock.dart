import 'package:navigatemyday/data/clock.dart';

/// [Clock] that always returns the same instant. For tests and the demo flavor.
final class FixedClock implements Clock {
  const FixedClock(this._now);

  final DateTime _now;

  @override
  DateTime now() => _now;
}
