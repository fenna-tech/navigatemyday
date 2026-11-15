import 'package:intl/intl.dart';

/// The single place where the Events feature formats dates and times.
///
/// Every method takes an instant and formats it in the device's local time
/// (`toLocal()`), so callers can pass the UTC values stored on timed events
/// (R42). Month and weekday names and the day-period markers come from
/// [locale] (default: `Intl.getCurrentLocale()`). The 24-hour setting picks
/// `HH:mm` (R12) over `h:mm a` (R11).
///
/// The 12-hour form uses the explicit `h:mm a` pattern rather than
/// `DateFormat.jm()`: CLDR's `en_US` `jm` puts a narrow no-break space before
/// the marker, while R11 pins a plain space.
class EventTimeFormat {
  EventTimeFormat({required this.use24HourTime, String? locale})
    : locale = locale ?? Intl.getCurrentLocale();

  /// Whether times use the 24-hour clock (the app's 24-hour setting).
  final bool use24HourTime;

  /// The intl locale used for names and day periods.
  final String locale;

  /// Machine-readable local day key, `yyyy-MM-dd` (R4). Not user-facing, so
  /// always formatted with Latin digits.
  static String dateKey(DateTime instant) =>
      DateFormat('yyyy-MM-dd', 'en_US').format(instant.toLocal());

  /// Time of day: `HH:mm` (24-hour) or `h:mm a` (12-hour).
  String time(DateTime instant) {
    final local = instant.toLocal();
    if (use24HourTime) return DateFormat.Hm(locale).format(local);
    return '${_hourMinute12(local)} ${_dayPeriod(local)}';
  }

  /// Timed range with an en dash (R11, R12). In 12-hour form the day period
  /// is shown once, at the end, when start and end share it.
  String timeRange(DateTime start, DateTime end) {
    if (use24HourTime) return '${time(start)} – ${time(end)}';
    final localStart = start.toLocal();
    final localEnd = end.toLocal();
    final startPeriod = _dayPeriod(localStart);
    final endPeriod = _dayPeriod(localEnd);
    final startText = startPeriod == endPeriod
        ? _hourMinute12(localStart)
        : '${_hourMinute12(localStart)} $startPeriod';
    return '$startText – ${_hourMinute12(localEnd)} $endPeriod';
  }

  /// Day header date, e.g. `Sun, Nov 15` in `en_US` (R5).
  String headerDate(DateTime instant) =>
      DateFormat.MMMEd(locale).format(instant.toLocal());

  /// Detail sheet date, e.g. `Sun, Nov 15, 2026` in `en_US` (R13).
  String detailDate(DateTime instant) =>
      DateFormat.yMMMEd(locale).format(instant.toLocal());

  /// Editor start/end label: `MMM d, ` plus [time], e.g. `Nov 15, 10:00`
  /// with the 24-hour setting (R14).
  String editorDateTime(DateTime instant) =>
      '${DateFormat.MMMd(locale).format(instant.toLocal())}, ${time(instant)}';

  /// Editor label for an all-day date: `MMM d`, e.g. `Nov 23`, with no time
  /// (R17).
  String editorDate(DateTime date) =>
      DateFormat.MMMd(locale).format(date.toLocal());

  String _hourMinute12(DateTime local) =>
      DateFormat('h:mm', locale).format(local);

  String _dayPeriod(DateTime local) => DateFormat('a', locale).format(local);
}
