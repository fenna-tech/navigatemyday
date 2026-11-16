import 'package:navigatemyday/data/calendars/apple/apple_event_id.dart';
import 'package:navigatemyday/data/calendars/google/google_event_id.dart';
import 'package:navigatemyday/data/calendars/microsoft/ms_event_id.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/models/sync_outcome.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

export 'package:navigatemyday/data/calendars/sync/models/sync_outcome.dart';

/// The events of the connected calendar providers: what the UI reads (the
/// on-device cache, always available, also offline), how it is refreshed from
/// the providers, and how events are written back.
///
/// Reads never wait for the network: [watchEvents] streams the cache, and
/// [refresh] updates it. A failing refresh leaves the cache as it was.
///
/// Every method returns normally: failures are values ([SyncOutcome],
/// [Err]); no `DioException`, `PlatformException` or provider error escapes.
abstract interface class CalendarSyncRepository {
  /// The cached events of [source] filed under [calendarIds], by start time,
  /// emitted now and after every change (a refresh, a write, a sign-out).
  ///
  /// Not filtered by window and not by connection: the caller keeps what
  /// overlaps the days it shows, and asks only for sources it wants to show.
  /// Titles are `''` when the provider had none (the UI shows its own
  /// placeholder).
  Stream<List<CalendarEvent>> watchEvents(
    CalendarSource source,
    Set<String> calendarIds,
  );

  /// Fetches the changes of [calendarIds] of [source] into the cache.
  ///
  /// The window is local today 00:00 to +31 days 00:00 (see
  /// [calendarSyncWindow]) at [nowUtc]. A calendar whose stored window is not
  /// today's is fetched in full again (the daily reset); otherwise
  /// incrementally. Calendars sync independently (a failure of one does not
  /// affect the others), and calls for the same source never run
  /// concurrently: an overlapping call for the same calendars and the same
  /// local day joins the running one, any other runs after it.
  ///
  /// When the provider reports that the session is gone (`needsReauth`, a
  /// missing scope) the account becomes `needsReauth` in `CalendarAccounts`.
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  });

  /// Creates [event] in its `calendarId` at [source] and caches the saved
  /// event (with the provider id). The id of [event] is ignored.
  ///
  /// `Err(forbidden)` for a read-only event, `Err(notConfigured)` for a source
  /// without provider. Needs the network: there is no offline queue.
  Future<Result<CalendarEvent, AppFailure>> createEvent(
    CalendarSource source,
    CalendarEvent event,
  );

  /// Updates the event with `event.id` (one occurrence of a recurring event),
  /// at the provider [calendarSourceOfEventId] names, and caches the result.
  /// The returned event may have a different id (Apple recurring occurrences).
  ///
  /// `Err(badRequest)` if `event.calendarId` differs from the cached copy's
  /// (events never move between calendars); `Err(forbidden)` if read-only.
  Future<Result<CalendarEvent, AppFailure>> updateEvent(CalendarEvent event);

  /// Deletes [event] at its provider and from the cache. A provider that no
  /// longer has it counts as success. `Err(forbidden)` if read-only.
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event);

  /// Forgets everything of [source]: removes its cached events, sync state and
  /// account marker. Call it when the account signs out or another account
  /// takes over (`CalendarAccounts`), instead of clearing the cache directly.
  ///
  /// Also invalidates the work in flight for [source]: a refresh that started
  /// before this call does not apply its fetched page afterwards (it reports
  /// `signedOut` for its calendars), and a write's write-through is skipped, so
  /// a signed-out account's events never come back. `Err(storage)` when the
  /// cache could not be cleared (the in-flight work is invalidated anyway).
  Future<Result<void, AppFailure>> forgetSource(CalendarSource source);

  /// Sets or, with null, clears the travel mode override of the cached event
  /// [eventId]. Local only: never sent to a provider; survives refreshes.
  /// Unknown ids and storage errors are ignored.
  Future<void> setTravelModeOverride(String eventId, TravelMode? mode);

  /// The latest successful sync of any calendar of [source], or null.
  Future<DateTime?> lastSuccess(CalendarSource source);
}

/// The fetch window at [nowUtc]: local today 00:00 to local today + 31 days
/// 00:00, as UTC instants (the end is exclusive).
({DateTime startUtc, DateTime endUtc}) calendarSyncWindow(DateTime nowUtc) {
  final local = nowUtc.toLocal();
  return (
    startUtc: DateTime(local.year, local.month, local.day).toUtc(),
    endUtc: DateTime(local.year, local.month, local.day + 31).toUtc(),
  );
}

/// The provider an event id belongs to (`google:`, `ms:`, `apple:` prefix), or
/// null for any other id.
CalendarSource? calendarSourceOfEventId(String eventId) {
  if (eventId.startsWith(GoogleEventId.prefix)) return CalendarSource.google;
  if (eventId.startsWith(MsEventId.prefix)) return CalendarSource.microsoft;
  if (eventId.startsWith(AppleEventId.prefix)) return CalendarSource.apple;
  return null;
}
