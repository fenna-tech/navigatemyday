import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/announce/current_area_resolver.dart';
import 'package:navigatemyday/data/fakes/fake_location_service.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/features/siri/siri_announcements.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/siri_fixtures.dart';

const _portland = GeocodedAddress(
  city: 'Portland',
  province: 'Oregon',
  country: 'United States',
  isoCountryCode: 'US',
);

void main() {
  const vancouverText = '1234 Main St, Vancouver, BC V6A 2T1, Canada';
  late FakeAddressGeocoder geocoder;
  late FakeLocationService location;

  setUp(() {
    geocoder = FakeAddressGeocoder(
      forwardResults: {vancouverText.toLowerCase(): fxVancouver},
      reverseResults: {
        FakeAddressGeocoder.coordinateKey(
          FakeLocationService.fixed.latitude,
          FakeLocationService.fixed.longitude,
        ): _portland,
      },
    );
    location = FakeLocationService();
  });

  Future<Map<String, String>> compute({CurrentAreaResolver? resolver}) =>
      computeSiriAnnouncements(
        stops: [stop('a', address: vancouverText)],
        places: [fxSaved('p1', name: 'Home')],
        carPlaces: [fxPrivateEntry('p1', name: 'Home')],
        geocoder: geocoder,
        areaResolver: resolver,
      );

  group('computeSiriAnnouncements with an area resolver', () {
    test('adds the out-of-area suffix to stop sentences', () async {
      final result = await compute(
        resolver: CurrentAreaResolver(location, geocoder),
      );
      expect(
        result['stop:a'],
        'Heading to Stop a, at 12 34 Main Street, Vancouver, '
        'British Columbia, Canada.',
      );
    });

    test('place sentences never get a suffix', () async {
      final result = await compute(
        resolver: CurrentAreaResolver(location, geocoder),
      );
      expect(result['place:p1'], 'Heading to Home.');
      expect(result['carPlace:p1'], 'Heading to Home.');
    });

    test('without a resolver there is no suffix', () async {
      final result = await compute();
      expect(
        result['stop:a'],
        'Heading to Stop a, at 12 34 Main Street, Vancouver.',
      );
    });

    test('a resolver with no position adds no suffix', () async {
      location.position = null;
      final result = await compute(
        resolver: CurrentAreaResolver(location, geocoder),
      );
      expect(
        result['stop:a'],
        'Heading to Stop a, at 12 34 Main Street, Vancouver.',
      );
    });

    test('resolves the user area once for all sentences', () async {
      await computeSiriAnnouncements(
        stops: [
          for (final id in ['a', 'b', 'c']) stop(id, address: vancouverText),
        ],
        places: const [],
        carPlaces: const [],
        geocoder: geocoder,
        areaResolver: CurrentAreaResolver(location, geocoder),
      );
      expect(geocoder.reverseCalls, hasLength(1));
    });
  });
}
