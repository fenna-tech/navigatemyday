// Pins across private and shared places (V-PL-4, V-PL-5, V-HOME-4, V-HOME-5):
// the Home row and pick-a-place sources, and the shared-pin cleanup.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';

import '../../../fixtures/places_fixtures.dart';

class _Setup {
  _Setup({List<SavedPlace> places = const [], bool startSaved = true})
    : repo = FakePlacesRepository(seed: places, clock: FixedClock(fxPlacesNow)),
      groups = FakeGroupsRepository.empty() {
    container = ProviderContainer(
      overrides: [
        placesRepositoryProvider.overrideWithValue(repo),
        groupsRepositoryProvider.overrideWithValue(groups),
        addressSearchProvider.overrideWithValue(FakeAddressSearch()),
        clockProvider.overrideWithValue(FixedClock(fxPlacesNow)),
      ],
    );
    addTearDown(container.dispose);
    // The session-long providers: saved places (which starts the cleanup).
    if (!startSaved) {
      // Only the cleanup runs; saved places load on first read.
      container.read(sharedPinsCleanupProvider);
      return;
    }
    container.listen(savedPlacesProvider, (_, _) {});
    container.listen(pinnedPlacesProvider, (_, _) {});
    container.listen(unpinnedPlacesProvider, (_, _) {});
  }

  final FakePlacesRepository repo;
  final FakeGroupsRepository groups;
  late final ProviderContainer container;

  GroupsNotifier get notifier =>
      container.read(groupsNotifierProvider.notifier);

  Future<SharedGroup> addGroup(
    String name, {
    GroupRole role = GroupRole.owner,
    List<({String id, String name, String address})> places = const [],
  }) async {
    final group = await fxAddGroup(groups, name, role: role, places: places);
    await notifier.syncAll();
    await settle();
    return group;
  }

  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  List<String> pinned() => [
    for (final e in container.read(pinnedPlacesProvider).requireValue) e.id,
  ];

  List<String> unpinned() => [
    for (final e in container.read(unpinnedPlacesProvider).requireValue) e.id,
  ];

  Future<Map<String, int>> pins() async {
    await settle();
    return container.read(placePinsProvider).requireValue;
  }
}

void main() {
  group('pinnedPlacesProvider (V-HOME-4)', () {
    test('private and shared pins come in one pinOrder sequence', () async {
      final s = _Setup(
        places: [
          fxSaved('p-a', name: 'Alpha'),
          fxSaved('p-b', name: 'Bravo'),
        ],
      );
      await s.addGroup(
        'Family',
        places: [(id: 's-1', name: 'Clinic', address: '3 C St')],
      );
      await s.repo.pins.pin('p-b');
      await s.repo.pins.pin('s-1');
      await s.repo.pins.pin('p-a');
      await s.settle();

      expect(s.pinned(), ['p-b', 's-1', 'p-a']);
      final entries = s.container.read(pinnedPlacesProvider).requireValue;
      expect(entries.map((e) => e.pinOrder), [1, 2, 3]);
      expect(entries[1].isShared, isTrue);
    });

    test('a pin without a loaded place is absent', () async {
      final s = _Setup(places: [fxSaved('p-a', name: 'Alpha')]);
      await s.repo.pins.pin('s-unsynced');
      await s.repo.pins.pin('p-a');
      await s.settle();
      expect(s.pinned(), ['p-a']);
    });

    test('P-R16: a blank-address place is not in the row', () async {
      final s = _Setup(
        places: [
          fxSaved('p-blank', name: 'Blank', address: '   '),
          fxSaved('p-a', name: 'Alpha'),
        ],
      );
      await s.repo.pins.pin('p-blank');
      await s.repo.pins.pin('p-a');
      await s.settle();
      expect(s.pinned(), ['p-a']);
    });

    test('equal pin orders are ordered by id', () async {
      final s = _Setup(
        places: [
          fxSaved('p-b', name: 'B', isPinned: true),
          fxSaved('p-a', name: 'A', isPinned: true),
        ],
      );
      await s.settle();
      expect(s.pinned(), ['p-a', 'p-b']);
    });

    test('unpinning removes the entry at once', () async {
      final s = _Setup(places: [fxSaved('p-a', name: 'Alpha')]);
      await s.repo.pins.pin('p-a');
      await s.settle();
      expect(s.pinned(), ['p-a']);
      await s.repo.pins.unpin('p-a');
      await s.settle();
      expect(s.pinned(), isEmpty);
    });
  });

  group('unpinnedPlacesProvider (V-HOME-5)', () {
    test('unpinned private and shared places, A to Z then id', () async {
      final s = _Setup(
        places: [
          fxSaved('p-z', name: 'zoo'),
          fxSaved('p-b', name: 'bravo'),
          fxSaved('p-pin', name: 'Pinned'),
          fxSaved('p-blank', name: 'Blank', address: ' '),
          fxSaved('p-a2', name: 'Alpha'),
          fxSaved('p-a1', name: 'alpha'),
        ],
      );
      await s.addGroup(
        'Family',
        places: [
          (id: 's-1', name: 'Clinic', address: '3 C St'),
          (id: 's-2', name: 'Aunt', address: '4 D St'),
        ],
      );
      await s.repo.pins.pin('p-pin');
      await s.repo.pins.pin('s-2');
      await s.settle();

      expect(s.unpinned(), ['p-a1', 'p-a2', 'p-b', 's-1', 'p-z']);
    });
  });

  group('shared pin cleanup (V-PL-4)', () {
    test('a tombstoned shared place loses its pin', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'Family',
        places: [
          (id: 's-1', name: 'Clinic', address: '3 C St'),
          (id: 's-2', name: 'Gym', address: '4 D St'),
        ],
      );
      await s.repo.pins.pin('s-1');
      await s.repo.pins.pin('s-2');
      expect(await s.pins(), {'s-1': 1, 's-2': 2});

      expect((await s.notifier.deletePlace(group.id, 's-1')), isNull);
      expect(await s.pins(), {'s-2': 2});
      expect(s.pinned(), ['s-2']);
    });

    test('leaving the group removes its shared pins', () async {
      final s = _Setup(places: [fxSaved('p-a', name: 'Alpha')]);
      final group = await s.addGroup(
        'Family',
        places: [(id: 's-1', name: 'Clinic', address: '3 C St')],
      );
      await s.repo.pins.pin('p-a');
      await s.repo.pins.pin('s-1');
      await s.settle();

      expect(await s.notifier.leaveGroup(group.id), isNull);
      expect(await s.pins(), {'p-a': 1});
      expect(s.pinned(), ['p-a']);
    });

    test('the first emission never unpins', () async {
      final s = _Setup();
      // A pin for a shared place that is not in the (empty, unsynced) Groups
      // state: the first sync only adds places, so nothing is removed.
      await s.repo.pins.pin('s-1');
      await s.addGroup(
        'Family',
        places: [(id: 's-2', name: 'Gym', address: '4 D St')],
      );
      expect(await s.pins(), {'s-1': 1});
    });

    test('an id that is also a private place keeps its pin', () async {
      final s = _Setup(places: [fxSaved('same', name: 'Same')]);
      final group = await s.addGroup(
        'Family',
        places: [(id: 'same', name: 'Same', address: '1 Test St')],
      );
      await s.repo.pins.pin('same');
      await s.settle();

      expect(await s.notifier.leaveGroup(group.id), isNull);
      expect(await s.pins(), {'same': 1});
      expect(s.pinned(), ['same']);
    });

    test('a failed unpinAll is retried on the next Groups change', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'Family',
        places: [
          (id: 's-1', name: 'Clinic', address: '3 C St'),
          (id: 's-2', name: 'Gym', address: '4 D St'),
        ],
      );
      await s.repo.pins.pin('s-1');
      await s.repo.pins.pin('s-2');
      await s.settle();

      s.repo.pins.writeFailure = const AppFailure.server();
      expect((await s.notifier.deletePlace(group.id, 's-1')), isNull);
      await s.settle();
      expect(s.repo.pins.current.keys, containsAll(['s-1', 's-2']));

      s.repo.pins.writeFailure = null;
      expect((await s.notifier.deletePlace(group.id, 's-2')), isNull);
      expect(await s.pins(), isEmpty);
    });

    test('a removed id with a private copy keeps its pin while saved '
        'places are loading', () async {
      final s = _Setup(
        places: [fxSaved('same', name: 'Same')],
        startSaved: false,
      );
      final group = await s.addGroup(
        'Family',
        places: [(id: 'same', name: 'Same', address: '1 Test St')],
      );
      await s.repo.pins.pin('same');
      await s.settle();
      expect(await s.notifier.leaveGroup(group.id), isNull);
      await s.settle();
      expect(s.repo.pins.current, {'same': 1});
    });
  });

  group('placeEntriesProvider pins', () {
    test('a pins error leaves shared places unpinned', () async {
      final s = _Setup();
      s.repo.pins.readFailure = const AppFailure.storage();
      await s.addGroup(
        'Family',
        places: [(id: 's-1', name: 'Clinic', address: '3 C St')],
      );
      final entries = s.container.read(placeEntriesProvider).requireValue;
      expect(entries.single.isPinned, isFalse);
    });
  });
}
