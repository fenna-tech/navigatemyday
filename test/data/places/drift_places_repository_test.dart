import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/drift_place_pins_repository.dart';
import 'package:navigatemyday/data/places/drift_places_repository.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_pins_repository.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/places/places_repository.dart';
import 'package:navigatemyday/data/result.dart';

/// A [Clock] the test moves by assigning [value].
class _MutableClock implements Clock {
  _MutableClock(this.value);

  DateTime value;

  @override
  DateTime now() => value;
}

void main() {
  // Some tests open a second, deliberately broken database next to `db`.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late DriftPlacesRepository repo;
  late _MutableClock time;
  var nextId = 0;

  setUp(() {
    db = AppDatabase.inMemory();
    time = _MutableClock(DateTime.utc(2026, 11, 15, 8));
    nextId = 0;
    repo = DriftPlacesRepository(
      db,
      clock: time,
      newId: () => 'id-${++nextId}',
    );
  });
  tearDown(() => db.close());

  Future<SavedPlace> create(
    String name, {
    String address = '1 A St',
    String? id,
    bool pin = false,
  }) async {
    final result = await repo.create(
      id: id,
      name: name,
      address: address,
      pin: pin,
    );
    return result.valueOrNull!;
  }

  group('create', () {
    test(
      'stores a trimmed place with generated id and UTC timestamps',
      () async {
        final result = await repo.create(
          name: '  Home ',
          address: ' 742 Evergreen Ter ',
          lat: 42.36,
          lng: -71.05,
          googlePlaceId: 'ChIJ123',
          category: PlaceCategory.home,
          pin: true,
          siriPhrase: ' Take me home ',
        );
        final place = result.valueOrNull!;
        expect(place.id, 'id-1');
        expect(place.name, 'Home');
        expect(place.address, '742 Evergreen Ter');
        expect(place.lat, 42.36);
        expect(place.lng, -71.05);
        expect(place.googlePlaceId, 'ChIJ123');
        expect(place.category, PlaceCategory.home);
        expect(place.pinOrder, 1);
        expect(place.siriPhrase, 'Take me home');
        expect(place.createdAt, DateTime.utc(2026, 11, 15, 8));
        expect(place.createdAt.isUtc, isTrue);
        expect(place.updatedAt, place.createdAt);

        // The stored row equals what was returned.
        expect((await repo.getById('id-1')).valueOrNull, place);
      },
    );

    test('uses the real UUID v4 generator by default', () async {
      final real = DriftPlacesRepository(
        db,
        clock: FixedClock(DateTime.utc(2026)),
      );
      final place = (await real.create(name: 'a', address: 'b')).valueOrNull!;
      expect(
        place.id,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    });

    test('converts a local clock reading to UTC', () async {
      final local = DateTime(2026, 11, 15, 8);
      final r = DriftPlacesRepository(db, clock: FixedClock(local));
      final place = (await r.create(name: 'a', address: 'b')).valueOrNull!;
      expect(place.createdAt.isUtc, isTrue);
      expect(place.createdAt.isAtSameMomentAs(local), isTrue);
    });

    test('keeps a given id (move flow)', () async {
      final place = await create('Gym', id: ' my-uuid ');
      expect(place.id, 'my-uuid');
    });

    test('a duplicate id is a conflict and changes nothing', () async {
      await create('Gym', id: 'dup');
      final result = await repo.create(id: 'dup', name: 'Other', address: 'x');
      expect(result.errorOrNull, isA<ConflictFailure>());
      final all = (await repo.getAll()).valueOrNull!;
      expect(all.single.name, 'Gym');
    });

    test('blank given id is badRequest', () async {
      final result = await repo.create(id: ' ', name: 'a', address: 'b');
      expect(result.errorOrNull?.serverCode, kPlaceIdInvalid);
    });

    test('blank phrase stores null', () async {
      final place = (await repo.create(
        name: 'a',
        address: 'b',
        siriPhrase: '   ',
      )).valueOrNull!;
      expect(place.siriPhrase, isNull);
    });

    test(
      'validation: name 1..120, address 1..400 (badRequest, nothing stored)',
      () async {
        Future<AppFailure?> fail(String name, String address) async =>
            (await repo.create(name: name, address: address)).errorOrNull;

        expect(await fail('', 'a'), isA<BadRequestFailure>());
        expect((await fail('   ', 'a'))?.serverCode, kPlaceNameInvalid);
        expect((await fail('n' * 121, 'a'))?.serverCode, kPlaceNameInvalid);
        expect((await fail('a', ''))?.serverCode, kPlaceAddressInvalid);
        expect((await fail('a', ' '))?.serverCode, kPlaceAddressInvalid);
        expect((await fail('a', 'x' * 401))?.serverCode, kPlaceAddressInvalid);
        expect((await repo.getAll()).valueOrNull, isEmpty);

        expect(await fail('n' * 120, 'x' * 400), isNull);
      },
    );

    test('coordinates: one without the other is badRequest', () async {
      final result = await repo.create(name: 'a', address: 'b', lat: 1);
      expect(result.errorOrNull?.serverCode, kPlaceCoordinatesInvalid);
    });
  });

  group('coordinatesFetchedAt (Google 30-day policy)', () {
    test('create with coordinates and a place id stamps now (UTC)', () async {
      final place = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
        googlePlaceId: 'pid',
      )).valueOrNull!;
      expect(place.coordinatesFetchedAt, time.value);
      expect(place.coordinatesFetchedAt!.isUtc, isTrue);
      expect((await repo.getById(place.id)).valueOrNull, place);
    });

    test('coordinates without a place id, or a place id without coordinates, are not stamped', () async {
      final noId = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
      )).valueOrNull!;
      final noCoords = (await repo.create(
        name: 'a',
        address: 'b',
        googlePlaceId: 'pid',
      )).valueOrNull!;
      expect(noId.coordinatesFetchedAt, isNull);
      expect(noCoords.coordinatesFetchedAt, isNull);
    });

    test('update ignores the value passed in and keeps the stored stamp when nothing changed', () async {
      final original = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
        googlePlaceId: 'pid',
      )).valueOrNull!;
      time.value = DateTime.utc(2026, 12, 25);
      final renamed = (await repo.update(
        original.copyWith(name: 'c', coordinatesFetchedAt: DateTime.utc(2000)),
      )).valueOrNull!;
      expect(renamed.coordinatesFetchedAt, original.coordinatesFetchedAt);
      expect(
        (await repo.getById(original.id)).valueOrNull!.coordinatesFetchedAt,
        original.coordinatesFetchedAt,
      );
    });

    test(
      'update restamps when Google coordinates or the place id change',
      () async {
        final original = (await repo.create(
          name: 'a',
          address: 'b',
          lat: 1,
          lng: 2,
          googlePlaceId: 'pid',
        )).valueOrNull!;
        time.value = DateTime.utc(2026, 12, 25);
        final moved = (await repo.update(
          original.copyWith(lat: 3, lng: 4, googlePlaceId: 'pid2'),
        )).valueOrNull!;
        expect(moved.coordinatesFetchedAt, DateTime.utc(2026, 12, 25));
      },
    );

    test('update clears the stamp when the coordinates are cleared', () async {
      final original = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
        googlePlaceId: 'pid',
      )).valueOrNull!;
      final cleared = (await repo.update(
        original.copyWith(lat: null, lng: null, googlePlaceId: null),
      )).valueOrNull!;
      expect(cleared.coordinatesFetchedAt, isNull);
    });

    test('update on a place with typed-in coordinates (no place id) stays unstamped', () async {
      final original = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
      )).valueOrNull!;
      final renamed = (await repo.update(original.copyWith(name: 'c')))
          .valueOrNull!;
      expect(renamed.coordinatesFetchedAt, isNull);
    });

    test('updateCoordinates stores new coordinates, stamps now, keeps updatedAt and the rest', () async {
      final original = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
        googlePlaceId: 'pid',
        siriPhrase: 'x',
      )).valueOrNull!;
      time.value = DateTime.utc(2026, 12, 25);
      final refreshed = (await repo.updateCoordinates(
        original.id,
        lat: 5,
        lng: 6,
      )).valueOrNull!;
      expect(refreshed.lat, 5);
      expect(refreshed.lng, 6);
      expect(refreshed.coordinatesFetchedAt, DateTime.utc(2026, 12, 25));
      expect(refreshed.updatedAt, original.updatedAt);
      expect(refreshed.address, 'b');
      expect(refreshed.googlePlaceId, 'pid');
      expect(refreshed.siriPhrase, 'x');
      expect((await repo.getById(original.id)).valueOrNull, refreshed);
    });

    test('updateCoordinates with nulls clears lat, lng and the stamp but keeps address and place id', () async {
      final original = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
        googlePlaceId: 'pid',
      )).valueOrNull!;
      final cleared = (await repo.updateCoordinates(
        original.id,
        lat: null,
        lng: null,
      )).valueOrNull!;
      expect(cleared.lat, isNull);
      expect(cleared.lng, isNull);
      expect(cleared.coordinatesFetchedAt, isNull);
      expect(cleared.address, 'b');
      expect(cleared.googlePlaceId, 'pid');
      expect((await repo.getById(original.id)).valueOrNull, cleared);
    });

    test('updateCoordinates: missing id is notFound, bad coordinates are badRequest', () async {
      expect(
        (await repo.updateCoordinates('nope', lat: 1, lng: 2)).errorOrNull,
        isA<NotFoundFailure>(),
      );
      final place = await create('a');
      expect(
        (await repo.updateCoordinates(
          place.id,
          lat: 1,
          lng: null,
        )).errorOrNull?.serverCode,
        kPlaceCoordinatesInvalid,
      );
      expect(
        (await repo.updateCoordinates(
          place.id,
          lat: 99,
          lng: 0,
        )).errorOrNull?.serverCode,
        kPlaceCoordinatesInvalid,
      );
    });
  });

  group('read', () {
    test('getAll on an empty database is Ok([])', () async {
      expect((await repo.getAll()).valueOrNull, isEmpty);
    });

    test('getById of a missing id is Ok(null)', () async {
      final result = await repo.getById('missing');
      expect(result.isOk, isTrue);
      expect(result.valueOrNull, isNull);
    });

    test('orders by createdAt, then id (P-R2 tiebreak, Q1)', () async {
      await create('Same', id: 'b');
      await create('Same', id: 'a'); // same instant: id decides
      time.value = DateTime.utc(2026, 11, 15, 7);
      await create('Same', id: 'z'); // earlier createdAt: first
      time.value = DateTime.utc(2026, 11, 15, 9);
      await create('same', id: '0'); // later: last

      final ids = (await repo.getAll()).valueOrNull!.map((p) => p.id).toList();
      expect(ids, ['z', 'a', 'b', '0']);
    });

    test(
      'a database that cannot open is a storage failure, never a throw',
      () async {
        final broken = AppDatabase(
          NativeDatabase.memory(setup: (_) => throw StateError('no disk')),
        );
        addTearDown(broken.close);
        final r = DriftPlacesRepository(broken, clock: time);

        expect((await r.getAll()).errorOrNull, isA<StorageFailure>());
        expect((await r.getById('a')).errorOrNull, isA<StorageFailure>());
        expect(
          (await r.create(name: 'a', address: 'b')).errorOrNull,
          isA<StorageFailure>(),
        );
        expect(
          (await r.update(
            SavedPlace(
              id: 'a',
              name: 'a',
              address: 'b',
              createdAt: DateTime.utc(2026),
              updatedAt: DateTime.utc(2026),
            ),
          )).errorOrNull,
          isA<StorageFailure>(),
        );
        expect((await r.delete('a')).errorOrNull, isA<StorageFailure>());
      },
    );

    test(
      'the storage failure keeps only the error type, not its text',
      () async {
        final broken = AppDatabase(
          NativeDatabase.memory(
            setup: (_) => throw StateError('secret address 1 Main St'),
          ),
        );
        addTearDown(broken.close);
        final failure = (await DriftPlacesRepository(
          broken,
        ).getAll()).errorOrNull!;
        expect(failure.debugMessage, isNot(contains('Main St')));
        expect(failure.toString(), 'StorageFailure');
      },
    );

    test('watchAll reports a read error as Err and does not throw', () async {
      final broken = AppDatabase(
        NativeDatabase.memory(setup: (_) => throw StateError('no disk')),
      );
      addTearDown(broken.close);
      final first = await DriftPlacesRepository(broken).watchAll().first;
      expect(first.errorOrNull, isA<StorageFailure>());
    });
  });

  group('update', () {
    test(
      'replaces the editable fields, bumps updatedAt, keeps createdAt',
      () async {
        final original = await create('Gym');
        time.value = DateTime.utc(2026, 11, 15, 10);

        final result = await repo.update(
          original.copyWith(
            name: '  Gym 2 ',
            address: ' 2 B St ',
            category: PlaceCategory.fitness,
            siriPhrase: 'Take me to Gym',
            lat: 1,
            lng: 2,
            googlePlaceId: 'pid',
          ),
        );
        final updated = result.valueOrNull!;
        expect(updated.id, original.id);
        expect(updated.name, 'Gym 2');
        expect(updated.address, '2 B St');
        expect(updated.isPinned, isFalse);
        expect(updated.category, PlaceCategory.fitness);
        expect(updated.siriPhrase, 'Take me to Gym');
        expect(updated.createdAt, original.createdAt);
        expect(updated.updatedAt, DateTime.utc(2026, 11, 15, 10));
        expect((await repo.getById(original.id)).valueOrNull, updated);
      },
    );

    test('can clear phrase, coordinates and place id', () async {
      final original = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
        googlePlaceId: 'pid',
        siriPhrase: 'x',
      )).valueOrNull!;
      final updated = (await repo.update(
        original.copyWith(
          lat: null,
          lng: null,
          googlePlaceId: null,
          siriPhrase: null,
        ),
      )).valueOrNull!;
      expect(updated.lat, isNull);
      expect(updated.lng, isNull);
      expect(updated.googlePlaceId, isNull);
      expect(updated.siriPhrase, isNull);
      expect((await repo.getById(original.id)).valueOrNull, updated);
    });

    test('createdAt in the argument is ignored', () async {
      final original = await create('a');
      final updated = (await repo.update(
        original.copyWith(createdAt: DateTime.utc(2000)),
      )).valueOrNull!;
      expect(updated.createdAt, original.createdAt);
    });

    test('a missing id is notFound', () async {
      final ghost = SavedPlace(
        id: 'ghost',
        name: 'a',
        address: 'b',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      expect((await repo.update(ghost)).errorOrNull, isA<NotFoundFailure>());
    });

    test(
      'invalid fields are badRequest and the stored row is unchanged',
      () async {
        final original = await create('Gym');
        final result = await repo.update(original.copyWith(name: ' '));
        expect(result.errorOrNull?.serverCode, kPlaceNameInvalid);
        final blankAddress = await repo.update(original.copyWith(address: ''));
        expect(blankAddress.errorOrNull?.serverCode, kPlaceAddressInvalid);
        expect((await repo.getById(original.id)).valueOrNull, original);
      },
    );
  });

  group('delete', () {
    test('removes the place', () async {
      final a = await create('a');
      await create('b');
      expect((await repo.delete(a.id)).isOk, isTrue);
      final names = (await repo.getAll()).valueOrNull!.map((p) => p.name);
      expect(names, ['b']);
    });

    test('deleting a missing id is Ok (idempotent)', () async {
      expect((await repo.delete('nope')).isOk, isTrue);
      expect((await repo.delete('nope')).isOk, isTrue);
    });
  });

  test(
    'places survive closing and reopening the database file (P-R44)',
    () async {
      final dir = Directory.systemTemp.createTempSync('places_db_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/app.sqlite');

      final first = AppDatabase(NativeDatabase(file));
      final created = (await DriftPlacesRepository(
        first,
        clock: time,
        newId: () => 'persisted',
      ).create(name: 'Home', address: '1 A St', pin: true)).valueOrNull!;
      await first.close();

      final second = AppDatabase(NativeDatabase(file));
      addTearDown(second.close);
      final reread = (await DriftPlacesRepository(
        second,
      ).getAll()).valueOrNull!;
      expect(reread, [created]);
    },
  );

  group('watchAll', () {
    test('emits the current list, then again after every write', () async {
      final emissions = <List<String>>[];
      final sub = repo.watchAll().listen((result) {
        emissions.add(result.valueOrNull!.map((p) => p.name).toList());
      });
      addTearDown(sub.cancel);

      await pumpEventQueue();
      expect(emissions, [<String>[]]);

      final a = await create('a');
      await pumpEventQueue();
      expect(emissions.last, ['a']);

      time.value = DateTime.utc(2026, 11, 15, 9);
      await create('b');
      await pumpEventQueue();
      expect(emissions.last, ['a', 'b']);

      await repo.update(a.copyWith(name: 'a2'));
      await pumpEventQueue();
      expect(emissions.last, ['a2', 'b']);

      await repo.delete(a.id);
      await pumpEventQueue();
      expect(emissions.last, ['b']);
    });

    test('a failed write emits nothing new', () async {
      final emissions = <Object>[];
      final sub = repo.watchAll().listen(emissions.add);
      addTearDown(sub.cancel);
      await pumpEventQueue();
      final before = emissions.length;

      await repo.create(name: ' ', address: 'x'); // rejected
      await pumpEventQueue();
      expect(emissions.length, before);
    });

    test(
      'a late subscriber gets the stored places as its first emission',
      () async {
        await create('a');
        final first = await repo.watchAll().first;
        expect(first, isA<Ok<List<SavedPlace>, AppFailure>>());
      },
    );
  });

  // P-R38 leftover: a private copy whose id is also a shared place.
  for (final kind in ['drift', 'fake']) {
    group('delete keeps a shared pin with the same id ($kind)', () {
      late PlacesRepository places;
      late PlacePinsRepository pins;
      setUp(() {
        final clock = FixedClock(DateTime.utc(2026, 11, 15, 8));
        if (kind == 'drift') {
          places = DriftPlacesRepository(db, clock: clock);
          pins = DriftPlacePinsRepository(db);
        } else {
          final fake = FakePlacesRepository(clock: clock);
          places = fake;
          pins = fake.pins;
        }
      });

      Future<Map<String, int>> current() async =>
          (await pins.watchPins().first).valueOrNull!;

      test('a pin with a group survives the private delete', () async {
        await places.create(id: 'same', name: 'Same', address: '1 A St');
        await pins.pin('same', groupId: 'g1');
        expect((await places.delete('same')).isOk, isTrue);
        expect(await places.getById('same').then((r) => r.valueOrNull), isNull);
        expect(await current(), {'same': 1});
      });

      test('a private pin still goes with its place (V-PL-17)', () async {
        await places.create(
          id: 'mine',
          name: 'Mine',
          address: '1 A St',
          pin: true,
        );
        expect((await places.delete('mine')).isOk, isTrue);
        expect(await current(), isEmpty);
      });
    });
  }
}
