import 'dart:async';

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

/// Geocoder whose forward answer the test hands over by hand.
class _ManualGeocoder implements AddressGeocoder {
  final Completer<GeocodedAddress?> forwardAnswer =
      Completer<GeocodedAddress?>();
  int forwardCalls = 0;

  @override
  Future<GeocodedAddress?> forward(String text) {
    forwardCalls++;
    return forwardAnswer.future;
  }

  @override
  Future<GeocodedAddress?> reverse(double lat, double lng) async => null;

  @override
  Future<GeoPoint?> coordinates(String text) async => null;
}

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

  group('buildAnnouncement with userAreaFuture', () {
    const vancouverText = '1234 Main St, Vancouver, BC V6A 2T1, Canada';
    const suffixed =
        'Heading to Clinic, at 12 34 Main Street, Vancouver, '
        'British Columbia, Canada.';
    const plain = 'Heading to Clinic, at 12 34 Main Street, Vancouver.';
    const target = EventAnnounceTarget('Clinic', vancouverText);

    test('the area is used when the future resolves', () async {
      final g = FakeAddressGeocoder(
        forwardResults: {vancouverText.toLowerCase(): fxVancouver},
      );
      expect(
        await buildAnnouncement(
          target,
          fxL10n(),
          g,
          userAreaFuture: Future.value(_portland),
        ),
        suffixed,
      );
    });

    test('a future that completes with null adds no suffix', () async {
      final g = FakeAddressGeocoder(
        forwardResults: {vancouverText.toLowerCase(): fxVancouver},
      );
      expect(
        await buildAnnouncement(
          target,
          fxL10n(),
          g,
          userAreaFuture: Future<GeocodedAddress?>.value(),
        ),
        plain,
      );
    });

    test('a throwing future adds no suffix', () async {
      final g = FakeAddressGeocoder(
        forwardResults: {vancouverText.toLowerCase(): fxVancouver},
      );
      final area = Completer<GeocodedAddress?>();
      final result = buildAnnouncement(
        target,
        fxL10n(),
        g,
        userAreaFuture: area.future,
      );
      area.completeError(StateError('area failed'));
      expect(await result, plain);
    });

    test('userArea wins over userAreaFuture', () async {
      final g = FakeAddressGeocoder(
        forwardResults: {vancouverText.toLowerCase(): fxVancouver},
      );
      const burnaby = GeocodedAddress(
        city: 'Burnaby',
        province: 'British Columbia',
        country: 'Canada',
        isoCountryCode: 'CA',
      );
      expect(
        await buildAnnouncement(
          target,
          fxL10n(),
          g,
          userArea: burnaby,
          userAreaFuture: Future.value(_portland),
        ),
        plain,
      );
    });

    test('a slow area and a slow geocode overlap, not add up', () async {
      final g = _ManualGeocoder();
      final area = Completer<GeocodedAddress?>();
      String? said;
      unawaited(
        buildAnnouncement(
          target,
          fxL10n(),
          g,
          userAreaFuture: area.future,
        ).then((v) => said = v),
      );
      await Future<void>.delayed(Duration.zero);
      expect(g.forwardCalls, 1, reason: 'geocode started without the area');

      // The area lands first, while the geocode is still pending ...
      area.complete(_portland);
      await Future<void>.delayed(Duration.zero);
      expect(said, isNull);

      // ... so the geocode alone decides when the sentence is done.
      g.forwardAnswer.complete(fxVancouver);
      await Future<void>.delayed(Duration.zero);
      expect(said, suffixed);
    });

    test('the sentence waits for a slow area after the geocode', () async {
      final g = _ManualGeocoder();
      final area = Completer<GeocodedAddress?>();
      String? said;
      unawaited(
        buildAnnouncement(
          target,
          fxL10n(),
          g,
          userAreaFuture: area.future,
        ).then((v) => said = v),
      );
      await Future<void>.delayed(Duration.zero);
      g.forwardAnswer.complete(fxVancouver);
      await Future<void>.delayed(Duration.zero);
      expect(said, isNull);

      area.complete(_portland);
      await Future<void>.delayed(Duration.zero);
      expect(said, suffixed);
    });

    test('a saved place never awaits the area future', () async {
      final area = Completer<GeocodedAddress?>(); // never completes
      expect(
        await buildAnnouncement(
          const PlaceAnnounceTarget('Home'),
          fxL10n(),
          FakeAddressGeocoder(),
          userAreaFuture: area.future,
        ),
        'Heading to Home.',
      );
    });
  });
}

const full = '123 Main St, Springfield, IL 62704, USA';
