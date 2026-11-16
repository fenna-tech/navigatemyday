import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

/// The [CalendarCatalog] of the dev and prod profiles: the calendar lists of
/// the real providers.
///
/// [load] asks every configured provider for its calendars (the providers
/// answer `signedOut` without network or UI when no account is connected).
/// A source that fails for any reason, or is not signed in, maps to an empty
/// list; the others are unaffected. The result is always `Ok`, and has an
/// entry for every provider this platform has.
///
/// Nothing is cached here and nothing watches the accounts: the catalog is
/// read again by calling [load], so whoever shows calendars re-reads it when
/// `calendarAccountsProvider` changes (see `docs/integrations/calendar-sync.md`).
class ProviderCalendarCatalog implements CalendarCatalog {
  ProviderCalendarCatalog(this._providers);

  final Map<CalendarSource, CalendarProvider> _providers;

  @override
  Future<Result<Map<CalendarSource, List<CalendarInfo>>, AppFailure>>
  load() async {
    final entries = await Future.wait([
      for (final entry in _providers.entries) _calendarsOf(entry.value),
    ]);
    final sources = _providers.keys.toList();
    return Ok({
      for (var i = 0; i < sources.length; i++) sources[i]: entries[i],
    });
  }

  Future<List<CalendarInfo>> _calendarsOf(CalendarProvider provider) async {
    if (!provider.isConfigured) return const <CalendarInfo>[];
    try {
      final result = await provider.calendars();
      return result.valueOrNull ?? const <CalendarInfo>[];
    } on Object {
      return const <CalendarInfo>[];
    }
  }
}
