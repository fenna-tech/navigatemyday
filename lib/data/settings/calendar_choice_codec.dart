import 'dart:convert';

import 'package:navigatemyday/data/calendars/models/calendar_choice.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';

// Pure Dart (no drift, no repository): `app_database.dart` is a drift_dev
// input and uses [backfillDefaultCalendarIds] in its v8 -> v9 migration.

/// The JSON stored in `calendar_choices`: source name to the choice, with the
/// extras sorted so the text is stable.
String encodeCalendarChoices(Map<CalendarSource, CalendarChoice> choices) {
  return jsonEncode({
    for (final entry in choices.entries)
      entry.key.name: {
        'primaryId': entry.value.primaryId,
        'extraIds': entry.value.extraIds.toList()..sort(),
      },
  });
}

/// Reads [encodeCalendarChoices] output. Anything unreadable (not JSON, wrong
/// shape, an unknown source name, a malformed entry) is skipped, so the
/// affected source simply has no choice: an unknown stored value reads as the
/// default (S-R43).
Map<CalendarSource, CalendarChoice> decodeCalendarChoices(String stored) {
  final Object? decoded;
  try {
    decoded = jsonDecode(stored);
  } on FormatException {
    return const {};
  }
  if (decoded is! Map<String, dynamic>) return const {};
  final result = <CalendarSource, CalendarChoice>{};
  for (final entry in decoded.entries) {
    final source = CalendarSource.tryParse(entry.key);
    if (source == null) continue;
    try {
      result[source] = CalendarChoice.fromJson(
        entry.value as Map<String, dynamic>,
      );
    } on Object {
      continue;
    }
  }
  return result;
}

/// The JSON stored in `default_calendar_ids` (V-SET-10): source name to the
/// default calendar id for new events, sorted by source name so the text is
/// stable. Empty ids are not stored.
String encodeDefaultCalendarIds(Map<CalendarSource, String> ids) {
  final entries = [
    for (final entry in ids.entries)
      if (entry.value.isNotEmpty) entry,
  ]..sort((a, b) => a.key.name.compareTo(b.key.name));
  return jsonEncode({for (final entry in entries) entry.key.name: entry.value});
}

/// Reads [encodeDefaultCalendarIds] output. Unreadable text, a wrong shape, an
/// unknown source name, a non-string value and an empty id are all dropped, so
/// the affected source simply has no stored default (S-R43).
Map<CalendarSource, String> decodeDefaultCalendarIds(String stored) {
  final Object? decoded;
  try {
    decoded = jsonDecode(stored);
  } on FormatException {
    return const {};
  }
  if (decoded is! Map<String, dynamic>) return const {};
  final result = <CalendarSource, String>{};
  for (final entry in decoded.entries) {
    final source = CalendarSource.tryParse(entry.key);
    final id = entry.value;
    if (source == null || id is! String || id.isEmpty) continue;
    result[source] = id;
  }
  return result;
}

/// The v8 -> v9 backfill: the `default_calendar_ids` JSON for a row whose
/// `calendar_choices` is [calendarChoicesJson]. Each source's non-empty
/// `primaryId` becomes its default (the event editor offered the primary
/// first until now). Unreadable choices give `'{}'`.
String backfillDefaultCalendarIds(String calendarChoicesJson) {
  final choices = decodeCalendarChoices(calendarChoicesJson);
  return encodeDefaultCalendarIds({
    for (final entry in choices.entries) entry.key: entry.value.primaryId,
  });
}
