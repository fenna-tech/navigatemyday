import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_cache.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/calendars/sync/drift_calendar_sync_repository.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';

// Hand-written (not `@riverpod`) on purpose: the cache provider depends on the
// database provider, which imports `drift_flutter` and crashes
// riverpod_generator's analyzer (see build.yaml).

/// Picks the calendar sync repository for [flavor]: the fake seeded with the
/// storyboard sample events (relative to [clock]) in the demo flavor only,
/// the real one over [cache] and [providers] otherwise.
@visibleForTesting
CalendarSyncRepository calendarSyncRepositoryForFlavor(
  AppFlavor flavor, {
  required Clock clock,
  required CalendarCache cache,
  required Map<CalendarSource, CalendarProvider> providers,
  required void Function(CalendarSource source, AppFailure failure)
  onReauthNeeded,
}) {
  if (flavor == AppFlavor.demo) {
    return FakeCalendarSyncRepository.demo(clock: clock);
  }
  return DriftCalendarSyncRepository(
    cache: cache,
    providers: providers,
    onReauthNeeded: onReauthNeeded,
  );
}

/// The calendar events: cache, refresh and write-back. Kept alive for the
/// session (it holds the single-flight refreshes). Tests override it with
/// `FakeCalendarSyncRepository`.
///
/// A session the provider reports as expired is passed to
/// [calendarAccountsProvider] (`markNeedsReauth`).
///
/// The demo seed is built from [sessionNowProvider], the same instant the
/// Events "now" uses, so the sample dates and "now" cannot differ.
final calendarSyncRepositoryProvider = Provider<CalendarSyncRepository>((ref) {
  final flavor = ref.watch(appFlavorProvider);
  final repository = calendarSyncRepositoryForFlavor(
    flavor,
    clock: flavor == AppFlavor.demo
        ? FixedClock(ref.watch(sessionNowProvider))
        : ref.watch(clockProvider),
    cache: ref.watch(calendarCacheProvider),
    providers: ref.watch(calendarProvidersProvider),
    onReauthNeeded: (source, failure) {
      try {
        ref
            .read(calendarAccountsProvider.notifier)
            .markNeedsReauth(source, failure);
      } on StateError {
        // The container is gone (shutdown): nobody to tell.
      }
    },
  );
  if (repository is FakeCalendarSyncRepository) {
    ref.onDispose(repository.dispose);
  }
  return repository;
});
