import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_database_provider.dart';
import 'package:navigatemyday/data/fakes/fake_address_search.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/drift_places_repository.dart';
import 'package:navigatemyday/data/places/google_address_search.dart';
import 'package:navigatemyday/data/places/google_app_identity.dart';
import 'package:navigatemyday/data/places/places_repository.dart';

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

/// Picks the address search for [flavor]: the fake in the demo flavor only;
/// otherwise Google Places with [apiKey], or [NoAddressSearch] when the key is
/// empty. [appHeaders] are the key's application-restriction headers.
@visibleForTesting
AddressSearch addressSearchForFlavor(
  AppFlavor flavor, {
  required String apiKey,
  Map<String, String> appHeaders = const {},
}) {
  if (flavor == AppFlavor.demo) return FakeAddressSearch();
  final key = apiKey.trim();
  if (key.isEmpty) return const NoAddressSearch();
  return GooglePlacesAddressSearch(apiKey: key, appHeaders: appHeaders);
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

/// Address autocomplete for the current flavor. Tests override it with
/// `FakeAddressSearch`.
final addressSearchProvider = Provider<AddressSearch>((ref) {
  final search = addressSearchForFlavor(
    AppEnv.flavor,
    apiKey: AppEnv.googlePlacesApiKey,
    appHeaders: googleAppRestrictionHeaders(
      isIos: Platform.isIOS,
      isAndroid: Platform.isAndroid,
    ),
  );
  if (search is GooglePlacesAddressSearch) ref.onDispose(search.close);
  return search;
});
