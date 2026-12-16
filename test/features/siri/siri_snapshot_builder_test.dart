import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';

import '../../fixtures/places_fixtures.dart';
import '../../fixtures/siri_fixtures.dart';

AppSettings settings({
  MapsAppPreference app = MapsAppPreference.appleMaps,
  TravelMode mode = TravelMode.driving,
  bool use24HourTime = false,
  bool autoStart = false,
}) =>
    AppSettings.initial(
      platform: TargetPlatform.iOS,
      use24HourTime: use24HourTime,
    ).copyWith(
      mapsApp: app,
      defaultTravelMode: mode,
      autoStartNavigation: autoStart,
    );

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

    test('B12-R1b: a first stop with no URL is skipped, nextStop is the next '
        'stop with one', () {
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

      expect(s.nextStop?.title, 'Stop b');
      expect(s.nextStop, s.stops.first);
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
  group('buildSiriSnapshot CarPlay upcomingStops (M10)', () {
    test('keeps at most carPlayMaxStops (3) stops, in order', () {
      expect(carPlayMaxStops, 3);

      final s = buildSiriSnapshot(
        stops: [
          for (final id in ['a', 'b', 'c', 'd', 'e']) stop(id),
        ],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.upcomingStops.map((x) => x.title), [
        'Stop a',
        'Stop b',
        'Stop c',
      ]);
    });

    test('no stops give an empty list', () {
      final s = buildSiriSnapshot(
        stops: const [],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.upcomingStops, isEmpty);
    });

    test('timeLabel is HH:mm with the 24-hour setting', () {
      final s = buildSiriSnapshot(
        stops: [
          stopAt('a', DateTime(2026, 11, 15, 9, 5)),
          stopAt('b', DateTime(2026, 11, 15, 15, 30)),
        ],
        places: const [],
        settings: settings(use24HourTime: true),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.upcomingStops.map((x) => x.timeLabel), ['09:05', '15:30']);
    });

    test('timeLabel is h:mm a with the 12-hour setting', () {
      final s = buildSiriSnapshot(
        stops: [
          stopAt('a', DateTime(2026, 11, 15, 9, 5)),
          stopAt('b', DateTime(2026, 11, 15, 15, 30)),
        ],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.upcomingStops.map((x) => x.timeLabel), ['9:05 AM', '3:30 PM']);
    });

    test('timeLabel matches EventTimeFormat.time for the same instant', () {
      final at = DateTime(2026, 11, 15, 21, 45);
      for (final use24 in [true, false]) {
        final s = buildSiriSnapshot(
          stops: [stopAt('a', at.toUtc())],
          places: const [],
          settings: settings(use24HourTime: use24),
          directionsUri: fakeUri,
          carUrls: fakeCarUrls,
          now: now,
        );

        expect(
          s.upcomingStops.single.timeLabel,
          EventTimeFormat(use24HourTime: use24).time(at),
        );
      }
    });

    test('a stop with no car URL is dropped and the others stay in order', () {
      final s = buildSiriSnapshot(
        stops: [
          stop('a'),
          stop('blank', address: '   '),
          stop('c', address: '3 Elm St'),
        ],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.upcomingStops.map((x) => x.title), ['Stop a', 'Stop c']);
    });

    test('only the first three stops are considered before dropping', () {
      final s = buildSiriSnapshot(
        stops: [
          stop('a'),
          stop('blank', address: ''),
          stop('c'),
          stop('d'),
        ],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.upcomingStops.map((x) => x.title), ['Stop a', 'Stop c']);
    });

    test('carries the trimmed address and the car URLs', () {
      final s = buildSiriSnapshot(
        stops: [stop('a', address: ' 1 Main St ')],
        places: const [],
        settings: settings(app: MapsAppPreference.googleMaps),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      final x = s.upcomingStops.single;
      expect(x.address, '1 Main St');
      expect(x.carUrl, 'car://?a=1%20Main%20St&app=googleMaps');
      expect(x.carFallbackUrl, 'carfb://?a=1%20Main%20St');
    });

    test('a null fallback stays null', () {
      final s = buildSiriSnapshot(
        stops: [stop('a')],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.upcomingStops.single.carFallbackUrl, isNull);
    });

    test('uses the real CarMapsUrls (driving) by default', () {
      final s = buildSiriSnapshot(
        stops: [stop('a', mode: TravelMode.walking)],
        places: const [],
        carPlaces: [fxPrivateEntry('p1')],
        settings: settings(app: MapsAppPreference.googleMaps),
        directionsUri: fakeUri,
        now: now,
      );

      expect(
        s.upcomingStops.single.carUrl,
        startsWith('comgooglemaps://?daddr='),
      );
      expect(s.upcomingStops.single.carUrl, endsWith('directionsmode=driving'));
      expect(s.upcomingStops.single.carFallbackUrl, isNotNull);
      expect(s.carPlaces.single.carUrl, startsWith('comgooglemaps://'));
    });

    test('nextStop is the first stop even when it has no car URL', () {
      final s = buildSiriSnapshot(
        stops: [stop('a'), stop('b')],
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: (_, _, {autoStart = false}) => null,
        now: now,
      );

      expect(s.nextStop?.title, 'Stop a');
      expect(s.upcomingStops, isEmpty);
    });

    test(
      'nextStop is the first of the stops and upcomingStops starts there',
      () {
        final s = buildSiriSnapshot(
          stops: [stop('a'), stop('b'), stop('c')],
          places: const [],
          settings: settings(),
          directionsUri: fakeUri,
          carUrls: fakeCarUrls,
          now: now,
        );

        expect(s.nextStop?.title, s.upcomingStops.first.title);
      },
    );
  });

  group('buildSiriSnapshot CarPlay carPlaces (M10)', () {
    test('maps id, name, trimmed address and car URLs in the given order', () {
      final s = buildSiriSnapshot(
        stops: const [],
        places: const [],
        carPlaces: [
          fxPrivateEntry('p2', name: 'Gym', address: ' 3 Elm St '),
          fxSharedEntry('s1', name: 'Clinic', address: '4 Pine Rd'),
        ],
        settings: settings(app: MapsAppPreference.googleMaps),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.carPlaces.map((p) => p.id), ['p2', 's1']);
      expect(s.carPlaces.map((p) => p.name), ['Gym', 'Clinic']);
      expect(s.carPlaces.first.address, '3 Elm St');
      expect(s.carPlaces.first.carUrl, 'car://?a=3%20Elm%20St&app=googleMaps');
      expect(s.carPlaces.first.carFallbackUrl, 'carfb://?a=3%20Elm%20St');
    });

    test('a place with no car URL is dropped', () {
      final s = buildSiriSnapshot(
        stops: const [],
        places: const [],
        carPlaces: [
          fxPrivateEntry('p1'),
          fxPrivateEntry('blank', address: ' '),
          fxPrivateEntry('p3'),
        ],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.carPlaces.map((p) => p.id), ['p1', 'p3']);
    });

    test('is empty by default and independent of the Siri places', () {
      final s = buildSiriSnapshot(
        stops: const [],
        places: [fxSaved('p1')],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.carPlaces, isEmpty);
      expect(s.places.map((p) => p.id), ['p1']);
    });

    test('Siri places keep the default travel mode, car places drive', () {
      final s = buildSiriSnapshot(
        stops: const [],
        places: [fxSaved('p1')],
        carPlaces: [fxPrivateEntry('p1')],
        settings: settings(mode: TravelMode.walking),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      expect(s.places.single.url, contains('m=walking'));
      expect(s.carPlaces.single.carUrl, isNot(contains('walking')));
    });
  });

  group('selectCarPlaces (M10)', () {
    test('orders pinned, then mine, then shared by group', () {
      final result = selectCarPlaces([
        fxSharedEntry('s-b', name: 'Beta', groupId: 'g2', groupName: 'Zeta'),
        fxPrivateEntry('m-b', name: 'bravo'),
        fxSharedEntry('s-a', name: 'Alpha', groupId: 'g1', groupName: 'Family'),
        fxPrivateEntry('p-z', name: 'Zulu', isPinned: true),
        fxPrivateEntry('m-a', name: 'Alpha'),
        fxPrivateEntry('p-a', name: 'Alpha', isPinned: true),
      ]);

      expect(fxIds(result), ['p-a', 'p-z', 'm-a', 'm-b', 's-a', 's-b']);
    });

    test('V-PL-4: pinned places, private and shared, come first by pinOrder, then the unpinned private ones, then each group\'s unpinned', () {
      final result = selectCarPlaces([
        fxPrivateEntry('m-a', name: 'Alpha'),
        fxSharedEntry('s-a', name: 'Aardvark', groupId: 'g1'),
        fxSharedEntry(
          's-p',
          name: 'Shared pin',
          groupId: 'g2',
          groupName: 'Zeta',
          pinOrder: 1,
        ),
        fxPrivateEntry('p-z', name: 'Zulu', pinOrder: 3),
        fxPrivateEntry('p-a', name: 'Alpha', pinOrder: 2),
        fxSharedEntry('s-q', name: 'Another pin', groupId: 'g1', pinOrder: 4),
        fxPrivateEntry('m-b', name: 'bravo'),
      ]);

      expect(fxIds(result), ['s-p', 'p-a', 'p-z', 's-q', 'm-a', 'm-b', 's-a']);
    });

    test('V-PL-4: a pinned place is listed once, in the pinned block only', () {
      final result = selectCarPlaces([
        fxPrivateEntry('p1', name: 'Home', pinOrder: 1),
        fxSharedEntry('s1', name: 'Clinic', pinOrder: 2),
      ]);

      expect(fxIds(result), ['p1', 's1']);
    });

    test(
      'V-PL-4: pinned places with the same pinOrder fall back to the id',
      () {
        final result = selectCarPlaces([
          fxPrivateEntry('b', name: 'First', pinOrder: 1),
          fxPrivateEntry('a', name: 'Second', pinOrder: 1),
        ]);

        expect(fxIds(result), ['a', 'b']);
      },
    );

    test('V-PL-4: a pinned place with a blank address is dropped', () {
      final result = selectCarPlaces([
        fxPrivateEntry('p1', name: 'Home', pinOrder: 1, address: ' '),
        fxSharedEntry('s1', name: 'Clinic', pinOrder: 2),
      ]);

      expect(fxIds(result), ['s1']);
    });

    test('drops entries with a blank address', () {
      final result = selectCarPlaces([
        fxPrivateEntry('p1', name: 'a'),
        fxPrivateEntry('blank', name: 'b', address: '  '),
        fxSharedEntry('s-blank', address: ''),
        fxSharedEntry('s1'),
      ]);

      expect(fxIds(result), ['p1', 's1']);
    });

    test('is not capped (all places, unlike Assisted Care)', () {
      final result = selectCarPlaces([
        for (var i = 0; i < 9; i++) fxPrivateEntry('p$i', name: 'n$i'),
      ]);

      expect(result, hasLength(9));
    });

    test('an empty list gives an empty list', () {
      expect(selectCarPlaces(const <PlaceEntry>[]), isEmpty);
    });
  });

  group('auto-start (B11)', () {
    late List<bool> seenAutoStart;
    setUp(() => seenAutoStart = []);

    /// Records the auto-start flag of every URL the builder asks for.
    Uri? recording({
      required String address,
      required TravelMode mode,
      MapsAppPreference? app,
      bool autoStart = false,
      String? googlePlaceId,
    }) {
      seenAutoStart.add(autoStart);
      return fakeUri(
        address: address,
        mode: mode,
        app: app,
        autoStart: autoStart,
      );
    }

    test('S-R50 (B11-R5): buildSiriSnapshot passes the setting as autoStart to the '
        'next stop and to each place (true)', () {
      final s = buildSiriSnapshot(
        stops: [stop('a')],
        places: [fxSaved('p1')],
        settings: settings(autoStart: true),
        directionsUri: recording,
        now: now,
      );

      expect(seenAutoStart, [true, true]);
      expect(s.nextStop!.url, contains('as=1'));
      expect(s.places.single.url, contains('as=1'));
    });

    test('S-R50 (B11-R5): buildSiriSnapshot passes the setting as autoStart to the '
        'next stop and to each place (false)', () {
      final s = buildSiriSnapshot(
        stops: [stop('a')],
        places: [fxSaved('p1')],
        settings: settings(),
        directionsUri: recording,
        now: now,
      );

      expect(seenAutoStart, [false, false]);
      expect(s.nextStop!.url, isNot(contains('as=1')));
      expect(s.places.single.url, isNot(contains('as=1')));
    });

    test('S-R50 (B11-R10): buildSiriSnapshot passes the setting as autoStart to the '
        'CarPlay stops and car places (on and off)', () {
      SiriSnapshot build({required bool autoStart}) => buildSiriSnapshot(
        stops: [stop('a'), stop('b')],
        places: const [],
        carPlaces: [fxPrivateEntry('p1', name: 'Home')],
        settings: settings(autoStart: autoStart),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );

      final on = build(autoStart: true);
      final off = build(autoStart: false);

      expect(on.upcomingStops, hasLength(2));
      expect(on.carPlaces, hasLength(1));
      expect(
        on.upcomingStops.map((x) => x.carUrl),
        everyElement(endsWith('&as=1')),
      );
      expect(
        on.carPlaces.map((x) => x.carUrl),
        everyElement(endsWith('&as=1')),
      );
      expect(
        off.upcomingStops.map((x) => x.carUrl),
        everyElement(isNot(contains('as=1'))),
      );
      expect(
        off.carPlaces.map((x) => x.carUrl),
        everyElement(isNot(contains('as=1'))),
      );
    });
  });

  group('buildSiriStops (B12)', () {
    // Five timed stops (local times); the first has no address, so no URL.
    final timed = [
      stopAt('1', DateTime(2026, 11, 18, 9), address: ''),
      stopAt('2', DateTime(2026, 11, 18, 10)),
      stopAt('3', DateTime(2026, 11, 18, 11)),
      stopAt('4', DateTime(2026, 11, 18, 12)),
      stopAt('5', DateTime(2026, 11, 18, 13)),
    ];

    test('B12-R1b: stops are the first 3 with a url, nextStop is stops.first, '
        'times are UTC, and an announcement passes through the key', () {
      final built = buildSiriStops(
        stops: timed,
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        announcements: const {},
      );

      // The url-less first stop is skipped, not counted: ids 2, 3, 4.
      expect(built.stops.map((x) => x.title), ['Stop 2', 'Stop 3', 'Stop 4']);
      expect(built.nextStop, built.stops.first);
      expect(built.nextStop?.title, 'Stop 2');
      // CarPlay keeps its own rule: the first 3 considered, then url-less
      // dropped, so stop 1 is considered and dropped.
      expect(built.upcomingStops.map((x) => x.title), ['Stop 2', 'Stop 3']);

      final start = built.stops.first.startsAt;
      expect(start, isNotNull);
      expect(start!.isUtc, isTrue);
      expect(start, timed[1].startsAt.toUtc());
      expect(built.stops.first.endsAt, timed[1].endsAt.toUtc());
      final upcomingStart = built.upcomingStops.first.startsAt;
      expect(upcomingStart, isNotNull);
      expect(upcomingStart, timed[1].startsAt.toUtc());
      expect(upcomingStart!.isUtc, isTrue);
      expect(built.upcomingStops.first.endsAt, timed[1].endsAt.toUtc());

      // The announcement sentence passes through the stop key, when on.
      final spoken = buildSiriStops(
        stops: [timed[1]],
        settings: settings().copyWith(announceDestination: true),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        announcements: {SiriAnnouncementKeys.stop('2'): 'Heading to Stop 2.'},
      );
      expect(spoken.stops.single.announcement, 'Heading to Stop 2.');
      expect(spoken.upcomingStops.single.announcement, 'Heading to Stop 2.');

      // Empty input: no nextStop, both lists empty.
      final none = buildSiriStops(
        stops: const [],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        announcements: const {},
      );
      expect(none.nextStop, isNull);
      expect(none.stops, isEmpty);
      expect(none.upcomingStops, isEmpty);

      // buildSiriSnapshot publishes exactly what buildSiriStops returns.
      final s = buildSiriSnapshot(
        stops: timed,
        places: const [],
        settings: settings(),
        directionsUri: fakeUri,
        carUrls: fakeCarUrls,
        now: now,
      );
      expect(s.stops, built.stops);
      expect(s.nextStop, built.nextStop);
    });
  });
}
