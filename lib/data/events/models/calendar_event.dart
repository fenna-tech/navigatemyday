import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

part 'calendar_event.freezed.dart';

/// Immutable model representing a single calendar appointment or reminder.
///
/// Timed events store [startsAt] and [endsAt] as UTC instants (R42); convert
/// with `toLocal()` only for display, day grouping and comparisons with "now".
///
/// All-day events are local calendar dates, never converted between zones
/// (R16, D3): [startsAt] is local 00:00 of the first day and [endsAt] is
/// local 00:00 of the day after the last day (exclusive, as Google does). A
/// one-day event on D is `D 00:00` to `D+1 00:00`.
///
/// No ETA is stored: it is derived on read from the travel mode and the
/// location (R19, D9).
///
/// Not `const`: the asserts read `DateTime.isUtc`, which is not a constant
/// expression.
@freezed
abstract class CalendarEvent with _$CalendarEvent {
  @Assert(
    'isAllDay || (startsAt.isUtc && endsAt.isUtc)',
    'Timed events must store startsAt and endsAt in UTC (R42).',
  )
  @Assert(
    '!isAllDay || (!startsAt.isUtc && !endsAt.isUtc)',
    'All-day events must store local calendar dates, not UTC (R16).',
  )
  factory CalendarEvent({
    required String id,
    required String title,
    String? location,
    required DateTime startsAt,
    required DateTime endsAt,
    @Default(false) bool isAllDay,
    required String calendarId,
    required String calendarName,
    required int colorValue,
    @Default(true) bool isWritable,
    String? groupName,
    TravelMode? travelModeOverride,
  }) = _CalendarEvent;
}
