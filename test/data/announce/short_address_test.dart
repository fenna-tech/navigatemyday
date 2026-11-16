import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/announce/short_address.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';

void main() {
  group('shortAddressFromGeocoded', () {
    test(
      'joins number, street and city and drops region, postal and country',
      () {
        expect(
          shortAddressFromGeocoded(
            const GeocodedAddress(
              streetNumber: '123',
              street: 'Main Street',
              city: 'Springfield',
              province: 'IL',
              postalCode: '62704',
              country: 'United States',
              isoCountryCode: 'US',
            ),
          ),
          '123 Main Street, Springfield',
        );
      },
    );

    test('puts the unit first as its own segment', () {
      expect(
        shortAddressFromGeocoded(
          const GeocodedAddress(
            unit: 'Apt 4',
            streetNumber: '123',
            street: 'Main Street',
            city: 'Springfield',
          ),
        ),
        'Apt 4, 123 Main Street, Springfield',
      );
    });

    test('skips missing parts', () {
      expect(
        shortAddressFromGeocoded(
          const GeocodedAddress(street: 'Main Street', city: 'Springfield'),
        ),
        'Main Street, Springfield',
      );
      expect(
        shortAddressFromGeocoded(const GeocodedAddress(street: 'Main Street')),
        'Main Street',
      );
      expect(
        shortAddressFromGeocoded(const GeocodedAddress(city: 'Springfield')),
        'Springfield',
      );
    });

    test('treats blank parts as missing and trims the rest', () {
      expect(
        shortAddressFromGeocoded(
          const GeocodedAddress(
            unit: '  ',
            streetNumber: ' 5 ',
            street: ' Oak Avenue ',
            city: '',
          ),
        ),
        '5 Oak Avenue',
      );
    });

    test('is empty with neither street nor city', () {
      expect(shortAddressFromGeocoded(const GeocodedAddress()), '');
      expect(
        shortAddressFromGeocoded(
          const GeocodedAddress(
            unit: 'Apt 4',
            streetNumber: '5',
            province: 'IL',
            postalCode: '62704',
            country: 'USA',
          ),
        ),
        '',
      );
    });

    test('a unit without a street line is dropped', () {
      expect(
        shortAddressFromGeocoded(
          const GeocodedAddress(unit: 'Apt 4', city: 'Springfield'),
        ),
        'Springfield',
      );
    });
  });

  group('stripRegionSuffix', () {
    void table(String name, Map<String, String> cases) {
      group(name, () {
        cases.forEach((input, expected) {
          test('"$input" becomes "$expected"', () {
            expect(stripRegionSuffix(input), expected);
          });
        });
      });
    }

    table('US addresses', {
      '123 Main St, Springfield, IL 62704, USA': '123 Main St, Springfield',
      '123 Main St, Springfield, IL 62704': '123 Main St, Springfield',
      '123 Main St, Springfield, IL 62704-1234': '123 Main St, Springfield',
      '123 Main St, Springfield, IL': '123 Main St, Springfield',
      '123 Main St, Springfield IL 62704': '123 Main St, Springfield',
      '123 Main St, Springfield, Illinois 62704, United States':
          '123 Main St, Springfield',
      '123 Main St, Springfield, Illinois': '123 Main St, Springfield',
      '123 Main St, Springfield, United States of America':
          '123 Main St, Springfield',
      '123 Main St, Springfield, US': '123 Main St, Springfield',
      '123 Main St, Springfield, DC 20001': '123 Main St, Springfield',
    });

    table('Canadian addresses', {
      '1234 Main St, Vancouver, BC V6A 2T1, Canada': '1234 Main St, Vancouver',
      '1234 Main St, Vancouver, BC V6A2T1': '1234 Main St, Vancouver',
      '1234 Main St, Vancouver, BC': '1234 Main St, Vancouver',
      '1234 Main St, Vancouver, British Columbia, Canada':
          '1234 Main St, Vancouver',
      '1234 Main St, Vancouver, British Columbia': '1234 Main St, Vancouver',
      '100 Queen St, Toronto, ON M5H 2N2': '100 Queen St, Toronto',
      '100 Queen St, Toronto, Ontario, Canada': '100 Queen St, Toronto',
      '100 Rue Main, Montréal, Québec H2X 1Y4': '100 Rue Main, Montréal',
      '205-1234 Main St, Vancouver, BC V6A 2T1, Canada':
          '205-1234 Main St, Vancouver',
    });

    table('other countries', {
      '10 Downing St, London, UK': '10 Downing St, London',
      '10 Downing St, London, United Kingdom': '10 Downing St, London',
    });

    table('nothing to strip', {
      '123 Main St': '123 Main St',
      '123 Main St, Springfield': '123 Main St, Springfield',
      'Central Library': 'Central Library',
      'Zoom': 'Zoom',
    });

    table('a street named like a state is not stripped', {
      // "Washington" after a street type belongs to the street name.
      '1 Pennsylvania Ave NW, Washington, DC 20500':
          '1 Pennsylvania Ave NW, Washington',
      '12 Oak St Apt IN': '12 Oak St Apt IN',
    });

    test('keeps a lone full state name after the street as the city', () {
      expect(
        stripRegionSuffix('123 Main St, New York'),
        '123 Main St, New York',
      );
      expect(
        stripRegionSuffix('5 Peachtree St, Georgia'),
        '5 Peachtree St, Georgia',
      );
    });

    test('drops a full state name when a city comes before it', () {
      expect(
        stripRegionSuffix('123 Main St, Albany, New York'),
        '123 Main St, Albany',
      );
    });

    test('never returns an empty string', () {
      for (final input in ['USA', 'Canada', 'IL 62704', '62704', 'Illinois']) {
        expect(stripRegionSuffix(input), isNotEmpty, reason: input);
      }
    });

    test('returns the trimmed input when nothing is left to keep', () {
      expect(stripRegionSuffix('  USA  '), 'USA');
      expect(stripRegionSuffix('62704'), '62704');
    });

    test('an empty input stays empty', () {
      expect(stripRegionSuffix(''), '');
      expect(stripRegionSuffix('   '), '');
    });

    test('newlines count as commas', () {
      expect(
        stripRegionSuffix('123 Main St\nSpringfield, IL 62704'),
        '123 Main St, Springfield',
      );
    });
  });

  group('extractUnit', () {
    final cases = <String, String?>{
      '123 Main St, Apt 4B': 'Apt 4B',
      '123 Main St Apt 4B, Springfield': 'Apt 4B',
      '123 Main St, Unit 12': 'Unit 12',
      '123 Main St, Suite 200': 'Suite 200',
      '123 Main St, Ste 200': 'Ste 200',
      '123 Main St, Apartment 7': 'Apartment 7',
      '123 Main St, Apt. 4': 'Apt. 4',
      '123 Main St #4': '#4',
      '123 Main St, #4B, Springfield': '#4B',
      '123 Main St # 4': '#4',
      '205-1234 Main St, Vancouver': '#205',
      '4B-1234 Main St': '#4B',
      '123 Main St, Springfield': null,
      '123 Main St': null,
      'Central Library': null,
      '': null,
      'Embassy Suite Hotel, 123 Main St': null,
      '123 Rue Ste-Anne, Montreal': null,
      'Unit Park': null,
      'Apt E': 'Apt E',
      'Unit 12': 'Unit 12',
      'Suite 200': 'Suite 200',
    };
    cases.forEach((input, expected) {
      test('"$input" gives ${expected == null ? 'null' : '"$expected"'}', () {
        expect(extractUnit(input), expected);
      });
    });

    test('a plain house number range is not a unit', () {
      expect(extractUnit('12-14 Main St'), isNull);
    });
  });

  group('shortAddressFromGeocoded with streetLevel', () {
    test('drops the unit and house number', () {
      expect(
        shortAddressFromGeocoded(
          const GeocodedAddress(
            unit: '4B',
            streetNumber: '905',
            street: 'Main St',
            city: 'Portland',
          ),
          streetLevel: true,
        ),
        'Main St, Portland',
      );
    });
  });
}
