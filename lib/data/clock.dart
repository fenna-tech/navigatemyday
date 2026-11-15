/// Source of the current time, injectable so tests and fakes can pin "now".
abstract interface class Clock {
  /// The current local time.
  DateTime now();
}

/// Production [Clock] backed by the device's wall clock.
final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
