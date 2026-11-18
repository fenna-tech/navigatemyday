// SiriSnapshotSync with the user's current area (M13-9): the resolver's area
// reaches the published announcements.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/announce/current_area_resolver.dart';
import 'package:navigatemyday/data/announce/current_area_resolver_provider.dart';
import 'package:navigatemyday/data/fakes/fake_location_service.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/fakes/fake_siri_snapshot_publisher.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_sync.dart';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod/legacy.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../fixtures/siri_fixtures.dart';
import '../../support/override_utils.dart';

const _portland = GeocodedAddress(
  city: 'Portland',
  province: 'Oregon',
  country: 'United States',
  isoCountryCode: 'US',
);

const _vancouverText = '1234 Main St, Vancouver, BC V6A 2T1, Canada';
const _outOfArea =
    'Heading to Stop a, at 12 34 Main Street, Vancouver, '
    'British Columbia, Canada.';
const _inArea = 'Heading to Stop a, at 12 34 Main Street, Vancouver.';

final _stopsSource = StateProvider<HomeStopsState>(
  (ref) => const HomeStopsState(hasCalendarAccess: true),
);

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late StreamController<List<SavedPlace>> places;
  late FakeAddressGeocoder geocoder;
  late FakeLocationService location;
  late FakeSiriSnapshotPublisher publisher;
  late ProviderContainer container;
  late SiriSnapshotSync sync;

  void start({CurrentAreaResolver? Function()? resolver}) {
    final area = resolver == null
        ? CurrentAreaResolver(location, geocoder)
        : resolver();
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxSettingsOverrides(
          settings: AppSettings.initial(
            platform: TargetPlatform.iOS,
            use24HourTime: false,
          ).copyWith(announceDestination: true),
        ),
        ...fxAnnounceOverrides(geocoder: geocoder),
        if (area != null) currentAreaResolverProvider.overrideWithValue(area),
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
    container.read(_stopsSource.notifier).state = HomeStopsState(
      hasCalendarAccess: true,
      stops: [stop('a', address: _vancouverText)],
    );
    places.add([fxSaved('p1', name: 'Home')]);
  }

  setUp(() {
    places = StreamController<List<SavedPlace>>.broadcast();
    addTearDown(places.close);
    location = FakeLocationService();
    geocoder = FakeAddressGeocoder(
      forwardResults: {_vancouverText.toLowerCase(): fxVancouver},
      reverseResults: {
        FakeAddressGeocoder.coordinateKey(
          FakeLocationService.fixed.latitude,
          FakeLocationService.fixed.longitude,
        ): _portland,
      },
    );
    publisher = FakeSiriSnapshotPublisher();
  });

  group('SiriSnapshotSync with a current area', () {
    test('publishes the out-of-area suffix on the stop sentences', () async {
      start();
      await _settle();

      final s = publisher.last!;
      expect(s.nextStop?.announcement, _outOfArea);
      expect(s.upcomingStops.single.announcement, _outOfArea);
    });

    test('places stay name-only', () async {
      start();
      await _settle();

      final s = publisher.last!;
      expect(s.places.single.announcement, 'Heading to Home.');
      expect(s.carPlaces.single.announcement, 'Heading to Home.');
    });

    test('publishes no suffix when the user is in the same area', () async {
      geocoder.reverseResults.clear();
      geocoder.reverseResults[FakeAddressGeocoder.coordinateKey(
        FakeLocationService.fixed.latitude,
        FakeLocationService.fixed.longitude,
      )] = const GeocodedAddress(
        city: 'Burnaby',
        province: 'British Columbia',
        country: 'Canada',
        isoCountryCode: 'CA',
      );
      start();
      await _settle();

      expect(publisher.last!.nextStop?.announcement, _inArea);
    });

    test('publishes no suffix when the user position is unknown', () async {
      location.position = null;
      start();
      await _settle();

      expect(publisher.last!.nextStop?.announcement, _inArea);
    });
  });
}
