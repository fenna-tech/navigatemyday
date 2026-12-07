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
/// No ETA is stored: it is derived on read from the travel mode and
/// [etaDestination] (R19, D9): the place's coordinates when the source gave
/// them ([latitude] and [longitude], both or neither; Apple Maps-picked
/// places), else the [location] text.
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
    double? latitude,
    double? longitude,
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

  CalendarEvent._();

  /// Where to estimate the ETA to: `"lat, lng"` when both coordinates are
  /// set (CachingEtaEstimator uses that text as is), else the trimmed
  /// location; null when blank.
  String? get etaDestination {
    if (latitude != null && longitude != null) {
      return '${_degrees(latitude!)}, ${_degrees(longitude!)}';
    }
    final t = location?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}

/// Decimal degrees as plain text. Dart prints values below 1e-6 in
/// exponent form ("1e-7"), which parseCoordinates rejects, so those fall
/// back to fixed precision.
String _degrees(double value) {
  final text = value.toString();
  return text.contains('e') ? value.toStringAsFixed(6) : text;
}
