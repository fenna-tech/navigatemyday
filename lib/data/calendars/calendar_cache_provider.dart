import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_cache.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_database_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';

// Hand-written (not `@riverpod`) on purpose: the database provider imports
// `drift_flutter`, which pulls in Flutter libraries that crash
// riverpod_generator's analyzer (see build.yaml). Same as the Places and
// Settings providers.

/// Picks the event cache for [flavor]: the in-memory fake in the demo flavor
/// (the database is not even opened), the drift database otherwise.
@visibleForTesting
CalendarCache calendarCacheForFlavor(
  AppFlavor flavor, {
  required Clock clock,
  required AppDatabase Function() database,
}) {
  if (flavor == AppFlavor.demo) return FakeCalendarCache(clock: clock);
  return DriftCalendarCache(database(), clock: clock);
}

/// The on-device calendar event cache and sync state. Kept alive for the
/// session. Tests override it with `FakeCalendarCache`, or
/// [appDatabaseProvider] with `AppDatabase.inMemory()`.
final calendarCacheProvider = Provider<CalendarCache>((ref) {
  final cache = calendarCacheForFlavor(
    ref.watch(appFlavorProvider),
    clock: ref.watch(clockProvider),
    database: () => ref.watch(appDatabaseProvider),
  );
  if (cache is FakeCalendarCache) ref.onDispose(cache.dispose);
  return cache;
});
