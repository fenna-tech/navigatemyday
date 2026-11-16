import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, visibleForTesting;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_database_provider.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/settings/drift_settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';

// Hand-written (not `@riverpod`) on purpose: the database provider imports
// `drift_flutter`, which pulls in Flutter libraries that crash
// riverpod_generator's analyzer (see build.yaml). Same as the Places
// providers.

/// Picks the settings store for [flavor]: the seeded in-memory fake in the
/// demo flavor only (the database is not even opened), the drift database
/// otherwise.
@visibleForTesting
SettingsRepository settingsRepositoryForFlavor(
  AppFlavor flavor, {
  required AppDatabase Function() database,
  required TargetPlatform platform,
  required bool Function() systemUses24HourTime,
}) {
  if (flavor == AppFlavor.demo) {
    return FakeSettingsRepository.demo(platform: platform);
  }
  return DriftSettingsRepository(
    database(),
    platform: platform,
    systemUses24HourTime: systemUses24HourTime,
  );
}

/// Whether the OS clock is set to 24-hour time. Tests override it.
final systemUses24HourTimeProvider = Provider<bool Function()>(
  (ref) =>
      () => PlatformDispatcher.instance.alwaysUse24HourFormat,
);

/// The settings store for the current flavor. Kept alive for the session.
///
/// The app root reads it once before `runApp` (`loadOrDefaults()`) so the
/// first frame already knows `hasOnboarded` and the theme (S-R6). Tests
/// override it with `FakeSettingsRepository` or [appDatabaseProvider] with
/// `AppDatabase.inMemory()`.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return settingsRepositoryForFlavor(
    AppEnv.flavor,
    database: () => ref.watch(appDatabaseProvider),
    platform: defaultTargetPlatform,
    systemUses24HourTime: ref.watch(systemUses24HourTimeProvider),
  );
});
