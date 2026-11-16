import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/features/siri/siri_announcements.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/siri_fixtures.dart';

class _SyncThrowingGeocoder implements AddressGeocoder {
  @override
  Future<GeocodedAddress?> forward(String text) => throw StateError('sync');

  @override
  Future<GeocodedAddress?> reverse(double lat, double lng) =>
      throw StateError('sync');

  @override
  Future<GeoPoint?> coordinates(String text) async => null;
}

void main() {
  late FakeAddressGeocoder geocoder;

  setUp(() => geocoder = FakeAddressGeocoder());

  Future<Map<String, String>> compute({
    List stops = const [],
    List places = const [],
    List carPlaces = const [],
    AddressGeocoder? with_,
    Duration? budget,
  }) => computeSiriAnnouncements(
    stops: [for (final s in stops) s],
    places: [for (final p in places) p],
    carPlaces: [for (final c in carPlaces) c],
    geocoder: with_ ?? geocoder,
    geocodeBudget: budget ?? const Duration(seconds: 3),
  );

  group('SiriAnnouncementKeys', () {
    test('use separate namespaces', () {
      expect(SiriAnnouncementKeys.stop('x'), 'stop:x');
      expect(SiriAnnouncementKeys.place('x'), 'place:x');
      expect(SiriAnnouncementKeys.carPlace('x'), 'carPlace:x');
    });
  });

  group('computeSiriAnnouncements', () {
    test('covers only the first 3 stops', () async {
      final result = await compute(
        stops: [
          for (final id in ['a', 'b', 'c', 'd', 'e']) stop(id),
        ],
      );
      expect(result.keys, ['stop:a', 'stop:b', 'stop:c']);
      expect(result['stop:a'], 'Heading to Stop a, at 1 Main Street.');
    });

    test('geocodes only the covered stops', () async {
      await compute(
        stops: [
          for (final id in ['a', 'b', 'c', 'd']) stop(id),
        ],
      );
      expect(geocoder.forwardCalls, hasLength(3));
    });

    test('covers every place and every CarPlay place by name only', () async {
      final result = await compute(
        places: [
          fxSaved('p1', name: 'Home', address: '742 Evergreen Ter'),
          fxSaved('p2', name: 'Gym', address: '45.5, -122.6'),
        ],
        carPlaces: [
          fxPrivateEntry('p1', name: 'Home'),
          fxSharedEntry('s1', name: 'Clinic'),
        ],
      );
      expect(result, {
        'place:p1': 'Heading to Home.',
        'place:p2': 'Heading to Gym.',
        'carPlace:p1': 'Heading to Home.',
        'carPlace:s1': 'Heading to Clinic.',
      });
      expect(geocoder.forwardCalls, isEmpty);
      expect(geocoder.reverseCalls, isEmpty);
    });

    test(
      'an id shared by a Siri place and a CarPlay place keeps each name',
      () async {
        final result = await compute(
          places: [fxSaved('p1', name: 'Home')],
          carPlaces: [fxPrivateEntry('p1', name: 'Renamed')],
        );
        expect(result['place:p1'], 'Heading to Home.');
        expect(result['carPlace:p1'], 'Heading to Renamed.');
      },
    );

    test('a stop id shared with a place id does not collide', () async {
      final result = await compute(
        stops: [stop('x')],
        places: [fxSaved('x', name: 'Home')],
      );
      expect(result['stop:x'], contains('Stop x'));
      expect(result['place:x'], 'Heading to Home.');
    });

    test('leaves out blank sentences', () async {
      final result = await compute(
        stops: [
          stopAt(
            'blank',
            DateTime.utc(2026, 11, 16, 9),
            title: '',
            address: '',
          ),
          stop('ok'),
        ],
        places: [fxSaved('nameless', name: ' ')],
        carPlaces: [fxPrivateEntry('car', name: '  ')],
      );
      expect(result.keys, ['stop:ok']);
    });

    test('a stop with only a title says the title', () async {
      final result = await compute(
        stops: [
          stopAt(
            't',
            DateTime.utc(2026, 11, 16, 9),
            title: 'Zoom',
            address: '  ',
          ),
        ],
      );
      expect(result['stop:t'], 'Heading to Zoom.');
    });

    test('a coordinate stop uses the reverse geocoder', () async {
      geocoder = FakeAddressGeocoder(
        reverseResults: {
          FakeAddressGeocoder.coordinateKey(45.5, -122.6): fxReverseArea,
        },
      );
      final result = await compute(
        stops: [
          stopAt(
            'hike',
            DateTime.utc(2026, 11, 16, 9),
            title: 'Trailhead',
            address: ' 45.5, -122.6 ',
          ),
        ],
      );
      expect(
        result['stop:hike'],
        'Heading to Trailhead. In the area of: Oak Avenue, Portland.',
      );
    });

    test('looks stops up concurrently', () async {
      geocoder.delay = const Duration(milliseconds: 100);
      final watch = Stopwatch()..start();
      await compute(
        stops: [
          for (final id in ['a', 'b', 'c']) stop(id),
        ],
      );
      watch.stop();
      expect(geocoder.forwardCalls, hasLength(3));
      // Sequential lookups would take 300 ms or more.
      expect(watch.elapsed, lessThan(const Duration(milliseconds: 280)));
    });

    test('a slow geocoder falls back within the budget', () async {
      geocoder.delay = const Duration(seconds: 2);
      final watch = Stopwatch()..start();
      final result = await compute(
        stops: [stop('a')],
        budget: const Duration(milliseconds: 30),
      );
      watch.stop();
      expect(result['stop:a'], 'Heading to Stop a, at 1 Main Street.');
      expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
    });

    test('never throws, whatever the geocoder does', () async {
      for (final g in <AddressGeocoder>[
        FakeAddressGeocoder(throwOnLookup: true),
        _SyncThrowingGeocoder(),
      ]) {
        final result = await compute(
          stops: [stop('a')],
          places: [fxSaved('p1', name: 'Home')],
          carPlaces: [fxPrivateEntry('c1', name: 'Gym')],
          with_: g,
        );
        expect(result['stop:a'], 'Heading to Stop a, at 1 Main Street.');
        expect(result['place:p1'], 'Heading to Home.');
        expect(result['carPlace:c1'], 'Heading to Gym.');
      }
    });

    test('with nothing to announce returns an empty map', () async {
      expect(await compute(), isEmpty);
    });
  });
}
