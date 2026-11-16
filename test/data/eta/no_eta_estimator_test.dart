import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/eta/no_eta_estimator.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

void main() {
  group('NoEtaEstimator', () {
    test('returns null for every mode and destination (R43)', () async {
      const estimator = NoEtaEstimator();
      for (final mode in TravelMode.values) {
        expect(
          await estimator.estimateMinutes(
            destination: '10 Test Street',
            mode: mode,
          ),
          isNull,
          reason: mode.name,
        );
        expect(
          await estimator.estimateMinutes(
            origin: 'Home',
            destination: '',
            mode: mode,
          ),
          isNull,
          reason: '${mode.name} with origin',
        );
      }
    });
  });
}
