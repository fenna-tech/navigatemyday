import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/reminders/reminder_copy.dart';
import 'package:navigatemyday/data/reminders/reminder_planner.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';

/// Keeps the OS notification schedule in step with the leave-by plan.
///
/// Callers hand it the current events and settings whenever either changes
/// (and from background refresh); it fetches ETAs, plans with
/// [planReminders], and syncs the scheduler.
class ReminderSync {
  ReminderSync({
    required this._scheduler,
    required this._eta,
    required this._clock,
  });

  final NotificationScheduler _scheduler;
  final EtaEstimator _eta;
  final Clock _clock;

  int _latestTicket = 0;
  Future<void> _tail = Future<void>.value();

  /// Brings the pending notifications in line with [events] and [settings].
  ///
  /// - RM-1: `settings.leaveByReminders == false` cancels every pending
  ///   reminder and schedules none.
  /// - RM-8: when notification permission is not granted, does nothing more.
  ///   It never prompts.
  /// - RM-9: travel mode is `event.travelModeOverride ?? defaultTravelMode`;
  ///   ETAs come from the estimator (current position as origin), only for
  ///   events that pass RM-2 and the RM-5 window, fetched in parallel.
  /// - RM-10: an event that is remindable but has no ETA (null) keeps its
  ///   pending reminder, if it has one; a missing estimate never cancels.
  /// - RM-7: cancels pending ids that are not in the new plan (and not kept
  ///   by RM-10), then schedules every planned reminder (scheduling replaces
  ///   the same id).
  ///
  /// [authoritative] is the mode. The foreground passes true (the default):
  /// [events] is everything the user has, so RM-7 may cancel any pending id.
  /// The background refresh passes false: it sees only some events (provider
  /// calendars from the cache; no group events, no location), so it never
  /// cancels an id that does not belong to an event in [events]. It still
  /// schedules and replaces planned reminders, and RM-1 and RM-10 apply. A
  /// pending reminder of an event in [events] that no longer qualifies (moved
  /// out of the window, now all-day, no location) is still cancelled.
  ///
  /// Calls are serialized and the last call wins: a call that is superseded
  /// before it applies anything completes without touching the scheduler.
  /// Never throws.
  Future<void> sync({
    required List<CalendarEvent> events,
    required AppSettings settings,
    required ReminderCopy copy,
    bool authoritative = true,
  }) {
    final ticket = ++_latestTicket;
    final run = _tail.then(
      (_) => _run(
        ticket: ticket,
        events: events,
        settings: settings,
        copy: copy,
        authoritative: authoritative,
      ),
    );
    _tail = run;
    return run;
  }

  bool _superseded(int ticket) => ticket != _latestTicket;

  Future<void> _run({
    required int ticket,
    required List<CalendarEvent> events,
    required AppSettings settings,
    required ReminderCopy copy,
    required bool authoritative,
  }) async {
    try {
      if (_superseded(ticket)) return;

      if (!settings.leaveByReminders) {
        await _scheduler.cancelAll(); // RM-1
        return;
      }

      final status = await _scheduler.status();
      if (status != AppPermissionStatus.granted) return; // RM-8
      if (_superseded(ticket)) return;

      final nowUtc = _clock.now().toUtc();
      final candidates = remindableEvents(events, nowUtc: nowUtc);
      final etas = await Future.wait([
        for (final event in candidates) _estimate(event, settings),
      ]);
      if (_superseded(ticket)) return;

      final plan = planReminders(
        events: candidates,
        etaMinutesByEventId: {
          for (var i = 0; i < candidates.length; i++) candidates[i].id: etas[i],
        },
        leadMinutes: settings.leaveByLeadMinutes,
        nowUtc: nowUtc,
        copy: copy,
      );
      // RM-10: no estimate keeps whatever is already pending for the event.
      final keep = {
        for (var i = 0; i < candidates.length; i++)
          if (etas[i] == null) reminderIdFor(candidates[i].id),
      };
      // Non-authoritative: only ids of events we were given may be cancelled.
      final cancellable = authoritative
          ? null
          : {for (final event in events) reminderIdFor(event.id)};
      await _apply(plan, keep: keep, cancellable: cancellable);
    } catch (e) {
      debugPrint('Reminder sync failed: ${e.runtimeType}');
    }
  }

  Future<int?> _estimate(CalendarEvent event, AppSettings settings) async {
    try {
      return await _eta.estimateMinutes(
        destination: event.location!.trim(),
        mode: event.travelModeOverride ?? settings.defaultTravelMode, // RM-9
        eventStart: event.startsAt,
      );
    } catch (e) {
      debugPrint('Reminder ETA failed: ${e.runtimeType}');
      return null;
    }
  }

  Future<void> _apply(
    List<ScheduledReminder> plan, {
    required Set<int> keep,
    required Set<int>? cancellable,
  }) async {
    final planned = {for (final r in plan) r.id};
    final pending = await _scheduler.pendingIds();
    for (final id in pending) {
      if (planned.contains(id) || keep.contains(id)) continue; // RM-10
      if (cancellable != null && !cancellable.contains(id)) continue;
      await _scheduler.cancel(id); // RM-7
    }
    for (final reminder in plan) {
      await _scheduler.schedule(reminder);
    }
  }
}
