import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/reminders/reminder_copy.dart';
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

/// Longest the [BackgroundEventsHook] may take (the Siri hook may geocode).
/// Past it the hook is abandoned and told to stop, so a slow hook never fails
/// a run whose reminders are already synced.
const Duration kBackgroundEventsHookTimeout = Duration(seconds: 8);

/// Called with the loaded events after the reminder sync (the Siri stops
/// publish). [isCancelled] turns true when the hook times out or the run ends.
typedef BackgroundEventsHook = Future<void> Function(
  List<CalendarEvent> events,
  AppSettings settings,
  bool Function() isCancelled,
);

/// Tells the work of one run to stop. Set when the run ends (a timeout
/// included): continuations still in flight then touch neither the providers
/// nor the scheduler, because the caller disposes the container right after.
class _Cancel {
  _Cancel([this._parent]);

  final _Cancel? _parent;
  bool _cancelled = false;

  bool get isCancelled => _cancelled || (_parent?.isCancelled ?? false);

  void cancel() => _cancelled = true;
}

/// One background run: re-syncs the active calendar and reschedules the
/// leave-by reminders. Plugin-free and testable: [container] carries every
/// override (the dispatcher builds it with `liveOverrides()`; the caller
/// disposes it).
///
/// - RM-1: with `leaveByReminders` off, `ReminderSync` cancels every pending
///   reminder first, right after the settings load; the events are then still
///   loaded for [onEvents].
/// - Otherwise the active source's events are refreshed when that can run
///   headlessly (not Apple Calendar: EventKit is a method channel of the main
///   engine only), then read from the on-device cache. A failed or timed-out
///   refresh just leaves the cache as it was.
/// - The sync is non-authoritative (`ReminderSync.sync(authoritative: false)`):
///   it schedules and replaces planned reminders but never cancels one that
///   does not belong to an event it was given (group events, which it cannot
///   see), and an event without an ETA (no location in the background) keeps
///   its pending reminder (RM-10).
/// - After the reminder sync, [onEvents] gets the loaded events (when there
///   are any to base it on and the run is live), bounded by
///   [eventsHookTimeout]. A throwing or timed-out hook never fails the run; an
///   abandoned hook is told to stop through its own token.
/// - Touches nothing on a failed run: no settings, no calendar chosen, or a
///   cache that never synced.
///
/// Returns true unless an unexpected error escaped (logs `runtimeType` only,
/// no PII). A run that exceeds [timeout] returns true: the schedule is
/// idempotent and the next periodic run retries. When it returns, whatever is
/// still running is told to stop and no longer reads a provider or calls the
/// scheduler, so the caller can dispose [container] safely.
Future<bool> runBackgroundRefresh(
  ProviderContainer container, {
  Duration timeout = kBackgroundRefreshTimeout,
  Duration liveSyncTimeout = kBackgroundLiveSyncTimeout,
  Duration eventsHookTimeout = kBackgroundEventsHookTimeout,
  BackgroundEventsHook? onEvents,
}) async {
  final cancel = _Cancel();
  try {
    await _run(
      container,
      liveSyncTimeout,
      eventsHookTimeout,
      cancel,
      onEvents,
    ).timeout(timeout);
    return true;
  } on TimeoutException {
    debugPrint('Background refresh timed out');
    return true;
  } on Object catch (e) {
    debugPrint('Background refresh failed: ${e.runtimeType}');
    return false;
  } finally {
    cancel.cancel();
  }
}

Future<void> _run(
  ProviderContainer c,
  Duration liveSyncTimeout,
  Duration eventsHookTimeout,
  _Cancel cancel,
  BackgroundEventsHook? onEvents,
) async {
  final loaded = await c.read(settingsRepositoryProvider).load();
  if (cancel.isCancelled) return;
  final settings = loaded.valueOrNull;
  if (settings == null) return; // unreadable settings: touch nothing

  final copy = AppLocalizationsReminderCopy(
    lookupAppLocalizations(const Locale('en')),
  );
  final sync = c.read(reminderSyncProvider);

  if (!settings.leaveByReminders) {
    await sync.syncCancellable(
      events: const [],
      settings: settings,
      copy: copy,
      isCancelled: () => cancel.isCancelled,
    ); // RM-1, before anything slow
  }

  final events = await _loadEvents(c, settings, liveSyncTimeout, cancel);

  if (settings.leaveByReminders) {
    if (events == null || cancel.isCancelled) return; // keep the schedule
    // Non-authoritative: this run cannot see group events or the location, so
    // it never cancels a reminder of an event it does not have (RM-7, RM-10).
    await sync.syncCancellable(
      events: events,
      settings: settings,
      copy: copy,
      authoritative: false,
      isCancelled: () => cancel.isCancelled,
    );
  }

  if (onEvents == null || events == null || cancel.isCancelled) return;
  // Its own token: a hook that times out is abandoned and must not publish
  // later.
  final hook = _Cancel(cancel);
  try {
    await onEvents(
      events,
      settings,
      () => hook.isCancelled,
    ).timeout(eventsHookTimeout);
  } on Object catch (e) {
    debugPrint('Background events hook failed: ${e.runtimeType}');
  } finally {
    hook.cancel();
  }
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
  _Cancel cancel,
) async {
  final source = settings.activeSource;
  final ids = _calendarIds(settings);
  if (ids.isEmpty) return null;

  if (source != CalendarSource.apple) {
    // Its own token: a refresh that times out is abandoned and must not carry
    // on later (a hung sign-in that resumes) while the run goes on.
    final live = _Cancel(cancel);
    try {
      await _refresh(c, source, ids, live).timeout(liveSyncTimeout);
    } on Object catch (e) {
      // Offline, signed out, a timeout: the cache is still good.
      debugPrint('Background calendar refresh failed: ${e.runtimeType}');
    } finally {
      live.cancel();
    }
  }
  if (cancel.isCancelled) return null;

  try {
    final cache = c.read(calendarCacheProvider);
    final events = await cache.eventsFor(source, ids);
    if (cancel.isCancelled) return null;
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
  _Cancel cancel,
) async {
  await c.read(calendarAccountsProvider.notifier).restoreAll();
  if (cancel.isCancelled) return;
  final connection = c.read(calendarAccountsProvider)[source]?.connection;
  if (connection != CalendarConnection.connected) return;
  await c
      .read(calendarSyncRepositoryProvider)
      .refresh(source, ids, nowUtc: c.read(clockProvider).now().toUtc());
}
