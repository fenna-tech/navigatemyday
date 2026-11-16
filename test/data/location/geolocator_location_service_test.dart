import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:navigatemyday/data/location/geolocator_location_service.dart';

import '../../fixtures/eta_fixtures.dart';
import '../../fixtures/location_fixtures.dart';

void main() {
  late FakeGeolocator geo;
  late EtaTestClock clock;

  GeolocatorLocationService build({
    Duration cacheDuration = const Duration(minutes: 2),
  }) => GeolocatorLocationService(
    api: geo.api,
    now: clock.call,
    cacheDuration: cacheDuration,
  );

  setUp(() {
    geo = FakeGeolocator();
    clock = EtaTestClock();
  });

  group('GeolocatorLocationService permission and service gating', () {
    for (final permission in [
      LocationPermission.denied,
      LocationPermission.deniedForever,
      LocationPermission.unableToDetermine,
    ]) {
      test(
        '${permission.name} gives null and never prompts or reads',
        () async {
          geo.permission = permission;
          expect(await build().currentPosition(), isNull);
          expect(geo.requestCalls, 0);
          expect(geo.positionCalls, 0);
          expect(geo.lastKnownCalls, 0);
        },
      );
    }

    for (final permission in [
      LocationPermission.whileInUse,
      LocationPermission.always,
    ]) {
      test('${permission.name} gives the position', () async {
        geo.permission = permission;
        final fix = await build().currentPosition();
        expect(fix?.latitude, 49.26);
        expect(fix?.longitude, -123.11);
        expect(geo.requestCalls, 0);
      });
    }

    test('location services off gives null without reading a fix', () async {
      geo.serviceEnabled = false;
      expect(await build().currentPosition(), isNull);
      expect(geo.positionCalls, 0);
      expect(geo.lastKnownCalls, 0);
    });

    test('asks for a medium-accuracy fix within 10 seconds', () async {
      await build().currentPosition();
      final settings = geo.settingsSeen.single;
      expect(settings.accuracy, LocationAccuracy.medium);
      expect(settings.timeLimit, const Duration(seconds: 10));
    });

    test('the timestamp is UTC', () async {
      geo.fix = fakePosition(
        timestamp: DateTime(2026, 11, 16, 9, 30), // local
      );
      final fix = await build().currentPosition();
      expect(fix!.timestamp.isUtc, isTrue);
      expect(fix.timestamp, DateTime(2026, 11, 16, 9, 30).toUtc());
    });
  });

  group('GeolocatorLocationService fallback and failures', () {
    test('a failed fix falls back to the last known position', () async {
      geo.fixError = TimeoutException('no fix in 10 s');
      geo.lastKnown = fakePosition(latitude: 48.5, longitude: -122.5);
      final fix = await build().currentPosition();
      expect(fix?.latitude, 48.5);
      expect(fix?.longitude, -122.5);
      expect(geo.lastKnownCalls, 1);
    });

    test('a failed fix with no last known position gives null', () async {
      geo.fixError = TimeoutException('no fix');
      geo.lastKnown = null;
      expect(await build().currentPosition(), isNull);
    });

    test('a failing last-known lookup gives null', () async {
      geo.fixError = TimeoutException('no fix');
      geo.lastKnownError = StateError('boom');
      expect(await build().currentPosition(), isNull);
    });

    test('a throwing permission check gives null', () async {
      geo.permissionError = StateError('boom');
      expect(await build().currentPosition(), isNull);
    });

    test('a throwing service check gives null', () async {
      geo.serviceError = StateError('boom');
      expect(await build().currentPosition(), isNull);
    });

    test('a failure is not cached: the next call looks again', () async {
      geo.fixError = TimeoutException('no fix');
      geo.lastKnown = null;
      final service = build();
      expect(await service.currentPosition(), isNull);
      geo.fixError = null;
      expect((await service.currentPosition())?.latitude, 49.26);
      expect(geo.positionCalls, 2);
    });

    test(
      'a denied permission is not cached: granting it works at once',
      () async {
        geo.permission = LocationPermission.denied;
        final service = build();
        expect(await service.currentPosition(), isNull);
        geo.permission = LocationPermission.whileInUse;
        expect(await service.currentPosition(), isNotNull);
      },
    );
  });

  group('GeolocatorLocationService caching and single flight', () {
    test('a fix is reused for 2 minutes, then refreshed', () async {
      final service = build();
      await service.currentPosition();
      clock.advance(const Duration(minutes: 1, seconds: 59));
      geo.fix = fakePosition(latitude: 10);
      expect((await service.currentPosition())?.latitude, 49.26);
      expect(geo.positionCalls, 1);

      clock.advance(const Duration(seconds: 1));
      expect((await service.currentPosition())?.latitude, 10);
      expect(geo.positionCalls, 2);
    });

    test('a cached fix is served without checking permission again', () async {
      final service = build();
      await service.currentPosition();
      geo.permission = LocationPermission.denied;
      expect(await service.currentPosition(), isNotNull);
      expect(geo.permissionCalls, 1);
    });

    test('concurrent calls share one lookup', () async {
      geo.manualFix = Completer<Position>();
      final service = build();
      final a = service.currentPosition();
      final b = service.currentPosition();
      final c = service.currentPosition();
      await etaSettle();
      expect(geo.positionCalls, 1);

      geo.manualFix!.complete(fakePosition(latitude: 33));
      final results = await Future.wait([a, b, c]);
      expect(results.map((p) => p?.latitude), [33, 33, 33]);
      expect(geo.permissionCalls, 1);
    });

    test(
      'a call after the shared lookup finished is served from cache',
      () async {
        final service = build();
        await Future.wait([
          service.currentPosition(),
          service.currentPosition(),
        ]);
        await service.currentPosition();
        expect(geo.positionCalls, 1);
      },
    );
  });
}
