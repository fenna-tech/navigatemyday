// CarPlay additions to the snapshot sync (M10): the Assisted Care source
// switch, coalesced publishes and the retry rules.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/fakes/fake_siri_snapshot_publisher.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/maps/car_maps_urls.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_places_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_stops_provider.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_builder.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_sync.dart';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod/legacy.dart';

import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../fixtures/siri_fixtures.dart';
import '../../support/override_utils.dart';

final _homeSource = StateProvider<HomeStopsState>(
  (ref) => const HomeStopsState(hasCalendarAccess: true),
);
final _sharedSource = StateProvider<List<PlaceEntry>>((ref) => const []);
final _assistedStops = StateProvider<List<HomeStop>>((ref) => const []);
final _assistedPlaces = StateProvider<AssistedCarePlaces>(
  (ref) => const AssistedCarePlaces(),
);

class _GatedPublisher extends FakeSiriSnapshotPublisher {
  final List<Completer<void>> gates = [];

  @override
  Future<Result<void, AppFailure>> publish(SiriSnapshot snapshot) async {
    published.add(snapshot);
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    return const Ok(null);
  }
}

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

HomeStopsState homeStops(List<HomeStop> stops) =>
    HomeStopsState(hasCalendarAccess: true, stops: stops);

/// Ids of the Siri places and CarPlay places must agree when both are built
/// from the same private places (no half-updated snapshot).
void expectConsistent(SiriSnapshot s) {
  expect(
    s.carPlaces.map((p) => p.id).toSet(),
    s.places.map((p) => p.id).toSet(),
    reason: 'places and carPlaces come from one source state',
  );
}

void main() {
  late StreamController<List<SavedPlace>> places;
  late ProviderContainer container;
  late SiriSnapshotSync sync;

  /// [realAssisted] leaves the real Assisted Care providers in place (no
  /// assisted group); otherwise they are driven by `_assistedStops` and
  /// `_assistedPlaces`.
  void startSync(
    FakeSiriSnapshotPublisher publisher, {
    bool assisted = false,
    bool use24HourTime = false,
    MapsAppPreference? mapsApp,
    bool realAssisted = false,
    bool realCarUrls = false,
  }) {
    var settings = AppSettings.initial(
      platform: TargetPlatform.iOS,
      use24HourTime: use24HourTime,
    ).copyWith(assistedCareEnabled: assisted);
    if (mapsApp != null) settings = settings.copyWith(mapsApp: mapsApp);
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxSettingsOverrides(settings: settings),
        siriSnapshotPublisherProvider.overrideWithValue(publisher),
        directionsUriBuilderProvider.overrideWithValue(fakeUri),
        if (!realCarUrls) carMapsUrlsProvider.overrideWithValue(fakeCarUrls),
        if (realCarUrls)
          carMapsUrlsProvider.overrideWithValue(
            CarMapsUrls(osVersion: 'Version 18.4 (Build 1)').build,
          ),
        homeStopsProvider.overrideWith((ref) => ref.watch(_homeSource)),
        savedPlacesProvider.overrideWith((ref) => places.stream),
        assistedCareGroupProvider.overrideWith((ref) => null),
        placeEntriesProvider.overrideWith(
          (ref) => ref
              .watch(savedPlacesProvider)
              .whenData(
                (p) => [
                  for (final x in p) PlaceEntry.private(x),
                  ...ref.watch(_sharedSource),
                ],
              ),
        ),
        if (!realAssisted) ...[
          assistedCareStopsProvider.overrideWith(
            (ref) => ref.watch(_assistedStops),
          ),
          assistedCarePlacesProvider.overrideWith(
            (ref) => ref.watch(_assistedPlaces),
          ),
        ],
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    sync = SiriSnapshotSync(
      container,
      clock: () => DateTime.utc(2026, 11, 15, 8),
    )..start();
    addTearDown(sync.dispose);
  }

  setUp(() {
    places = StreamController<List<SavedPlace>>.broadcast();
    addTearDown(places.close);
  });

  group('Assisted Care off', () {
    test('CarPlay and Siri follow Home stops and all places', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake);
      container.read(_homeSource.notifier).state = homeStops([
        stop('h1', address: '1 Home St'),
        stop('h2', address: '2 Home St'),
      ]);
      // Assisted sources hold other data that must be ignored.
      container.read(_assistedStops.notifier).state = [
        stop('a1', address: '9 Care St'),
      ];
      container.read(_assistedPlaces.notifier).state = AssistedCarePlaces(
        entries: [fxPrivateEntry('ac', name: 'Care place')],
      );
      places.add([
        fxSaved('m1', name: 'Mine', address: '3 Mine St'),
        fxSaved('pin', name: 'Pinned', address: '4 Pin St', isPinned: true),
      ]);
      container.read(_sharedSource.notifier).state = [
        fxSharedEntry('s1', name: 'Shared', address: '5 Shared St'),
      ];
      await settle();

      final s = fake.last!;
      expect(s.nextStop?.title, 'Stop h1');
      expect(s.upcomingStops.map((x) => x.title), ['Stop h1', 'Stop h2']);
      expect(s.carPlaces.map((p) => p.id), ['pin', 'm1', 's1']);
      expect(s.places.map((p) => p.id), ['m1', 'pin']);
    });

    test('carPlaces equal selectCarPlaces of the place entries', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake);
      final saved = [
        fxSaved('b', name: 'bravo', address: '2 B St'),
        fxSaved('blank', name: 'Blank', address: ' '),
        fxSaved('a', name: 'Alpha', address: '1 A St', isPinned: true),
      ];
      places.add(saved);
      container.read(_sharedSource.notifier).state = [fxSharedEntry('s1')];
      await settle();

      final expected = selectCarPlaces([
        for (final p in saved) PlaceEntry.private(p),
        fxSharedEntry('s1'),
      ]);
      expect(fake.last!.carPlaces.map((p) => p.id), fxIds(expected));
      expect(fake.last!.carPlaces.map((p) => p.id), ['a', 'b', 's1']);
    });

    test('upcomingStops are capped at three, nextStop is the first', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake);
      places.add(const []);
      container.read(_homeSource.notifier).state = homeStops([
        for (final id in ['a', 'b', 'c', 'd', 'e']) stop(id),
      ]);
      await settle();

      expect(fake.last!.upcomingStops, hasLength(carPlayMaxStops));
      expect(fake.last!.nextStop?.title, 'Stop a');
    });
  });

  group('Assisted Care on', () {
    test('CarPlay and Siri nextStop follow the Assisted Care source', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake, assisted: true);
      container.read(_homeSource.notifier).state = homeStops([
        stop('h1', address: '1 Home St'),
      ]);
      container.read(_assistedStops.notifier).state = [
        stop('a1', address: '9 Care St'),
        stop('a2', address: '8 Care St'),
      ];
      container.read(_assistedPlaces.notifier).state = AssistedCarePlaces(
        entries: [
          fxPrivateEntry('ac1', name: 'Care 1', address: '7 Care Ave'),
          fxSharedEntry('ac2', name: 'Care 2', address: '6 Care Ave'),
        ],
      );
      places.add([fxSaved('m1', address: '3 Mine St')]);
      await settle();

      final s = fake.last!;
      expect(s.nextStop?.title, 'Stop a1');
      expect(s.nextStop?.address, '9 Care St');
      expect(s.upcomingStops.map((x) => x.title), ['Stop a1', 'Stop a2']);
      expect(s.carPlaces.map((p) => p.id), ['ac1', 'ac2']);
    });

    test('Siri places stay all saved places, unchanged by the mode', () async {
      final off = FakeSiriSnapshotPublisher();
      startSync(off);
      places.add([fxSaved('p1'), fxSaved('p2', address: '2 Two St')]);
      await settle();
      final offPlaces = off.last!.places;

      final on = FakeSiriSnapshotPublisher();
      startSync(on, assisted: true);
      container.read(_assistedPlaces.notifier).state = AssistedCarePlaces(
        entries: [fxPrivateEntry('only-one')],
      );
      places.add([fxSaved('p1'), fxSaved('p2', address: '2 Two St')]);
      await settle();

      expect(on.last!.places, offPlaces);
      expect(on.last!.places.map((p) => p.id), ['p1', 'p2']);
      expect(on.last!.carPlaces.map((p) => p.id), ['only-one']);
    });

    test('an empty Assisted Care source gives empty CarPlay lists', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake, assisted: true);
      container.read(_homeSource.notifier).state = homeStops([stop('h1')]);
      places.add([fxSaved('p1')]);
      await settle();

      expect(fake.last!.nextStop, isNull);
      expect(fake.last!.upcomingStops, isEmpty);
      expect(fake.last!.carPlaces, isEmpty);
      expect(fake.last!.places.map((p) => p.id), ['p1']);
    });

    test('real providers: no group means Home stops and the quick places '
        '(pinned, else mine, at most four)', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake, assisted: true, realAssisted: true);
      container.read(_homeSource.notifier).state = homeStops([
        stop('h1'),
        stop('h2', address: '2 Home St'),
      ]);
      places.add([
        for (var i = 0; i < 5; i++)
          fxSaved('m$i', name: 'n$i', address: '$i Mine St'),
        fxSaved('pin', name: 'Pin', address: '9 Pin St', isPinned: true),
      ]);
      await settle();

      expect(fake.last!.upcomingStops.map((x) => x.title), [
        'Stop h1',
        'Stop h2',
      ]);
      expect(fake.last!.carPlaces.map((p) => p.id), ['pin']);
      expect(fake.last!.places, hasLength(6));
    });

    test(
      'real providers: without pinned places the first four are used',
      () async {
        final fake = FakeSiriSnapshotPublisher();
        startSync(fake, assisted: true, realAssisted: true);
        places.add([
          for (var i = 0; i < 6; i++)
            fxSaved('m$i', name: 'n$i', address: '$i Mine St'),
        ]);
        await settle();

        expect(fake.last!.carPlaces.map((p) => p.id), ['m0', 'm1', 'm2', 'm3']);
      },
    );
  });

  group('toggling assistedCareEnabled', () {
    test('republishes with the other source, then switches back', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake);
      container.read(_homeSource.notifier).state = homeStops([
        stop('h1', address: '1 Home St'),
      ]);
      container.read(_assistedStops.notifier).state = [
        stop('a1', address: '9 Care St'),
      ];
      container.read(_assistedPlaces.notifier).state = AssistedCarePlaces(
        entries: [fxPrivateEntry('ac1')],
      );
      places.add([fxSaved('m1', address: '3 Mine St')]);
      await settle();
      expect(fake.published, hasLength(1));
      expect(fake.last!.nextStop?.title, 'Stop h1');
      expect(fake.last!.carPlaces.map((p) => p.id), ['m1']);

      container
          .read(settingsNotifierProvider.notifier)
          .setAssistedCareEnabled(true);
      await settle();

      expect(fake.published, hasLength(2));
      expect(fake.last!.nextStop?.title, 'Stop a1');
      expect(fake.last!.upcomingStops.map((x) => x.title), ['Stop a1']);
      expect(fake.last!.carPlaces.map((p) => p.id), ['ac1']);

      container
          .read(settingsNotifierProvider.notifier)
          .setAssistedCareEnabled(false);
      await settle();

      expect(fake.published, hasLength(3));
      expect(fake.last!.nextStop?.title, 'Stop h1');
      expect(fake.last!.carPlaces.map((p) => p.id), ['m1']);
    });

    test(
      'with identical sources in both modes it does not republish',
      () async {
        final fake = FakeSiriSnapshotPublisher();
        startSync(fake, realAssisted: true);
        container.read(_homeSource.notifier).state = homeStops([stop('h1')]);
        places.add([fxSaved('m1')]);
        await settle();
        expect(fake.published, hasLength(1));

        container
            .read(settingsNotifierProvider.notifier)
            .setAssistedCareEnabled(true);
        await settle();

        expect(fake.published, hasLength(1));
      },
    );
  });

  group('CarPlay URLs', () {
    test(
      'use the maps app and carry a fallback only for Google Maps',
      () async {
        final apple = FakeSiriSnapshotPublisher();
        startSync(apple);
        container.read(_homeSource.notifier).state = homeStops([stop('a')]);
        places.add([fxSaved('p1')]);
        await settle();
        expect(
          apple.last!.upcomingStops.single.carUrl,
          contains('app=appleMaps'),
        );
        expect(apple.last!.upcomingStops.single.carFallbackUrl, isNull);

        final google = FakeSiriSnapshotPublisher();
        startSync(google, mapsApp: MapsAppPreference.googleMaps);
        container.read(_homeSource.notifier).state = homeStops([stop('a')]);
        places.add([fxSaved('p1')]);
        await settle();
        expect(
          google.last!.upcomingStops.single.carUrl,
          contains('app=googleMaps'),
        );
        expect(google.last!.upcomingStops.single.carFallbackUrl, isNotNull);
        expect(google.last!.carPlaces.single.carFallbackUrl, isNotNull);
      },
    );

    test(
      'real CarMapsUrls gives driving URLs even with a walking stop',
      () async {
        final fake = FakeSiriSnapshotPublisher();
        startSync(
          fake,
          mapsApp: MapsAppPreference.googleMaps,
          realCarUrls: true,
        );
        container.read(_homeSource.notifier).state = homeStops([
          stop('a', mode: TravelMode.walking),
        ]);
        places.add([fxSaved('p1')]);
        await settle();

        final car = fake.last!.upcomingStops.single;
        expect(car.carUrl, startsWith('comgooglemaps://?daddr='));
        expect(car.carUrl, endsWith('&directionsmode=driving'));
        expect(car.carFallbackUrl, contains('mode=driving'));
        expect(fake.last!.nextStop?.url, contains('m=walking'));
      },
    );

    test('timeLabel follows the 24-hour setting', () async {
      final h24 = FakeSiriSnapshotPublisher();
      startSync(h24, use24HourTime: true);
      container.read(_homeSource.notifier).state = homeStops([
        stopAt('a', DateTime(2026, 11, 15, 15, 30)),
      ]);
      places.add(const []);
      await settle();
      expect(h24.last!.upcomingStops.single.timeLabel, '15:30');

      final h12 = FakeSiriSnapshotPublisher();
      startSync(h12);
      container.read(_homeSource.notifier).state = homeStops([
        stopAt('a', DateTime(2026, 11, 15, 15, 30)),
      ]);
      places.add(const []);
      await settle();
      expect(h12.last!.upcomingStops.single.timeLabel, '3:30 PM');
    });

    test('changing the 24-hour setting republishes the labels', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake);
      container.read(_homeSource.notifier).state = homeStops([
        stopAt('a', DateTime(2026, 11, 15, 15, 30)),
      ]);
      places.add(const []);
      await settle();
      final before = fake.published.length;

      container.read(settingsNotifierProvider.notifier).setUse24HourTime(true);
      await settle();

      expect(fake.published, hasLength(before + 1));
      expect(fake.last!.upcomingStops.single.timeLabel, '15:30');
    });
  });

  group('coalesced publishes', () {
    test(
      'one saved-places change publishes exactly once, consistent',
      () async {
        final fake = FakeSiriSnapshotPublisher();
        startSync(fake);
        places.add([fxSaved('p1')]);
        await settle();
        expect(fake.published, hasLength(1));

        places.add([fxSaved('p1'), fxSaved('p2', address: '2 Two St')]);
        await settle();

        expect(fake.published, hasLength(2));
        expect(fake.last!.places.map((p) => p.id), ['p1', 'p2']);
        expect(fake.last!.carPlaces.map((p) => p.id), ['p1', 'p2']);
        fake.published.forEach(expectConsistent);
      },
    );

    test(
      'with Assisted Care on and real providers, still exactly once',
      () async {
        final fake = FakeSiriSnapshotPublisher();
        startSync(fake, assisted: true, realAssisted: true);
        places.add([fxSaved('p1')]);
        await settle();
        expect(fake.published, hasLength(1));

        places.add([fxSaved('p1'), fxSaved('p2', address: '2 Two St')]);
        await settle();

        expect(fake.published, hasLength(2));
        expect(fake.last!.places.map((p) => p.id), ['p1', 'p2']);
        expect(fake.last!.carPlaces.map((p) => p.id), ['p1', 'p2']);
        fake.published.forEach(expectConsistent);
      },
    );

    test('no publish ever mixes new places with old carPlaces', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake);
      places.add([fxSaved('p1')]);
      await settle();

      places.add([fxSaved('p1'), fxSaved('p2', address: '2 Two St')]);
      places.add([fxSaved('p3', address: '3 Three St')]);
      places.add([fxSaved('p3', address: '3 Three St'), fxSaved('p4')]);
      await settle();

      fake.published.forEach(expectConsistent);
      expect(fake.last!.places.map((p) => p.id), ['p3', 'p4']);
      expect(fake.last!.carPlaces.map((p) => p.id), ['p3', 'p4']);
    });

    test('a burst of source changes in one turn publishes once', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake);
      places.add([fxSaved('p1')]);
      await settle();
      expect(fake.published, hasLength(1));

      container.read(_homeSource.notifier).state = homeStops([stop('a')]);
      places.add([fxSaved('p1'), fxSaved('p2')]);
      container
          .read(settingsNotifierProvider.notifier)
          .setMapsApp(MapsAppPreference.googleMaps);
      await settle();

      expect(fake.published, hasLength(2));
      expect(fake.last!.nextStop?.title, 'Stop a');
      expect(fake.last!.places.map((p) => p.id), ['p1', 'p2']);
      expect(fake.last!.carPlaces.map((p) => p.id), ['p1', 'p2']);
      expect(fake.last!.mapsApp, 'googleMaps');
    });

    test(
      'a shared-places change alone publishes once, Siri places fixed',
      () async {
        final fake = FakeSiriSnapshotPublisher();
        startSync(fake);
        places.add([fxSaved('p1')]);
        await settle();
        expect(fake.published, hasLength(1));

        container.read(_sharedSource.notifier).state = [fxSharedEntry('s1')];
        await settle();

        expect(fake.published, hasLength(2));
        expect(fake.last!.carPlaces.map((p) => p.id), ['p1', 's1']);
        expect(fake.last!.places.map((p) => p.id), ['p1']);
      },
    );

    test('does not publish before the saved places load', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake, assisted: true);
      container.read(_assistedStops.notifier).state = [stop('a1')];
      await settle();

      expect(fake.published, isEmpty);
    });
  });

  group('failed publishes', () {
    FakeSiriSnapshotPublisher failing() => FakeSiriSnapshotPublisher(
      failure: const AppFailure.unknown(debugMessage: 'x'),
    );

    test('are not retried by derived-source echoes', () async {
      final fake = failing();
      startSync(fake, assisted: true);
      places.add([fxSaved('p1')]);
      await settle();
      expect(fake.published, hasLength(1));

      // Derived providers update with equal content: no new attempt.
      container.read(_assistedStops.notifier).state = <HomeStop>[];
      container.read(_assistedPlaces.notifier).state = AssistedCarePlaces(
        entries: <PlaceEntry>[],
      );
      container.read(_sharedSource.notifier).state = <PlaceEntry>[];
      await settle();

      expect(fake.published, hasLength(1));
    });

    test('one primary change causes one attempt, not a retry storm', () async {
      final fake = failing();
      startSync(fake);
      places.add([fxSaved('p1')]);
      await settle();
      places.add([fxSaved('p1'), fxSaved('p2')]);
      await settle();

      // Two distinct snapshots, one attempt each.
      expect(fake.published, hasLength(2));
    });

    test(
      'are retried on a primary-source change with the same content',
      () async {
        final fake = failing();
        startSync(fake);
        places.add([fxSaved('p1')]);
        await settle();
        expect(fake.published, hasLength(1));

        fake.failure = null;
        places.add([fxSaved('p1')]); // primary change, equal content
        await settle();

        expect(fake.published, hasLength(2));

        places.add([fxSaved('p1')]); // published now: deduped
        await settle();
        expect(fake.published, hasLength(2));
      },
    );

    test(
      'are retried when the Home state changes but the snapshot stays equal',
      () async {
        final fake = failing();
        startSync(fake);
        places.add(const []);
        await settle();
        expect(fake.published, hasLength(1));

        fake.failure = null;
        container.read(_homeSource.notifier).state = const HomeStopsState(
          hasCalendarAccess: false,
        );
        await settle();
        expect(fake.published, hasLength(2));
      },
    );

    test(
      'are retried when a settings change leaves the snapshot equal',
      () async {
        final fake = failing();
        startSync(fake);
        places.add([fxSaved('p1')]);
        await settle();
        expect(fake.published, hasLength(1));

        fake.failure = null;
        container
            .read(settingsNotifierProvider.notifier)
            .setLeaveByReminders(false);
        await settle();

        expect(fake.published, hasLength(2));
      },
    );
  });

  group('dispose', () {
    test('right after a source change publishes nothing', () async {
      final fake = FakeSiriSnapshotPublisher();
      startSync(fake);
      places.add([fxSaved('p1')]);
      await Future<void>.value(); // deliver the event, timer still pending
      await Future<void>.value();
      sync.dispose();
      await settle();

      expect(fake.published, isEmpty);
    });

    test('during an in-flight publish stops the loop after it', () async {
      final fake = _GatedPublisher();
      startSync(fake);
      places.add([fxSaved('p1')]);
      await settle();
      expect(fake.published, hasLength(1));

      // Another change while publishing sets the dirty flag.
      places.add([fxSaved('p1'), fxSaved('p2', address: '2 Two St')]);
      await settle();
      expect(fake.published, hasLength(1));

      sync.dispose();
      fake.gates.first.complete();
      await settle();

      expect(fake.published, hasLength(1));
    });
  });
}
