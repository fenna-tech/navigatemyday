import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/announce/announcement_text.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';

import '../../fixtures/announce_fixtures.dart';

const _portland = GeocodedAddress(
  city: 'Portland',
  province: 'Oregon',
  country: 'United States',
  isoCountryCode: 'US',
);
const _seattle = GeocodedAddress(
  streetNumber: '500',
  street: 'Pine Street',
  city: 'Seattle',
  province: 'Washington',
  country: 'United States',
  isoCountryCode: 'US',
);

void main() {
  final l10n = fxL10n();
  const vancouverText = '1234 Main St, Vancouver, BC V6A 2T1, Canada';
  const seattleText = '500 Pine St, Seattle, WA 98101, USA';

  Future<String> say(
    AnnounceTarget target,
    FakeAddressGeocoder geocoder, {
    GeocodedAddress? userArea,
  }) => buildAnnouncement(target, l10n, geocoder, userArea: userArea);

  FakeAddressGeocoder knowing(Map<String, GeocodedAddress> forward) =>
      FakeAddressGeocoder(forwardResults: forward);

  group('buildAnnouncement with the user area, event text address', () {
    test(
      'another country adds province and country, city not repeated',
      () async {
        final g = knowing({vancouverText.toLowerCase(): fxVancouver});
        expect(
          await say(
            const EventAnnounceTarget('Clinic', vancouverText),
            g,
            userArea: _portland,
          ),
          'Heading to Clinic, at 12 34 Main Street, Vancouver, '
          'British Columbia, Canada.',
        );
      },
    );

    test('another state in the same country adds the state', () async {
      final g = knowing({seattleText.toLowerCase(): _seattle});
      expect(
        await say(
          const EventAnnounceTarget('Meetup', seattleText),
          g,
          userArea: _portland,
        ),
        'Heading to Meetup, at 500 Pine Street, Seattle, Washington.',
      );
    });

    test('a one-line address gets the city from the geocoder too', () async {
      const text = '500 Pine St';
      final g = knowing({text.toLowerCase(): _seattle});
      expect(
        await say(
          const EventAnnounceTarget('Meetup', text),
          g,
          userArea: _portland,
        ),
        'Heading to Meetup, at 500 Pine Street, Seattle, Washington.',
      );
    });

    test('the same state and country adds nothing', () async {
      final g = knowing({full: fxSpringfield});
      const springfieldUser = GeocodedAddress(
        city: 'Chicago',
        province: 'IL',
        country: 'United States',
        isoCountryCode: 'US',
      );
      expect(
        await say(
          const EventAnnounceTarget('Dentist', full),
          g,
          userArea: springfieldUser,
        ),
        'Heading to Dentist, at 1 23 Main Street, Springfield.',
      );
    });

    test('an unknown user area changes nothing', () async {
      final g = knowing({vancouverText.toLowerCase(): fxVancouver});
      final withArea = await say(
        const EventAnnounceTarget('Clinic', vancouverText),
        g,
      );
      expect(withArea, 'Heading to Clinic, at 12 34 Main Street, Vancouver.');
    });

    test('an address the geocoder cannot confirm gets no suffix', () async {
      final text = await say(
        const EventAnnounceTarget('Clinic', vancouverText),
        FakeAddressGeocoder(),
        userArea: _portland,
      );
      expect(text, isNot(contains('Canada')));
      expect(text, isNot(contains('British')));
    });

    test('a venue name with no digits gets no suffix', () async {
      final text = await say(
        const EventAnnounceTarget('Call', 'Zoom'),
        FakeAddressGeocoder(),
        userArea: _portland,
      );
      expect(text, 'Heading to Call, at Zoom.');
    });

    test('an address-only event keeps the suffix', () async {
      final g = knowing({vancouverText.toLowerCase(): fxVancouver});
      expect(
        await say(
          const EventAnnounceTarget('', vancouverText),
          g,
          userArea: _portland,
        ),
        endsWith('Vancouver, British Columbia, Canada.'),
      );
    });
  });

  group('buildAnnouncement with the user area, coordinate location', () {
    test('an area in another country adds its parts', () async {
      const point = '49.2827, -123.1207';
      final g = FakeAddressGeocoder(
        reverseResults: {
          FakeAddressGeocoder.coordinateKey(49.2827, -123.1207): fxVancouver,
        },
      );
      final text = await say(
        const EventAnnounceTarget('Pickup', point),
        g,
        userArea: _portland,
      );
      expect(text, contains('Vancouver'));
      expect(text, contains('British Columbia'));
      expect(text, contains('Canada'));
      expect('Vancouver'.allMatches(text), hasLength(1));
    });

    test('the same area adds nothing', () async {
      const point = '45.5, -122.6';
      final g = FakeAddressGeocoder(
        reverseResults: {
          FakeAddressGeocoder.coordinateKey(45.5, -122.6): fxReverseArea,
        },
      );
      final withUser = await say(
        const EventAnnounceTarget('Pickup', point),
        g,
        userArea: const GeocodedAddress(
          province: 'OR',
          country: 'United States',
        ),
      );
      final without = await say(const EventAnnounceTarget('Pickup', point), g);
      expect(withUser, without);
    });
  });

  group('buildAnnouncement with the user area, places', () {
    test('a saved place never gets a suffix', () async {
      expect(
        await say(
          const PlaceAnnounceTarget('Home'),
          FakeAddressGeocoder(),
          userArea: _portland,
        ),
        'Heading to Home.',
      );
    });
  });
}

const full = '123 Main St, Springfield, IL 62704, USA';
