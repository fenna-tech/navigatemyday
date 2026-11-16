import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:navigatemyday/data/geocoding/platform_address_geocoder.dart';

const _vancouver = geo.Location(latitude: 49.2827, longitude: -123.1207);
const _other = geo.Location(latitude: 1.5, longitude: 2.5);

void main() {
  late List<String> locationCalls;
  late List<String> placemarkCalls;
  late DateTime clock;

  setUp(() {
    locationCalls = [];
    placemarkCalls = [];
    clock = DateTime.utc(2026, 11, 16, 9);
  });

  PlatformAddressGeocoder build({
    Future<List<geo.Location>> Function(String text)? fromText,
    Duration timeout = const Duration(seconds: 3),
    int maxEntries = 100,
  }) => PlatformAddressGeocoder(
    timeout: timeout,
    maxEntries: maxEntries,
    placemarksFromText: (text) {
      placemarkCalls.add(text);
      return Future.value(const <geo.Placemark>[]);
    },
    locationsFromText: (text) {
      locationCalls.add(text);
      return fromText != null
          ? fromText(text)
          : Future.value(<geo.Location>[_vancouver]);
    },
    now: () => clock,
  );

  group('PlatformAddressGeocoder.coordinates', () {
    test('returns the first location as a point', () async {
      final g = build(fromText: (_) async => [_vancouver, _other]);
      expect(await g.coordinates('1 Main St, Vancouver'), (
        latitude: 49.2827,
        longitude: -123.1207,
      ));
    });

    test('looks up the trimmed text', () async {
      await build().coordinates('  1 Main St ');
      expect(locationCalls, ['1 Main St']);
    });

    test('a blank text is null without a lookup', () async {
      expect(await build().coordinates('   '), isNull);
      expect(locationCalls, isEmpty);
    });

    test('is cached by trimmed lowercase text', () async {
      final g = build();
      final first = await g.coordinates('1 Main St');
      expect(await g.coordinates('  1 MAIN st '), first);
      expect(locationCalls, hasLength(1));
    });

    test('found points stay cached however old', () async {
      final g = build();
      await g.coordinates('1 Main St');
      clock = clock.add(const Duration(days: 2));
      await g.coordinates('1 Main St');
      expect(locationCalls, hasLength(1));
    });

    test('does not collide with a forward lookup of the same text', () async {
      final g = build();
      await g.forward('1 Main St');
      await g.coordinates('1 Main St');
      expect(placemarkCalls, hasLength(1));
      expect(locationCalls, hasLength(1));
      await g.forward('1 Main St');
      await g.coordinates('1 Main St');
      expect(placemarkCalls, hasLength(1));
      expect(locationCalls, hasLength(1));
    });
  });

  group('PlatformAddressGeocoder.coordinates misses and failures', () {
    test('an empty result is null and cached as a miss', () async {
      final g = build(fromText: (_) async => const []);
      expect(await g.coordinates('nowhere 1'), isNull);
      expect(await g.coordinates('nowhere 1'), isNull);
      expect(locationCalls, hasLength(1));
    });

    test('a miss is looked up again after 10 minutes', () async {
      final g = build(fromText: (_) async => const []);
      await g.coordinates('nowhere 1');
      clock = clock.add(const Duration(minutes: 10, seconds: 1));
      await g.coordinates('nowhere 1');
      expect(locationCalls, hasLength(2));
    });

    test('a failure is null and not cached', () async {
      var calls = 0;
      final g = build(
        fromText: (_) {
          calls++;
          return calls == 1
              ? Future.error(StateError('offline'))
              : Future.value([_vancouver]);
        },
      );
      expect(await g.coordinates('1 Main St'), isNull);
      expect(await g.coordinates('1 Main St'), isNotNull);
      expect(locationCalls, hasLength(2));
    });

    test('a synchronous throw is null', () async {
      final g = build(fromText: (_) => throw StateError('boom'));
      expect(await g.coordinates('1 Main St'), isNull);
    });

    test('a lookup that exceeds the timeout is null and not cached', () async {
      final never = Completer<List<geo.Location>>();
      var calls = 0;
      final g = build(
        fromText: (_) {
          calls++;
          return calls == 1 ? never.future : Future.value([_vancouver]);
        },
        timeout: const Duration(milliseconds: 20),
      );
      expect(await g.coordinates('1 Main St'), isNull);
      expect(await g.coordinates('1 Main St'), isNotNull);
    });

    test('shares the LRU capacity with the other lookups', () async {
      final g = build(maxEntries: 2);
      await g.coordinates('a 1');
      await g.coordinates('b 2');
      await g.coordinates('c 3'); // evicts a
      await g.coordinates('a 1');
      expect(locationCalls, ['a 1', 'b 2', 'c 3', 'a 1']);
    });
  });
}
