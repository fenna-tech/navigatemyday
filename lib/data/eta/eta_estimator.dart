import 'package:navigatemyday/data/travel/travel_mode.dart';

/// Estimates travel time to an event location.
///
/// Asynchronous so network- or MapKit-backed estimators can be plugged in.
/// The events notifier keeps a synchronous read API on top of it (spec R19,
/// R35): estimators that already know the answer (the fixed and "no estimate"
/// ones) return a `SynchronousFuture`, so their value is available in the same
/// frame.
abstract interface class EtaEstimator {
  /// Minutes from [origin] (null: the user's current position) to
  /// [destination] using [mode], or null when no estimate is available.
  ///
  /// [eventStart] is the event's start; estimators may use it to shorten how
  /// long an answer is reused near the event.
  ///
  /// Never throws: every failure completes with null.
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  });
}
