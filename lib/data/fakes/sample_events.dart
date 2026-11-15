import 'package:navigatemyday/data/events/models/calendar_event.dart';

/// Storyboard sample events, built relative to [now]'s local date.
///
/// Timed events are UTC instants offset from [now] (+45 min, +2 h, +4 h; Q14),
/// clamped to end by 23:59 local today;
/// the all-day event is a local date with an exclusive end (R16, D3).
///
/// Demo flavor and tests only (spec section 4). No ETAs are stored: in the
/// demo they come from the fixed ETA table (R21, D9).
List<CalendarEvent> buildSampleEvents(DateTime now) {
  final local = now.toLocal();
  final today = DateTime(local.year, local.month, local.day);
  // Q14: timed samples are seeded relative to now so the demo Home is never
  // empty late in the day.
  final nowUtc = now.toUtc();
  final endOfDay = DateTime(today.year, today.month, today.day, 23, 59).toUtc();
  var soon = nowUtc.add(const Duration(minutes: 45));
  var later = nowUtc.add(const Duration(hours: 2));
  var latest = nowUtc.add(const Duration(hours: 4));
  var soonLen = const Duration(minutes: 45);
  var laterLen = const Duration(minutes: 30);
  var latestLen = const Duration(hours: 1);
  if (latest.add(latestLen).isAfter(endOfDay)) {
    // Not enough of today left: spread the three across what remains, in the
    // same order, all ending by 23:59 local.
    final remaining = endOfDay.difference(nowUtc);
    if (remaining < const Duration(minutes: 20)) {
      // First one is in progress so Home still has a Next Up.
      final room = remaining.isNegative ? Duration.zero : remaining;
      soon = nowUtc;
      later = nowUtc.add(const Duration(minutes: 1));
      latest = nowUtc.add(const Duration(minutes: 2));
      soonLen = room;
      laterLen = room > const Duration(minutes: 1)
          ? room - const Duration(minutes: 1)
          : Duration.zero;
      latestLen = room > const Duration(minutes: 2)
          ? room - const Duration(minutes: 2)
          : Duration.zero;
    } else {
      final quarter = remaining ~/ 4;
      soon = nowUtc.add(quarter);
      later = nowUtc.add(quarter * 2);
      latest = nowUtc.add(quarter * 3);
      soonLen = laterLen = latestLen = quarter;
    }
  }
  return [
    CalendarEvent(
      id: 'sample-dentist',
      title: 'Dentist Appointment',
      location: '123 Main St, Suite 400',
      startsAt: soon,
      endsAt: soon.add(soonLen),
      isAllDay: false,
      calendarId: 'google_primary',
      calendarName: 'Primary calendar',
      colorValue: 0xFF2563EB,
      isWritable: true,
    ),
    CalendarEvent(
      id: 'sample-care-team',
      title: 'Care Team Check-in',
      location: 'Oak Clinic',
      startsAt: later,
      endsAt: later.add(laterLen),
      isAllDay: false,
      calendarId: 'group_family_care',
      calendarName: 'Family Care',
      groupName: 'Family Care',
      colorValue: 0xFF0D9488,
      isWritable: true,
    ),
    CalendarEvent(
      id: 'sample-us-holidays',
      title: 'US Holidays',
      location: null,
      startsAt: DateTime(today.year, today.month, today.day + 1),
      endsAt: DateTime(today.year, today.month, today.day + 2),
      isAllDay: true,
      calendarId: 'google_holidays',
      calendarName: 'US Holidays',
      colorValue: 0xFF7C3AED,
      isWritable: false,
    ),
    CalendarEvent(
      id: 'sample-pt',
      title: 'Physical Therapy',
      location: '123 Main St, Boston',
      startsAt: latest,
      endsAt: latest.add(latestLen),
      isAllDay: false,
      calendarId: 'google_primary',
      calendarName: 'Primary calendar',
      colorValue: 0xFF2563EB,
      isWritable: true,
    ),
  ];
}
