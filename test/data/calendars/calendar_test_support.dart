import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';

/// A local wall-clock time as the UTC instant the repository receives as
/// `nowUtc`, so tests do not depend on the machine's time zone.
DateTime localInstant(int month, int day, [int hour = 10]) =>
    DateTime(2026, month, day, hour).toUtc();

/// A timed event [days] days after Nov 15 2026 (local), inside every window
/// that starts on Nov 15.
CalendarEvent timedEvent(
  String id, {
  String calendarId = 'cal-1',
  String title = 'Dentist',
  int days = 5,
  int hour = 14,
  bool isWritable = true,
}) => CalendarEvent(
  id: id,
  title: title,
  location: '1 A St',
  startsAt: DateTime(2026, 11, 15 + days, hour).toUtc(),
  endsAt: DateTime(2026, 11, 15 + days, hour + 1).toUtc(),
  calendarId: calendarId,
  calendarName: 'Personal',
  colorValue: 0xFF336699,
  isWritable: isWritable,
);

ProviderAccount accountOf(
  CalendarSource source, {
  String id = 'acct-1',
  String label = 'me@example.com',
}) => ProviderAccount(source: source, accountId: id, label: label);
