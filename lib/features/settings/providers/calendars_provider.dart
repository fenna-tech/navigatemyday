import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';

// Hand-written (not `@Riverpod`) on purpose: it watches
// `calendarAccountsProvider`, which is hand-written because its cache provider
// reaches `drift_flutter` (see build.yaml). Used exactly like a generated one.

/// The calendars available per source, from [calendarCatalogProvider]
/// (Settings S-R39).
///
/// Loaded again whenever [calendarAccountsProvider] changes, so a connect or
/// disconnect refreshes the lists (the catalog does not watch the accounts
/// itself). While reloading the previous value stays readable.
///
/// Empty until loaded, and empty when the catalog fails (the pickers then
/// show no calendars, and a stored choice is left alone, S-R29). Outside the
/// demo profile the catalog lists the connected providers' calendars.
final calendarsBySourceProvider =
    FutureProvider<Map<CalendarSource, List<CalendarInfo>>>((ref) async {
      ref.watch(calendarAccountsProvider);
      final result = await ref.watch(calendarCatalogProvider).load();
      return result.valueOrNull ?? const <CalendarSource, List<CalendarInfo>>{};
    });

/// Reading the loaded catalog without handling loading or error states.
extension CalendarsBySourceValue
    on AsyncValue<Map<CalendarSource, List<CalendarInfo>>> {
  /// The calendars of [source]; empty while loading or on failure.
  List<CalendarInfo> of(CalendarSource source) =>
      valueOrNull?[source] ?? const <CalendarInfo>[];
}
