import 'package:navigatemyday/data/calendars/models/calendar_choice.dart';
import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

export 'package:navigatemyday/data/calendars/models/calendar_info.dart';

/// The calendars available per provider (Settings S-R39).
///
/// Not persisted: the pickers, Events and the event editor read it instead of
/// a map held by the settings controller. A source with no connected account
/// has no entry (or an empty list).
abstract interface class CalendarCatalog {
  /// Loads the calendars of every source. Never throws: a failure is an
  /// [Err].
  Future<Result<Map<CalendarSource, List<CalendarInfo>>, AppFailure>> load();
}

/// Removes ids that no longer exist from [choice] (Settings S-R29, Q14).
///
/// - Extras missing from [calendars] are dropped.
/// - A primary missing from [calendars] falls back to the first writable
///   calendar, else to empty (`''`).
/// - The primary is never also an extra.
///
/// An empty [calendars] list leaves [choice] untouched: an empty catalog
/// means "not connected or not loaded", and wiping the user's selection then
/// would lose it for good.
CalendarChoice pruneCalendarChoice(
  CalendarChoice choice,
  List<CalendarInfo> calendars,
) {
  if (calendars.isEmpty) return choice;
  final ids = {for (final calendar in calendars) calendar.id};
  var primaryId = choice.primaryId;
  if (primaryId.isNotEmpty && !ids.contains(primaryId)) {
    primaryId = '';
    for (final calendar in calendars) {
      if (calendar.isWritable) {
        primaryId = calendar.id;
        break;
      }
    }
  }
  final extras = {
    for (final id in choice.extraIds)
      if (ids.contains(id) && id != primaryId) id,
  };
  final unchanged =
      primaryId == choice.primaryId && extras.length == choice.extraIds.length;
  return unchanged
      ? choice
      : CalendarChoice(primaryId: primaryId, extraIds: extras);
}

/// Applies [pruneCalendarChoice] to every source in [choices] against
/// [catalog]. Returns [choices] itself when nothing changed, so the caller
/// can skip a write with an identity check.
Map<CalendarSource, CalendarChoice> pruneCalendarChoices(
  Map<CalendarSource, CalendarChoice> choices,
  Map<CalendarSource, List<CalendarInfo>> catalog,
) {
  var changed = false;
  final result = <CalendarSource, CalendarChoice>{};
  for (final entry in choices.entries) {
    final pruned = pruneCalendarChoice(
      entry.value,
      catalog[entry.key] ?? const <CalendarInfo>[],
    );
    if (!identical(pruned, entry.value)) changed = true;
    result[entry.key] = pruned;
  }
  return changed ? result : choices;
}

/// The calendars the "Default for new events" sheet offers (V-SET-10): the
/// checked ones (the primary or an extra of [choice]) that are writable, in
/// [catalog] order.
List<CalendarInfo> defaultCalendarCandidates({
  required CalendarChoice choice,
  required List<CalendarInfo> catalog,
}) => [
  for (final calendar in catalog)
    if (calendar.isWritable &&
        (calendar.id == choice.primaryId ||
            choice.extraIds.contains(calendar.id)))
      calendar,
];

/// The calendar id a new event is created in (V-SET-10), applying the prune
/// fallback to the stored default.
///
/// Returns [storedId] when it is one of [defaultCalendarCandidates] (checked,
/// in [catalog] and writable). Otherwise the first candidate in catalog order,
/// else `''` (the row reads "None"). Pure: nothing is written back, so the UI
/// reads through this on every build.
String resolveDefaultCalendarId({
  required CalendarChoice choice,
  required List<CalendarInfo> catalog,
  required String? storedId,
}) {
  final candidates = defaultCalendarCandidates(
    choice: choice,
    catalog: catalog,
  );
  if (storedId != null && candidates.any((c) => c.id == storedId)) {
    return storedId;
  }
  return candidates.isEmpty ? '' : candidates.first.id;
}
