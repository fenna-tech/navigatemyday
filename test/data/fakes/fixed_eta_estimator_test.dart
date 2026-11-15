import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

void main() {
  group('FixedEtaEstimator', () {
    const estimator = FixedEtaEstimator();
    const expected = {
      TravelMode.driving: 18,
      TravelMode.walking: 38,
      TravelMode.transit: 24,
      TravelMode.cycling: 22,
    };

    test('table covers every travel mode', () {
      expect(expected.keys.toSet(), TravelMode.values.toSet());
    });

    for (final entry in expected.entries) {
      test('estimateMinutes for ${entry.key.name} returns ${entry.value}', () {
        expect(
          estimator.estimateMinutes(destination: 'Anywhere', mode: entry.key),
          entry.value,
        );
        expect(FixedEtaEstimator.minutesFor(entry.key), entry.value);
      });
    }

    test('estimateMinutes ignores origin and destination', () {
      expect(
        estimator.estimateMinutes(
          origin: 'A',
          destination: 'B',
          mode: TravelMode.driving,
        ),
        estimator.estimateMinutes(destination: 'C', mode: TravelMode.driving),
      );
    });
  });
}
