import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/fakes/fake_siri_snapshot_publisher.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_sync.dart';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod/legacy.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../fixtures/siri_fixtures.dart';
import '../../support/override_utils.dart';

final _stopsSource = StateProvider<HomeStopsState>(
  (ref) => const HomeStopsState(hasCalendarAccess: true),
);

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

HomeStopsState stopsOf(List<String> ids, {String address = '1 Main St'}) =>
    HomeStopsState(
      hasCalendarAccess: true,
      stops: [for (final id in ids) stop(id, address: address)],
    );

void main() {
  late StreamController<List<SavedPlace>> places;
  late FakeAddressGeocoder geocoder;
  late FakeSiriSnapshotPublisher publisher;
  late ProviderContainer container;
  late SiriSnapshotSync sync;

  void start({bool announce = false}) {
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxSettingsOverrides(
          settings: AppSettings.initial(
            platform: TargetPlatform.iOS,
            use24HourTime: false,
          ).copyWith(announceDestination: announce),
        ),
        ...fxAnnounceOverrides(geocoder: geocoder),
        siriSnapshotPublisherProvider.overrideWithValue(publisher),
        directionsUriBuilderProvider.overrideWithValue(fakeUri),
        carMapsUrlsProvider.overrideWithValue(fakeCarUrls),
        homeStopsProvider.overrideWith((ref) => ref.watch(_stopsSource)),
        savedPlacesProvider.overrideWith((ref) => places.stream),
        assistedCareGroupProvider.overrideWith((ref) => null),
        placeEntriesProvider.overrideWith(
          (ref) => ref
              .watch(savedPlacesProvider)
              .whenData((p) => [for (final x in p) PlaceEntry.private(x)]),
        ),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    sync = SiriSnapshotSync(
      container,
      clock: () => DateTime.utc(2026, 11, 16, 8),
    )..start();
    addTearDown(sync.dispose);
  }

  SettingsNotifier settings() =>
      container.read(settingsNotifierProvider.notifier);

  setUp(() {
    places = StreamController<List<SavedPlace>>.broadcast();
    addTearDown(places.close);
    geocoder = FakeAddressGeocoder();
    publisher = FakeSiriSnapshotPublisher();
  });

  group('SiriSnapshotSync with Announce destination off', () {
    test(
      'publishes announce false and no sentences, and never geocodes',
      () async {
        start();
        container.read(_stopsSource.notifier).state = stopsOf(['a']);
        places.add([fxSaved('p1', name: 'Home')]);
        await settle();

        final s = publisher.last!;
        expect(s.announce, isFalse);
        expect(s.nextStop?.announcement, isNull);
        expect(s.places.single.announcement, isNull);
        expect(s.upcomingStops.single.announcement, isNull);
        expect(s.carPlaces.single.announcement, isNull);
        expect(geocoder.forwardCalls, isEmpty);
        expect(geocoder.reverseCalls, isEmpty);
      },
    );
  });

  group('SiriSnapshotSync with Announce destination on', () {
    test('publishes the sentences on every entry type', () async {
      start(announce: true);
      container.read(_stopsSource.notifier).state = stopsOf(['a']);
      places.add([fxSaved('p1', name: 'Home')]);
      await settle();

      final s = publisher.last!;
      expect(s.announce, isTrue);
      expect(s.nextStop?.announcement, 'Heading to Stop a, at 1 Main Street.');
      expect(
        s.upcomingStops.single.announcement,
        'Heading to Stop a, at 1 Main Street.',
      );
      expect(s.places.single.announcement, 'Heading to Home.');
      expect(s.carPlaces.single.announcement, 'Heading to Home.');
    });

    test('uses the geocoder for stop addresses', () async {
      geocoder = FakeAddressGeocoder(
        forwardResults: {'123 main st, springfield': fxSpringfield},
      );
      start(announce: true);
      container.read(_stopsSource.notifier).state = stopsOf([
        'a',
      ], address: '123 Main St, Springfield');
      places.add(const []);
      await settle();

      // A run per source change; the real geocoder caches repeated lookups.
      expect(geocoder.forwardCalls.toSet(), {'123 Main St, Springfield'});
      expect(
        publisher.last!.nextStop?.announcement,
        'Heading to Stop a, at 1 23 Main Street, Springfield.',
      );
    });

    test('announces the first 3 stops only', () async {
      start(announce: true);
      container.read(_stopsSource.notifier).state = HomeStopsState(
        hasCalendarAccess: true,
        stops: [
          for (final id in ['a', 'b', 'c', 'd'])
            stop(id, address: '1 $id Street'),
        ],
      );
      places.add(const []);
      await settle();

      expect(publisher.last!.upcomingStops, hasLength(3));
      expect(geocoder.forwardCalls.toSet(), {
        '1 a Street',
        '1 b Street',
        '1 c Street',
      });
    });

    test(
      'a failing geocoder still publishes, with text-rule sentences',
      () async {
        geocoder.throwOnLookup = true;
        start(announce: true);
        container.read(_stopsSource.notifier).state = stopsOf(['a']);
        places.add(const []);
        await settle();

        expect(publisher.published, isNotEmpty);
        expect(
          publisher.last!.nextStop?.announcement,
          'Heading to Stop a, at 1 Main Street.',
        );
      },
    );

    test('a place with no usable URL is dropped with its sentence', () async {
      start(announce: true);
      places.add([
        fxSaved('p1', name: 'Home'),
        fxSaved('blank', name: 'Blank', address: '  '),
      ]);
      await settle();

      expect(publisher.last!.places.map((p) => p.id), ['p1']);
    });
  });

  group('SiriSnapshotSync toggling Announce destination', () {
    test('turning it on republishes with sentences', () async {
      start();
      container.read(_stopsSource.notifier).state = stopsOf(['a']);
      places.add([fxSaved('p1', name: 'Home')]);
      await settle();
      final before = publisher.published.length;
      expect(publisher.last!.announce, isFalse);

      settings().setAnnounceDestination(true);
      await settle();

      expect(publisher.published.length, before + 1);
      expect(publisher.last!.announce, isTrue);
      expect(publisher.last!.nextStop?.announcement, isNotNull);
      expect(publisher.last!.places.single.announcement, 'Heading to Home.');
    });

    test(
      'turning it off republishes without sentences and stops geocoding',
      () async {
        start(announce: true);
        container.read(_stopsSource.notifier).state = stopsOf(['a']);
        places.add([fxSaved('p1', name: 'Home')]);
        await settle();
        expect(publisher.last!.announce, isTrue);
        final lookups = geocoder.forwardCalls.length;
        final before = publisher.published.length;

        settings().setAnnounceDestination(false);
        await settle();

        expect(publisher.published.length, before + 1);
        expect(publisher.last!.announce, isFalse);
        expect(publisher.last!.nextStop?.announcement, isNull);
        expect(publisher.last!.places.single.announcement, isNull);
        expect(geocoder.forwardCalls.length, lookups);
      },
    );
  });

  group('SiriSnapshotSync stale geocode race', () {
    test('a slow geocode with two source changes never publishes the older '
        'state', () async {
      geocoder.delay = const Duration(milliseconds: 120);
      start(announce: true);
      container.read(_stopsSource.notifier).state = stopsOf(['old']);
      places.add(const []);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(geocoder.forwardCalls, isNotEmpty, reason: 'geocoding started');
      expect(publisher.published, isEmpty);

      // Two source changes while the first geocode is still running.
      container.read(_stopsSource.notifier).state = stopsOf(['mid']);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      container.read(_stopsSource.notifier).state = stopsOf(['new']);

      await Future<void>.delayed(const Duration(milliseconds: 600));

      final titles = [for (final s in publisher.published) s.nextStop?.title];
      expect(titles, isNot(contains('Stop old')));
      expect(titles, isNot(contains('Stop mid')));
      expect(titles, ['Stop new']);
      expect(
        publisher.last!.nextStop?.announcement,
        'Heading to Stop new, at 1 Main Street.',
      );
    });

    test(
      'a place added during the geocode is in the one published snapshot',
      () async {
        geocoder.delay = const Duration(milliseconds: 120);
        start(announce: true);
        container.read(_stopsSource.notifier).state = stopsOf(['a']);
        places.add(const []);
        await Future<void>.delayed(const Duration(milliseconds: 30));

        places.add([fxSaved('late', name: 'Late')]);
        await Future<void>.delayed(const Duration(milliseconds: 600));

        expect(publisher.published, hasLength(1));
        expect(publisher.last!.places.single.id, 'late');
        expect(publisher.last!.places.single.announcement, 'Heading to Late.');
      },
    );

    test('toggling the setting off during a geocode publishes the off state '
        'only', () async {
      geocoder.delay = const Duration(milliseconds: 120);
      start(announce: true);
      container.read(_stopsSource.notifier).state = stopsOf(['a']);
      places.add(const []);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      settings().setAnnounceDestination(false);
      await Future<void>.delayed(const Duration(milliseconds: 600));

      expect(publisher.published, hasLength(1));
      expect(publisher.last!.announce, isFalse);
      expect(publisher.last!.nextStop?.announcement, isNull);
    });

    test('dispose during a geocode publishes nothing', () async {
      geocoder.delay = const Duration(milliseconds: 100);
      start(announce: true);
      container.read(_stopsSource.notifier).state = stopsOf(['a']);
      places.add(const []);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      sync.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 400));

      expect(publisher.published, isEmpty);
    });
  });
}
