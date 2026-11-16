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
  /// - RM-7: cancels pending ids that are not in the new plan, then schedules
  ///   every planned reminder (scheduling replaces the same id).
  ///
  /// Calls are serialized and the last call wins: a call that is superseded
  /// before it applies anything completes without touching the scheduler.
  /// Never throws.
  Future<void> sync({
    required List<CalendarEvent> events,
    required AppSettings settings,
    required ReminderCopy copy,
  }) {
    final ticket = ++_latestTicket;
    final run = _tail.then(
      (_) =>
          _run(ticket: ticket, events: events, settings: settings, copy: copy),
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
      await _apply(plan);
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

  Future<void> _apply(List<ScheduledReminder> plan) async {
    final planned = {for (final r in plan) r.id};
    final pending = await _scheduler.pendingIds();
    for (final id in pending) {
      if (!planned.contains(id)) await _scheduler.cancel(id);
    }
    for (final reminder in plan) {
      await _scheduler.schedule(reminder);
    }
  }
}
