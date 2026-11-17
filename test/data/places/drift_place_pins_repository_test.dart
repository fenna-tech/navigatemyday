// Pins (V-PL-3..V-PL-5): drift `place_pins` repository, and the pin and icon
// behavior of the drift places repository (V-PL-13, V-PL-17, V-PL-18,
// V-PL-21).
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/fakes/fake_place_pins_repository.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/drift_place_pins_repository.dart';
import 'package:navigatemyday/data/places/drift_places_repository.dart';
import 'package:navigatemyday/data/places/place_pins_repository.dart';
import 'package:navigatemyday/data/places/places_repository.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/theme/app_icons.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('DriftPlacePinsRepository', () {
    late AppDatabase db;
    late DriftPlacePinsRepository pins;

    setUp(() {
      db = AppDatabase.inMemory();
      pins = DriftPlacePinsRepository(db);
    });
    tearDown(() => db.close());

    Future<Map<String, int>> current() async =>
        (await pins.watchPins().first).valueOrNull!;

    Future<void> savePrivate(String id) => db
        .into(db.savedPlaces)
        .insert(
          SavedPlacesCompanion.insert(
            id: id,
            name: id,
            address: '1 A St',
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
          ),
        );

    Future<PlacePinRow?> row(String id) => (db.select(
      db.placePins,
    )..where((t) => t.placeId.equals(id))).getSingleOrNull();

    test('pin appends max + 1 across private and shared ids', () async {
      await savePrivate('private-1');
      await savePrivate('private-2');
      expect((await pins.pin('private-1')).valueOrNull, 1);
      expect((await pins.pin('shared-1', groupId: 'g')).valueOrNull, 2);
      expect((await pins.pin('private-2')).valueOrNull, 3);
      expect(await current(), {'private-1': 1, 'shared-1': 2, 'private-2': 3});
    });

    test('pin is idempotent and keeps the existing order', () async {
      await pins.pin('a', groupId: 'g');
      await pins.pin('b', groupId: 'g');
      expect((await pins.pin('a', groupId: 'g')).valueOrNull, 1);
      expect(await current(), {'a': 1, 'b': 2});
    });

    test('unpin removes one pin and is idempotent', () async {
      await pins.pin('a', groupId: 'g');
      await pins.pin('b', groupId: 'g');
      expect((await pins.unpin('a')).isOk, isTrue);
      expect((await pins.unpin('a')).isOk, isTrue);
      expect((await pins.unpin('never')).isOk, isTrue);
      expect(await current(), {'b': 2});
    });

    test('the next pin follows the highest remaining order', () async {
      await pins.pin('a', groupId: 'g');
      await pins.pin('b', groupId: 'g');
      await pins.pin('c', groupId: 'g');
      await pins.unpin('c');
      expect((await pins.pin('d', groupId: 'g')).valueOrNull, 3);
      await pins.unpin('a');
      expect((await pins.pin('e', groupId: 'g')).valueOrNull, 4);
    });

    test(
      'unpinAll removes several pins at once, ignoring unknown ids',
      () async {
        await pins.pin('a', groupId: 'g');
        await pins.pin('b', groupId: 'g');
        await pins.pin('c', groupId: 'g');
        expect((await pins.unpinAll(['a', 'c', 'zzz'])).isOk, isTrue);
        expect((await pins.unpinAll(const <String>[])).isOk, isTrue);
        expect(await current(), {'b': 2});
      },
    );

    test('a blank id is a bad request', () async {
      final error = (await pins.pin('  ')).errorOrNull;
      expect(error, isA<BadRequestFailure>());
      expect((error! as BadRequestFailure).serverCode, kPlaceIdInvalid);
    });

    test('watchPins emits now and after every change', () async {
      final emissions = <Map<String, int>>[];
      final sub = pins.watchPins().listen((r) => emissions.add(r.valueOrNull!));
      addTearDown(sub.cancel);
      await Future<void>.delayed(Duration.zero);
      await pins.pin('a', groupId: 'g');
      await Future<void>.delayed(Duration.zero);
      await pins.unpin('a');
      await Future<void>.delayed(Duration.zero);
      expect(emissions, [
        {},
        {'a': 1},
        {},
      ]);
    });

    test('a private pin needs a saved place; nothing is stored without '
        'one', () async {
      final error = (await pins.pin('deleted-private')).errorOrNull;
      expect(error, isA<NotFoundFailure>());
      expect(await row('deleted-private'), isNull);
      await savePrivate('p');
      expect((await pins.pin('p')).valueOrNull, 1);
      expect((await row('p'))!.groupId, isNull);
    });

    test('a shared pin stores its group; setGroup re-homes a pin', () async {
      await pins.pin('s', groupId: 'g1');
      expect((await row('s'))!.groupId, 'g1');
      await savePrivate('p');
      await pins.pin('p');
      expect((await pins.setGroup('p', 'g2')).isOk, isTrue);
      expect((await row('p'))!.groupId, 'g2');
      expect((await pins.setGroup('never', 'g2')).isOk, isTrue);
      expect(await row('never'), isNull);
    });

    test('removeShared removes by place and by group; a saved private '
        'place keeps its pin as a private one', () async {
      await savePrivate('p');
      await pins.pin('p');
      await pins.pin('s-1', groupId: 'g1');
      await pins.pin('s-2', groupId: 'g1');
      await pins.pin('s-3', groupId: 'g2');
      await pins.pin('s-4', groupId: 'g3');
      await savePrivate('both');
      await pins.pin('both', groupId: 'g1');

      expect(
        (await pins.removeShared(placeIds: ['s-4'], groupIds: ['g1'])).isOk,
        isTrue,
      );
      expect(await current(), {'p': 1, 's-3': 4, 'both': 6});
      expect((await row('both'))!.groupId, isNull);
      expect((await pins.removeShared()).isOk, isTrue);
    });

    test('removeShared with places only leaves the groups alone', () async {
      await pins.pin('s-1', groupId: 'g1');
      await pins.pin('s-2', groupId: 'g1');
      expect((await pins.removeShared(placeIds: ['s-1'])).isOk, isTrue);
      expect(await current(), {'s-2': 2});
    });

    test('removeShared with groups only leaves other groups alone', () async {
      await pins.pin('s-1', groupId: 'g1');
      await pins.pin('s-2', groupId: 'g2');
      await savePrivate('p');
      await pins.pin('p');
      expect((await pins.removeShared(groupIds: ['g1'])).isOk, isTrue);
      expect(await current(), {'s-2': 2, 'p': 3});
    });

    group('reconcileShared', () {
      final t1 = DateTime.utc(2026, 11, 16, 8);
      // Exactly kPinMissingGrace later: the earliest a second miss removes.
      final t2 = t1.add(kPinMissingGrace);
      final justBefore = t2.subtract(const Duration(seconds: 1));

      const withoutG2 = SharedPinsSnapshot(
        groupIds: {'g1'},
        placeIdsByGroup: {
          'g1': {'s-1'},
        },
      );

      test('a group missing once only marks its pins', () async {
        await pins.pin('s-1', groupId: 'g1');
        await pins.pin('s-2', groupId: 'g2');
        await savePrivate('p');
        await pins.pin('p');
        final result = await pins.reconcileShared(withoutG2, now: t1);
        expect(result.isOk, isTrue);
        expect(await current(), {'s-1': 1, 's-2': 2, 'p': 3});
        expect((await row('s-2'))!.missingSince?.toUtc(), t1);
        expect((await row('s-1'))!.missingSince, isNull);
      });

      test('a group missing twice 24 h apart loses its pins; less than 24 h '
          'apart keeps them', () async {
        await pins.pin('s-1', groupId: 'g1');
        await pins.pin('s-2', groupId: 'g2');
        await pins.reconcileShared(withoutG2, now: t1);
        await pins.reconcileShared(withoutG2, now: justBefore);
        expect(await current(), {'s-1': 1, 's-2': 2});
        expect(
          (await row('s-2'))!.missingSince?.toUtc(),
          t1,
          reason: 'a younger miss does not move the mark',
        );
        await pins.reconcileShared(withoutG2, now: t2);
        expect(await current(), {'s-1': 1});
      });

      test('a group seen again clears the mark', () async {
        await pins.pin('s-2', groupId: 'g2');
        await pins.reconcileShared(withoutG2, now: t1);
        await pins.reconcileShared(
          const SharedPinsSnapshot(groupIds: {'g1', 'g2'}, placeIdsByGroup: {}),
          now: t1.add(const Duration(hours: 1)),
        );
        expect((await row('s-2'))!.missingSince, isNull);
        await pins.reconcileShared(withoutG2, now: t2);
        expect(await current(), {'s-2': 1}, reason: 'one fresh miss only');
      });

      test('a place absent from its present group is removed only after '
          'two complete syncs 24 h apart', () async {
        await pins.pin('s-1', groupId: 'g1');
        await pins.pin('s-2', groupId: 'g1');
        const missing = SharedPinsSnapshot(
          groupIds: {'g1'},
          placeIdsByGroup: {
            'g1': {'s-2'},
          },
        );
        await pins.reconcileShared(missing, now: t1);
        expect(await current(), {'s-1': 1, 's-2': 2});
        expect((await row('s-1'))!.missingSince?.toUtc(), t1);

        // A 410 reset minutes later is a second complete sync: kept.
        await pins.reconcileShared(
          missing,
          now: t1.add(const Duration(minutes: 5)),
        );
        expect(await current(), {'s-1': 1, 's-2': 2});

        await pins.reconcileShared(missing, now: t2);
        expect(await current(), {'s-2': 2});
      });

      test('a place seen again clears the missing mark', () async {
        await pins.pin('s-1', groupId: 'g1');
        await pins.reconcileShared(
          const SharedPinsSnapshot(
            groupIds: {'g1'},
            placeIdsByGroup: {'g1': {}},
          ),
          now: t1,
        );
        await pins.reconcileShared(
          const SharedPinsSnapshot(
            groupIds: {'g1'},
            placeIdsByGroup: {
              'g1': {'s-1'},
            },
          ),
          now: t2,
        );
        expect((await row('s-1'))!.missingSince, isNull);
        await pins.reconcileShared(
          const SharedPinsSnapshot(
            groupIds: {'g1'},
            placeIdsByGroup: {'g1': {}},
          ),
          now: t2,
        );
        expect(await current(), {'s-1': 1}, reason: 'one strike again');
      });

      test('a present group without a snapshot says nothing about its '
          'places', () async {
        await pins.pin('s-1', groupId: 'g1');
        const snapshot = SharedPinsSnapshot(
          groupIds: {'g1'},
          placeIdsByGroup: {},
        );
        await pins.reconcileShared(snapshot, now: t1);
        await pins.reconcileShared(snapshot, now: t2);
        expect(await current(), {'s-1': 1});
        expect((await row('s-1'))!.missingSince, isNull);
      });

      test('a pin whose place is in the answer takes its group', () async {
        await savePrivate('moved');
        await pins.pin('moved');
        await pins.reconcileShared(
          const SharedPinsSnapshot(
            groupIds: {'g1'},
            placeIdsByGroup: {
              'g1': {'moved'},
            },
          ),
          now: t1,
        );
        expect((await row('moved'))!.groupId, 'g1');
      });
    });

    test('removeOrphanedPrivatePins removes only private pins without a '
        'saved place', () async {
      await savePrivate('p');
      await pins.pin('p');
      await pins.pin('s', groupId: 'g');
      await db.customStatement(
        "INSERT INTO place_pins (place_id, pin_order) VALUES ('orphan', 9)",
      );
      expect((await pins.removeOrphanedPrivatePins()).isOk, isTrue);
      expect(await current(), {'p': 1, 's': 2});
    });

    test('storage errors are mapped, not thrown', () async {
      final broken = AppDatabase(
        NativeDatabase.memory(setup: (_) => throw StateError('no disk')),
      );
      addTearDown(broken.close);
      final repo = DriftPlacePinsRepository(broken);
      expect((await repo.pin('a')).errorOrNull, isA<StorageFailure>());
      expect((await repo.unpin('a')).errorOrNull, isA<StorageFailure>());
      expect((await repo.watchPins().first).errorOrNull, isA<StorageFailure>());
    });
  });

  // The same contract is run against the drift and the fake implementations.
  for (final kind in ['drift', 'fake']) {
    group('PlacesRepository pins and icons ($kind)', () {
      late AppDatabase db;
      late PlacesRepository repo;
      late PlacePinsRepository pins;
      var nextId = 0;

      setUp(() {
        nextId = 0;
        final clock = FixedClock(DateTime.utc(2026, 11, 15, 8));
        db = AppDatabase.inMemory();
        if (kind == 'drift') {
          repo = DriftPlacesRepository(
            db,
            clock: clock,
            newId: () => 'id-${++nextId}',
          );
          pins = DriftPlacePinsRepository(db);
        } else {
          final fake = FakePlacesRepository(
            clock: clock,
            newId: () => 'id-${++nextId}',
          );
          repo = fake;
          pins = fake.pins;
        }
      });
      tearDown(() => db.close());

      Future<String> create(String name, {bool pin = false}) async =>
          (await repo.create(
            name: name,
            address: '1 A St',
            pin: pin,
          )).valueOrNull!.id;

      test('V-PL-21: icon is stored and read back', () async {
        final place = (await repo.create(
          name: 'Gym',
          address: '1 A St',
          icon: 'barbell',
        )).valueOrNull!;
        expect(place.icon, 'barbell');
        expect((await repo.getById(place.id)).valueOrNull!.icon, 'barbell');
      });

      test('V-PL-21: every picker key is accepted', () async {
        for (final key in AppIcons.placeIconKeys) {
          final result = await repo.create(
            name: key,
            address: '1 A St',
            icon: key,
          );
          expect(result.isOk, isTrue, reason: key);
        }
      });

      test('an unknown icon is a bad request on create and update', () async {
        final created = await repo.create(
          name: 'Gym',
          address: '1 A St',
          icon: 'rocket',
        );
        expect(created.errorOrNull, isA<BadRequestFailure>());
        expect(
          (created.errorOrNull! as BadRequestFailure).serverCode,
          kPlaceIconInvalid,
        );
        expect(await repo.getAll().then((r) => r.valueOrNull), isEmpty);

        final id = await create('Real');
        final stored = (await repo.getById(id)).valueOrNull!;
        final updated = await repo.update(stored.copyWith(icon: 'Rocket'));
        expect(
          (updated.errorOrNull! as BadRequestFailure).serverCode,
          kPlaceIconInvalid,
        );
        expect((await repo.getById(id)).valueOrNull!.icon, isNull);
      });

      test('update writes the icon and can clear it', () async {
        final id = await create('Gym');
        final stored = (await repo.getById(id)).valueOrNull!;
        final set = (await repo.update(stored.copyWith(icon: 'heart')))
            .valueOrNull!;
        expect(set.icon, 'heart');
        final cleared = (await repo.update(set.copyWith(icon: null)))
            .valueOrNull!;
        expect(cleared.icon, isNull);
        expect((await repo.getById(id)).valueOrNull!.icon, isNull);
      });

      test('V-PL-13: create(pin: true) appends a pin', () async {
        await pins.pin('shared-1', groupId: 'g');
        final place = (await repo.create(
          name: 'Gym',
          address: '1 A St',
          pin: true,
        )).valueOrNull!;
        expect(place.pinOrder, 2);
        expect(place.isPinned, isTrue);
        expect((await repo.getById(place.id)).valueOrNull!.pinOrder, 2);
      });

      test('create without pin leaves the place unpinned', () async {
        final place = (await repo.create(
          name: 'Gym',
          address: '1 A St',
        )).valueOrNull!;
        expect(place.pinOrder, isNull);
        expect(place.isPinned, isFalse);
      });

      test('a failed create(pin: true) leaves no pin', () async {
        final result = await repo.create(
          name: '',
          address: '1 A St',
          pin: true,
        );
        expect(result.isErr, isTrue);
        expect((await pins.watchPins().first).valueOrNull, isEmpty);
      });

      test('V-PL-17: delete removes the place and its pin', () async {
        final a = await create('a', pin: true);
        final b = await create('b', pin: true);
        expect((await repo.delete(a)).isOk, isTrue);
        expect((await pins.watchPins().first).valueOrNull, {b: 2});
      });

      test('V-PL-18: delete(keepPin: true) keeps the pin', () async {
        final a = await create('a', pin: true);
        expect((await repo.delete(a, keepPin: true)).isOk, isTrue);
        expect(await repo.getById(a).then((r) => r.valueOrNull), isNull);
        expect((await pins.watchPins().first).valueOrNull, {a: 1});
      });

      test('update ignores pinOrder and keeps the pin as it is', () async {
        final pinned = await create('a', pin: true);
        final loose = await create('b');
        final a = (await repo.getById(pinned)).valueOrNull!;
        final b = (await repo.getById(loose)).valueOrNull!;

        final updatedA = (await repo.update(
          a.copyWith(name: 'a2', pinOrder: null),
        )).valueOrNull!;
        final updatedB = (await repo.update(
          b.copyWith(name: 'b2', pinOrder: 9),
        )).valueOrNull!;

        expect(updatedA.pinOrder, 1);
        expect(updatedB.pinOrder, isNull);
        expect((await pins.watchPins().first).valueOrNull, {pinned: 1});
      });

      test('watchAll re-emits when a pin changes', () async {
        final id = await create('a');
        final emissions = <int?>[];
        final sub = repo.watchAll().listen(
          (r) => emissions.add(r.valueOrNull!.single.pinOrder),
        );
        addTearDown(sub.cancel);
        await Future<void>.delayed(Duration.zero);
        await pins.pin(id);
        await Future<void>.delayed(Duration.zero);
        await pins.unpin(id);
        await Future<void>.delayed(Duration.zero);
        expect(emissions, [null, 1, null]);
      });

      test('a pin made before the place existed shows on create', () async {
        // Shared place moved to private, or a pin kept by delete(keepPin).
        await pins.pin('keep-me', groupId: 'g');
        final place = (await repo.create(
          id: 'keep-me',
          name: 'Back',
          address: '1 A St',
        )).valueOrNull!;
        expect(place.pinOrder, 1);
        expect((await repo.getById('keep-me')).valueOrNull!.pinOrder, 1);
      });
    });
  }

  test('FakePlacePinsRepository mirrors the drift contract', () async {
    final fake = FakePlacePinsRepository()
      ..privatePlaceExists = (id) async => id == 'a' || id == 'b';
    expect((await fake.pin('a')).valueOrNull, 1);
    expect((await fake.pin('b')).valueOrNull, 2);
    expect((await fake.pin('a')).valueOrNull, 1);
    expect((await fake.pin('gone')).errorOrNull, isA<NotFoundFailure>());
    expect(fake.orderOf('gone'), isNull);
    await fake.unpinAll(['a', 'x']);
    expect((await fake.watchPins().first).valueOrNull, {'b': 2});
    expect((await fake.pin('')).errorOrNull, isA<BadRequestFailure>());
    fake.writeFailure = const AppFailure.storage();
    expect((await fake.pin('c')).errorOrNull, isA<StorageFailure>());
  });
}
