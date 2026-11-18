import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_database_provider.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/settings/drift_settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';

import '../../support/override_utils.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  AppDatabase unusedDatabase() => throw StateError('database opened');

  test('the demo flavor binds the fake and never opens the database', () {
    final repo = settingsRepositoryForFlavor(
      AppFlavor.demo,
      database: unusedDatabase,
      platform: TargetPlatform.iOS,
      systemUses24HourTime: () => false,
    );
    expect(repo, isA<FakeSettingsRepository>());
  });

  test('dev and prod bind the drift repository', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
      final repo = settingsRepositoryForFlavor(
        flavor,
        database: () => db,
        platform: TargetPlatform.android,
        systemUses24HourTime: () => true,
      );
      expect(repo, isA<DriftSettingsRepository>());
      expect(repo.defaults.use24HourTime, isTrue);
    }
  });

  test('the provider reads the OS clock format through its own provider', () {
    final db = AppDatabase.inMemory();
    final container = ProviderContainer(
      overrides: dedupeOverrides([
        appDatabaseProvider.overrideWithValue(db),
        systemUses24HourTimeProvider.overrideWithValue(() => true),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    addTearDown(db.close);

    // The test profile has no APP_FLAVOR, so it is dev: the drift repository.
    final repo = container.read(settingsRepositoryProvider);
    expect(repo, isA<DriftSettingsRepository>());
    expect(repo.defaults.use24HourTime, isTrue);
  });
}
