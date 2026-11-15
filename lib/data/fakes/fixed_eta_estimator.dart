import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

/// [EtaEstimator] stub returning one fixed duration per [TravelMode],
/// independent of origin and destination (spec R19, section 4).
///
/// Still the default estimator in every flavor until a real one exists.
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
  int? estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
  }) => minutesFor(mode);
}
