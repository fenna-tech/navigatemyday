import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/geocoding/coordinates.dart';

void main() {
  group('parseCoordinates accepts', () {
    final accepted = <String, ({double lat, double lng})>{
      '45.5, -122.6': (lat: 45.5, lng: -122.6),
      '45.5,-122.6': (lat: 45.5, lng: -122.6),
      '45.5 -122.6': (lat: 45.5, lng: -122.6),
      '  45.5 ,  -122.6  ': (lat: 45.5, lng: -122.6),
      '+45.5, +122.6': (lat: 45.5, lng: 122.6),
      '45.5°, -122.6°': (lat: 45.5, lng: -122.6),
      '45.5° -122.6°': (lat: 45.5, lng: -122.6),
      'geo:45.5,-122.6': (lat: 45.5, lng: -122.6),
      'GEO:45.5,-122.6': (lat: 45.5, lng: -122.6),
      'geo:45.5,-122.6?q=Cafe': (lat: 45.5, lng: -122.6),
      'geo: 45.5, -122.6': (lat: 45.5, lng: -122.6),
      '37.7749295, -122.4194155': (lat: 37.7749295, lng: -122.4194155),
      // One side may be an integer as long as the other has a decimal.
      '45, -122.6': (lat: 45, lng: -122.6),
      '45.5, -122': (lat: 45.5, lng: -122),
      '0.0, 0.0': (lat: 0, lng: 0),
    };
    accepted.forEach((text, expected) {
      test('"$text"', () {
        expect(parseCoordinates(text), expected);
      });
    });
  });

  group('parseCoordinates accepts range limits', () {
    test('lat 90 and lng 180', () {
      expect(parseCoordinates('90.0, 180.0'), (lat: 90, lng: 180));
      expect(parseCoordinates('-90.0, -180.0'), (lat: -90, lng: -180));
    });
  });

  group('parseCoordinates rejects', () {
    final rejected = <String, String>{
      '': 'empty',
      '   ': 'blank',
      '45.5': 'a single number',
      '12 34': 'integers only (house number and unit)',
      '12, 34': 'integers only with a comma',
      '123 Main St': 'an address',
      '45.5, -122.6, 10': 'three numbers',
      '45.5, abc': 'a non-number',
      'near 45.5, -122.6': 'extra words',
      '45.5, -122.6 Portland': 'trailing words',
      '90.1, 10.0': 'latitude out of range',
      '-90.1, 10.0': 'negative latitude out of range',
      '10.0, 180.1': 'longitude out of range',
      '10.0, -180.1': 'negative longitude out of range',
      '45.5N, 122.6W': 'hemisphere letters',
      '1234.5, 1.0': 'more than three integer digits',
      'geo:': 'geo without numbers',
      'geo:Portland': 'geo with a name',
    };
    rejected.forEach((text, why) {
      test('"$text" ($why)', () {
        expect(parseCoordinates(text), isNull);
      });
    });
  });
}
