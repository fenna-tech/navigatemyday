import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/places/google_address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';

AddressSuggestion _s(String id, [int? distance]) => AddressSuggestion(
  placeId: id,
  primaryText: id,
  fullText: id,
  distanceMeters: distance,
);

AddressSuggestion _pick(String main, String full) =>
    AddressSuggestion(placeId: 'p', primaryText: main, fullText: full);

AddressDetails _details(String formatted) => AddressDetails(
  placeId: 'p',
  formattedAddress: formatted,
  lat: 42.98,
  lng: -81.24,
);

void main() {
  group('sortByDistance', () {
    test(
      'P-R59: nearest first, ties and missing distances keep their order',
      () {
        final sorted = sortByDistance([
          _s('a', 500),
          _s('b'),
          _s('c', 100),
          _s('d', 500),
          _s('e'),
        ]);
        expect(sorted.map((s) => s.placeId), ['c', 'a', 'd', 'b', 'e']);
      },
    );

    test('P-R59: without any distance the order is unchanged', () {
      final list = [_s('x'), _s('y'), _s('z')];
      expect(sortByDistance(list).map((s) => s.placeId), ['x', 'y', 'z']);
    });
  });

  group('resolvedLocationText', () {
    test('P-R60: a business keeps its name in front of the full address', () {
      expect(
        resolvedLocationText(
          _pick(
            'Pizza Pizza',
            'Pizza Pizza, Dundas Street, London, ON, Canada',
          ),
          _details('1150 Dundas St, London, ON N5W 3A7, Canada'),
        ),
        'Pizza Pizza, 1150 Dundas St, London, ON N5W 3A7, Canada',
      );
    });

    test('P-R60: a street address is the formatted address alone', () {
      expect(
        resolvedLocationText(
          _pick('742 Evergreen Terrace', '742 Evergreen Terrace, Boston, MA'),
          _details('742 Evergreen Terrace, Boston, MA 02108, USA'),
        ),
        '742 Evergreen Terrace, Boston, MA 02108, USA',
      );
    });

    test('P-R60: a blank formatted address keeps the suggestion text', () {
      expect(
        resolvedLocationText(
          _pick('Pizza Pizza', 'Pizza Pizza, Dundas Street, London, ON'),
          _details('  '),
        ),
        'Pizza Pizza, Dundas Street, London, ON',
      );
    });
  });
}
