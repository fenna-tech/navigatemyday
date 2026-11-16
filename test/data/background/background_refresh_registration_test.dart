// registerBackgroundRefresh: where the periodic task is (not) registered.
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/background/background_refresh.dart';
import 'package:workmanager/workmanager.dart';

/// Records the plugin calls the registration makes; the real plugin is a
/// singleton with a private constructor, so this only implements its
/// interface and answers everything through [noSuchMethod].
class _FakeWorkmanager implements Workmanager {
  final List<Invocation> calls = [];
  Object? failWith;

  Iterable<Symbol> get names => calls.map((c) => c.memberName);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation);
    final error = failWith;
    if (error != null) throw error;
    return Future<void>.value();
  }
}

void main() {
  late _FakeWorkmanager workmanager;

  setUp(() => workmanager = _FakeWorkmanager());

  Future<void> register({
    TargetPlatform platform = TargetPlatform.android,
    AppFlavor flavor = AppFlavor.prod,
    bool? runningInTest = false,
  }) => registerBackgroundRefresh(
    workmanager: workmanager,
    platform: platform,
    flavor: flavor,
    runningInTest: runningInTest,
  );

  test('registerBackgroundRefresh on Android in prod registers the periodic '
      'task', () async {
    await register();

    expect(workmanager.names, [#initialize, #registerPeriodicTask]);
    final registration = workmanager.calls.last;
    expect(registration.positionalArguments, [
      kBackgroundRefreshTaskId,
      kBackgroundRefreshTaskId,
    ]);
    expect(
      registration.namedArguments[#frequency],
      kBackgroundRefreshFrequency,
    );
    expect(
      registration.namedArguments[#existingWorkPolicy],
      ExistingPeriodicWorkPolicy.keep,
    );
  });

  test(
    'registerBackgroundRefresh on iOS in dev registers the periodic task',
    () async {
      await register(platform: TargetPlatform.iOS, flavor: AppFlavor.dev);

      expect(workmanager.names, [#initialize, #registerPeriodicTask]);
    },
  );

  test(
    'registerBackgroundRefresh in the demo flavor registers nothing',
    () async {
      await register(flavor: AppFlavor.demo);
      await register(platform: TargetPlatform.iOS, flavor: AppFlavor.demo);

      expect(workmanager.calls, isEmpty);
    },
  );

  test(
    'registerBackgroundRefresh under flutter test registers nothing',
    () async {
      await register(runningInTest: true);

      expect(workmanager.calls, isEmpty);
    },
  );

  test('registerBackgroundRefresh detects flutter test by itself', () async {
    // No runningInTest override: this very run is `flutter test`.
    await registerBackgroundRefresh(
      workmanager: workmanager,
      platform: TargetPlatform.android,
      flavor: AppFlavor.prod,
    );

    expect(workmanager.calls, isEmpty);
  });

  for (final platform in [
    TargetPlatform.macOS,
    TargetPlatform.linux,
    TargetPlatform.windows,
    TargetPlatform.fuchsia,
  ]) {
    test('registerBackgroundRefresh on $platform registers nothing', () async {
      await register(platform: platform);

      expect(workmanager.calls, isEmpty);
    });
  }

  test(
    'registerBackgroundRefresh never throws when the plugin fails',
    () async {
      workmanager.failWith = StateError('no plugin');

      await expectLater(register(), completes);
    },
  );
}
