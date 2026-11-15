import 'package:navigatemyday/features/home/models/home_stop.dart';

/// Estimates travel time to an event location.
///
/// Synchronous for now so the Events controller keeps its current
/// synchronous behavior (spec R19, R35). A real, network-backed estimator is
/// owned by `api-integrator` and out of scope for M2.
abstract interface class EtaEstimator {
  /// Minutes from [origin] (null: the user's current position) to
  /// [destination] using [mode], or null when no estimate is available.
  int? estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
  });
}
