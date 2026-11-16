import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/announce/out_of_area_suffix.dart';
import 'package:navigatemyday/data/geocoding/models/geocoded_address.dart';

const _portland = GeocodedAddress(
  city: 'Portland',
  province: 'Oregon',
  country: 'United States',
  isoCountryCode: 'US',
);
const _seattle = GeocodedAddress(
  street: 'Pine Street',
  city: 'Seattle',
  province: 'Washington',
  country: 'United States',
  isoCountryCode: 'US',
);
const _vancouver = GeocodedAddress(
  street: 'Main Street',
  city: 'Vancouver',
  province: 'British Columbia',
  country: 'Canada',
  isoCountryCode: 'CA',
);

void main() {
  group('outOfAreaSuffix same area', () {
    test('same state and country gives no suffix', () {
      const dest = GeocodedAddress(
        city: 'Salem',
        province: 'Oregon',
        country: 'United States',
        isoCountryCode: 'US',
      );
      expect(outOfAreaSuffix(dest, _portland, '1 Oak Street'), '');
    });

    test('the same area with different case and spacing gives none', () {
      const dest = GeocodedAddress(
        province: ' OREGON ',
        country: 'united states',
        isoCountryCode: 'us',
      );
      expect(outOfAreaSuffix(dest, _portland, '1 Oak Street'), '');
    });
  });

  group('outOfAreaSuffix other state, same country', () {
    test('adds city and state', () {
      expect(
        outOfAreaSuffix(_seattle, _portland, '500 Pine Street'),
        ', Seattle, Washington',
      );
    });

    test('never adds the country', () {
      expect(
        outOfAreaSuffix(_seattle, _portland, '500 Pine Street'),
        isNot(contains('United States')),
      );
    });

    test('compares states case-insensitively', () {
      const dest = GeocodedAddress(
        city: 'Salem',
        province: 'OREGON',
        country: 'United States',
        isoCountryCode: 'US',
      );
      expect(outOfAreaSuffix(dest, _portland, '1 Oak Street'), '');
    });

    test('a destination with no state gives none', () {
      const dest = GeocodedAddress(city: 'Seattle', isoCountryCode: 'US');
      expect(outOfAreaSuffix(dest, _portland, '500 Pine Street'), '');
    });

    test('a user with no state and no country gives none', () {
      const user = GeocodedAddress(city: 'Somewhere');
      expect(outOfAreaSuffix(_seattle, user, '500 Pine Street'), '');
    });

    test('a user with a country but no state gives none', () {
      const user = GeocodedAddress(
        country: 'United States',
        isoCountryCode: 'US',
      );
      expect(outOfAreaSuffix(_seattle, user, '500 Pine Street'), '');
    });
  });

  group('outOfAreaSuffix other country', () {
    test('adds city, province and country', () {
      expect(
        outOfAreaSuffix(_vancouver, _portland, '1234 Main Street'),
        ', Vancouver, British Columbia, Canada',
      );
    });

    test('is symmetric: a US address for a Canadian user', () {
      expect(
        outOfAreaSuffix(_seattle, _vancouver, '500 Pine Street'),
        ', Seattle, Washington, United States',
      );
    });

    test('compares by ISO code when both sides have one', () {
      // Different spellings of the same country: no suffix.
      const dest = GeocodedAddress(
        city: 'Salem',
        province: 'Oregon',
        country: 'USA',
        isoCountryCode: 'US',
      );
      expect(outOfAreaSuffix(dest, _portland, '1 Oak Street'), '');
    });

    test('same names but different ISO codes still differ', () {
      const dest = GeocodedAddress(
        city: 'Paris',
        province: 'Texas',
        country: 'Same Name',
        isoCountryCode: 'FR',
      );
      const user = GeocodedAddress(
        province: 'Texas',
        country: 'Same Name',
        isoCountryCode: 'US',
      );
      expect(
        outOfAreaSuffix(dest, user, '1 Rue X'),
        ', Paris, Texas, Same Name',
      );
    });

    test('falls back to the country name when one side has no ISO code', () {
      const dest = GeocodedAddress(
        city: 'Vancouver',
        province: 'British Columbia',
        country: 'Canada',
      );
      expect(
        outOfAreaSuffix(dest, _portland, '1 Main Street'),
        ', Vancouver, British Columbia, Canada',
      );
      const sameByName = GeocodedAddress(
        province: 'Oregon',
        country: 'united states',
      );
      expect(outOfAreaSuffix(sameByName, _portland, '1 Oak Street'), '');
    });

    test('with no ISO codes, the names are compared', () {
      const dest = GeocodedAddress(city: 'Leeds', country: 'United Kingdom');
      const user = GeocodedAddress(country: 'France');
      expect(
        outOfAreaSuffix(dest, user, '1 High Street'),
        ', Leeds, United Kingdom',
      );
    });

    test('without a destination province the city and country remain', () {
      const dest = GeocodedAddress(
        city: 'Monaco',
        country: 'Monaco',
        isoCountryCode: 'MC',
      );
      expect(outOfAreaSuffix(dest, _portland, '1 Rue X'), ', Monaco, Monaco');
    });

    test('with nothing to say about the destination it gives none', () {
      const dest = GeocodedAddress(isoCountryCode: 'FR');
      expect(outOfAreaSuffix(dest, _portland, '1 Rue X'), '');
    });

    test('when neither side names a country it is not a country change', () {
      const dest = GeocodedAddress(city: 'Salem', province: 'Oregon');
      expect(outOfAreaSuffix(dest, _portland, '1 Oak Street'), '');
    });
  });

  group('outOfAreaSuffix city is not repeated', () {
    test('a spoken address already ending with the city drops it', () {
      expect(
        outOfAreaSuffix(_seattle, _portland, '500 Pine Street, Seattle'),
        ', Washington',
      );
      expect(
        outOfAreaSuffix(_vancouver, _portland, '1234 Main Street, vancouver '),
        ', British Columbia, Canada',
      );
    });

    test('a city that only ends a longer word is still added', () {
      const dest = GeocodedAddress(
        city: 'Port',
        province: 'Washington',
        country: 'United States',
        isoCountryCode: 'US',
      );
      expect(
        outOfAreaSuffix(dest, _portland, '9 Elm Street, Newport'),
        ', Port, Washington',
      );
    });

    test('a city in the middle of the spoken text is still added', () {
      expect(
        outOfAreaSuffix(_seattle, _portland, 'Seattle Center, 305 Harrison'),
        ', Seattle, Washington',
      );
    });

    test('an empty city is omitted', () {
      const dest = GeocodedAddress(
        city: '  ',
        province: 'Washington',
        country: 'United States',
        isoCountryCode: 'US',
      );
      expect(outOfAreaSuffix(dest, _portland, '9 Elm Street'), ', Washington');
    });
  });

  group('outOfAreaSuffix unknown areas', () {
    test('an unknown user area gives none', () {
      expect(outOfAreaSuffix(_vancouver, null, '1234 Main Street'), '');
    });

    test('an unknown destination gives none', () {
      expect(outOfAreaSuffix(null, _portland, '1234 Main Street'), '');
    });

    test('both unknown gives none', () {
      expect(outOfAreaSuffix(null, null, ''), '');
    });
  });
}
