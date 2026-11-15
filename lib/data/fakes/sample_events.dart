import 'package:navigatemyday/data/events/models/calendar_event.dart';

/// Storyboard sample events, built relative to [now]'s local date.
///
/// Timed events are UTC instants offset from [now] (+45 min, +2 h, +4 h; Q14);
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
  final soon = nowUtc.add(const Duration(minutes: 45));
  final later = nowUtc.add(const Duration(hours: 2));
  final latest = nowUtc.add(const Duration(hours: 4));
  return [
    CalendarEvent(
      id: 'sample-dentist',
      title: 'Dentist Appointment',
      location: '123 Main St, Suite 400',
      startsAt: soon,
      endsAt: soon.add(const Duration(minutes: 45)),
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
      endsAt: later.add(const Duration(minutes: 30)),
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
      endsAt: latest.add(const Duration(hours: 1)),
      isAllDay: false,
      calendarId: 'google_primary',
      calendarName: 'Primary calendar',
      colorValue: 0xFF2563EB,
      isWritable: true,
    ),
  ];
}
