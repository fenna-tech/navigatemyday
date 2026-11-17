import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_database_provider.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_place_pins_repository.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/drift_place_pins_repository.dart';
import 'package:navigatemyday/data/places/drift_places_repository.dart';
import 'package:navigatemyday/data/places/google_address_search.dart';
import 'package:navigatemyday/data/places/google_app_identity.dart';
import 'package:navigatemyday/data/places/method_channel_android_cert_lookup.dart';
import 'package:navigatemyday/data/places/place_coordinate_refresher.dart';
import 'package:navigatemyday/data/places/place_pins_repository.dart';
import 'package:navigatemyday/data/places/places_repository.dart';

/// The Places API key per platform (see `placesApiKeysProvider`).
typedef PlacesApiKeys = ({String ios, String android});

// Hand-written (not `@riverpod`) on purpose: the database provider imports
// `drift_flutter`, which pulls in Flutter libraries that crash
// riverpod_generator's analyzer (see build.yaml).

/// Picks the places data source for [flavor]: the seeded in-memory fake in the
/// demo flavor only (the database is not even opened), the drift database
/// otherwise.
@visibleForTesting
PlacesRepository placesRepositoryForFlavor(
  AppFlavor flavor, {
  required Clock clock,
  required AppDatabase Function() database,
}) {
  if (flavor == AppFlavor.demo) {
    return FakePlacesRepository.demo(clock: clock);
  }
  return DriftPlacesRepository(database(), clock: clock);
}

/// Picks the pins data source: the pins of [places] when it is the fake (demo
/// flavor and tests, so both read the same pins; they check private ids
/// against [places] unless a check is already set), the drift database
/// otherwise. In the demo flavor without a fake the database is not opened.
@visibleForTesting
PlacePinsRepository placePinsRepositoryForFlavor(
  AppFlavor flavor, {
  required PlacesRepository places,
  required AppDatabase Function() database,
}) {
  if (places is FakePlacesRepository) {
    // A read failure is "unknown": the pin is kept (or allowed).
    return places.pins
      ..privatePlaceExists ??= (id) async =>
          (await places.getById(id))
              .map((place) => place != null)
              .valueOrNull ??
          true;
  }
  if (flavor == AppFlavor.demo) return FakePlacePinsRepository();
  return DriftPlacePinsRepository(database());
}

/// The Places API key for [platform] from [keys], trimmed; empty when that
/// platform has none (or is neither iOS nor Android).
@visibleForTesting
String placesApiKeyFor(PlacesPlatform platform, PlacesApiKeys keys) =>
    switch (platform) {
      PlacesPlatform.ios => keys.ios.trim(),
      PlacesPlatform.android => keys.android.trim(),
      PlacesPlatform.other => '',
    };

/// Picks the address search for [flavor]: the fake in the demo flavor only;
/// otherwise Google Places with the key for [platform], or [NoAddressSearch]
/// when that key is empty. The request carries the platform's
/// application-restriction headers; on Android the signing-certificate SHA-1
/// comes from [androidCert] (when null, only the package header is sent).
@visibleForTesting
AddressSearch addressSearchForFlavor(
  AppFlavor flavor, {
  required PlacesPlatform platform,
  required PlacesApiKeys keys,
  AndroidCertLookup? androidCert,
}) {
  if (flavor == AppFlavor.demo) return FakeAddressSearch();
  final key = placesApiKeyFor(platform, keys);
  if (key.isEmpty) return const NoAddressSearch();
  return GooglePlacesAddressSearch(
    apiKey: key,
    loadAppHeaders: () =>
        loadGoogleAppRestrictionHeaders(platform, androidCert: androidCert),
  );
}

/// The private saved places for the current flavor. Kept alive for the
/// session. Tests override it with `FakePlacesRepository` or
/// [appDatabaseProvider] with `AppDatabase.inMemory()`.
final placesRepositoryProvider = Provider<PlacesRepository>((ref) {
  return placesRepositoryForFlavor(
    AppEnv.flavor,
    clock: AppEnv.flavor == AppFlavor.demo
        ? FixedClock(ref.watch(sessionNowProvider))
        : ref.watch(clockProvider),
    database: () => ref.watch(appDatabaseProvider),
  );
});

/// The Home pins of private and shared places for the current flavor (V-PL-4).
/// Kept alive for the session; same database and demo/test behavior as
/// [placesRepositoryProvider] (when that is a `FakePlacesRepository`, the pins
/// are its pins). Tests override it or [appDatabaseProvider].
final placePinsRepositoryProvider = Provider<PlacePinsRepository>((ref) {
  return placePinsRepositoryForFlavor(
    AppEnv.flavor,
    places: ref.watch(placesRepositoryProvider),
    database: () => ref.watch(appDatabaseProvider),
  );
});

/// The platform used to pick the Places key and the restriction headers.
/// Tests override it.
final placesPlatformProvider = Provider<PlacesPlatform>(
  (ref) => PlacesPlatform.current,
);

/// The two Places keys from the build environment. Tests override it.
final placesApiKeysProvider = Provider<PlacesApiKeys>(
  (ref) => (
    ios: AppEnv.googlePlacesApiKeyIos,
    android: AppEnv.googlePlacesApiKeyAndroid,
  ),
);

/// Reads the Android signing-certificate SHA-1 for `X-Android-Cert` over the
/// `navigatemyday/app_identity` method channel (`MainActivity.kt`). Returns
/// null off Android. Tests override it.
final androidCertLookupProvider = Provider<AndroidCertLookup?>(
  (ref) => MethodChannelAndroidCertLookup(
    platform: ref.watch(placesPlatformProvider),
  ).call,
);

/// Address autocomplete for the current flavor and platform. Tests override it
/// with `FakeAddressSearch`.
final addressSearchProvider = Provider<AddressSearch>((ref) {
  final search = addressSearchForFlavor(
    AppEnv.flavor,
    platform: ref.watch(placesPlatformProvider),
    keys: ref.watch(placesApiKeysProvider),
    androidCert: ref.watch(androidCertLookupProvider),
  );
  if (search is GooglePlacesAddressSearch) ref.onDispose(search.close);
  return search;
});

/// Renews or clears expired Google coordinates (30-day policy). The UI calls
/// `refreshExpired()` once Places has loaded.
final placeCoordinateRefresherProvider = Provider<PlaceCoordinateRefresher>(
  (ref) => PlaceCoordinateRefresher(
    repository: ref.watch(placesRepositoryProvider),
    search: ref.watch(addressSearchProvider),
    clock: ref.watch(clockProvider),
  ),
);
