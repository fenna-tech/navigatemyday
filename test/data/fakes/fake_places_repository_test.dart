import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/sample_places.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';

void main() {
  final now = DateTime.utc(2026, 11, 15, 8);
  group('sample places', () {
    test(
      'the demo has Home, Gym and Pharmacy (Oak Clinic is the shared one)',
      () {
        final places = buildSamplePlaces(now);
        expect(places.map((p) => p.id), [
          'place-home',
          'place-gym',
          'place-pharmacy',
        ]);
        expect(places.first.isPinned, isTrue);
        expect(places.first.address, '742 Evergreen Ter');
      },
    );

    test('includeOakClinic adds the fourth legacy place at 450 Oak Ave', () {
      final places = buildSamplePlaces(now, includeOakClinic: true);
      expect(places.map((p) => p.name), contains('Oak Clinic'));
      expect(
        places.singleWhere((p) => p.name == 'Oak Clinic').address,
        '450 Oak Ave',
      );
    });

    test('timestamps are UTC and strictly ordered', () {
      final places = buildSamplePlaces(now, includeOakClinic: true);
      expect(places.every((p) => p.createdAt.isUtc), isTrue);
      for (var i = 1; i < places.length; i++) {
        expect(places[i].createdAt.isAfter(places[i - 1].createdAt), isTrue);
      }
    });
  });

  group('FakePlacesRepository', () {
    late FakePlacesRepository repo;
    var nextId = 0;

    setUp(() {
      nextId = 0;
      repo = FakePlacesRepository(
        clock: FixedClock(now),
        newId: () => 'id-${++nextId}',
      );
    });

    test('demo() is seeded with the sample places', () async {
      final demo = FakePlacesRepository.demo(clock: FixedClock(now));
      final all = (await demo.getAll()).valueOrNull!;
      expect(all.map((p) => p.name), ['Home', 'Gym', 'Downtown Pharmacy']);
    });

    test('starts empty', () async {
      expect((await repo.getAll()).valueOrNull, isEmpty);
    });

    test('create, update, delete follow the drift contract', () async {
      final created = (await repo.create(
        name: ' Gym ',
        address: ' 1 A St ',
        siriPhrase: ' ',
      )).valueOrNull!;
      expect(created.id, 'id-1');
      expect(created.name, 'Gym');
      expect(created.siriPhrase, isNull);
      expect(created.createdAt, now);

      final updated = (await repo.update(created.copyWith(isPinned: true)))
          .valueOrNull!;
      expect(updated.isPinned, isTrue);
      expect((await repo.getById('id-1')).valueOrNull, updated);

      expect((await repo.delete('id-1')).isOk, isTrue);
      expect((await repo.delete('id-1')).isOk, isTrue);
      expect((await repo.getById('id-1')).valueOrNull, isNull);
    });

    test('validation and failure kinds match the drift repository', () async {
      expect(
        (await repo.create(name: ' ', address: 'a')).errorOrNull?.serverCode,
        kPlaceNameInvalid,
      );
      expect(
        (await repo.create(name: 'a', address: '')).errorOrNull?.serverCode,
        kPlaceAddressInvalid,
      );
      await repo.create(id: 'x', name: 'a', address: 'b');
      expect(
        (await repo.create(id: 'x', name: 'a', address: 'b')).errorOrNull,
        isA<ConflictFailure>(),
      );
      final ghost = SavedPlace(
        id: 'ghost',
        name: 'a',
        address: 'b',
        createdAt: now,
        updatedAt: now,
      );
      expect((await repo.update(ghost)).errorOrNull, isA<NotFoundFailure>());
    });

    test('coordinatesFetchedAt follows the drift rules', () async {
      final created = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
        googlePlaceId: 'pid',
      )).valueOrNull!;
      expect(created.coordinatesFetchedAt, now);
      final typed = (await repo.create(
        name: 'a',
        address: 'b',
        lat: 1,
        lng: 2,
      )).valueOrNull!;
      expect(typed.coordinatesFetchedAt, isNull);

      final cleared = (await repo.updateCoordinates(
        created.id,
        lat: null,
        lng: null,
      )).valueOrNull!;
      expect(cleared.lat, isNull);
      expect(cleared.coordinatesFetchedAt, isNull);
      expect(cleared.googlePlaceId, 'pid');
      expect(
        (await repo.updateCoordinates('nope', lat: 1, lng: 2)).errorOrNull,
        isA<NotFoundFailure>(),
      );
      expect(
        (await repo.updateCoordinates(
          created.id,
          lat: 1,
          lng: null,
        )).errorOrNull,
        isA<BadRequestFailure>(),
      );
    });

    test('watchAll emits now and after every write', () async {
      final emissions = <List<String>>[];
      final sub = repo.watchAll().listen(
        (r) => emissions.add(r.valueOrNull!.map((p) => p.name).toList()),
      );
      addTearDown(sub.cancel);
      await pumpEventQueue();
      expect(emissions, [<String>[]]);

      final a = (await repo.create(name: 'a', address: 'x')).valueOrNull!;
      await pumpEventQueue();
      expect(emissions.last, ['a']);

      await repo.update(a.copyWith(name: 'a2'));
      await pumpEventQueue();
      expect(emissions.last, ['a2']);

      await repo.delete(a.id);
      await pumpEventQueue();
      expect(emissions.last, isEmpty);
    });

    test('writeFailure fails every write and changes nothing', () async {
      repo.writeFailure = const AppFailure.storage();
      expect(
        (await repo.create(name: 'a', address: 'b')).errorOrNull,
        isA<StorageFailure>(),
      );
      expect((await repo.delete('x')).errorOrNull, isA<StorageFailure>());
      repo.writeFailure = null;
      expect((await repo.getAll()).valueOrNull, isEmpty);
    });

    test('readFailure is emitted to listeners and returned by reads', () async {
      final emissions = <bool>[];
      final sub = repo.watchAll().listen((r) => emissions.add(r.isErr));
      addTearDown(sub.cancel);
      await pumpEventQueue();

      repo.readFailure = const AppFailure.storage();
      await pumpEventQueue();
      expect(emissions, [false, true]);
      expect((await repo.getAll()).errorOrNull, isA<StorageFailure>());

      repo.readFailure = null;
      await pumpEventQueue();
      expect(emissions.last, isFalse);
    });
  });

  group('FakeAddressSearch', () {
    late FakeAddressSearch search;
    setUp(() => search = FakeAddressSearch());

    test('fewer than 2 characters gives nothing', () async {
      final token = search.newSessionToken();
      expect(
        (await search.suggest('a', sessionToken: token)).valueOrNull,
        isEmpty,
      );
      expect(
        (await search.suggest(' ', sessionToken: token)).valueOrNull,
        isEmpty,
      );
    });

    test('matches the pool case-insensitively, at most 5', () async {
      final token = search.newSessionToken();
      final boston = (await search.suggest(
        'BOSTON',
        sessionToken: token,
      )).valueOrNull!;
      expect(boston, hasLength(5));
      final oak = (await search.suggest(
        'oak ave',
        sessionToken: token,
      )).valueOrNull!;
      expect(oak.single.fullText, '450 Oak Ave, Boston, MA');
      expect(oak.single.primaryText, '450 Oak Ave');
      expect(oak.single.secondaryText, 'Boston, MA');
    });

    test('session tokens are distinct and deterministic', () {
      expect(search.newSessionToken(), 'fake-session-1');
      expect(search.newSessionToken(), 'fake-session-2');
    });

    test('details returns the address with fixed coordinates', () async {
      final token = search.newSessionToken();
      final oak = (await search.suggest(
        'oak ave',
        sessionToken: token,
      )).valueOrNull!;
      final details = (await search.details(
        oak.single.placeId,
        sessionToken: token,
      )).valueOrNull!;
      expect(details.formattedAddress, '450 Oak Ave, Boston, MA');
      final expected = FakeAddressSearch.coordinatesFor(2);
      expect(details.lat, expected.lat);
      expect(details.lng, expected.lng);
      expect(search.detailsCalls.single.sessionToken, token);
      expect(
        (await search.details('nope', sessionToken: token)).errorOrNull,
        isA<NotFoundFailure>(),
      );
    });

    test('can be told to fail', () async {
      search.suggestFailure = const AppFailure.offline();
      search.detailsFailure = const AppFailure.timeout();
      final token = search.newSessionToken();
      expect(
        (await search.suggest('boston', sessionToken: token)).errorOrNull,
        isA<OfflineFailure>(),
      );
      expect(
        (await search.details('fake-place-0', sessionToken: token)).errorOrNull,
        isA<TimeoutFailure>(),
      );
    });

    test('a cancelled call returns the quiet failure', () async {
      final cancel = CancelToken()..cancel();
      final token = search.newSessionToken();
      final result = await search.suggest(
        'boston',
        sessionToken: token,
        cancelToken: cancel,
      );
      expect(result.errorOrNull!.debugMessage, 'cancelled');
    });

    test('records calls for assertions', () async {
      final token = search.newSessionToken();
      await search.suggest('bos', sessionToken: token, languageCode: 'en');
      expect(search.suggestCalls.single.languageCode, 'en');
      expect(search.suggestCalls.single.query, 'bos');
    });
  });
}
