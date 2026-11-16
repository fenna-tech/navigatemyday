import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/announce/current_area_resolver.dart';
import 'package:navigatemyday/data/fakes/fake_location_service.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/location/location_service.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/eta_fixtures.dart';

/// Location whose fix the test hands over by hand.
class _ManualLocation implements LocationService {
  final List<Completer<GeoPosition?>> pending = [];
  int calls = 0;

  @override
  Future<GeoPosition?> currentPosition() {
    calls++;
    final c = Completer<GeoPosition?>();
    pending.add(c);
    return c.future;
  }
}

class _ThrowingLocation implements LocationService {
  @override
  Future<GeoPosition?> currentPosition() => throw StateError('no gps');
}

void main() {
  late FakeLocationService location;
  late FakeAddressGeocoder geocoder;
  late EtaTestClock clock;
  late CurrentAreaResolver resolver;

  final key = FakeAddressGeocoder.coordinateKey(
    FakeLocationService.fixed.latitude,
    FakeLocationService.fixed.longitude,
  );

  setUp(() {
    location = FakeLocationService();
    geocoder = FakeAddressGeocoder(reverseResults: {key: fxVancouver});
    clock = EtaTestClock();
    resolver = CurrentAreaResolver(location, geocoder, now: clock.call);
  });

  group('CurrentAreaResolver.currentArea', () {
    test('reverse-geocodes the current position', () async {
      expect(await resolver.currentArea(), fxVancouver);
      expect(geocoder.reverseCalls, [
        (
          lat: FakeLocationService.fixed.latitude,
          lng: FakeLocationService.fixed.longitude,
        ),
      ]);
    });

    test('is null with no position, without geocoding', () async {
      location.position = null;
      expect(await resolver.currentArea(), isNull);
      expect(geocoder.reverseCalls, isEmpty);
    });

    test('is null when the geocoder finds nothing', () async {
      geocoder.reverseResults.clear();
      expect(await resolver.currentArea(), isNull);
    });

    test('is null when the location service throws', () async {
      final r = CurrentAreaResolver(
        _ThrowingLocation(),
        geocoder,
        now: clock.call,
      );
      expect(await r.currentArea(), isNull);
    });

    test('is null when the geocoder throws', () async {
      geocoder.throwOnLookup = true;
      expect(await resolver.currentArea(), isNull);
    });

    test('has a 30 minute TTL and a 1.5 second budget by default', () {
      expect(currentAreaTtl, const Duration(minutes: 30));
      expect(currentAreaBudget, const Duration(milliseconds: 1500));
    });
  });

  group('CurrentAreaResolver cache', () {
    test('serves a resolved area for 30 minutes', () async {
      await resolver.currentArea();
      clock.advance(const Duration(minutes: 29, seconds: 59));
      expect(await resolver.currentArea(), fxVancouver);
      expect(geocoder.reverseCalls, hasLength(1));
    });

    test('looks up again after 30 minutes', () async {
      await resolver.currentArea();
      clock.advance(const Duration(minutes: 30));
      geocoder.reverseResults[key] = fxSpringfield;
      expect(await resolver.currentArea(), fxSpringfield);
      expect(geocoder.reverseCalls, hasLength(2));
    });

    test('an unknown area is looked up again after the miss TTL', () async {
      location.position = null;
      expect(await resolver.currentArea(), isNull);
      location.position = FakeLocationService.fixed;
      clock.advance(const Duration(minutes: 1));
      expect(await resolver.currentArea(), fxVancouver);
    });

    test('a miss is cached for 1 minute', () async {
      location.position = null;
      expect(await resolver.currentArea(), isNull);
      location.position = FakeLocationService.fixed;
      clock.advance(const Duration(seconds: 59));
      expect(await resolver.currentArea(), isNull);
      expect(geocoder.reverseCalls, isEmpty);

      clock.advance(const Duration(seconds: 1));
      expect(await resolver.currentArea(), fxVancouver);
    });

    test('a geocoder miss is cached for 1 minute too', () async {
      geocoder.reverseResults.clear();
      expect(await resolver.currentArea(), isNull);
      geocoder.reverseResults[key] = fxVancouver;
      expect(await resolver.currentArea(), isNull);
      expect(geocoder.reverseCalls, hasLength(1));
      clock.advance(const Duration(minutes: 1));
      expect(await resolver.currentArea(), fxVancouver);
    });

    test('a thrown lookup is not cached', () async {
      geocoder.throwOnLookup = true;
      expect(await resolver.currentArea(), isNull);
      geocoder.throwOnLookup = false;
      expect(await resolver.currentArea(), fxVancouver);
    });

    test('a success clears the miss', () async {
      location.position = null;
      await resolver.currentArea();
      location.position = FakeLocationService.fixed;
      clock.advance(const Duration(minutes: 1));
      expect(await resolver.currentArea(), fxVancouver);

      // Past the area TTL: a new lookup runs, the old miss does not return.
      clock.advance(currentAreaTtl);
      geocoder.reverseResults[key] = fxSpringfield;
      expect(await resolver.currentArea(), fxSpringfield);
    });

    test('a custom miss TTL is honoured', () async {
      final r = CurrentAreaResolver(
        location,
        geocoder,
        now: clock.call,
        missTtl: const Duration(seconds: 5),
      );
      location.position = null;
      await r.currentArea();
      location.position = FakeLocationService.fixed;
      clock.advance(const Duration(seconds: 5));
      expect(await r.currentArea(), fxVancouver);
    });

    test('a custom ttl is honoured', () async {
      final r = CurrentAreaResolver(
        location,
        geocoder,
        now: clock.call,
        ttl: const Duration(minutes: 1),
      );
      await r.currentArea();
      clock.advance(const Duration(minutes: 1));
      await r.currentArea();
      expect(geocoder.reverseCalls, hasLength(2));
    });
  });

  group('CurrentAreaResolver single flight', () {
    test('concurrent calls share one lookup', () async {
      geocoder.delay = const Duration(milliseconds: 20);
      final results = await Future.wait([
        resolver.currentArea(),
        resolver.currentArea(),
        resolver.currentArea(),
      ]);
      expect(results, [fxVancouver, fxVancouver, fxVancouver]);
      expect(geocoder.reverseCalls, hasLength(1));
    });

    test('a failed lookup does not block the next one', () async {
      final manual = _ManualLocation();
      final r = CurrentAreaResolver(manual, geocoder, now: clock.call);
      final first = r.currentArea();
      manual.pending.single.complete(null); // no position
      expect(await first, isNull);

      clock.advance(const Duration(minutes: 1)); // past the miss TTL
      final second = r.currentArea();
      expect(manual.calls, 2);
      manual.pending.last.complete(FakeLocationService.fixed);
      expect(await second, fxVancouver);
    });
  });

  group('CurrentAreaResolver.currentAreaWithin', () {
    test('returns the area when it arrives within the budget', () async {
      expect(
        await resolver.currentAreaWithin(const Duration(seconds: 1)),
        fxVancouver,
      );
    });

    test('returns null after the budget but keeps warming the cache', () async {
      final manual = _ManualLocation();
      final r = CurrentAreaResolver(manual, geocoder, now: clock.call);
      expect(
        await r.currentAreaWithin(const Duration(milliseconds: 20)),
        isNull,
      );
      expect(geocoder.reverseCalls, isEmpty);

      // The slow fix lands later: the lookup finishes and fills the cache.
      manual.pending.single.complete(FakeLocationService.fixed);
      await etaSettle();
      expect(geocoder.reverseCalls, hasLength(1));

      expect(
        await r.currentAreaWithin(const Duration(milliseconds: 20)),
        fxVancouver,
      );
      expect(manual.calls, 1);
      expect(geocoder.reverseCalls, hasLength(1));
    });

    test('a second call inside the budget joins the slow lookup', () async {
      final manual = _ManualLocation();
      final r = CurrentAreaResolver(manual, geocoder, now: clock.call);
      final slow = r.currentAreaWithin(const Duration(milliseconds: 20));
      expect(await slow, isNull);
      final again = r.currentAreaWithin(const Duration(seconds: 1));
      await etaSettle();
      manual.pending.single.complete(FakeLocationService.fixed);
      expect(await again, fxVancouver);
      expect(manual.calls, 1);
    });

    test('never throws: a throwing geocoder is null', () async {
      geocoder.throwOnLookup = true;
      expect(await resolver.currentAreaWithin(), isNull);
    });
  });
}
