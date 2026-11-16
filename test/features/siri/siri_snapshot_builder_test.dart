import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';

import '../../fixtures/places_fixtures.dart';

/// Encodes its inputs so tests can see which mode and app were used; null for
/// a blank address, like the real builder.
Uri? fakeUri({
  required String address,
  required TravelMode mode,
  MapsAppPreference? app,
}) {
  final trimmed = address.trim();
  if (trimmed.isEmpty) return null;
  return Uri.parse(
    'https://maps.test/?a=${Uri.encodeComponent(trimmed)}'
    '&m=${mode.name}&app=${app?.name}',
  );
}

HomeStop stop(
  String id, {
  String address = '1 Main St',
  TravelMode mode = TravelMode.driving,
}) => HomeStop(
  eventId: id,
  title: 'Stop $id',
  address: address,
  startsAt: DateTime.utc(2026, 11, 15, 9),
  endsAt: DateTime.utc(2026, 11, 15, 10),
  travelMode: mode,
);

AppSettings settings({
  MapsAppPreference app = MapsAppPreference.appleMaps,
  TravelMode mode = TravelMode.driving,
}) => AppSettings.initial(
  platform: TargetPlatform.iOS,
  use24HourTime: false,
).copyWith(mapsApp: app, defaultTravelMode: mode);

void main() {
  final now = DateTime.utc(2026, 11, 15, 8);

  group('buildSiriSnapshot', () {
    test('next stop is the first stop, using its own travel mode', () {
      final s = buildSiriSnapshot(
        stops: [
          stop('a', mode: TravelMode.walking),
          stop('b', address: '9 Other St'),
        ],
        places: const [],
        settings: settings(mode: TravelMode.transit),
        directionsUri: fakeUri,
        now: now,
      );

      expect(s.nextStop?.title, 'Stop a');
      expect(s.nextStop?.address, '1 Main St');
      expect(s.nextStop?.url, contains('m=walking'));
      expect(s.nextStop?.url, contains('app=appleMaps'));
    });

    test('empty stops give a null nextStop', () {
      final s = buildSiriSnapshot(
        stops: const [],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        now: now,
      );

      expect(s.nextStop, isNull);
    });

    test('a first stop with no URL gives a null nextStop, not the second', () {
      final s = buildSiriSnapshot(
        stops: [
          stop('a', address: '  '),
          stop('b'),
        ],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        now: now,
      );

      expect(s.nextStop, isNull);
    });

    test('places use the default travel mode and keep id, name and order', () {
      final s = buildSiriSnapshot(
        stops: const [],
        places: [
          fxSaved('p1', name: 'Home', address: ' 2 Oak Ave '),
          fxSaved('p2', name: 'Gym', address: '3 Elm St'),
        ],
        settings: settings(
          app: MapsAppPreference.googleMaps,
          mode: TravelMode.cycling,
        ),
        directionsUri: fakeUri,
        now: now,
      );

      expect(s.places.map((p) => p.id), ['p1', 'p2']);
      expect(s.places.map((p) => p.name), ['Home', 'Gym']);
      expect(s.places.first.address, '2 Oak Ave');
      for (final p in s.places) {
        expect(p.url, contains('m=cycling'));
        expect(p.url, contains('app=googleMaps'));
      }
    });

    test('places with no buildable URL are dropped', () {
      final s = buildSiriSnapshot(
        stops: const [],
        places: [
          fxSaved('p1', address: '2 Oak Ave'),
          fxSaved('blank', address: '   '),
          fxSaved('p3', address: '3 Elm St'),
        ],
        settings: settings(),
        directionsUri: fakeUri,
        now: now,
      );

      expect(s.places.map((p) => p.id), ['p1', 'p3']);
    });

    test('every entry has a non-empty url', () {
      final s = buildSiriSnapshot(
        stops: [stop('a')],
        places: [fxSaved('p1')],
        settings: settings(),
        directionsUri: fakeUri,
        now: now,
      );

      expect(s.nextStop!.url, isNotEmpty);
      expect(s.places.single.url, isNotEmpty);
    });

    test('mapsApp is the preference enum name', () {
      for (final app in MapsAppPreference.values) {
        final s = buildSiriSnapshot(
          stops: const [],
          places: const [],
          settings: settings(app: app),
          directionsUri: fakeUri,
          now: now,
        );
        expect(s.mapsApp, app.name);
      }
    });

    test('updatedAt is now converted to UTC', () {
      final local = DateTime(2026, 11, 15, 8, 30);

      final s = buildSiriSnapshot(
        stops: const [],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        now: local,
      );

      expect(s.updatedAt.isUtc, isTrue);
      expect(s.updatedAt, local.toUtc());
      expect(s.version, 1);
    });
  });
}
