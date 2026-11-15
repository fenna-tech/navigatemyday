import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/nmd_groups_repository.dart';
import 'package:navigatemyday/data/storage/secure_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';

part 'groups_repository_provider.g.dart';

/// Picks the groups data source for [flavor]: the seeded in-memory fake in
/// the demo flavor only, the NMD backend otherwise.
@visibleForTesting
GroupsRepository groupsRepositoryForFlavor(
  AppFlavor flavor, {
  required Clock clock,
  required SecureStore secureStore,
}) {
  if (flavor == AppFlavor.demo) {
    return FakeGroupsRepository(clock: clock);
  }
  return NmdGroupsRepository(secureStore: secureStore);
}

/// The groups data source for the current flavor. Kept alive for the session:
/// it holds the in-flight sync and restore, and the demo data.
@Riverpod(keepAlive: true)
GroupsRepository groupsRepository(Ref ref) {
  final repository = groupsRepositoryForFlavor(
    AppEnv.flavor,
    clock: FixedClock(ref.watch(sessionNowProvider)),
    secureStore: ref.watch(secureStoreProvider),
  );
  if (repository is NmdGroupsRepository) {
    ref.onDispose(repository.close);
  }
  return repository;
}
