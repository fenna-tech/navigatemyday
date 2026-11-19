import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/eta/caching_eta_estimator.dart';
import 'package:navigatemyday/data/fakes/fake_location_service.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/geocoding/address_geocoder.dart';
import 'package:navigatemyday/data/location/location_service.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../../fixtures/eta_fixtures.dart';

class _ThrowingLocation implements LocationService {
  @override
  Future<GeoPosition?> currentPosition() => throw StateError('no gps');
}

class _ThrowingGeocoder extends FakeAddressGeocoder {
  _ThrowingGeocoder() : super(throwOnLookup: true);
}

/// Geocoder whose lookups wait for the test to complete each one. Records the
/// order lookups start in and the most that were in flight at once.
class _GatedGeocoder extends FakeAddressGeocoder {
  /// Trimmed lowercase text of each lookup, in start order.
  final List<String> startedOrder = [];

  /// Lookups started and not yet finished.
  int inFlight = 0;

  /// Most lookups that were in flight at the same moment.
  int maxInFlight = 0;

  /// One gate per started lookup, keyed by trimmed lowercase text.
  final Map<String, Completer<GeoPoint?>> gates = {};

  @override
  Future<GeoPoint?> coordinates(String text) async {
    final key = text.trim().toLowerCase();
    startedOrder.add(key);
    inFlight++;
    if (inFlight > maxInFlight) maxInFlight = inFlight;
    final gate = Completer<GeoPoint?>();
    gates[key] = gate;
    try {
      return await gate.future;
    } finally {
      inFlight--;
    }
  }
}

void main() {
  late FakeRouteTimeSource source;
  late FakeLocationService location;
  late FakeAddressGeocoder geocoder;
  late EtaTestClock clock;
  late CachingEtaEstimator estimator;

  setUp(() {
    source = FakeRouteTimeSource();
    location = FakeLocationService(position: FakeLocationService.fixed);
    geocoder = FakeAddressGeocoder(
      coordinateResults: {
        '1 oak st, vancouver': (latitude: 49.31, longitude: -123.01),
      },
    );
    clock = EtaTestClock();
    estimator = CachingEtaEstimator(
      source: source,
      location: location,
      geocoder: geocoder,
      now: clock.call,
    );
  });

  Future<int?> ask({
    String? origin = etaOrigin,
    String destination = etaDestination,
    TravelMode mode = TravelMode.driving,
    DateTime? eventStart,
  }) => estimator.estimateMinutes(
    origin: origin,
    destination: destination,
    mode: mode,
    eventStart: eventStart,
  );

  group('CachingEtaEstimator origin and destination', () {
    test('null origin uses the current position', () async {
      expect(await ask(origin: null), 20);
      expect(source.calls.single.from, (
        latitude: FakeLocationService.fixed.latitude,
        longitude: FakeLocationService.fixed.longitude,
      ));
      expect(source.calls.single.to, (latitude: 49.3, longitude: -123.0));
    });

    test('null origin with no position returns null without a call', () async {
      location.position = null;
      expect(await ask(origin: null), isNull);
      expect(source.calls, isEmpty);
    });

    test('coordinate texts are used as is, without geocoding', () async {
      expect(await ask(), 20);
      expect(geocoder.coordinatesCalls, isEmpty);
      expect(source.calls.single.from, (latitude: 49.259, longitude: -123.1));
    });

    test('an address destination goes through the geocoder', () async {
      expect(await ask(destination: '  1 Oak St, Vancouver '), 20);
      expect(geocoder.coordinatesCalls, ['1 Oak St, Vancouver']);
      expect(source.calls.single.to, (latitude: 49.31, longitude: -123.01));
    });

    test('an address origin goes through the geocoder', () async {
      geocoder.coordinateResults['home'] = (latitude: 49.2, longitude: -123.2);
      expect(await ask(origin: 'Home'), 20);
      expect(source.calls.single.from, (latitude: 49.2, longitude: -123.2));
    });

    test('the mode is forwarded to the source', () async {
      await ask(mode: TravelMode.cycling);
      expect(source.calls.single.mode, TravelMode.cycling);
    });

    test('an address the geocoder cannot find returns null', () async {
      expect(await ask(destination: 'Nowhere Road'), isNull);
      expect(source.calls, isEmpty);
    });

    test('an origin the geocoder cannot find returns null', () async {
      expect(await ask(origin: 'Nowhere Road'), isNull);
      expect(source.calls, isEmpty);
    });

    test('a blank destination returns null without any lookup', () async {
      expect(await ask(destination: '   '), isNull);
      expect(source.calls, isEmpty);
      expect(geocoder.coordinatesCalls, isEmpty);
    });
  });

  group('CachingEtaEstimator never throws', () {
    test('a throwing route source gives null and is not cached', () async {
      source.error = StateError('boom');
      expect(await ask(), isNull);
      source.error = null;
      expect(await ask(), 20);
      expect(source.calls, hasLength(2));
    });

    test('a throwing location service gives null', () async {
      final e = CachingEtaEstimator(
        source: source,
        location: _ThrowingLocation(),
        geocoder: geocoder,
        now: clock.call,
      );
      expect(
        await e.estimateMinutes(
          destination: etaDestination,
          mode: TravelMode.driving,
        ),
        isNull,
      );
    });

    test('a throwing geocoder gives null', () async {
      final e = CachingEtaEstimator(
        source: source,
        location: location,
        geocoder: _ThrowingGeocoder(),
        now: clock.call,
      );
      expect(
        await e.estimateMinutes(
          origin: etaOrigin,
          destination: '1 Oak St',
          mode: TravelMode.driving,
        ),
        isNull,
      );
      expect(source.calls, isEmpty);
    });
  });

  group('CachingEtaEstimator geocode cache', () {
    test('a found address is reused for 24 hours', () async {
      await ask(destination: '1 Oak St, Vancouver');
      // A different mode, so the result cache cannot answer.
      clock.advance(const Duration(hours: 23, minutes: 59));
      await ask(destination: '1 Oak St, Vancouver', mode: TravelMode.walking);
      expect(geocoder.coordinatesCalls, hasLength(1));

      clock.advance(const Duration(minutes: 1));
      await ask(destination: '1 Oak St, Vancouver', mode: TravelMode.cycling);
      expect(geocoder.coordinatesCalls, hasLength(2));
    });

    test('the geocode key ignores case and surrounding spaces', () async {
      await ask(destination: '1 Oak St, Vancouver');
      await ask(
        destination: '  1 OAK ST, VANCOUVER ',
        mode: TravelMode.walking,
      );
      expect(geocoder.coordinatesCalls, hasLength(1));
    });

    test(
      'B9-R1: a failed lookup is remembered for 2 minutes, then retried',
      () async {
        expect(await ask(destination: 'Nowhere Road'), isNull);
        clock.advance(const Duration(minutes: 1, seconds: 59));
        expect(await ask(destination: 'Nowhere Road'), isNull);
        expect(geocoder.coordinatesCalls, hasLength(1));

        clock.advance(const Duration(seconds: 1));
        geocoder.coordinateResults['nowhere road'] = (
          latitude: 49.31,
          longitude: -123.01,
        );
        expect(await ask(destination: 'Nowhere Road'), 20);
        expect(geocoder.coordinatesCalls, hasLength(2));
      },
    );

    test('a thrown lookup is not cached', () async {
      geocoder.throwOnLookup = true;
      expect(await ask(destination: '1 Oak St, Vancouver'), isNull);
      geocoder.throwOnLookup = false;
      expect(await ask(destination: '1 Oak St, Vancouver'), 20);
      expect(geocoder.coordinatesCalls, hasLength(2));
    });

    test('identical concurrent geocodes share one lookup', () async {
      final slow = FakeAddressGeocoder(
        coordinateResults: {'1 oak st': (latitude: 49.31, longitude: -123.01)},
      )..delay = const Duration(milliseconds: 20);
      final e = CachingEtaEstimator(
        source: source,
        location: location,
        geocoder: slow,
        now: clock.call,
      );
      final results = await Future.wait([
        for (final mode in [TravelMode.driving, TravelMode.walking])
          e.estimateMinutes(
            origin: etaOrigin,
            destination: '1 Oak St',
            mode: mode,
          ),
      ]);
      expect(results, [20, 20]);
      expect(slow.coordinatesCalls, hasLength(1));
    });
  });

  group('CachingEtaEstimator geocode queue', () {
    const point = (latitude: 49.31, longitude: -123.01);

    CachingEtaEstimator gatedEstimator(_GatedGeocoder gated) =>
        CachingEtaEstimator(
          source: source,
          location: location,
          geocoder: gated,
          now: clock.call,
        );

    Future<int?> askGated(
      CachingEtaEstimator e,
      String destination, {
      TravelMode mode = TravelMode.driving,
    }) => e.estimateMinutes(
      origin: etaOrigin,
      destination: destination,
      mode: mode,
    );

    test(
      'B9-R2: geocoder lookups run one at a time in FIFO order; identical destinations share one',
      () async {
        final gated = _GatedGeocoder();
        final e = gatedEstimator(gated);
        final results = [
          askGated(e, 'A St'),
          askGated(e, 'B St'),
          askGated(e, 'C St'),
          askGated(e, 'A St', mode: TravelMode.walking),
        ];

        await pumpEventQueue();
        expect(gated.startedOrder, ['a st']);

        gated.gates['a st']!.complete(point);
        await pumpEventQueue();
        expect(gated.startedOrder, ['a st', 'b st']);

        gated.gates['b st']!.complete(point);
        await pumpEventQueue();
        expect(gated.startedOrder, ['a st', 'b st', 'c st']);

        gated.gates['c st']!.complete(point);
        expect(await Future.wait(results), [20, 20, 20, 20]);
        expect(gated.maxInFlight, 1);
      },
    );

    test(
      'B9-R2: a thrown or null lookup releases the slot',
      () async {
        final gated = _GatedGeocoder();
        final e = gatedEstimator(gated);
        final results = [
          askGated(e, 'A St'),
          askGated(e, 'B St'),
          askGated(e, 'C St'),
        ];

        await pumpEventQueue();
        expect(gated.startedOrder, ['a st']);

        gated.gates['a st']!.completeError(StateError('geocoder down'));
        await pumpEventQueue();
        expect(gated.startedOrder, ['a st', 'b st']);

        gated.gates['b st']!.complete(null);
        await pumpEventQueue();
        expect(gated.startedOrder, ['a st', 'b st', 'c st']);

        gated.gates['c st']!.complete(point);
        expect(await Future.wait(results), [null, null, 20]);
        expect(gated.maxInFlight, 1);
      },
    );
  });

  group('CachingEtaEstimator origin cells', () {
    test('positions in the same ~500 m cell share one result', () async {
      for (final o in [etaOrigin, etaOriginSameCellA, etaOriginSameCellB]) {
        expect(await ask(origin: o), 20);
      }
      expect(source.calls, hasLength(1));
    });

    test('a position in another cell asks the source again', () async {
      await ask(origin: etaOrigin);
      await ask(origin: etaOriginOtherCellNorth);
      await ask(origin: etaOriginOtherCellWest);
      expect(source.calls, hasLength(3));
    });

    test('the current position is cell-bucketed like a text origin', () async {
      location.position = GeoPosition(
        latitude: 49.2590,
        longitude: -123.1000,
        timestamp: etaNow,
      );
      await ask(origin: null);
      location.position = GeoPosition(
        latitude: 49.2593,
        longitude: -123.0990,
        timestamp: etaNow,
      );
      await ask(origin: null);
      expect(source.calls, hasLength(1));
    });

    test('a different mode or destination is a different entry', () async {
      await ask();
      await ask(mode: TravelMode.walking);
      await ask(destination: '49.4000, -123.0000');
      expect(source.calls, hasLength(3));
    });

    test('the destination key ignores case and surrounding spaces', () async {
      await ask(destination: '1 Oak St, Vancouver');
      await ask(destination: '  1 OAK ST, vancouver ');
      expect(source.calls, hasLength(1));
    });
  });

  group('CachingEtaEstimator result TTL', () {
    test('a result is reused for 10 minutes', () async {
      await ask();
      clock.advance(const Duration(minutes: 9, seconds: 59));
      expect(await ask(), 20);
      expect(source.calls, hasLength(1));

      clock.advance(const Duration(seconds: 1));
      await ask();
      expect(source.calls, hasLength(2));
    });

    test('a fresh answer replaces the old one after expiry', () async {
      await ask();
      source.answer = 35;
      clock.advance(CachingEtaEstimator.resultTtl);
      expect(await ask(), 35);
      expect(await ask(), 35);
      expect(source.calls, hasLength(2));
    });

    test('within 30 minutes of the event start a result lasts 2', () async {
      final start = clock.current.add(const Duration(minutes: 20));
      await ask(eventStart: start);
      clock.advance(const Duration(minutes: 1, seconds: 59));
      await ask(eventStart: start);
      expect(source.calls, hasLength(1));

      clock.advance(const Duration(seconds: 1));
      await ask(eventStart: start);
      expect(source.calls, hasLength(2));
    });

    test('exactly 30 minutes before the start counts as soon', () async {
      final start = clock.current.add(const Duration(minutes: 32));
      await ask(eventStart: start);
      // The event is now exactly 30 minutes away and the answer 2 minutes old.
      clock.advance(const Duration(minutes: 2));
      await ask(eventStart: start);
      expect(source.calls, hasLength(2));
    });

    test('31 minutes before the start still gets the 10 minute TTL', () async {
      final start = clock.current.add(const Duration(minutes: 36));
      await ask(eventStart: start);
      // The event is now 31 minutes away.
      clock.advance(const Duration(minutes: 5));
      await ask(eventStart: start);
      expect(source.calls, hasLength(1));
    });

    test('after the event start a result lasts 2 minutes', () async {
      final start = clock.current.subtract(const Duration(minutes: 5));
      await ask(eventStart: start);
      clock.advance(const Duration(minutes: 2));
      await ask(eventStart: start);
      expect(source.calls, hasLength(2));
    });

    test(
      'a result cached with no start is judged by the asker\'s start',
      () async {
        await ask();
        clock.advance(const Duration(minutes: 3));
        // The event is now 10 minutes away: the 3 minute old answer is too old.
        await ask(eventStart: clock.current.add(const Duration(minutes: 10)));
        expect(source.calls, hasLength(2));
      },
    );

    test('an unknown result (null) is remembered for 2 minutes', () async {
      source.answer = null;
      expect(await ask(), isNull);
      clock.advance(const Duration(minutes: 1, seconds: 59));
      expect(await ask(), isNull);
      expect(source.calls, hasLength(1));

      source.answer = 12;
      clock.advance(const Duration(seconds: 1));
      expect(await ask(), 12);
      expect(source.calls, hasLength(2));
    });
  });

  group('CachingEtaEstimator single flight', () {
    setUp(() => source.manual = true);

    test('identical in-flight requests share one source call', () async {
      final a = ask();
      final b = ask();
      final c = ask(destination: '  $etaDestination ');
      await etaSettle();
      expect(source.calls, hasLength(1));

      source.pending.single.complete(17);
      expect(await Future.wait([a, b, c]), [17, 17, 17]);
      expect(source.calls, hasLength(1));
    });

    test('requests for different keys each call the source', () async {
      final a = ask();
      final b = ask(mode: TravelMode.walking);
      await etaSettle();
      expect(source.calls, hasLength(2));
      for (final p in source.pending) {
        p.complete(5);
      }
      await Future.wait([a, b]);
    });

    test('a request after completion hits the cache, not a new call', () async {
      final first = ask();
      await etaSettle();
      source.pending.single.complete(9);
      await first;

      expect(await ask(), 9);
      expect(source.calls, hasLength(1));
    });

    test('a failed in-flight request is not shared with a later one', () async {
      final first = ask();
      await etaSettle();
      source.pending.single.completeError(StateError('boom'));
      expect(await first, isNull);

      final second = ask();
      await etaSettle();
      expect(source.calls, hasLength(2));
      source.pending.last.complete(8);
      expect(await second, 8);
    });
  });

  group('CachingEtaEstimator concurrency', () {
    setUp(() => source.manual = true);

    String dest(int i) => '49.3${i.toString().padLeft(3, '0')}, -123.0000';

    test(
      'at most 3 source calls run at once, the rest in FIFO order',
      () async {
        final results = <Future<int?>>[
          for (var i = 0; i < 6; i++) ask(destination: dest(i)),
        ];
        await etaSettle();
        expect(source.calls, hasLength(3));
        expect(source.maxRunning, 3);

        source.pending[0].complete(1);
        await etaSettle();
        expect(source.calls, hasLength(4));
        expect(source.calls[3].to.latitude, 49.3003);

        source.pending[1].complete(2);
        source.pending[2].complete(3);
        await etaSettle();
        expect(source.calls, hasLength(6));
        expect(source.calls[4].to.latitude, 49.3004);
        expect(source.calls[5].to.latitude, 49.3005);

        for (final p in source.pending.skip(3)) {
          p.complete(9);
        }
        expect(await Future.wait(results), [1, 2, 3, 9, 9, 9]);
        expect(source.maxRunning, 3);
      },
    );

    test('a failing call frees its slot for the next waiter', () async {
      final results = <Future<int?>>[
        for (var i = 0; i < 4; i++) ask(destination: dest(i)),
      ];
      await etaSettle();
      expect(source.calls, hasLength(3));

      source.pending[0].completeError(StateError('boom'));
      await etaSettle();
      expect(source.calls, hasLength(4));

      for (final p in source.pending.skip(1)) {
        p.complete(4);
      }
      expect(await Future.wait(results), [null, 4, 4, 4]);
    });

    test('maxConcurrent is configurable', () async {
      final e = CachingEtaEstimator(
        source: source,
        location: location,
        geocoder: geocoder,
        now: clock.call,
        maxConcurrent: 1,
      );
      final results = [
        for (var i = 0; i < 2; i++)
          e.estimateMinutes(
            origin: etaOrigin,
            destination: dest(i),
            mode: TravelMode.driving,
          ),
      ];
      await etaSettle();
      expect(source.calls, hasLength(1));
      source.pending[0].complete(1);
      await etaSettle();
      source.pending[1].complete(2);
      expect(await Future.wait(results), [1, 2]);
      expect(source.maxRunning, 1);
    });
  });

  group('CachingEtaEstimator sourceTimeout', () {
    const timeout = Duration(milliseconds: 100);
    late CachingEtaEstimator e;

    setUp(() {
      source.manual = true;
      e = CachingEtaEstimator(
        source: source,
        location: location,
        geocoder: geocoder,
        now: clock.call,
        sourceTimeout: timeout,
      );
    });

    Future<int?> askE(String destination) => e.estimateMinutes(
      origin: etaOrigin,
      destination: destination,
      mode: TravelMode.driving,
    );

    String dest(int i) => '49.3${i.toString().padLeft(3, '0')}, -123.0000';

    test('a source that never completes yields null after it', () async {
      expect(await askE(dest(0)), isNull);
      expect(source.calls, hasLength(1));
    });

    test('a timed-out call frees its permit for a queued call', () async {
      final results = [for (var i = 0; i < 4; i++) askE(dest(i))];
      await etaSettle();
      expect(source.calls, hasLength(3), reason: 'the 4th is queued');

      // The first three time out; the 4th then proceeds and is answered.
      while (source.calls.length < 4) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      source.pending[3].complete(7);
      expect(await Future.wait(results), [null, null, null, 7]);
    });

    test('the timeout null is cached for 2 minutes', () async {
      expect(await askE(dest(0)), isNull);
      clock.advance(const Duration(minutes: 1, seconds: 59));
      expect(await askE(dest(0)), isNull);
      expect(source.calls, hasLength(1));

      clock.advance(const Duration(seconds: 1));
      final again = askE(dest(0));
      await etaSettle();
      expect(source.calls, hasLength(2));
      source.pending.last.complete(5);
      expect(await again, 5);
    });

    test('the default timeout is 15 seconds', () {
      expect(estimator.sourceTimeout, const Duration(seconds: 15));
    });
  });

  group('CachingEtaEstimator size cap', () {
    test('keeps 256 results and evicts the oldest first', () async {
      final e = CachingEtaEstimator(
        source: source,
        location: location,
        geocoder: ConstantGeocoder(),
        now: clock.call,
      );
      Future<int?> askFor(int i) => e.estimateMinutes(
        origin: etaOrigin,
        destination: 'place $i',
        mode: TravelMode.driving,
      );

      for (var i = 0; i < 257; i++) {
        await askFor(i);
      }
      expect(source.calls, hasLength(257));

      // The newest and the second-oldest are still cached ...
      await askFor(256);
      await askFor(1);
      expect(source.calls, hasLength(257));

      // ... the oldest was evicted.
      await askFor(0);
      expect(source.calls, hasLength(258));
    });
  });
}
