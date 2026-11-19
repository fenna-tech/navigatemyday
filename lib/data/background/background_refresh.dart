import 'dart:io' show Platform;
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, visibleForTesting;
import 'package:riverpod/riverpod.dart';
import 'package:workmanager/workmanager.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/background/background_refresh_runner.dart';
import 'package:navigatemyday/data/background/live_overrides.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/features/siri/siri_background_stops.dart';

// This is the only file that imports `workmanager`. It must not be imported
// by a file a Riverpod generator input reaches (see `build.yaml`): only
// `main()` and tests import it.

/// The background task identifier. iOS: the `BGTaskSchedulerPermittedIdentifiers`
/// entry in `Info.plist` and the id registered in `AppDelegate.swift`. Android:
/// the unique periodic work name.
const String kBackgroundRefreshTaskId = 'tech.fenna.navigatemyday.refresh';

/// How often the refresh should run. Android raises anything under 15 min to
/// 15 min; iOS decides the real timing itself (this is its earliest start).
const Duration kBackgroundRefreshFrequency = Duration(minutes: 30);

/// Entry point of the background isolate (WorkManager / BGTaskScheduler).
///
/// Builds a `ProviderContainer` with the same live overrides as `main()`, runs
/// [runBackgroundRefresh], and disposes the container. The task result is
/// `runBackgroundRefresh`'s: true unless an unexpected error escaped.
@pragma('vm:entry-point')
void backgroundCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();
    final container = ProviderContainer(
      retry: noProviderRetry,
      overrides: liveOverrides(),
    );
    try {
      return await runBackgroundRefresh(
        container,
        onEvents: (events, settings, isCancelled) =>
            publishSiriStopsInBackground(
              container,
              events: events,
              settings: settings,
              now: container.read(clockProvider).now(),
              isCancelled: isCancelled,
            ),
      );
    } on Object catch (e) {
      debugPrint('Background task failed: ${e.runtimeType}');
      return false;
    } finally {
      container.dispose();
    }
  });
}

/// Registers the periodic background refresh. Call it from `main()` after
/// `WidgetsFlutterBinding.ensureInitialized()`.
///
/// Skipped in the demo flavor, on platforms other than iOS and Android, and
/// in `flutter test`. Safe to call on every launch: Android keeps the existing
/// periodic work, and iOS replaces its single pending request. Never throws.
///
/// [workmanager], [platform], [flavor] and [runningInTest] replace the plugin
/// and the environment. For tests.
Future<void> registerBackgroundRefresh({
  @visibleForTesting Workmanager? workmanager,
  @visibleForTesting TargetPlatform? platform,
  @visibleForTesting AppFlavor? flavor,
  @visibleForTesting bool? runningInTest,
}) async {
  try {
    if ((flavor ?? AppEnv.flavor) == AppFlavor.demo) return;
    final target = platform ?? defaultTargetPlatform;
    if (target != TargetPlatform.iOS && target != TargetPlatform.android) {
      return;
    }
    if (runningInTest ?? Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    final manager = workmanager ?? Workmanager();
    await manager.initialize(backgroundCallbackDispatcher);
    await manager.registerPeriodicTask(
      kBackgroundRefreshTaskId,
      kBackgroundRefreshTaskId,
      frequency: kBackgroundRefreshFrequency,
      // iOS: the earliest start of the BGAppRefresh request (its `frequency`
      // is unused). Android: delays the first run by one period.
      initialDelay: kBackgroundRefreshFrequency,
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } on Object catch (e) {
    debugPrint('Background refresh registration failed: ${e.runtimeType}');
  }
}
