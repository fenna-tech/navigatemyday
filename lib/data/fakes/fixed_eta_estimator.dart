import 'package:flutter/foundation.dart' show SynchronousFuture;

import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// [EtaEstimator] stub returning one fixed duration per [TravelMode],
/// independent of origin and destination (spec R19, section 4).
///
/// Used in the demo flavor and in tests only (R43, D9); other flavors use
/// `NoEtaEstimator`.
final class FixedEtaEstimator implements EtaEstimator {
  const FixedEtaEstimator();

  /// The fixed table: driving 18, walking 38, transit 24, cycling 22 minutes.
  static int minutesFor(TravelMode mode) => switch (mode) {
    TravelMode.driving => 18,
    TravelMode.walking => 38,
    TravelMode.transit => 24,
    TravelMode.cycling => 22,
  };

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) => SynchronousFuture<int?>(minutesFor(mode));
}
