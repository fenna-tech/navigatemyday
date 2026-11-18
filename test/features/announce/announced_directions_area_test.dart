// AnnouncedDirections with the user's current area (M13-9): the resolver's
// area reaches the sentence, and its absence changes nothing.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/announce/current_area_resolver.dart';
import 'package:navigatemyday/data/announce/current_area_resolver_provider.dart';
import 'package:navigatemyday/data/fakes/fake_destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_location_service.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/location/location_service.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/announce/announced_directions.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/override_utils.dart';

const _portland = GeocodedAddress(
  city: 'Portland',
  province: 'Oregon',
  country: 'United States',
  isoCountryCode: 'US',
);

/// A location service that never gets a fix (until completed).
class _SlowLocation implements LocationService {
  final Completer<GeoPosition?> fix = Completer<GeoPosition?>();

  @override
  Future<GeoPosition?> currentPosition() => fix.future;
}

void main() {
  final l10n = fxL10n();
  const vancouverText = '1234 Main St, Vancouver, BC V6A 2T1, Canada';
  const clinic = EventAnnounceTarget('Clinic', vancouverText);
  const outOfArea =
      'Heading to Clinic, at 12 34 Main Street, Vancouver, '
      'British Columbia, Canada.';
  const inArea = 'Heading to Clinic, at 12 34 Main Street, Vancouver.';

  late FakeDestinationAnnouncer announcer;
  late FakeMapsLauncher maps;
  late FakeAddressGeocoder geocoder;
  late FakeLocationService location;

  setUp(() {
    announcer = FakeDestinationAnnouncer();
    maps = FakeMapsLauncher();
    geocoder = FakeAddressGeocoder(
      forwardResults: {vancouverText.toLowerCase(): fxVancouver},
      reverseResults: {
        FakeAddressGeocoder.coordinateKey(
          FakeLocationService.fixed.latitude,
          FakeLocationService.fixed.longitude,
        ): _portland,
      },
    );
    location = FakeLocationService();
  });

  Future<AnnouncedOpenResult> open(AnnouncedDirections d) => d.open(
    target: clinic,
    address: vancouverText,
    mode: TravelMode.driving,
    settings: fxDemoSettings().copyWith(announceDestination: true),
    l10n: l10n,
  );

  CurrentAreaResolver resolver([LocationService? service]) =>
      CurrentAreaResolver(service ?? location, geocoder);

  group('AnnouncedDirections with an area resolver', () {
    test('adds the out-of-area suffix to the spoken sentence', () async {
      final d = AnnouncedDirections(announcer, maps, geocoder, resolver());
      expect(await open(d), AnnouncedOpenResult.opened);
      expect(announcer.spoken, [outOfArea]);
      expect(maps.calls, hasLength(1));
    });

    test('speaks no suffix when the user is in the same area', () async {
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
      final d = AnnouncedDirections(announcer, maps, geocoder, resolver());
      await open(d);
      expect(announcer.spoken, [inArea]);
    });

    test('speaks no suffix when the resolver is null', () async {
      final d = AnnouncedDirections(announcer, maps, geocoder);
      await open(d);
      expect(announcer.spoken, [inArea]);
    });

    test('speaks no suffix when the user position is unknown', () async {
      location.position = null;
      final d = AnnouncedDirections(announcer, maps, geocoder, resolver());
      await open(d);
      expect(announcer.spoken, [inArea]);
      expect(maps.calls, hasLength(1));
    });

    test('speaks no suffix when the area cannot be geocoded', () async {
      geocoder.reverseResults.clear();
      final d = AnnouncedDirections(announcer, maps, geocoder, resolver());
      await open(d);
      expect(announcer.spoken, [inArea]);
    });

    test('does not resolve the area when announcing is off', () async {
      final spy = _CountingLocation(location);
      final d = AnnouncedDirections(announcer, maps, geocoder, resolver(spy));
      await d.open(
        target: clinic,
        address: vancouverText,
        mode: TravelMode.driving,
        settings: fxDemoSettings().copyWith(announceDestination: false),
        l10n: l10n,
      );
      expect(spy.calls, 0);
      expect(announcer.spoken, isEmpty);
      expect(maps.calls, hasLength(1));
    });

    testWidgets('a slow position waits at most the budget, then speaks '
        'without a suffix and still opens maps', (tester) async {
      final slow = _SlowLocation();
      final d = AnnouncedDirections(announcer, maps, geocoder, resolver(slow));

      final result = open(d);
      await tester.pump(currentAreaBudget + const Duration(milliseconds: 100));
      expect(await result, AnnouncedOpenResult.opened);

      expect(announcer.spoken, [inArea]);
      expect(maps.calls, hasLength(1));
    });
  });

  group('AnnouncedDirections geocoding', () {
    test('geocodes the destination once, not again for the area', () async {
      final d = AnnouncedDirections(announcer, maps, geocoder, resolver());
      await open(d);
      expect(geocoder.forwardCalls, [vancouverText]);
      expect(geocoder.reverseCalls, hasLength(1), reason: 'the user area only');
    });

    test('a slow position does not delay the destination geocode', () async {
      final slow = _SlowLocation();
      final d = AnnouncedDirections(announcer, maps, geocoder, resolver(slow));
      final result = open(d);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(geocoder.forwardCalls, [vancouverText]);
      slow.fix.complete(FakeLocationService.fixed);
      expect(await result, AnnouncedOpenResult.opened);
      expect(announcer.spoken, [outOfArea]);
    });
  });

  group('announcedDirectionsProvider', () {
    test('uses the current area resolver provider', () async {
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          ...fxAnnounceOverrides(announcer: announcer, geocoder: geocoder),
          mapsLauncherProvider.overrideWithValue(maps),
          currentAreaResolverProvider.overrideWithValue(resolver()),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);

      await open(container.read(announcedDirectionsProvider));
      expect(announcer.spoken, [outOfArea]);
    });
  });
}

class _CountingLocation implements LocationService {
  _CountingLocation(this._inner);

  final LocationService _inner;
  int calls = 0;

  @override
  Future<GeoPosition?> currentPosition() {
    calls++;
    return _inner.currentPosition();
  }
}
