import 'package:navigatemyday/data/events/models/calendar_event.dart';

/// Storyboard sample events, built relative to [now]'s local date.
///
/// Timed events are UTC instants equal to the local wall-clock times (R42);
/// the all-day event keeps its local representation until D3.
///
/// Demo flavor and tests only (spec section 4). The ETAs 18/12/20 are pinned
/// as-is (R21 KNOWN BUG): they do not all match the fixed ETA table.
List<CalendarEvent> buildSampleEvents(DateTime now) {
  final local = now.toLocal();
  final today = DateTime(local.year, local.month, local.day);
  return [
    CalendarEvent(
      id: 'sample-dentist',
      title: 'Dentist Appointment',
      location: '123 Main St, Suite 400',
      startsAt: DateTime(today.year, today.month, today.day, 14, 0).toUtc(),
      endsAt: DateTime(today.year, today.month, today.day, 14, 45).toUtc(),
      isAllDay: false,
      calendarId: 'google_primary',
      calendarName: 'Primary calendar',
      colorValue: 0xFF2563EB,
      isWritable: true,
      etaMinutes: 18,
    ),
    CalendarEvent(
      id: 'sample-care-team',
      title: 'Care Team Check-in',
      location: 'Oak Clinic',
      startsAt: DateTime(today.year, today.month, today.day, 16, 0).toUtc(),
      endsAt: DateTime(today.year, today.month, today.day, 16, 30).toUtc(),
      isAllDay: false,
      calendarId: 'group_family_care',
      calendarName: 'Family Care',
      groupName: 'Family Care',
      colorValue: 0xFF0D9488,
      isWritable: true,
      etaMinutes: 12,
    ),
    CalendarEvent(
      id: 'sample-us-holidays',
      title: 'US Holidays',
      location: null,
      startsAt: DateTime(today.year, today.month, today.day + 1, 0, 0),
      endsAt: DateTime(today.year, today.month, today.day + 1, 23, 59, 59),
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
      startsAt: DateTime(today.year, today.month, today.day + 2, 10, 0).toUtc(),
      endsAt: DateTime(today.year, today.month, today.day + 2, 11, 0).toUtc(),
      isAllDay: false,
      calendarId: 'google_primary',
      calendarName: 'Primary calendar',
      colorValue: 0xFF2563EB,
      isWritable: true,
      etaMinutes: 20,
    ),
  ];
}
