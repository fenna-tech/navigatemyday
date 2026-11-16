import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';

part 'provider_events_page.freezed.dart';

/// The result of one `CalendarProvider.events` call for one calendar: every
/// page of the provider's answer, already followed to the end and mapped to
/// [CalendarEvent]s.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class ProviderEventsPage with _$ProviderEventsPage {
  const factory ProviderEventsPage({
    /// Events to insert or replace, keyed by [CalendarEvent.id].
    @Default(<CalendarEvent>[]) List<CalendarEvent> upserts,

    /// Ids of events the provider deleted or cancelled (Google
    /// `status: cancelled`, Graph `@removed` or `isCancelled`).
    @Default(<String>{}) Set<String> removedIds,

    /// The cursor for the next incremental call (Google `nextSyncToken`, Graph
    /// `@odata.deltaLink`), or null when the provider gave none.
    String? nextSyncToken,

    /// True when [upserts] is a complete snapshot of the requested window, not
    /// a delta: the call had no sync token, or the token had expired and the
    /// provider refetched in full. The cache then replaces every row of the
    /// calendar instead of merging.
    @Default(false) bool fullResync,
  }) = _ProviderEventsPage;
}
