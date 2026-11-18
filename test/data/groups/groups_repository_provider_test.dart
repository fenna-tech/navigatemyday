import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/nmd_groups_repository.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:riverpod/riverpod.dart';

import '../../support/override_utils.dart';

void main() {
  final clock = FixedClock(DateTime(2026, 11, 15, 9));

  test('demo uses the seeded fake; dev and prod use the NMD backend', () {
    final store = FakeSecureStore();
    final demo = groupsRepositoryForFlavor(
      AppFlavor.demo,
      clock: clock,
      secureStore: store,
    );
    expect(demo, isA<FakeGroupsRepository>());
    for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
      final repo = groupsRepositoryForFlavor(
        flavor,
        clock: clock,
        secureStore: store,
      );
      expect(repo, isA<NmdGroupsRepository>());
      (repo as NmdGroupsRepository).close();
    }
  });

  test('the provider resolves with an overridden secure store (default flavor is dev)', () {
    final container = ProviderContainer(
      overrides: [secureStoreProvider.overrideWithValue(FakeSecureStore())],
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    final repo = container.read(groupsRepositoryProvider);
    expect(repo, isA<NmdGroupsRepository>());
    expect(identical(container.read(groupsRepositoryProvider), repo), isTrue);
  });

  test('without a secure store override reading the provider fails loudly', () {
    final container = ProviderContainer(retry: noProviderRetry);
    addTearDown(container.dispose);
    expect(() => container.read(groupsRepositoryProvider), throwsA(anything));
  });

  test('a test can override the repository with the fake', () {
    final container = ProviderContainer(
      overrides: dedupeOverrides([
        groupsRepositoryProvider.overrideWithValue(
          FakeGroupsRepository(clock: clock),
        ),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    expect(
      container.read(groupsRepositoryProvider),
      isA<FakeGroupsRepository>(),
    );
  });
}
