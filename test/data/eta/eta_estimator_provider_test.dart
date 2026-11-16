import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/eta/caching_eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/eta/eta_live_overrides.dart';
import 'package:navigatemyday/data/eta/mapkit_route_time_source.dart';
import 'package:navigatemyday/data/eta/no_eta_estimator.dart';
import 'package:navigatemyday/data/fakes/fake_location_service.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../../fixtures/eta_fixtures.dart';

void main() {
  final source = FakeRouteTimeSource();
  final location = FakeLocationService();
  final geocoder = FakeAddressGeocoder();

  group('etaEstimatorForFlavor', () {
    test('demo is the fixed table, even with live pieces', () {
      expect(
        etaEstimatorForFlavor(
          AppFlavor.demo,
          source: source,
          location: location,
          geocoder: geocoder,
        ),
        isA<FixedEtaEstimator>(),
      );
      expect(etaEstimatorForFlavor(AppFlavor.demo), isA<FixedEtaEstimator>());
    });

    for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
      group(flavor.name, () {
        test('without a route source there are no estimates', () {
          expect(
            etaEstimatorForFlavor(
              flavor,
              location: location,
              geocoder: geocoder,
            ),
            isA<NoEtaEstimator>(),
          );
        });

        test('without a location service there are no estimates', () {
          expect(
            etaEstimatorForFlavor(flavor, source: source, geocoder: geocoder),
            isA<NoEtaEstimator>(),
          );
        });

        test('without a geocoder there are no estimates', () {
          expect(
            etaEstimatorForFlavor(flavor, source: source, location: location),
            isA<NoEtaEstimator>(),
          );
        });

        test('with nothing wired there are no estimates', () {
          expect(etaEstimatorForFlavor(flavor), isA<NoEtaEstimator>());
        });

        test('with all three pieces it is the caching estimator', () {
          expect(
            etaEstimatorForFlavor(
              flavor,
              source: source,
              location: location,
              geocoder: geocoder,
            ),
            isA<CachingEtaEstimator>(),
          );
        });
      });
    }

    test(
      'the caching estimator it builds answers through the source',
      () async {
        final estimator = etaEstimatorForFlavor(
          AppFlavor.prod,
          source: FakeRouteTimeSource(answer: 31),
          location: location,
          geocoder: geocoder,
        );
        expect(
          await estimator.estimateMinutes(
            origin: etaOrigin,
            destination: etaDestination,
            mode: TravelMode.driving,
          ),
          31,
        );
      },
    );
  });

  group('liveRouteTimeSourceFor', () {
    test('iOS is MapKit and never builds the ORS source', () {
      var created = 0;
      final result = liveRouteTimeSourceFor(TargetPlatform.iOS, () {
        created++;
        return source;
      });
      expect(result, isA<MapKitRouteTimeSource>());
      expect(created, 0);
    });

    test('Android is the ORS source from the factory', () {
      var created = 0;
      final result = liveRouteTimeSourceFor(TargetPlatform.android, () {
        created++;
        return source;
      });
      expect(result, same(source));
      expect(created, 1);
    });

    for (final platform in [
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.fuchsia,
    ]) {
      test('${platform.name} has no source', () {
        var created = 0;
        final result = liveRouteTimeSourceFor(platform, () {
          created++;
          return source;
        });
        expect(result, isNull);
        expect(created, 0);
      });
    }
  });
}
