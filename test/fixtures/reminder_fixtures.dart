// Fixtures for the leave-by reminder tests (M14): events, ETA fakes, settings
// and the English reminder copy.
//
// `FakeNotificationScheduler.schedule` drops a reminder that is not after the
// real `DateTime.now()`, so sync-level tests pin their clock to the real
// current instant ([reminderNow]) and plan relative to it.
import 'dart:async';
import 'dart:ui' show Locale;

import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/reminders/reminder_copy.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:navigatemyday/data/permissions/permission_service.dart';

/// The English reminder copy, as the background isolate builds it.
final ReminderCopy reminderCopy = AppLocalizationsReminderCopy(
  lookupAppLocalizations(const Locale('en')),
);

/// The real current instant (UTC), to the second, for sync-level tests.
DateTime reminderNow() {
  final now = DateTime.now().toUtc();
  return DateTime.utc(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
    now.second,
  );
}

/// A timed event that starts at [startsAtUtc] (UTC) with [location].
///
/// An all-day event ([isAllDay]) is stored as local dates, as the app does.
CalendarEvent reminderEvent(
  String id, {
  required DateTime startsAtUtc,
  String? location = '12 Main St',
  String? title,
  bool isAllDay = false,
  TravelMode? travelModeOverride,
  Duration duration = const Duration(hours: 1),
  double? latitude,
  double? longitude,
}) {
  if (isAllDay) {
    final start = DateTime(
      startsAtUtc.year,
      startsAtUtc.month,
      startsAtUtc.day,
    );
    return CalendarEvent(
      id: id,
      title: title ?? id,
      location: location,
      startsAt: start,
      endsAt: start.add(const Duration(days: 1)),
      isAllDay: true,
      calendarId: 'google_primary',
      calendarName: 'Primary',
      colorValue: 0xFF2563EB,
      travelModeOverride: travelModeOverride,
      latitude: latitude,
      longitude: longitude,
    );
  }
  return CalendarEvent(
    id: id,
    title: title ?? id,
    location: location,
    startsAt: startsAtUtc,
    endsAt: startsAtUtc.add(duration),
    calendarId: 'google_primary',
    calendarName: 'Primary',
    colorValue: 0xFF2563EB,
    travelModeOverride: travelModeOverride,
    latitude: latitude,
    longitude: longitude,
  );
}

/// Settings with leave-by reminders on (lead time [leadMinutes]) and driving
/// as the default mode, unless told otherwise.
AppSettings reminderSettings({
  bool enabled = true,
  int leadMinutes = 10,
  TravelMode mode = TravelMode.driving,
}) => AppSettings.initial(platform: TargetPlatform.iOS, use24HourTime: false)
    .copyWith(
      leaveByReminders: enabled,
      leaveByLeadMinutes: leadMinutes,
      defaultTravelMode: mode,
    );

/// One recorded [EtaEstimator] call.
typedef EtaCall = ({String destination, TravelMode mode, DateTime? eventStart});

/// [EtaEstimator] that answers from [answers] (by destination), else
/// [fallback]; records every call. Set [throwing] to make it throw.
class RecordingEtaEstimator implements EtaEstimator {
  RecordingEtaEstimator({this.answers = const {}, this.fallback = 20});

  /// Minutes by destination, as passed to the estimator (already trimmed).
  Map<String, int?> answers;

  /// Minutes for a destination not in [answers].
  int? fallback;

  /// Throw instead of answering for these destinations.
  Set<String> throwing = {};

  /// When set, every call waits for it before answering.
  Completer<void>? gate;

  final List<EtaCall> calls = [];

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) async {
    calls.add((destination: destination, mode: mode, eventStart: eventStart));
    final g = gate;
    if (g != null) await g.future;
    if (throwing.contains(destination)) throw StateError('no route');
    return answers.containsKey(destination) ? answers[destination] : fallback;
  }
}

/// A [FakeNotificationScheduler] that records every call in [ops] (in order)
/// as `status`, `pendingPayloads`, `schedule:<id>`, `cancel:<id>` and
/// `cancelAll`, and runs [onOp] after each one.
class RecordingNotificationScheduler extends FakeNotificationScheduler {
  RecordingNotificationScheduler({super.permission, super.requestResult});

  final List<String> ops = [];

  /// Called after every recorded call with its entry.
  void Function(String op)? onOp;

  /// Throw from [schedule] for these ids.
  Set<int> failScheduleIds = {};

  /// The recorded calls that change the schedule.
  List<String> get writes => [
    for (final op in ops)
      if (op.startsWith('schedule:') || op.startsWith('cancel')) op,
  ];

  void _record(String op) {
    ops.add(op);
    onOp?.call(op);
  }

  @override
  Future<AppPermissionStatus> status() {
    _record('status');
    return super.status();
  }

  @override
  Future<Map<int, String?>> pendingPayloads() {
    _record('pendingPayloads');
    return super.pendingPayloads();
  }

  @override
  Future<void> schedule(ScheduledReminder reminder) async {
    if (failScheduleIds.contains(reminder.id)) throw StateError('os refused');
    await super.schedule(reminder);
    _record('schedule:${reminder.id}');
  }

  @override
  Future<void> cancel(int id) async {
    await super.cancel(id);
    _record('cancel:$id');
  }

  @override
  Future<void> cancelAll() async {
    await super.cancelAll();
    _record('cancelAll');
  }
}
