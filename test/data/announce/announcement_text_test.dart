import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/announce/announcement_text.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';

import '../../fixtures/announce_fixtures.dart';

/// Throws before returning a Future, which a real geocoder never does.
class _SyncThrowingGeocoder implements AddressGeocoder {
  @override
  Future<GeocodedAddress?> forward(String text) => throw StateError('sync');

  @override
  Future<GeocodedAddress?> reverse(double lat, double lng) =>
      throw StateError('sync');

  @override
  Future<GeoPoint?> coordinates(String text) async => null;
}

/// Fails every lookup with an error future.
class _ErrorFutureGeocoder implements AddressGeocoder {
  @override
  Future<GeocodedAddress?> forward(String text) =>
      Future<GeocodedAddress?>.error(StateError('async'));

  @override
  Future<GeocodedAddress?> reverse(double lat, double lng) =>
      Future<GeocodedAddress?>.error(StateError('async'));

  @override
  Future<GeoPoint?> coordinates(String text) async => null;
}

void main() {
  final l10n = fxL10n();
  const full = '123 Main St, Springfield, IL 62704, USA';

  Future<String> say(
    AnnounceTarget target, {
    FakeAddressGeocoder? geocoder,
    Duration budget = announceGeocodeBudget,
  }) => buildAnnouncement(
    target,
    l10n,
    geocoder ?? FakeAddressGeocoder(),
    geocodeBudget: budget,
  );

  group('buildAnnouncement for a place', () {
    test('says the name only and never geocodes', () async {
      final geocoder = FakeAddressGeocoder();
      final text = await say(
        const PlaceAnnounceTarget('Home'),
        geocoder: geocoder,
      );
      expect(text, 'Heading to Home.');
      expect(geocoder.forwardCalls, isEmpty);
      expect(geocoder.reverseCalls, isEmpty);
    });

    test('trims the name', () async {
      expect(
        await say(const PlaceAnnounceTarget('  Gym  ')),
        'Heading to Gym.',
      );
    });

    test('a blank name gives an empty sentence', () async {
      expect(await say(const PlaceAnnounceTarget('')), '');
      expect(await say(const PlaceAnnounceTarget('   ')), '');
    });
  });

  group('buildAnnouncement for an event with a text address', () {
    test(
      'does not accept a geocoded "Main" street for "Maine Ave" text',
      () async {
        const t = '123 Maine Ave, Springfield';
        final geocoder = FakeAddressGeocoder(
          forwardResults: {t.toLowerCase(): fxSpringfield},
        );
        final text = await say(
          const EventAnnounceTarget('Dentist', t),
          geocoder: geocoder,
        );
        expect(text, isNot(contains('Main Street')));
        expect(text, contains('Maine'));
      },
    );

    test(
      'uses the forward geocoder: unit-less "number street, city" only',
      () async {
        final geocoder = FakeAddressGeocoder(
          forwardResults: {full.toLowerCase(): fxSpringfield},
        );
        final text = await say(
          const EventAnnounceTarget('Dentist', full),
          geocoder: geocoder,
        );
        expect(text, 'Heading to Dentist, at 1 23 Main Street, Springfield.');
        expect(geocoder.forwardCalls, [full]);
        expect(text, isNot(contains('IL')));
        expect(text, isNot(contains('6 2 7 0 4')));
        expect(text, isNot(contains('USA')));
        expect(text, isNot(contains('Illinois')));
        expect(text, isNot(contains('United States')));
      },
    );

    test('keeps the unit from the text and puts it first', () async {
      const text0 = 'Apt 4B, 123 Main St, Springfield, IL 62704, USA';
      final geocoder = FakeAddressGeocoder(
        forwardResults: {text0.toLowerCase(): fxSpringfield},
      );
      final text = await say(
        const EventAnnounceTarget('Dentist', text0),
        geocoder: geocoder,
      );
      expect(
        text,
        'Heading to Dentist, at Apartment 4 B, 1 23 Main Street, Springfield.',
      );
    });

    test(
      'drops province, postal code and country for a Canadian address',
      () async {
        const ca = '1234 Main St, Vancouver, BC V6A 2T1, Canada';
        final geocoder = FakeAddressGeocoder(
          forwardResults: {ca.toLowerCase(): fxVancouver},
        );
        final text = await say(
          const EventAnnounceTarget('Clinic', ca),
          geocoder: geocoder,
        );
        expect(text, 'Heading to Clinic, at 12 34 Main Street, Vancouver.');
      },
    );

    test(
      'a geocoded city missing from a one-line text is not invented',
      () async {
        const text0 = '123 Main St';
        final geocoder = FakeAddressGeocoder(
          forwardResults: {text0.toLowerCase(): fxSpringfield},
        );
        expect(
          await say(
            const EventAnnounceTarget('Dentist', text0),
            geocoder: geocoder,
          ),
          'Heading to Dentist, at 1 23 Main Street.',
        );
      },
    );

    test(
      'a geocoder result for a different street is rejected for the text',
      () async {
        final geocoder = FakeAddressGeocoder(
          forwardResults: {
            full.toLowerCase(): const GeocodedAddress(
              streetNumber: '9',
              street: 'Elm Street',
              city: 'Shelbyville',
            ),
          },
        );
        final text = await say(
          const EventAnnounceTarget('Dentist', full),
          geocoder: geocoder,
        );
        expect(text, 'Heading to Dentist, at 1 23 Main Street, Springfield.');
      },
    );

    test('a geocoder result with another house number is rejected', () async {
      final geocoder = FakeAddressGeocoder(
        forwardResults: {
          full.toLowerCase(): const GeocodedAddress(
            streetNumber: '125',
            street: 'Main Street',
            city: 'Springfield',
          ),
        },
      );
      final text = await say(
        const EventAnnounceTarget('Dentist', full),
        geocoder: geocoder,
      );
      expect(text, 'Heading to Dentist, at 1 23 Main Street, Springfield.');
    });

    test('a geocoder result without a street is rejected', () async {
      final geocoder = FakeAddressGeocoder(
        forwardResults: {
          full.toLowerCase(): const GeocodedAddress(city: 'Elsewhere'),
        },
      );
      expect(
        await say(
          const EventAnnounceTarget('Dentist', full),
          geocoder: geocoder,
        ),
        'Heading to Dentist, at 1 23 Main Street, Springfield.',
      );
    });

    test('with no geocoder result the text rules strip the region', () async {
      expect(
        await say(const EventAnnounceTarget('Dentist', full)),
        'Heading to Dentist, at 1 23 Main Street, Springfield.',
      );
    });

    test('text without a digit skips geocoding', () async {
      final geocoder = FakeAddressGeocoder(
        forwardResults: {'central library': fxSpringfield},
      );
      final text = await say(
        const EventAnnounceTarget('Study', 'Central Library'),
        geocoder: geocoder,
      );
      expect(text, 'Heading to Study, at Central Library.');
      expect(geocoder.forwardCalls, isEmpty);
    });

    test(
      'a geocoder slower than the budget falls back within the budget',
      () async {
        final geocoder = FakeAddressGeocoder(
          forwardResults: {full.toLowerCase(): fxVancouver},
          delay: const Duration(seconds: 2),
        );
        final watch = Stopwatch()..start();
        final text = await say(
          const EventAnnounceTarget('Dentist', full),
          geocoder: geocoder,
          budget: const Duration(milliseconds: 40),
        );
        watch.stop();
        expect(text, 'Heading to Dentist, at 1 23 Main Street, Springfield.');
        expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
      },
    );

    test('a geocoder that throws falls back to the text rules', () async {
      final geocoder = FakeAddressGeocoder(throwOnLookup: true);
      expect(
        await say(
          const EventAnnounceTarget('Dentist', full),
          geocoder: geocoder,
        ),
        'Heading to Dentist, at 1 23 Main Street, Springfield.',
      );
      expect(geocoder.forwardCalls, [full]);
    });

    test(
      'a geocoder that throws synchronously or fails its future is safe',
      () async {
        for (final g in <AddressGeocoder>[
          _SyncThrowingGeocoder(),
          _ErrorFutureGeocoder(),
        ]) {
          expect(
            await buildAnnouncement(
              const EventAnnounceTarget('Dentist', full),
              l10n,
              g,
            ),
            'Heading to Dentist, at 1 23 Main Street, Springfield.',
          );
        }
      },
    );

    test('the address is trimmed before it is looked up', () async {
      final geocoder = FakeAddressGeocoder();
      await say(
        const EventAnnounceTarget('Dentist', '  123 Main St  '),
        geocoder: geocoder,
      );
      expect(geocoder.forwardCalls, ['123 Main St']);
    });
  });

  group('buildAnnouncement title rules', () {
    test('an empty title says the address only', () async {
      expect(
        await say(const EventAnnounceTarget('', full)),
        'Heading to 1 23 Main Street, Springfield.',
      );
    });

    test(
      'a title equal to the location (any case) says the address only',
      () async {
        expect(
          await say(
            const EventAnnounceTarget(
              '123 MAIN ST, SPRINGFIELD, IL 62704, USA',
              full,
            ),
          ),
          'Heading to 1 23 Main Street, Springfield.',
        );
      },
    );

    test(
      'a title equal to the shortened address says the address only',
      () async {
        expect(
          await say(
            const EventAnnounceTarget('123 Main St, Springfield', full),
          ),
          'Heading to 1 23 Main Street, Springfield.',
        );
      },
    );

    test('an empty location says the title only', () async {
      expect(
        await say(const EventAnnounceTarget('Dentist', '')),
        'Heading to Dentist.',
      );
      expect(
        await say(const EventAnnounceTarget('Dentist', '  ')),
        'Heading to Dentist.',
      );
    });

    test('an empty title and location give an empty sentence', () async {
      expect(await say(const EventAnnounceTarget('', '')), '');
      expect(await say(const EventAnnounceTarget('  ', '  ')), '');
    });

    test('the title is trimmed', () async {
      expect(
        await say(const EventAnnounceTarget('  Dentist ', '  ')),
        'Heading to Dentist.',
      );
    });
  });

  group('buildAnnouncement for coordinates', () {
    const coords = '45.5, -122.6';
    String key() => FakeAddressGeocoder.coordinateKey(45.5, -122.6);

    test('reverse geocodes to "In the area of"', () async {
      final geocoder = FakeAddressGeocoder(
        reverseResults: {key(): fxReverseArea},
      );
      final text = await say(
        const EventAnnounceTarget('Dentist', coords),
        geocoder: geocoder,
      );
      expect(text, 'Heading to Dentist. In the area of: Oak Avenue, Portland.');
      expect(geocoder.reverseCalls, [(lat: 45.5, lng: -122.6)]);
      expect(geocoder.forwardCalls, isEmpty);
    });

    test('speaks street level only: no unit and no house number', () async {
      final geocoder = FakeAddressGeocoder(
        reverseResults: {
          key(): const GeocodedAddress(
            streetNumber: '905',
            street: 'Main St',
            city: 'Portland',
          ),
        },
      );
      final text = await say(
        const EventAnnounceTarget('Dentist', coords),
        geocoder: geocoder,
      );
      expect(
        text,
        'Heading to Dentist. In the area of: Main Street, Portland.',
      );
      expect(text, isNot(contains('905')));
      expect(text, isNot(contains('9 05')));
    });

    test('with no result says the title only', () async {
      expect(
        await say(const EventAnnounceTarget('Dentist', coords)),
        'Heading to Dentist.',
      );
    });

    test('a result without street or city says the title only', () async {
      final geocoder = FakeAddressGeocoder(
        reverseResults: {
          key(): const GeocodedAddress(
            province: 'OR',
            country: 'United States',
          ),
        },
      );
      expect(
        await say(
          const EventAnnounceTarget('Dentist', coords),
          geocoder: geocoder,
        ),
        'Heading to Dentist.',
      );
    });

    test('an empty title with a result says the area as the address', () async {
      final geocoder = FakeAddressGeocoder(
        reverseResults: {key(): fxReverseArea},
      );
      expect(
        await say(const EventAnnounceTarget('', coords), geocoder: geocoder),
        'Heading to Oak Avenue, Portland.',
      );
    });

    test('an empty title and no result give an empty sentence', () async {
      expect(await say(const EventAnnounceTarget('', coords)), '');
    });

    test('a failing or slow reverse lookup says the title only', () async {
      expect(
        await say(
          const EventAnnounceTarget('Dentist', coords),
          geocoder: FakeAddressGeocoder(throwOnLookup: true),
        ),
        'Heading to Dentist.',
      );
      expect(
        await say(
          const EventAnnounceTarget('Dentist', coords),
          geocoder: FakeAddressGeocoder(
            reverseResults: {key(): fxReverseArea},
            delay: const Duration(seconds: 2),
          ),
          budget: const Duration(milliseconds: 30),
        ),
        'Heading to Dentist.',
      );
    });

    test('geo: URIs are coordinates too', () async {
      final geocoder = FakeAddressGeocoder(
        reverseResults: {key(): fxReverseArea},
      );
      final text = await say(
        const EventAnnounceTarget('Dentist', 'geo:45.5,-122.6?q=Dentist'),
        geocoder: geocoder,
      );
      expect(text, 'Heading to Dentist. In the area of: Oak Avenue, Portland.');
    });

    test('a house number with a unit is an address, not coordinates', () async {
      final geocoder = FakeAddressGeocoder();
      await say(
        const EventAnnounceTarget('Dentist', '12 34'),
        geocoder: geocoder,
      );
      expect(geocoder.reverseCalls, isEmpty);
    });
  });

  group('buildAnnouncement never throws', () {
    test('for a mix of hostile inputs and failing geocoders', () async {
      final targets = <AnnounceTarget>[
        const PlaceAnnounceTarget(''),
        const EventAnnounceTarget('', ''),
        const EventAnnounceTarget('T', ',,,'),
        const EventAnnounceTarget('T', '45.5, -122.6'),
        const EventAnnounceTarget('T', '999999999999, 1'),
        const EventAnnounceTarget('T', '\n\n12\n'),
      ];
      for (final g in <AddressGeocoder>[
        FakeAddressGeocoder(throwOnLookup: true),
        _SyncThrowingGeocoder(),
        _ErrorFutureGeocoder(),
      ]) {
        for (final t in targets) {
          await expectLater(buildAnnouncement(t, l10n, g), completes);
        }
      }
    });
  });

  group('destinationAnnouncement', () {
    test('says "Heading to {name}, at {address}."', () {
      expect(
        destinationAnnouncement(l10n, name: 'Dentist', address: '905 Main St'),
        'Heading to Dentist, at 9 05 Main Street.',
      );
    });

    test('says the address only when the name is empty or equal to it', () {
      expect(
        destinationAnnouncement(l10n, name: '', address: '5 Oak Ave'),
        'Heading to 5 Oak Avenue.',
      );
      expect(
        destinationAnnouncement(
          l10n,
          name: ' 5 OAK AVE ',
          address: '5 Oak Ave',
        ),
        'Heading to 5 Oak Avenue.',
      );
    });
  });
}
