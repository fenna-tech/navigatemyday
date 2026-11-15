import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

part 'calendar_event.freezed.dart';

/// Immutable model representing a single calendar appointment or reminder.
///
/// Timed events store [startsAt] and [endsAt] as UTC instants (R42); convert
/// with `toLocal()` only for display, day grouping and comparisons with "now".
/// All-day events keep their current local representation until D3.
///
/// Not `const`: the UTC assert reads `DateTime.isUtc`, which is not a
/// constant expression.
@freezed
abstract class CalendarEvent with _$CalendarEvent {
  @Assert(
    'isAllDay || (startsAt.isUtc && endsAt.isUtc)',
    'Timed events must store startsAt and endsAt in UTC (R42).',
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
    int? etaMinutes,
    TravelMode? travelModeOverride,
  }) = _CalendarEvent;
}
