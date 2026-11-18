import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_database_provider.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/drift_places_repository.dart';
import 'package:navigatemyday/data/places/google_address_search.dart';
import 'package:navigatemyday/data/places/google_app_identity.dart';
import 'package:navigatemyday/data/places/place_coordinate_refresher.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:riverpod/riverpod.dart';

import '../../support/override_utils.dart';

void main() {
  // Several tests create an in-memory database each.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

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
    const keys = (ios: 'ios-key', android: 'android-key');
    const noKeys = (ios: '', android: '');

    test('demo: the fake, whatever the keys or platform', () {
      for (final platform in PlacesPlatform.values) {
        expect(
          addressSearchForFlavor(
            AppFlavor.demo,
            platform: platform,
            keys: keys,
          ),
          isA<FakeAddressSearch>(),
        );
        expect(
          addressSearchForFlavor(
            AppFlavor.demo,
            platform: platform,
            keys: noKeys,
          ),
          isA<FakeAddressSearch>(),
        );
      }
    });

    test('picks the key of the running platform', () {
      expect(placesApiKeyFor(PlacesPlatform.ios, keys), 'ios-key');
      expect(placesApiKeyFor(PlacesPlatform.android, keys), 'android-key');
      expect(placesApiKeyFor(PlacesPlatform.other, keys), '');
      expect(
        placesApiKeyFor(PlacesPlatform.ios, (ios: ' k ', android: '')),
        'k',
      );
    });

    test(
      'an empty or blank key for the running platform: NoAddressSearch',
      () async {
        const onlyIos = (ios: 'ios-key', android: '  ');
        const onlyAndroid = (ios: '', android: 'android-key');
        final cases = [
          (PlacesPlatform.android, onlyIos),
          (PlacesPlatform.ios, onlyAndroid),
          (PlacesPlatform.ios, noKeys),
          (PlacesPlatform.android, noKeys),
          (PlacesPlatform.other, keys),
        ];
        for (final (platform, k) in cases) {
          final search = addressSearchForFlavor(
            AppFlavor.prod,
            platform: platform,
            keys: k,
          );
          expect(search, isA<NoAddressSearch>(), reason: '$platform $k');
          final result = await search.suggest(
            '742 ever',
            sessionToken: search.newSessionToken(),
          );
          expect(result.valueOrNull, isEmpty);
        }
      },
    );

    test('with a key: the Google client', () {
      for (final platform in [PlacesPlatform.ios, PlacesPlatform.android]) {
        final search = addressSearchForFlavor(
          AppFlavor.prod,
          platform: platform,
          keys: keys,
        );
        expect(search, isA<GooglePlacesAddressSearch>());
        (search as GooglePlacesAddressSearch).close();
      }
    });
  });

  group('providers', () {
    test('resolve under the default (dev) flavor', () async {
      final db = AppDatabase.inMemory();
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          appDatabaseProvider.overrideWithValue(db),
          placesApiKeysProvider.overrideWithValue((ios: '', android: '')),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);

      // Tests run without --dart-define, so the flavor is dev.
      expect(AppEnv.flavor, AppFlavor.dev);
      expect(
        container.read(placesRepositoryProvider),
        isA<DriftPlacesRepository>(),
      );
      expect(container.read(addressSearchProvider), isA<NoAddressSearch>());
      expect(
        container.read(placeCoordinateRefresherProvider),
        isA<PlaceCoordinateRefresher>(),
      );
    });

    test('the platform and keys are injectable', () {
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          appDatabaseProvider.overrideWithValue(AppDatabase.inMemory()),
          placesPlatformProvider.overrideWithValue(PlacesPlatform.android),
          placesApiKeysProvider.overrideWithValue((
            ios: 'ios-key',
            android: 'android-key',
          )),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      expect(
        container.read(addressSearchProvider),
        isA<GooglePlacesAddressSearch>(),
      );

      final onIos = ProviderContainer(
        overrides: dedupeOverrides([
          appDatabaseProvider.overrideWithValue(AppDatabase.inMemory()),
          placesPlatformProvider.overrideWithValue(PlacesPlatform.ios),
          placesApiKeysProvider.overrideWithValue((
            ios: '',
            android: 'android-key',
          )),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(onIos.dispose);
      expect(onIos.read(addressSearchProvider), isA<NoAddressSearch>());
    });
  });
}
