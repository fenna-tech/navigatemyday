import 'package:navigatemyday/features/events/event_time_format.dart';

/// Formats Groups dates and times in the device's local time (G-R18).
///
/// Wraps [EventTimeFormat], so the 24-hour setting and locale rules are the
/// same as in Events. Inputs may be UTC instants; they are converted with
/// `toLocal()` before formatting.
class GroupTimeFormat {
  GroupTimeFormat({required bool use24HourTime, String? locale})
    : _format = EventTimeFormat(use24HourTime: use24HourTime, locale: locale);

  final EventTimeFormat _format;

  /// Device-local day key `yyyy-MM-dd` (G-R23).
  static String dateKey(DateTime instant) => EventTimeFormat.dateKey(instant);

  /// Time of day, `HH:mm` or `h:mm a`.
  String time(DateTime instant) => _format.time(instant);

  /// Day header date, e.g. `Sun, Nov 15`.
  String dayLabel(DateTime instant) => _format.headerDate(instant);

  /// Event time text. Same local day as [now] and a single day: the time
  /// range only. Another day: the date, then the range. A range that spans
  /// days: both dates and times (G-R18).
  String eventRange(DateTime start, DateTime end, {required DateTime now}) {
    final startDay = dateKey(start);
    final endDay = dateKey(end);
    if (startDay != endDay) {
      return '${_format.editorDateTime(start)} – ${_format.editorDateTime(end)}';
    }
    final range = _format.timeRange(start, end);
    if (startDay == dateKey(now)) return range;
    return '${_format.headerDate(start)}, $range';
  }
}
