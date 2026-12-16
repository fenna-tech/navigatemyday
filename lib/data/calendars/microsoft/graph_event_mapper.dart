import 'package:navigatemyday/data/calendars/microsoft/ms_event_id.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';

/// What one Graph event object means for the local cache.
sealed class GraphEventChange {
  const GraphEventChange();
}

/// Insert or replace [event].
final class GraphUpsert extends GraphEventChange {
  const GraphUpsert(this.event);

  final CalendarEvent event;
}

/// The event ([eventId], prefixed `ms:`) was deleted or cancelled.
final class GraphRemoval extends GraphEventChange {
  const GraphRemoval(this.eventId);

  final String eventId;
}

/// Not usable (no id, no start or end, unreadable times): ignore it.
final class GraphSkipped extends GraphEventChange {
  const GraphSkipped();
}

/// Maps Microsoft Graph event objects to [CalendarEvent] and back.
///
/// Reading assumes the request carried `Prefer: outlook.timezone="UTC"`.
///
/// - Timed events: `start.dateTime` / `end.dateTime` have no offset
///   (`2026-10-24T16:00:00.0000000`) and are read as UTC instants.
/// - All-day events (`isAllDay`): become a local calendar date
///   (`DateTime(y, m, d)`). Graph can convert an all-day midnight into the
///   preferred zone (an event made at UTC+2 comes back as 22:00 the day
///   before), so a non-midnight time is moved to the device's zone and
///   rounded to the nearest midnight (see [parseDatePart]). Graph's end is
///   already the exclusive next midnight.
/// - Notes (`body`, `bodyPreview`) are never read or written.
///
/// The all-day mapping has not been checked against a live account (see
/// docs/integrations/microsoft.md).
abstract final class GraphEventMapper {
  /// Neutral grey for a calendar with no `hexColor` (data, not a theme
  /// token).
  static const int fallbackColorValue = 0xFF8E8E93;

  /// Classifies and maps one object of a Graph `value` array.
  ///
  /// [calendarId], [calendarName], [colorValue] and [isWritable] describe the
  /// calendar the event was read from; Graph does not repeat them per event.
  static GraphEventChange fromJson(
    Map<String, dynamic> json, {
    required String calendarId,
    required String calendarName,
    required int colorValue,
    required bool isWritable,
  }) {
    final id = json['id'];
    if (id is! String || id.isEmpty) return const GraphSkipped();
    final appId = MsEventId.format(id);
    if (json.containsKey('@removed') || json['isCancelled'] == true) {
      return GraphRemoval(appId);
    }

    final isAllDay = json['isAllDay'] == true;
    final startText = _dateTimeText(json['start']);
    final endText = _dateTimeText(json['end']);
    if (startText == null || endText == null) return const GraphSkipped();

    final DateTime? start;
    final DateTime? end;
    if (isAllDay) {
      start = parseDatePart(startText);
      end = parseDatePart(endText);
    } else {
      start = parseUtc(startText);
      end = parseUtc(endText);
    }
    if (start == null || end == null) return const GraphSkipped();

    final subject = json['subject'];
    final location = json['location'];
    final displayName = location is Map ? location['displayName'] : null;
    final place = displayName is String ? displayName.trim() : '';

    return GraphUpsert(
      CalendarEvent(
        id: appId,
        // A missing subject stays empty: the UI shows its own placeholder.
        title: subject is String ? subject : '',
        location: place.isEmpty ? null : place,
        startsAt: start,
        endsAt: end,
        isAllDay: isAllDay,
        calendarId: calendarId,
        calendarName: calendarName,
        colorValue: colorValue,
        isWritable: isWritable,
      ),
    );
  }

  static String? _dateTimeText(Object? field) {
    if (field is! Map) return null;
    final text = field['dateTime'];
    return text is String && text.isNotEmpty ? text : null;
  }

  static final RegExp _dateTime = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2}))?(?:[.,]\d+)?'
    r'(Z|[+-]\d{2}(?::?\d{2})?)?)?$',
  );

  /// Parses a Graph `dateTime` (no offset, 7 fraction digits) as a UTC
  /// instant. A trailing `Z` or offset, if present, is honoured. Null when it
  /// is not a valid date-time.
  static DateTime? parseUtc(String text) {
    final m = _dateTime.firstMatch(text.trim());
    if (m == null || m.group(4) == null) return null;
    final year = int.parse(m.group(1)!);
    final month = int.parse(m.group(2)!);
    final day = int.parse(m.group(3)!);
    final hour = int.parse(m.group(4)!);
    final minute = int.parse(m.group(5)!);
    final second = int.tryParse(m.group(6) ?? '0') ?? 0;
    if (!_valid(year, month, day) || hour > 23 || minute > 59 || second > 59) {
      return null;
    }
    final utc = DateTime.utc(year, month, day, hour, minute, second);
    return utc.subtract(_offset(m.group(7)));
  }

  /// The date of an all-day Graph `dateTime`, as a local calendar date
  /// (local 00:00). Null when invalid.
  ///
  /// A time of exactly 00:00 keeps its date. Any other time is a midnight
  /// that Graph converted to UTC: it is read as a UTC instant, moved to the
  /// device's zone and rounded to the nearest local midnight. That is exact
  /// when the event was made in the device's zone, and right for any zone
  /// within 12 hours of it. Any offset in the text is ignored.
  static DateTime? parseDatePart(String text) {
    final m = _dateTime.firstMatch(text.trim());
    if (m == null) return null;
    final year = int.parse(m.group(1)!);
    final month = int.parse(m.group(2)!);
    final day = int.parse(m.group(3)!);
    if (!_valid(year, month, day)) return null;
    final hour = int.tryParse(m.group(4) ?? '') ?? 0;
    final minute = int.tryParse(m.group(5) ?? '') ?? 0;
    if (hour == 0 && minute == 0) return DateTime(year, month, day);
    if (hour > 23 || minute > 59) return null;
    final local = DateTime.utc(year, month, day, hour, minute).toLocal();
    // DateTime normalizes day + 1 across month and year ends.
    return DateTime(
      local.year,
      local.month,
      local.hour >= 12 ? local.day + 1 : local.day,
    );
  }

  static bool _valid(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1) return false;
    final check = DateTime.utc(year, month, day);
    return check.month == month && check.day == day;
  }

  static Duration _offset(String? text) {
    if (text == null || text == 'Z') return Duration.zero;
    final sign = text.startsWith('-') ? -1 : 1;
    final digits = text.substring(1).replaceAll(':', '');
    final hours = int.parse(digits.substring(0, 2));
    final minutes = digits.length >= 4 ? int.parse(digits.substring(2, 4)) : 0;
    return Duration(minutes: sign * (hours * 60 + minutes));
  }

  /// `#rrggbb` (or `rrggbb`) as an opaque ARGB int; [fallbackColorValue] for
  /// an empty or malformed value (Graph sends `""` for "auto" colors).
  static int colorFromHex(String? hex) {
    var text = (hex ?? '').trim();
    if (text.startsWith('#')) text = text.substring(1);
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(text)) return fallbackColorValue;
    return 0xFF000000 | int.parse(text, radix: 16);
  }

  /// The JSON body for creating or updating [event].
  ///
  /// Only the modeled fields are sent: `subject`, `location.displayName`,
  /// `start`, `end`, `isAllDay`. Never `body`. [allDayTimeZone] (an IANA name)
  /// labels the midnight of an all-day event; timed events are always sent in
  /// UTC.
  ///
  /// An update always sends `location`, so clearing the field in the editor
  /// clears it at Graph; a create sends it only when there is one.
  static Map<String, dynamic> toJson(
    CalendarEvent event, {
    required bool forUpdate,
    required String allDayTimeZone,
  }) {
    final String start;
    final String end;
    final String zone;
    if (event.isAllDay) {
      start = _format(
        event.startsAt.year,
        event.startsAt.month,
        event.startsAt.day,
        0,
        0,
        0,
      );
      end = _format(
        event.endsAt.year,
        event.endsAt.month,
        event.endsAt.day,
        0,
        0,
        0,
      );
      zone = allDayTimeZone;
    } else {
      start = _formatUtc(event.startsAt.toUtc());
      end = _formatUtc(event.endsAt.toUtc());
      zone = 'UTC';
    }
    final place = event.location?.trim() ?? '';
    return {
      'subject': event.title,
      'isAllDay': event.isAllDay,
      'start': {'dateTime': start, 'timeZone': zone},
      'end': {'dateTime': end, 'timeZone': zone},
      if (forUpdate || place.isNotEmpty) 'location': {'displayName': place},
    };
  }

  static String _formatUtc(DateTime utc) =>
      _format(utc.year, utc.month, utc.day, utc.hour, utc.minute, utc.second);

  static String _format(int y, int mo, int d, int h, int mi, int s) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${y.toString().padLeft(4, '0')}-${two(mo)}-${two(d)}'
        'T${two(h)}:${two(mi)}:${two(s)}';
  }
}
