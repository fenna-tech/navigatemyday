import 'dart:convert' show Utf8Encoder;

import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/reminders/reminder_copy.dart';

/// Only events starting within this long from now get a reminder (RM-5).
const Duration kReminderHorizon = Duration(hours: 48);

/// Most reminders kept pending at once (RM-5). iOS caps pending local
/// notifications at 64 and silently drops the overflow. `ReminderSync`
/// schedules the new plan before it cancels the stale ids, so the new plan
/// plus the previous plan's stale ids can be pending together: 2 x 32 = 64
/// stays within the cap.
const int kMaxReminders = 32;

/// The events that can get a leave-by reminder (RM-2, RM-5 window).
///
/// RM-2: skips all-day events, events with a null or blank location, and
/// events that already started (`startsAt <= now`).
/// RM-5: keeps only events starting within [kReminderHorizon] of [nowUtc].
///
/// Pure: [nowUtc] is passed in. The result keeps the order of [events].
List<CalendarEvent> remindableEvents(
  List<CalendarEvent> events, {
  required DateTime nowUtc,
}) {
  final horizonEnd = nowUtc.add(kReminderHorizon);
  return [
    for (final event in events)
      if (!event.isAllDay &&
          (event.location?.trim().isNotEmpty ?? false) &&
          event.startsAt.toUtc().isAfter(nowUtc) &&
          !event.startsAt.toUtc().isAfter(horizonEnd))
        event,
  ];
}

/// The leave-by notifications for [events] (RM-2 to RM-6). Pure and
/// synchronous: no I/O and no clock; [nowUtc] is the current instant.
///
/// - RM-2 / RM-5 (window): see [remindableEvents].
/// - RM-3: an event whose entry in [etaMinutesByEventId] is missing or null
///   (no estimate) is skipped.
/// - RM-4: `fireAt = startsAt - eta - leadMinutes`, computed on UTC instants
///   with [Duration] (no wall-clock arithmetic, so DST and time zones cannot
///   shift it). A `fireAt` that is not after [nowUtc] is skipped (no late
///   alerts).
/// - RM-5: at most [kMaxReminders], keeping the earliest `fireAt`.
/// - RM-6: id is [reminderIdFor] of the event id; payload is
///   `encodeReminderPayload` of the event id and its start time (RM-10).
///   Should two reminders share an id (the same event twice, or a hash
///   collision) the earlier one wins.
///
/// The result is sorted by `fireAtUtc`, then by event id.
List<ScheduledReminder> planReminders({
  required List<CalendarEvent> events,
  required Map<String, int?> etaMinutesByEventId,
  required int leadMinutes,
  required DateTime nowUtc,
  required ReminderCopy copy,
}) {
  final candidates = <({CalendarEvent event, int eta, DateTime fireAt})>[];
  for (final event in remindableEvents(events, nowUtc: nowUtc)) {
    final eta = etaMinutesByEventId[event.id];
    if (eta == null || eta < 0) continue; // RM-3
    final fireAt = event.startsAt.toUtc().subtract(
      Duration(minutes: eta + leadMinutes),
    ); // RM-4
    if (!fireAt.isAfter(nowUtc)) continue;
    candidates.add((event: event, eta: eta, fireAt: fireAt));
  }
  candidates.sort((a, b) {
    final byTime = a.fireAt.compareTo(b.fireAt);
    return byTime != 0 ? byTime : a.event.id.compareTo(b.event.id);
  });

  final seen = <int>{};
  final reminders = <ScheduledReminder>[];
  for (final c in candidates) {
    final id = reminderIdFor(c.event.id);
    if (!seen.add(id)) continue; // RM-6: one reminder per notification id
    reminders.add(
      ScheduledReminder(
        id: id,
        title: copy.title(eventTitle: c.event.title, leadMinutes: leadMinutes),
        body: copy.body(
          travelMinutes: c.eta,
          location: c.event.location!.trim(),
        ),
        fireAtUtc: c.fireAt,
        payload: encodeReminderPayload(
          eventId: c.event.id,
          startsAt: c.event.startsAt,
        ),
      ),
    );
    if (reminders.length == kMaxReminders) break; // RM-5
  }
  return reminders;
}

/// The notification id for [eventId] (RM-6): the FNV-1a 32-bit hash of its
/// UTF-8 bytes, masked to 31 bits so it is a positive 32-bit int.
int reminderIdFor(String eventId) {
  var hash = 0x811c9dc5;
  for (final byte in _utf8(eventId)) {
    hash ^= byte;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

List<int> _utf8(String s) => const Utf8Encoder().convert(s);
