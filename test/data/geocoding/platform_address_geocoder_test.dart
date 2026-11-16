import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:navigatemyday/data/geocoding/platform_address_geocoder.dart';

const _main = geo.Placemark(
  subThoroughfare: '123',
  thoroughfare: 'Main Street',
  locality: 'Springfield',
  administrativeArea: 'IL',
  postalCode: '62704',
  country: 'United States',
  isoCountryCode: 'US',
);

void main() {
  late List<String> textCalls;
  late List<({double lat, double lng})> coordCalls;
  late DateTime clock;

  setUp(() {
    textCalls = [];
    coordCalls = [];
    clock = DateTime.utc(2026, 11, 16, 9);
  });

  PlatformAddressGeocoder build({
    Future<List<geo.Placemark>> Function(String text)? fromText,
    Future<List<geo.Placemark>> Function(double lat, double lng)? fromCoords,
    int maxEntries = 100,
    Duration timeout = const Duration(seconds: 3),
  }) => PlatformAddressGeocoder(
    timeout: timeout,
    maxEntries: maxEntries,
    placemarksFromText: (text) {
      textCalls.add(text);
      return fromText != null
          ? fromText(text)
          : Future.value(<geo.Placemark>[_main]);
    },
    placemarksFromCoordinates: (lat, lng) {
      coordCalls.add((lat: lat, lng: lng));
      return fromCoords != null
          ? fromCoords(lat, lng)
          : Future.value(<geo.Placemark>[_main]);
    },
    now: () => clock,
  );

  group('PlatformAddressGeocoder mapping', () {
    test('maps the placemark parts', () async {
      final result = await build().forward('123 Main St');
      expect(result?.streetNumber, '123');
      expect(result?.street, 'Main Street');
      expect(result?.city, 'Springfield');
      expect(result?.province, 'IL');
      expect(result?.postalCode, '62704');
      expect(result?.country, 'United States');
      expect(result?.isoCountryCode, 'US');
      expect(result?.unit, isNull);
    });

    test('falls back to the sub-administrative area for the city', () async {
      final g = build(
        fromText: (_) async => [
          const geo.Placemark(
            thoroughfare: 'Main Street',
            subAdministrativeArea: 'Sangamon County',
          ),
        ],
      );
      expect((await g.forward('x 1'))?.city, 'Sangamon County');
    });

    test('blank parts become null', () async {
      final g = build(
        fromText: (_) async => [
          const geo.Placemark(
            subThoroughfare: '  ',
            thoroughfare: 'Main Street',
            locality: '',
          ),
        ],
      );
      final r = await g.forward('x 1');
      expect(r?.streetNumber, isNull);
      expect(r?.city, isNull);
      expect(r?.street, 'Main Street');
    });

    test('uses the first placemark', () async {
      final g = build(
        fromText: (_) async => [
          const geo.Placemark(thoroughfare: 'First'),
          const geo.Placemark(thoroughfare: 'Second'),
        ],
      );
      expect((await g.forward('x 1'))?.street, 'First');
    });

    test('reverse maps coordinates', () async {
      final r = await build().reverse(45.5, -122.6);
      expect(r?.city, 'Springfield');
      expect(coordCalls, [(lat: 45.5, lng: -122.6)]);
    });

    test('a blank forward text is null without a lookup', () async {
      expect(await build().forward('   '), isNull);
      expect(textCalls, isEmpty);
    });

    test('the lookup gets the trimmed text', () async {
      await build().forward('  123 Main St ');
      expect(textCalls, ['123 Main St']);
    });
  });

  group('PlatformAddressGeocoder cache', () {
    test('a repeated forward lookup is served from the cache', () async {
      final g = build();
      final first = await g.forward('123 Main St');
      final second = await g.forward('  123 MAIN st ');
      expect(second, first);
      expect(textCalls, hasLength(1));
    });

    test('coordinates are cached by their 4-decimal rounding', () async {
      final g = build();
      await g.reverse(45.50001, -122.60001);
      await g.reverse(45.50004, -122.60004);
      expect(coordCalls, hasLength(1));
      await g.reverse(45.6, -122.6);
      expect(coordCalls, hasLength(2));
    });

    test('forward and reverse keys do not collide', () async {
      final g = build();
      await g.forward('45.5000,-122.6000');
      await g.reverse(45.5, -122.6);
      expect(textCalls, hasLength(1));
      expect(coordCalls, hasLength(1));
    });

    test('found addresses stay cached however old', () async {
      final g = build();
      await g.forward('123 Main St');
      clock = clock.add(const Duration(days: 2));
      await g.forward('123 Main St');
      expect(textCalls, hasLength(1));
    });

    test('evicts the least recently used entry beyond maxEntries', () async {
      final g = build(maxEntries: 2);
      await g.forward('a 1');
      await g.forward('b 2');
      await g.forward('a 1'); // hit: a is now the most recent
      await g.forward('c 3'); // evicts b
      expect(textCalls, ['a 1', 'b 2', 'c 3']);

      await g.forward('a 1'); // still cached
      expect(textCalls, hasLength(3));
      await g.forward('b 2'); // was evicted: fetched again
      expect(textCalls, ['a 1', 'b 2', 'c 3', 'b 2']);
    });

    test('evicts the oldest when nothing was touched', () async {
      final g = build(maxEntries: 2);
      await g.forward('a 1');
      await g.forward('b 2');
      await g.forward('c 3');
      await g.forward('a 1');
      expect(textCalls, ['a 1', 'b 2', 'c 3', 'a 1']);
    });

    test('the cache is shared by forward and reverse for eviction', () async {
      final g = build(maxEntries: 2);
      await g.forward('a 1');
      await g.reverse(1.5, 2.5);
      await g.reverse(3.5, 4.5); // evicts the forward entry
      await g.forward('a 1');
      expect(textCalls, hasLength(2));
    });
  });

  group('PlatformAddressGeocoder misses', () {
    test('an empty result is null', () async {
      final g = build(fromText: (_) async => const []);
      expect(await g.forward('nowhere 1'), isNull);
    });

    test('a miss is remembered for 10 minutes', () async {
      final g = build(fromText: (_) async => const []);
      await g.forward('nowhere 1');
      clock = clock.add(const Duration(minutes: 9, seconds: 59));
      await g.forward('nowhere 1');
      expect(textCalls, hasLength(1));
    });

    test('a miss older than 10 minutes is looked up again', () async {
      var calls = 0;
      final g = build(
        fromText: (_) async {
          calls++;
          return calls == 1 ? const [] : [_main];
        },
      );
      expect(await g.forward('later 1'), isNull);
      clock = clock.add(const Duration(minutes: 10, seconds: 1));
      expect(await g.forward('later 1'), isNotNull);
      expect(textCalls, hasLength(2));
    });

    test('a refreshed miss restarts its 10 minutes', () async {
      final g = build(fromText: (_) async => const []);
      await g.forward('nowhere 1');
      clock = clock.add(const Duration(minutes: 11));
      await g.forward('nowhere 1'); // refetched, stamped now
      clock = clock.add(const Duration(minutes: 5));
      await g.forward('nowhere 1'); // still within the new window
      expect(textCalls, hasLength(2));
    });

    test('a custom missTtl is honoured', () async {
      final g = PlatformAddressGeocoder(
        missTtl: const Duration(seconds: 1),
        placemarksFromText: (t) async {
          textCalls.add(t);
          return const [];
        },
        now: () => clock,
      );
      await g.forward('x 1');
      clock = clock.add(const Duration(seconds: 2));
      await g.forward('x 1');
      expect(textCalls, hasLength(2));
    });
  });

  group('PlatformAddressGeocoder errors', () {
    test('an error is null, never thrown', () async {
      final g = build(fromText: (_) => Future.error(StateError('offline')));
      expect(await g.forward('123 Main St'), isNull);
    });

    test('a synchronous throw from the platform is null too', () async {
      final g = build(fromCoords: (_, _) => throw StateError('boom'));
      expect(await g.reverse(1, 2), isNull);
    });

    test('an error is not cached: the next call looks up again', () async {
      var calls = 0;
      final g = build(
        fromText: (_) {
          calls++;
          return calls == 1
              ? Future.error(StateError('offline'))
              : Future.value([_main]);
        },
      );
      expect(await g.forward('123 Main St'), isNull);
      expect(await g.forward('123 Main St'), isNotNull);
      expect(textCalls, hasLength(2));
    });

    test('a lookup that exceeds the timeout is null', () async {
      final never = Completer<List<geo.Placemark>>();
      final g = build(
        fromText: (_) => never.future,
        timeout: const Duration(milliseconds: 20),
      );
      expect(await g.forward('123 Main St'), isNull);
    });

    test('a timeout is not cached', () async {
      final never = Completer<List<geo.Placemark>>();
      var calls = 0;
      final g = build(
        fromText: (_) {
          calls++;
          return calls == 1 ? never.future : Future.value([_main]);
        },
        timeout: const Duration(milliseconds: 20),
      );
      expect(await g.forward('123 Main St'), isNull);
      expect(await g.forward('123 Main St'), isNotNull);
    });

    test(
      'a late answer after the timeout does not throw or fill the cache',
      () async {
        final late = Completer<List<geo.Placemark>>();
        final g = build(
          fromText: (_) => late.future,
          timeout: const Duration(milliseconds: 20),
        );
        expect(await g.forward('123 Main St'), isNull);
        late.complete([_main]);
        await Future<void>.delayed(Duration.zero);
        expect(textCalls, hasLength(1));
      },
    );
  });
}
