import 'package:flutter/foundation.dart' show SynchronousFuture;

import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// [EtaEstimator] with no estimates: [estimateMinutes] is null for every
/// input, so no ETA is shown (R43, D9).
///
/// The production estimator until a real ETA engine exists (owned by
/// `api-integrator`).
final class NoEtaEstimator implements EtaEstimator {
  const NoEtaEstimator();

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) => SynchronousFuture<int?>(null);
}
