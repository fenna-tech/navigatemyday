import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_coordinate_refresher.dart';
import 'package:navigatemyday/data/result.dart';

class _MutableClock implements Clock {
  _MutableClock(this.value);

  DateTime value;

  @override
  DateTime now() => value;
}

class _ThrowingRepository extends FakePlacesRepository {
  @override
  Future<Result<List<SavedPlace>, AppFailure>> getAll() =>
      throw StateError('boom');
}

class _ThrowingSearch extends FakeAddressSearch {
  @override
  Future<Result<AddressDetails, AppFailure>> details(
    String placeId, {
    required String sessionToken,
    String? languageCode,
    dynamic cancelToken,
  }) => throw StateError('boom');
}

void main() {
  final fetched = DateTime.utc(2026, 1, 1);
  late _MutableClock clock;
  late FakePlacesRepository repo;
  late FakeAddressSearch search;
  late PlaceCoordinateRefresher refresher;

  setUp(() {
    clock = _MutableClock(fetched);
    repo = FakePlacesRepository(clock: clock, newId: () => 'unused');
    search = FakeAddressSearch();
    refresher = PlaceCoordinateRefresher(
      repository: repo,
      search: search,
      clock: clock,
    );
  });

  /// A place with Google coordinates fetched at [fetched] (the clock's start).
  Future<SavedPlace> googlePlace(
    String id, {
    String placeId = 'fake-place-2',
  }) async {
    final result = await repo.create(
      id: id,
      name: 'Place $id',
      address: 'Address $id',
      lat: 1,
      lng: 2,
      googlePlaceId: placeId,
    );
    return result.valueOrNull!;
  }

  Future<SavedPlace> stored(String id) async =>
      (await repo.getById(id)).valueOrNull!;

  test('coordinates 31 days old are renewed through Place Details', () async {
    await googlePlace('a');
    clock.value = fetched.add(const Duration(days: 31));

    await refresher.refreshExpired();

    final place = await stored('a');
    final expected = FakeAddressSearch.coordinatesFor(2);
    expect(place.lat, expected.lat);
    expect(place.lng, expected.lng);
    expect(place.coordinatesFetchedAt, clock.value);
    expect(place.address, 'Address a');
    expect(place.googlePlaceId, 'fake-place-2');
    expect(search.detailsCalls.single.placeId, 'fake-place-2');
    expect(
      search.detailsCalls.single.sessionToken,
      startsWith('fake-session-'),
    );
  });

  test('the 30-day mark counts as expired, 29 days does not', () async {
    await googlePlace('a');
    clock.value = fetched.add(const Duration(days: 29, hours: 23));
    await refresher.refreshExpired();
    expect(search.detailsCalls, isEmpty);
    expect((await stored('a')).lat, 1);

    clock.value = fetched.add(const Duration(days: 30));
    await refresher.refreshExpired();
    expect(search.detailsCalls, hasLength(1));
  });

  test('places without a stamp or a place id never expire', () async {
    await repo.create(id: 'typed', name: 'a', address: 'b', lat: 1, lng: 2);
    await repo.create(id: 'text', name: 'a', address: 'b');
    await repo.create(
      id: 'idonly',
      name: 'a',
      address: 'b',
      googlePlaceId: 'p',
    );
    clock.value = fetched.add(const Duration(days: 400));

    await refresher.refreshExpired();

    expect(search.detailsCalls, isEmpty);
    expect((await stored('typed')).lat, 1);
  });

  group(
    'a failed refresh clears the coordinates, keeping address and place id',
    () {
      Future<void> expectCleared(
        AddressSearch s, {
        String placeId = 'fake-place-2',
      }) async {
        final r = PlaceCoordinateRefresher(
          repository: repo,
          search: s,
          clock: clock,
        );
        await googlePlace('a', placeId: placeId);
        clock.value = fetched.add(const Duration(days: 40));
        await r.refreshExpired();
        final place = await stored('a');
        expect(place.lat, isNull);
        expect(place.lng, isNull);
        expect(place.coordinatesFetchedAt, isNull);
        expect(place.address, 'Address a');
        expect(place.googlePlaceId, placeId);
      }

      test('offline', () async {
        search.detailsFailure = const AppFailure.offline();
        await expectCleared(search);
      });

      test('quota or server error', () async {
        search.detailsFailure = const AppFailure.server(statusCode: 429);
        await expectCleared(search);
      });

      test('place id no longer exists (not found)', () async {
        await expectCleared(search, placeId: 'fake-place-999');
      });

      test('no key (NoAddressSearch)', () async {
        await expectCleared(const NoAddressSearch());
      });

      test('Details throws unexpectedly', () async {
        await expectCleared(_ThrowingSearch());
      });
    },
  );

  test('a place is tried at most once in 24 hours, then again', () async {
    await googlePlace('a');
    clock.value = fetched.add(const Duration(days: 31));
    // The write fails, so the place stays expired and would be retried.
    repo.writeFailure = const AppFailure.storage();

    await refresher.refreshExpired();
    expect(search.detailsCalls, hasLength(1));

    clock.value = clock.value.add(const Duration(hours: 23));
    await refresher.refreshExpired();
    expect(search.detailsCalls, hasLength(1));

    clock.value = clock.value.add(const Duration(hours: 1));
    await refresher.refreshExpired();
    expect(search.detailsCalls, hasLength(2));
  });

  test('overlapping calls share one run', () async {
    await googlePlace('a');
    clock.value = fetched.add(const Duration(days: 31));
    search.delay = const Duration(milliseconds: 5);

    await Future.wait([refresher.refreshExpired(), refresher.refreshExpired()]);

    expect(search.detailsCalls, hasLength(1));
    expect((await stored('a')).coordinatesFetchedAt, clock.value);
  });

  test('refreshes several places and leaves fresh ones alone', () async {
    await googlePlace('old1', placeId: 'fake-place-1');
    await googlePlace('old2', placeId: 'fake-place-3');
    clock.value = fetched.add(const Duration(days: 20));
    await googlePlace('fresh', placeId: 'fake-place-4');
    clock.value = fetched.add(const Duration(days: 35));

    await refresher.refreshExpired();

    expect(search.detailsCalls.map((c) => c.placeId), [
      'fake-place-1',
      'fake-place-3',
    ]);
    expect((await stored('fresh')).lat, 1);
  });

  test(
    'never throws: a failing repository read or write is swallowed',
    () async {
      await PlaceCoordinateRefresher(
        repository: _ThrowingRepository(),
        search: search,
        clock: clock,
      ).refreshExpired();

      await googlePlace('a');
      clock.value = fetched.add(const Duration(days: 31));
      repo.readFailure = const AppFailure.storage();
      await refresher.refreshExpired();
      expect(search.detailsCalls, isEmpty);

      repo.readFailure = null;
      repo.writeFailure = const AppFailure.storage();
      await refresher.refreshExpired();
      // Reaching here without an exception is the assertion.
    },
  );

  test('runs again after the previous run finished', () async {
    await googlePlace('a');
    clock.value = fetched.add(const Duration(days: 31));
    await refresher.refreshExpired();
    await googlePlace('b', placeId: 'fake-place-1');
    clock.value = clock.value.add(const Duration(days: 31));
    await refresher.refreshExpired();
    // 'a' is expired again (31 days after its renewal) and 'b' is too.
    expect(search.detailsCalls.map((c) => c.placeId), [
      'fake-place-2',
      'fake-place-2',
      'fake-place-1',
    ]);
  });
}
