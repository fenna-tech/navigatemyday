import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/reminders/reminder_copy.dart';
import 'package:navigatemyday/data/reminders/reminder_planner.dart';
import 'package:navigatemyday/data/reminders/reminder_sync_provider.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

/// Longest a whole background run may take. iOS gives about 30 s.
const Duration kBackgroundRefreshTimeout = Duration(seconds: 25);

/// Longest the live calendar sync may take before the run falls back to the
/// on-device cache (a sign-in that needs an Activity can hang in a headless
/// engine), leaving time for the ETA lookups and the scheduling.
const Duration kBackgroundLiveSyncTimeout = Duration(seconds: 12);

/// One background run: re-syncs the active calendar and reschedules the
/// leave-by reminders. Plugin-free and testable: [container] carries every
/// override (the dispatcher builds it with `liveOverrides()`; the caller
/// disposes it).
///
/// - RM-1: with `leaveByReminders` off, `ReminderSync` cancels every pending
///   reminder. This is the only path that cancels without a plan.
/// - Otherwise the active source's events are refreshed when that can run
///   headlessly (not Apple Calendar: EventKit is a method channel of the main
///   engine only), then read from the on-device cache. A failed or timed-out
///   refresh just leaves the cache as it was.
/// - Never wipes reminders on a failed run: no settings, no calendar chosen,
///   a cache that never synced, or ETAs that are unavailable for every
///   candidate (no location in the background, no network) leave the
///   schedule as it is.
///
/// Returns true unless an unexpected error escaped (logs `runtimeType` only,
/// no PII). A run that exceeds [timeout] returns true: the schedule is
/// idempotent and the next periodic run retries.
Future<bool> runBackgroundRefresh(
  ProviderContainer container, {
  Duration timeout = kBackgroundRefreshTimeout,
  Duration liveSyncTimeout = kBackgroundLiveSyncTimeout,
}) async {
  try {
    await _run(container, liveSyncTimeout).timeout(timeout);
    return true;
  } on TimeoutException {
    debugPrint('Background refresh timed out');
    return true;
  } on Object catch (e) {
    debugPrint('Background refresh failed: ${e.runtimeType}');
    return false;
  }
}

Future<void> _run(ProviderContainer c, Duration liveSyncTimeout) async {
  final loaded = await c.read(settingsRepositoryProvider).load();
  final settings = loaded.valueOrNull;
  if (settings == null) return; // unreadable settings: touch nothing

  final copy = AppLocalizationsReminderCopy(
    lookupAppLocalizations(const Locale('en')),
  );
  final sync = c.read(reminderSyncProvider);

  if (!settings.leaveByReminders) {
    await sync.sync(events: const [], settings: settings, copy: copy); // RM-1
    return;
  }

  final events = await _loadEvents(c, settings, liveSyncTimeout);
  if (events == null) return; // nothing trustworthy: keep the schedule

  if (!await _etaAvailable(c, events, settings)) return;

  await sync.sync(events: events, settings: settings, copy: copy);
}

/// The calendar ids of the active source's choice: primary, then extras.
Set<String> _calendarIds(AppSettings settings) {
  final choice = settings.activeChoice;
  return {
    if (choice.primaryId.isNotEmpty) choice.primaryId,
    ...choice.extraIds,
  };
}

/// The cached events of the active source after a best-effort refresh, or
/// null when there is nothing to base a schedule on.
Future<List<CalendarEvent>?> _loadEvents(
  ProviderContainer c,
  AppSettings settings,
  Duration liveSyncTimeout,
) async {
  final source = settings.activeSource;
  final ids = _calendarIds(settings);
  if (ids.isEmpty) return null;

  if (source != CalendarSource.apple) {
    try {
      await _refresh(c, source, ids).timeout(liveSyncTimeout);
    } on Object catch (e) {
      // Offline, signed out, a timeout: the cache is still good.
      debugPrint('Background calendar refresh failed: ${e.runtimeType}');
    }
  }

  try {
    final cache = c.read(calendarCacheProvider);
    final events = await cache.eventsFor(source, ids);
    // An empty cache that never synced says nothing about the user's day.
    if (events.isEmpty && await cache.lastSuccess(source) == null) return null;
    return events;
  } on Object catch (e) {
    debugPrint('Background cache read failed: ${e.runtimeType}');
    return null;
  }
}

/// Restores the session silently, then fetches the changes into the cache.
/// Does nothing when the source is not connected.
Future<void> _refresh(
  ProviderContainer c,
  CalendarSource source,
  Set<String> ids,
) async {
  await c.read(calendarAccountsProvider.notifier).restoreAll();
  final connection = c.read(calendarAccountsProvider)[source]?.connection;
  if (connection != CalendarConnection.connected) return;
  await c
      .read(calendarSyncRepositoryProvider)
      .refresh(source, ids, nowUtc: c.read(clockProvider).now().toUtc());
}

/// False when there are reminder candidates and the ETA estimator has an
/// estimate for none of them. The background engine often has no position
/// (location is foreground-only) or no network; the planner would then plan
/// nothing and `ReminderSync` would cancel the reminders the app scheduled in
/// the foreground. The estimator caches, so the sync that follows reuses these
/// answers.
Future<bool> _etaAvailable(
  ProviderContainer c,
  List<CalendarEvent> events,
  AppSettings settings,
) async {
  final nowUtc = c.read(clockProvider).now().toUtc();
  final candidates = remindableEvents(events, nowUtc: nowUtc);
  if (candidates.isEmpty) return true; // nothing to estimate: sync as planned
  final estimator = c.read(etaEstimatorProvider);
  final minutes = await Future.wait([
    for (final event in candidates)
      estimator
          .estimateMinutes(
            destination: event.location!.trim(),
            mode:
                event.travelModeOverride ?? settings.defaultTravelMode, // RM-9
            eventStart: event.startsAt,
          )
          .then<int?>((m) => m, onError: (Object _) => null),
  ]);
  if (minutes.any((m) => m != null)) return true;
  debugPrint('Background refresh: no ETA available, schedule left as is');
  return false;
}
