// Pins across private and shared places (V-PL-4, V-PL-5, V-HOME-4, V-HOME-5):
// the Home row and pick-a-place sources, and the pin cleanup, which removes a
// pin only on positive evidence (tombstones, leave/delete, complete syncs).
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/drift_place_pins_repository.dart';
import 'package:navigatemyday/data/places/drift_places_repository.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_pins_repository.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';

import '../../../fixtures/places_fixtures.dart';
import '../../../support/override_utils.dart';

/// The fake Groups backend, whose `syncAll` answers from [next] first (one
/// scripted outcome per call), then with the fake's full snapshot.
class _ScriptedGroups extends FakeGroupsRepository {
  _ScriptedGroups() : super(seeded: false);

  final List<Result<SyncOutcome, AppFailure>> next = [];

  @override
  Future<Result<SyncOutcome, AppFailure>> syncAll({String? cursor}) =>
      next.isEmpty
      ? super.syncAll(cursor: cursor)
      : Future.value(next.removeAt(0));
}

SharedGroup _group(String id) => SharedGroup(
  id: id,
  name: id,
  joinCode: '',
  role: GroupRole.owner,
  changeSeq: 0,
);

/// One sync page with [placesByGroup] (group id to place ids) and tombstones.
SyncResponse _page(
  Map<String, List<String>> placesByGroup, {
  List<String> deletedPlaceIds = const [],
  List<String> deletedGroupIds = const [],
  List<String> revokedGroupIds = const [],
}) => SyncResponse(
  cursor: 'c',
  groups: [for (final id in placesByGroup.keys) _group(id)],
  places: [
    for (final e in placesByGroup.entries)
      for (final id in e.value)
        GroupPlace(id: id, groupId: e.key, name: id, address: '1 $id St'),
  ],
  deletedPlaceIds: deletedPlaceIds,
  deletedGroupIds: deletedGroupIds,
  revokedGroupIds: revokedGroupIds,
);

Result<SyncOutcome, AppFailure> _answer(
  Map<String, List<String>> placesByGroup, {
  bool reset = false,
  AppFailure? failure,
  List<String> deletedPlaceIds = const [],
  List<String> deletedGroupIds = const [],
  List<String> revokedGroupIds = const [],
}) => Ok(
  SyncOutcome(
    cursor: 'c',
    cursorWasReset: reset,
    failure: failure,
    pages: [
      _page(
        placesByGroup,
        deletedPlaceIds: deletedPlaceIds,
        deletedGroupIds: deletedGroupIds,
        revokedGroupIds: revokedGroupIds,
      ),
    ],
  ),
);

/// A [Clock] the test moves forward.
class _MutableClock implements Clock {
  _MutableClock(this.current);

  DateTime current;

  void advance(Duration by) => current = current.add(by);

  @override
  DateTime now() => current;
}

class _Setup {
  _Setup({
    List<SavedPlace> places = const [],
    bool startSaved = true,
    Map<String, int> seedPins = const {},
  }) : repo = FakePlacesRepository(
         seed: places,
         clock: FixedClock(fxPlacesNow),
       ),
       groups = _ScriptedGroups() {
    seedPins.forEach(repo.pins.seedPin);
    container = ProviderContainer(
      overrides: dedupeOverrides([
        placesRepositoryProvider.overrideWithValue(repo),
        groupsRepositoryProvider.overrideWithValue(groups),
        addressSearchProvider.overrideWithValue(FakeAddressSearch()),
        clockProvider.overrideWithValue(clock),
      ]),
      retry: noProviderRetry,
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
  final _ScriptedGroups groups;

  /// The app clock (what the pin cleanup reads as "now").
  final _MutableClock clock = _MutableClock(fxPlacesNow);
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

  Future<void> settle() => pumpEventQueue();

  /// Runs one Groups sync that answers [outcome], then settles.
  Future<void> sync(Result<SyncOutcome, AppFailure> outcome) async {
    groups.next.add(outcome);
    await notifier.syncAll();
    await settle();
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
      final group = await s.addGroup(
        'Family',
        places: [(id: 's-1', name: 'Clinic', address: '3 C St')],
      );
      await s.repo.pins.pin('p-b');
      await s.repo.pins.pin('s-1', groupId: group.id);
      await s.repo.pins.pin('p-a');
      await s.settle();

      expect(s.pinned(), ['p-b', 's-1', 'p-a']);
      final entries = s.container.read(pinnedPlacesProvider).requireValue;
      expect(entries.map((e) => e.pinOrder), [1, 2, 3]);
      expect(entries[1].isShared, isTrue);
    });

    test('a pin without a loaded place is absent', () async {
      final s = _Setup(places: [fxSaved('p-a', name: 'Alpha')]);
      await s.repo.pins.pin('s-unsynced', groupId: 'g-unsynced');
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
      final group = await s.addGroup(
        'Family',
        places: [
          (id: 's-1', name: 'Clinic', address: '3 C St'),
          (id: 's-2', name: 'Aunt', address: '4 D St'),
        ],
      );
      await s.repo.pins.pin('p-pin');
      await s.repo.pins.pin('s-2', groupId: group.id);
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
      await s.repo.pins.pin('s-1', groupId: group.id);
      await s.repo.pins.pin('s-2', groupId: group.id);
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
      await s.repo.pins.pin('s-1', groupId: group.id);
      await s.settle();

      expect(await s.notifier.leaveGroup(group.id), isNull);
      expect(await s.pins(), {'p-a': 1});
      expect(s.pinned(), ['p-a']);
    });

    test('nothing is unpinned by absence before the first complete '
        'sync', () async {
      // A pin of a group that is not in the (empty, unsynced) Groups state.
      final s = _Setup()..repo.pins.seedPin('s-1', 1, groupId: 'g-old');
      await s.settle();
      expect(await s.pins(), {'s-1': 1});

      // The first complete sync does not list g-old: only marked.
      final group = await s.addGroup(
        'Family',
        places: [(id: 's-2', name: 'Gym', address: '4 D St')],
      );
      expect(await s.pins(), {'s-1': 1});
      expect(s.repo.pins.missingSinceOf('s-1'), isNotNull);

      // A complete sync 24 h later still without g-old: now it goes.
      s.clock.advance(kPinMissingGrace);
      await s.sync(
        _answer({
          group.id: ['s-2'],
        }, reset: true),
      );
      expect(await s.pins(), isEmpty);
    });

    test('an id that is also a private place keeps its pin', () async {
      final s = _Setup(places: [fxSaved('same', name: 'Same')]);
      final group = await s.addGroup(
        'Family',
        places: [(id: 'same', name: 'Same', address: '1 Test St')],
      );
      await s.repo.pins.pin('same', groupId: group.id);
      await s.settle();

      expect(await s.notifier.leaveGroup(group.id), isNull);
      expect(await s.pins(), {'same': 1});
      expect(s.pinned(), ['same']);
      expect(s.repo.pins.groupOf('same'), isNull, reason: 'now private');
    });

    test('a failed removal is retried on the next signal', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'Family',
        places: [
          (id: 's-1', name: 'Clinic', address: '3 C St'),
          (id: 's-2', name: 'Gym', address: '4 D St'),
        ],
      );
      await s.repo.pins.pin('s-1', groupId: group.id);
      await s.repo.pins.pin('s-2', groupId: group.id);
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
      await s.repo.pins.pin('same', groupId: group.id);
      await s.settle();
      expect(await s.notifier.leaveGroup(group.id), isNull);
      await s.settle();
      expect(s.repo.pins.current, {'same': 1});
    });
  });

  group('pins are removed only on positive evidence (V-PL-4)', () {
    /// Family with s-1 and s-2, both pinned, after one complete sync.
    Future<(_Setup, String)> pinnedFamily() async {
      final s = _Setup();
      final group = await s.addGroup(
        'Family',
        places: [
          (id: 's-1', name: 'Clinic', address: '3 C St'),
          (id: 's-2', name: 'Gym', address: '4 D St'),
        ],
      );
      await s.repo.pins.pin('s-1', groupId: group.id);
      await s.repo.pins.pin('s-2', groupId: group.id);
      expect(await s.pins(), {'s-1': 1, 's-2': 2});
      return (s, group.id);
    }

    test('an empty cursorWasReset full sync keeps the pins', () async {
      final (s, _) = await pinnedFamily();
      await s.sync(const Ok(SyncOutcome(cursor: null, cursorWasReset: true)));
      // Groups drops its data on that answer; the pins stay.
      expect(s.container.read(groupsNotifierProvider).groups, isEmpty);
      expect(await s.pins(), {'s-1': 1, 's-2': 2});
    });

    test('a partial cursorWasReset full sync keeps the pins', () async {
      final (s, groupId) = await pinnedFamily();
      await s.sync(
        _answer(
          {groupId: <String>[]},
          reset: true,
          failure: const AppFailure.server(),
        ),
      );
      expect(await s.pins(), {'s-1': 1, 's-2': 2});
      expect(s.repo.pins.missingSinceOf('s-1'), isNull);
    });

    test('two complete syncs minutes apart (a double 410 reset) that list '
        'the group with no places keep the pins', () async {
      final (s, groupId) = await pinnedFamily();
      final noPlaces = _answer({groupId: <String>[]}, reset: true);
      await s.sync(noPlaces);
      s.clock.advance(const Duration(minutes: 5));
      await s.sync(noPlaces);
      expect(await s.pins(), {'s-1': 1, 's-2': 2});

      // The places come back: the marks are cleared.
      await s.sync(
        _answer({
          groupId: ['s-1', 's-2'],
        }, reset: true),
      );
      expect(s.repo.pins.missingSinceOf('s-1'), isNull);
      s.clock.advance(kPinMissingGrace);
      await s.sync(noPlaces);
      expect(await s.pins(), {'s-1': 1, 's-2': 2}, reason: 'one fresh miss');
    });

    test('a group missing from one complete sync keeps its pins', () async {
      final (s, _) = await pinnedFamily();
      await s.sync(
        _answer({
          'g-other': ['o-1'],
        }, reset: true),
      );
      expect(await s.pins(), {'s-1': 1, 's-2': 2});
    });

    test('a group missing from two complete syncs 24 h apart loses its '
        'pins', () async {
      final (s, _) = await pinnedFamily();
      final withoutFamily = _answer({
        'g-other': ['o-1'],
      }, reset: true);
      await s.sync(withoutFamily);
      s.clock.advance(const Duration(hours: 23));
      await s.sync(withoutFamily);
      expect(await s.pins(), {'s-1': 1, 's-2': 2});
      s.clock.advance(const Duration(hours: 1));
      await s.sync(withoutFamily);
      expect(await s.pins(), isEmpty);
    });

    test('a failed sync keeps the pins', () async {
      final (s, _) = await pinnedFamily();
      await s.sync(const Err(AppFailure.offline()));
      expect(await s.pins(), {'s-1': 1, 's-2': 2});
    });

    test('an incremental answer without the places keeps the pins', () async {
      final (s, groupId) = await pinnedFamily();
      await s.sync(_answer({groupId: <String>[]}));
      expect(await s.pins(), {'s-1': 1, 's-2': 2});
      expect(s.repo.pins.missingSinceOf('s-1'), isNull);
    });

    test('a place tombstone in a sync unpins that place', () async {
      final (s, _) = await pinnedFamily();
      await s.sync(_answer(const {}, deletedPlaceIds: ['s-1']));
      expect(await s.pins(), {'s-2': 2});
    });

    test('a revoked group unpins its places', () async {
      final (s, groupId) = await pinnedFamily();
      await s.sync(_answer(const {}, revokedGroupIds: [groupId]));
      expect(await s.pins(), isEmpty);
    });

    test('a deleted group unpins its places', () async {
      final (s, groupId) = await pinnedFamily();
      await s.sync(_answer(const {}, deletedGroupIds: [groupId]));
      expect(await s.pins(), isEmpty);
    });

    test('deleting the group locally unpins its places', () async {
      final (s, groupId) = await pinnedFamily();
      expect(await s.notifier.deleteGroup(groupId), isNull);
      expect(await s.pins(), isEmpty);
    });

    test('a private pin whose saved place is gone is removed once saved '
        'places load', () async {
      final s = _Setup(
        places: [fxSaved('p-a', name: 'Alpha')],
        seedPins: {'p-a': 1, 'ghost': 2},
      );
      await s.settle();
      expect(await s.pins(), {'p-a': 1});
    });

    test('pin() of a private id that does not exist leaves no pin', () async {
      final s = _Setup(places: [fxSaved('p-a', name: 'Alpha')]);
      await s.settle();
      final actions = s.container.read(placesActionsProvider.notifier);
      final result = await actions.pin('deleted');
      expect(result.errorOrNull, isA<NotFoundFailure>());
      expect(await s.pins(), isEmpty);
      expect((await actions.pin('p-a')).valueOrNull, 1);
    });

    test('moving a pinned private place records its group on the pin, so '
        'the private cleanup keeps it', () async {
      final place = fxSaved('p-a', name: 'Alpha', isPinned: true);
      final s = _Setup(places: [place]);
      final group = await s.addGroup('Family');
      final actions = s.container.read(placesActionsProvider.notifier);
      final saved = s.container.read(savedPlacesProvider).requireValue.single;
      final moved = await actions.moveToGroup(
        place: saved,
        groupId: group.id,
        name: place.name,
        address: place.address,
      );
      expect(moved.valueOrNull, PlaceMoveOutcome.moved);
      expect(s.repo.pins.groupOf('p-a'), group.id);
      expect((await s.repo.pins.removeOrphanedPrivatePins()).isOk, isTrue);
      expect(await s.pins(), {'p-a': 1});
    });

    test('pin() of a shared place stores its group', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'Family',
        places: [(id: 's-1', name: 'Clinic', address: '3 C St')],
      );
      final actions = s.container.read(placesActionsProvider.notifier);
      expect((await actions.pin('s-1')).valueOrNull, 1);
      expect(s.repo.pins.groupOf('s-1'), group.id);
    });
  });

  group('after a restart (fresh container, same database)', () {
    late AppDatabase db;
    setUp(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase.inMemory();
    });
    tearDown(() => db.close());

    /// One app session on [db], [after] the first one: the next syncs answer
    /// [answers]. With [syncFirst] the startup sync finishes before Places is
    /// read.
    Future<ProviderContainer> session(
      List<Result<SyncOutcome, AppFailure>> answers, {
      bool syncFirst = false,
      Duration after = Duration.zero,
    }) async {
      final groups = _ScriptedGroups()..next.addAll(answers);
      final clock = FixedClock(fxPlacesNow.add(after));
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          placesRepositoryProvider.overrideWithValue(
            DriftPlacesRepository(db, clock: clock),
          ),
          placePinsRepositoryProvider.overrideWithValue(
            DriftPlacePinsRepository(db),
          ),
          groupsRepositoryProvider.overrideWithValue(groups),
          addressSearchProvider.overrideWithValue(FakeAddressSearch()),
          clockProvider.overrideWithValue(clock),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      final notifier = container.read(groupsNotifierProvider.notifier);
      if (syncFirst) await notifier.syncAll();
      container.listen(savedPlacesProvider, (_, _) {});
      if (!syncFirst) await notifier.syncAll();
      await pumpEventQueue();
      return container;
    }

    Future<Map<String, int>> pins() async => {
      for (final r in await db.select(db.placePins).get())
        r.placeId: r.pinOrder,
    };

    Future<void> pinBoth() async {
      final c = await session([
        _answer({
          'g1': ['s-1'],
          'g2': ['s-2'],
        }),
      ]);
      final actions = c.read(placesActionsProvider.notifier);
      await actions.pin('s-1');
      await actions.pin('s-2');
      expect(await pins(), {'s-1': 1, 's-2': 2});
      c.dispose();
    }

    test('a group missing after complete syncs 24 h apart unpins its '
        'places', () async {
      await pinBoth();
      // g2 was left on another device while the app was closed; the startup
      // syncs answer without it and without a tombstone.
      final withoutG2 = _answer({
        'g1': ['s-1'],
      });
      var c = await session(
        [withoutG2],
        syncFirst: true,
        after: const Duration(hours: 1),
      );
      expect(await pins(), {'s-1': 1, 's-2': 2}, reason: 'missing once');
      c.dispose();

      c = await session(
        [withoutG2],
        syncFirst: true,
        after: const Duration(hours: 1) + kPinMissingGrace,
      );
      expect(await pins(), {'s-1': 1});
      c.dispose();
    });

    test('a place deleted server-side while closed goes after two complete '
        'syncs 24 h apart, never on an empty answer', () async {
      await pinBoth();
      final withoutS1 = _answer({
        'g1': <String>[],
        'g2': ['s-2'],
      });

      // An empty answer (no groups) is not a complete sync.
      var c = await session([const Ok(SyncOutcome(cursor: 'c'))]);
      expect(await pins(), {'s-1': 1, 's-2': 2});
      c.dispose();

      // First complete sync without s-1: marked missing, still pinned.
      const first = Duration(hours: 1);
      c = await session([withoutS1], after: first);
      expect(await pins(), {'s-1': 1, 's-2': 2});
      final row = await (db.select(
        db.placePins,
      )..where((t) => t.placeId.equals('s-1'))).getSingle();
      expect(row.missingSince?.toUtc(), fxPlacesNow.add(first).toUtc());
      c.dispose();

      // A relaunch two hours later still without it: too soon, kept.
      c = await session([withoutS1], after: first + const Duration(hours: 2));
      expect(await pins(), {'s-1': 1, 's-2': 2});
      c.dispose();

      // A launch 24 h after the first miss, still without it: removed.
      c = await session([withoutS1], after: first + kPinMissingGrace);
      expect(await pins(), {'s-2': 2});
      c.dispose();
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
