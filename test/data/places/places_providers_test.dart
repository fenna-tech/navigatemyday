import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_database_provider.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/drift_places_repository.dart';
import 'package:navigatemyday/data/places/google_address_search.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  final clock = FixedClock(DateTime.utc(2026, 11, 15, 8));

  group('placesRepositoryForFlavor', () {
    test('demo: the seeded fake, and the database is never opened', () async {
      var opened = false;
      final repo = placesRepositoryForFlavor(
        AppFlavor.demo,
        clock: clock,
        database: () {
          opened = true;
          return AppDatabase.inMemory();
        },
      );
      expect(repo, isA<FakePlacesRepository>());
      expect(opened, isFalse);
      expect((await repo.getAll()).valueOrNull, isNotEmpty);
    });

    for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
      test('${flavor.name}: the drift repository, starting empty', () async {
        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        final repo = placesRepositoryForFlavor(
          flavor,
          clock: clock,
          database: () => db,
        );
        expect(repo, isA<DriftPlacesRepository>());
        expect((await repo.getAll()).valueOrNull, isEmpty);
      });
    }
  });

  group('addressSearchForFlavor', () {
    test('demo: the fake, whatever the key', () {
      expect(
        addressSearchForFlavor(AppFlavor.demo, apiKey: 'k'),
        isA<FakeAddressSearch>(),
      );
      expect(
        addressSearchForFlavor(AppFlavor.demo, apiKey: ''),
        isA<FakeAddressSearch>(),
      );
    });

    test('no key (empty or blank): NoAddressSearch, never a crash', () async {
      for (final key in ['', '   ']) {
        final search = addressSearchForFlavor(AppFlavor.prod, apiKey: key);
        expect(search, isA<NoAddressSearch>(), reason: '"$key"');
        final result = await search.suggest(
          '742 ever',
          sessionToken: search.newSessionToken(),
        );
        expect(result.valueOrNull, isEmpty);
      }
    });

    test('with a key: the Google client', () {
      for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
        final search = addressSearchForFlavor(flavor, apiKey: ' k ');
        expect(search, isA<GooglePlacesAddressSearch>());
        (search as GooglePlacesAddressSearch).close();
      }
    });
  });

  test('the providers resolve under the default (dev) flavor', () async {
    final db = AppDatabase.inMemory();
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    // The tests run without --dart-define, so the flavor is dev and no key is
    // set: a drift repository over the overridden database, and no suggestions.
    expect(AppEnv.flavor, AppFlavor.dev);
    expect(
      container.read(placesRepositoryProvider),
      isA<DriftPlacesRepository>(),
    );
    expect(container.read(addressSearchProvider), isA<NoAddressSearch>());
  });
}
