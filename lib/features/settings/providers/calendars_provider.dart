import 'package:riverpod/riverpod.dart' show AsyncValue, Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';

part 'calendars_provider.g.dart';

/// The calendars available per source, loaded once from
/// [calendarCatalogProvider] (Settings S-R39).
///
/// Empty until loaded, and empty when the catalog fails (the pickers then
/// show no calendars, and a stored choice is left alone, S-R29). Outside the
/// demo profile the catalog is empty.
@Riverpod(keepAlive: true)
Future<Map<CalendarSource, List<CalendarInfo>>> calendarsBySource(
  Ref ref,
) async {
  final result = await ref.watch(calendarCatalogProvider).load();
  return result.valueOrNull ?? const <CalendarSource, List<CalendarInfo>>{};
}

/// Reading the loaded catalog without handling loading or error states.
extension CalendarsBySourceValue
    on AsyncValue<Map<CalendarSource, List<CalendarInfo>>> {
  /// The calendars of [source]; empty while loading or on failure.
  List<CalendarInfo> of(CalendarSource source) =>
      valueOrNull?[source] ?? const <CalendarInfo>[];
}
