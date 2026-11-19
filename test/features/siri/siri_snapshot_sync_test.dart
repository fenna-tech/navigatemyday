import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod/legacy.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/fakes/fake_siri_snapshot_publisher.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher.dart';
import 'package:navigatemyday/data/siri/siri_snapshot_publisher_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_stops_provider.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/siri/siri_snapshot_sync.dart';

import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../fixtures/siri_fixtures.dart';
import '../../support/override_utils.dart';

/// Publisher whose calls finish only when the test says so, and which records
/// the highest number of publishes running at once.
class GatedPublisher implements SiriSnapshotPublisher {
  final List<SiriSnapshot> published = [];
  final List<Completer<void>> _gates = [];
  int _active = 0;
  int maxActive = 0;

  @override
  Future<Result<void, AppFailure>> publish(SiriSnapshot snapshot) async {
    published.add(snapshot);
    _active++;
    if (_active > maxActive) maxActive = _active;
    final gate = Completer<void>();
    _gates.add(gate);
    await gate.future;
    _active--;
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> publishStops(SiriStopsUpdate update) async =>
      const Ok(null);

  void releaseAll() {
    for (final g in _gates) {
      if (!g.isCompleted) g.complete();
    }
  }
}

final _stopsSource = StateProvider<HomeStopsState>(
  (ref) => const HomeStopsState(hasCalendarAccess: true),
);

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late StreamController<List<SavedPlace>> places;
  late DateTime clockNow;
  late ProviderContainer container;
  late SiriSnapshotSync sync;

  ProviderContainer build(
    SiriSnapshotPublisher publisher, {
    AppSettings? settings,
  }) {
    final c = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxSettingsOverrides(
          settings:
              settings ??
              AppSettings.initial(
                platform: TargetPlatform.iOS,
                use24HourTime: false,
              ),
        ),
        siriSnapshotPublisherProvider.overrideWithValue(publisher),
        directionsUriBuilderProvider.overrideWithValue(fakeUri),
        homeStopsProvider.overrideWith((ref) => ref.watch(_stopsSource)),
        savedPlacesProvider.overrideWith((ref) => places.stream),
        // Assisted Care / CarPlay sources (M10) reach Groups; keep them local.
        assistedCareGroupProvider.overrideWith((ref) => null),
        placeEntriesProvider.overrideWith(
          (ref) => ref
              .watch(savedPlacesProvider)
              .whenData((p) => [for (final x in p) PlaceEntry.private(x)]),
        ),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(c.dispose);
    return c;
  }

  void startSync(SiriSnapshotPublisher publisher) {
    container = build(publisher);
    sync = SiriSnapshotSync(container, clock: () => clockNow)..start();
    addTearDown(sync.dispose);
  }

  setUp(() {
    places = StreamController<List<SavedPlace>>.broadcast();
    addTearDown(places.close);
    clockNow = DateTime.utc(2026, 11, 15, 8);
  });

  test('does not publish while the places are loading', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);

    await settle();

    expect(fake.published, isEmpty);
  });

  test('publishes once after the places load', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);

    places.add([fxSaved('p1', name: 'Home', address: '2 Oak Ave')]);
    await settle();

    expect(fake.published, hasLength(1));
    expect(fake.last!.places.single.id, 'p1');
    expect(fake.last!.nextStop, isNull);
    expect(fake.last!.updatedAt, clockNow);
  });

  test('includes the first stop as the next stop', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);
    places.add(const []);
    await settle();

    container.read(_stopsSource.notifier).state = HomeStopsState(
      hasCalendarAccess: true,
      stops: [stop('a')],
    );
    await settle();

    expect(fake.published, hasLength(2));
    expect(fake.last!.nextStop?.title, 'Stop a');
  });

  test('does not republish when only the clock or an irrelevant change '
      'happens', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);
    places.add([fxSaved('p1')]);
    await settle();

    clockNow = clockNow.add(const Duration(minutes: 5));
    places.add([fxSaved('p1')]); // equal content, new emission
    container
        .read(settingsNotifierProvider.notifier)
        .setLeaveByReminders(false);
    await settle();

    expect(fake.published, hasLength(1));
  });

  test('republishes when the next stop changes', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);
    places.add(const []);
    container.read(_stopsSource.notifier).state = HomeStopsState(
      hasCalendarAccess: true,
      stops: [stop('a')],
    );
    await settle();
    final before = fake.published.length;

    container.read(_stopsSource.notifier).state = HomeStopsState(
      hasCalendarAccess: true,
      stops: [stop('b', address: '9 Other St')],
    );
    await settle();

    expect(fake.published.length, before + 1);
    expect(fake.last!.nextStop?.title, 'Stop b');
  });

  test('republishes when the places change', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);
    places.add([fxSaved('p1')]);
    await settle();

    places.add([fxSaved('p1'), fxSaved('p2')]);
    await settle();

    expect(fake.published, hasLength(2));
    expect(fake.last!.places.map((p) => p.id), ['p1', 'p2']);
  });

  test('republishes when the maps app changes', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);
    places.add([fxSaved('p1')]);
    await settle();

    container
        .read(settingsNotifierProvider.notifier)
        .setMapsApp(MapsAppPreference.googleMaps);
    await settle();

    expect(fake.published, hasLength(2));
    expect(fake.last!.mapsApp, 'googleMaps');
  });

  test('republishes when the default travel mode changes', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);
    places.add([fxSaved('p1')]);
    await settle();

    container
        .read(settingsNotifierProvider.notifier)
        .setDefaultTravelMode(TravelMode.walking);
    await settle();

    expect(fake.published, hasLength(2));
    expect(fake.last!.places.single.url, contains('m=walking'));
  });

  test('a places error publishes with empty places', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);

    places.addError(StateError('db'));
    await settle();

    expect(fake.published, hasLength(1));
    expect(fake.last!.places, isEmpty);
  });

  test('a failed publish is retried on the next change', () async {
    final fake = FakeSiriSnapshotPublisher(
      failure: const AppFailure.unknown(debugMessage: 'x'),
    );
    startSync(fake);
    places.add([fxSaved('p1')]);
    await settle();
    expect(fake.published, hasLength(1));

    fake.failure = null;
    places.add([fxSaved('p1')]); // same content: still unpublished, so retry
    await settle();

    expect(fake.published, hasLength(2));

    places.add([fxSaved('p1')]); // now published: deduped
    await settle();
    expect(fake.published, hasLength(2));
  });

  test('a change during an in-flight publish gives exactly one follow-up, '
      'never concurrent', () async {
    final gated = GatedPublisher();
    startSync(gated);

    places.add([fxSaved('p1')]);
    await settle();
    expect(gated.published, hasLength(1));

    places.add([fxSaved('p1'), fxSaved('p2')]);
    places.add([fxSaved('p1'), fxSaved('p2'), fxSaved('p3')]);
    await settle();
    expect(gated.published, hasLength(1), reason: 'still in flight');

    gated.releaseAll();
    await settle();
    gated.releaseAll();
    await settle();

    expect(gated.published, hasLength(2));
    expect(gated.published.last.places.map((p) => p.id), ['p1', 'p2', 'p3']);
    expect(gated.maxActive, 1);
  });

  test('dispose stops publishing', () async {
    final fake = FakeSiriSnapshotPublisher();
    startSync(fake);
    places.add([fxSaved('p1')]);
    await settle();

    sync.dispose();
    places.add([fxSaved('p1'), fxSaved('p2')]);
    container
        .read(settingsNotifierProvider.notifier)
        .setMapsApp(MapsAppPreference.googleMaps);
    await settle();

    expect(fake.published, hasLength(1));
  });
}
