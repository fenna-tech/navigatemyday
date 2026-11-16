import 'package:navigatemyday/data/calendars/google/google_event_id.dart';
import 'package:navigatemyday/data/calendars/google/models/google_dtos.dart';
import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';

/// Maps Google Calendar payloads to the app models and back.
///
/// Time rules (AGENTS.md, `CalendarEvent`):
/// - timed events: `start.dateTime` / `end.dateTime` carry an offset and become
///   UTC instants. The event's own `timeZone` is not needed and not requested;
///   the device time zone is never assumed.
/// - all-day events: `start.date` / `end.date` become local-midnight
///   `DateTime(y, m, d)`. Google's end date is exclusive, as in the model, so
///   it is kept as is (a one-day event on D ends on D+1).
///
/// Notes (`description`) are neither read nor written.
abstract final class GoogleEventMapper {
  /// Calendar color when Google sends none or an unusable one (`#6A6F63`).
  static const int fallbackColor = 0xFF6A6F63;

  static final RegExp _hex6 = RegExp(r'^[0-9a-fA-F]{6}$');
  static final RegExp _dateOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static final RegExp _offset = RegExp(r'(Z|[+-]\d{2}:?\d{2})$');

  /// `#rrggbb` to an opaque ARGB int; [fallbackColor] for anything else.
  static int colorFromHex(String? hex) {
    final value = (hex ?? '').trim().replaceFirst('#', '');
    if (!_hex6.hasMatch(value)) return fallbackColor;
    return 0xFF000000 | int.parse(value, radix: 16);
  }

  /// A calendar list entry as a [CalendarInfo], or null when it has no id or is
  /// deleted or hidden. Writable means `accessRole` owner or writer.
  static CalendarInfo? calendarFromDto(
    GoogleCalendarListEntryDto dto, {
    required String accountLabel,
  }) {
    final id = dto.id;
    if (id == null || id.isEmpty) return null;
    if (dto.deleted == true || dto.hidden == true) return null;
    final override = dto.summaryOverride;
    final summary = dto.summary;
    final name = (override != null && override.isNotEmpty)
        ? override
        : (summary != null && summary.isNotEmpty)
        ? summary
        : id;
    return CalendarInfo(
      id: id,
      name: name,
      accountLabel: accountLabel,
      colorValue: colorFromHex(dto.backgroundColor),
      isWritable: dto.accessRole == 'owner' || dto.accessRole == 'writer',
    );
  }

  /// The id of a cancelled item (an event Google deleted), as the app id.
  static String? removedId(GoogleEventDto dto, String calendarId) {
    final id = dto.id;
    if (dto.status != 'cancelled' || id == null || id.isEmpty) return null;
    return GoogleEventId.build(calendarId, id);
  }

  /// An event of [calendar], or null when the item cannot be used: no id, no
  /// or unparseable start / end, or start and end of different kinds. One
  /// unusable item never fails a page. A missing title becomes an empty string;
  /// the UI shows its own placeholder.
  static CalendarEvent? eventFromDto(
    GoogleEventDto dto,
    CalendarInfo calendar,
  ) {
    final id = dto.id;
    if (id == null || id.isEmpty || dto.status == 'cancelled') return null;
    final start = dto.start;
    final end = dto.end;
    if (start == null || end == null) return null;

    final DateTime startsAt;
    final DateTime endsAt;
    final bool isAllDay;
    if (start.date != null) {
      final s = _parseDate(start.date);
      final e = _parseDate(end.date);
      if (s == null || e == null) return null;
      startsAt = s;
      endsAt = e;
      isAllDay = true;
    } else {
      final s = _parseInstant(start.dateTime);
      final e = _parseInstant(end.dateTime);
      if (s == null || e == null) return null;
      startsAt = s;
      endsAt = e;
      isAllDay = false;
    }
    final location = dto.location?.trim();
    return CalendarEvent(
      id: GoogleEventId.build(calendar.id, id),
      title: dto.summary ?? '',
      location: (location == null || location.isEmpty) ? null : location,
      startsAt: startsAt,
      endsAt: endsAt,
      isAllDay: isAllDay,
      calendarId: calendar.id,
      calendarName: calendar.name,
      colorValue: calendar.colorValue,
      isWritable: calendar.isWritable,
    );
  }

  /// The body of `events.insert`: title, location (when set), start, end.
  static Map<String, Object?> createBody(CalendarEvent event) {
    final location = event.location?.trim();
    return {
      'summary': event.title,
      if (location != null && location.isNotEmpty) 'location': location,
      'start': _time(event.startsAt, event.isAllDay, clearOther: false),
      'end': _time(event.endsAt, event.isAllDay, clearOther: false),
    };
  }

  /// The body of `events.patch`: only title, location, start and end. An empty
  /// location is sent as `""` so clearing it works. The unused one of `date` /
  /// `dateTime` is sent as `null`, so an event can switch between all-day and
  /// timed.
  static Map<String, Object?> patchBody(CalendarEvent event) => {
    'summary': event.title,
    'location': event.location?.trim() ?? '',
    'start': _time(event.startsAt, event.isAllDay, clearOther: true),
    'end': _time(event.endsAt, event.isAllDay, clearOther: true),
  };

  /// RFC 3339 UTC without fractional seconds when there are none.
  static String formatInstant(DateTime value) =>
      value.toUtc().toIso8601String().replaceFirst(RegExp(r'\.0+Z$'), 'Z');

  /// `yyyy-MM-dd` of the local calendar date of [value].
  static String formatDate(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year.toString().padLeft(4, '0')}-${two(value.month)}-'
        '${two(value.day)}';
  }

  static Map<String, Object?> _time(
    DateTime value,
    bool isAllDay, {
    required bool clearOther,
  }) {
    if (isAllDay) {
      return {'date': formatDate(value), if (clearOther) 'dateTime': null};
    }
    return {'dateTime': formatInstant(value), if (clearOther) 'date': null};
  }

  static DateTime? _parseDate(String? value) {
    if (value == null) return null;
    final match = _dateOnly.firstMatch(value);
    if (match == null) return null;
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    final date = DateTime(y, m, d);
    // DateTime rolls 2026-02-30 over to March; reject it instead.
    if (date.year != y || date.month != m || date.day != d) return null;
    return date;
  }

  /// A timed value must carry an offset: without one `DateTime.parse` would
  /// read it in the device zone, which is exactly what we must not assume.
  static DateTime? _parseInstant(String? value) {
    if (value == null || !value.contains('T') || !_offset.hasMatch(value)) {
      return null;
    }
    return DateTime.tryParse(value)?.toUtc();
  }
}
