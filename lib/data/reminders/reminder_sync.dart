import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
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
  ///   pending reminder, if it has one and that reminder was planned for the
  ///   event's current start time (the `startsAtMs` in its payload). A
  ///   reminder planned for another start (the event moved) or with an
  ///   undecodable payload is stale and is cancelled. A missing estimate
  ///   alone never cancels.
  /// - RM-7: schedules every planned reminder first (scheduling replaces the
  ///   same id), then cancels pending ids that are not in the new plan and
  ///   not kept by RM-10, so a failure part-way never leaves fewer reminders
  ///   than before.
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
  }) => syncCancellable(
    events: events,
    settings: settings,
    copy: copy,
    authoritative: authoritative,
  );

  /// [sync] for a caller that is being shut down, such as the background run
  /// after its timeout: [isCancelled] is checked before every step and
  /// between scheduler calls, and once it is true the call stops without
  /// touching the scheduler or the estimator again. Never throws.
  Future<void> syncCancellable({
    required List<CalendarEvent> events,
    required AppSettings settings,
    required ReminderCopy copy,
    bool authoritative = true,
    bool Function()? isCancelled,
  }) {
    final ticket = ++_latestTicket;
    final run = _tail.then(
      (_) => _run(
        ticket: ticket,
        events: events,
        settings: settings,
        copy: copy,
        authoritative: authoritative,
        isCancelled: isCancelled,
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
    required bool Function()? isCancelled,
  }) async {
    bool stop() => _superseded(ticket) || (isCancelled?.call() ?? false);
    try {
      if (stop()) return;

      if (!settings.leaveByReminders) {
        await _scheduler.cancelAll(); // RM-1
        return;
      }

      final status = await _scheduler.status();
      if (status != AppPermissionStatus.granted) return; // RM-8
      if (stop()) return;

      final nowUtc = _clock.now().toUtc();
      final candidates = remindableEvents(events, nowUtc: nowUtc);
      final etas = await Future.wait([
        for (final event in candidates) _estimate(event, settings),
      ]);
      if (stop()) return;

      final plan = planReminders(
        events: candidates,
        etaMinutesByEventId: {
          for (var i = 0; i < candidates.length; i++) candidates[i].id: etas[i],
        },
        leadMinutes: settings.leaveByLeadMinutes,
        nowUtc: nowUtc,
        copy: copy,
      );
      final pending = await _scheduler.pendingPayloads();
      if (stop()) return;
      // RM-10: no estimate keeps the pending reminder of the event, but only
      // one planned for the event's current start time.
      final keep = {
        for (var i = 0; i < candidates.length; i++)
          if (etas[i] == null &&
              _plannedFor(
                pending[reminderIdFor(candidates[i].id)],
                candidates[i],
              ))
            reminderIdFor(candidates[i].id),
      };
      // Non-authoritative: only ids of events we were given may be cancelled.
      final cancellable = authoritative
          ? null
          : {for (final event in events) reminderIdFor(event.id)};
      await _apply(
        plan,
        pending: pending.keys,
        keep: keep,
        cancellable: cancellable,
        stop: stop,
      );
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

  /// Whether [payload] is the payload of a reminder planned for [event]'s
  /// current start time.
  static bool _plannedFor(String? payload, CalendarEvent event) =>
      decodeReminderPayload(payload)?.startsAtMs ==
      event.startsAt.toUtc().millisecondsSinceEpoch;

  /// Schedules [plan] first, then cancels the stale pending ids.
  Future<void> _apply(
    List<ScheduledReminder> plan, {
    required Iterable<int> pending,
    required Set<int> keep,
    required Set<int>? cancellable,
    required bool Function() stop,
  }) async {
    final planned = {for (final r in plan) r.id};
    for (final reminder in plan) {
      if (stop()) return;
      await _scheduler.schedule(reminder);
    }
    for (final id in pending) {
      if (planned.contains(id) || keep.contains(id)) continue; // RM-10
      if (cancellable != null && !cancellable.contains(id)) continue;
      if (stop()) return;
      await _scheduler.cancel(id); // RM-7
    }
  }
}
