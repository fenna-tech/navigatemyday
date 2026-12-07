import 'package:drift/drift.dart';

import 'package:navigatemyday/data/db/saved_places_table.dart';

/// Events of connected calendar providers, kept so the last synced events
/// show when a fetch fails (offline). One row per event.
///
/// Time columns follow the `CalendarEvent` invariants:
/// - timed events: [startsAtMs] / [endsAtMs] are UTC epoch milliseconds;
/// - all-day events: local calendar dates, never converted between zones. They
///   are stored as the epoch milliseconds of `DateTime.utc(y, m, d)` for the
///   date, and read back as the local midnight `DateTime(y, m, d)`. [endsAtMs]
///   is the exclusive end (the day after the last day).
///
/// The row class is `CachedEventRow`; the domain model is `CalendarEvent`.
@DataClassName('CachedEventRow')
class CachedEvents extends Table {
  @override
  String get tableName => 'cached_events';

  /// The provider-prefixed `CalendarEvent.id` (`google:<cal>:<id>`,
  /// `ms:<id>`, `apple:<id>`).
  TextColumn get id => text()();

  /// `CalendarSource.name`.
  TextColumn get source => text()();

  /// The calendar the row is filed under (`CalendarEvent.calendarId`).
  TextColumn get calendarId => text()();

  TextColumn get title => text()();

  TextColumn get location => text().nullable()();

  /// See the class comment.
  IntColumn get startsAtMs => integer()();

  /// See the class comment.
  IntColumn get endsAtMs => integer()();

  BoolColumn get isAllDay => boolean().withDefault(const Constant(false))();

  TextColumn get calendarName => text()();

  /// ARGB, as `CalendarEvent.colorValue`.
  IntColumn get colorValue => integer()();

  BoolColumn get isWritable => boolean().withDefault(const Constant(true))();

  TextColumn get groupName => text().nullable()();

  /// `TravelMode.name`; app-local, never sent to a provider. Kept when a
  /// provider page updates the event.
  TextColumn get travelModeOverride => text().nullable()();

  /// UTC instant the row was last written from a provider.
  IntColumn get fetchedAt => integer().map(const UtcMillisConverter())();

  /// Coordinates of the event's place when the source supplied them (Apple
  /// Maps-picked places), else null. Declared last so an upgraded table (columns
  /// appended by `addColumn`) matches a new one.
  RealColumn get latitude => real().nullable()();

  RealColumn get longitude => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Incremental-sync bookkeeping, one row per `(source, calendarId)`.
///
/// The row class is `CalendarSyncStateRow`; the domain model is `SyncState`.
@DataClassName('CalendarSyncStateRow')
class CalendarSyncStates extends Table {
  @override
  String get tableName => 'calendar_sync_states';

  /// `CalendarSource.name`.
  TextColumn get source => text()();

  TextColumn get calendarId => text()();

  /// Google `nextSyncToken` or the Graph `@odata.deltaLink`. Null: the next
  /// call is a full fetch.
  TextColumn get syncToken => text().nullable()();

  /// UTC window of the last full fetch.
  IntColumn get windowStart => integer().map(const UtcMillisConverter())();

  IntColumn get windowEnd => integer().map(const UtcMillisConverter())();

  IntColumn get lastFullSyncAt => integer().map(const UtcMillisConverter())();

  IntColumn get lastSuccessAt => integer().map(const UtcMillisConverter())();

  @override
  Set<Column> get primaryKey => {source, calendarId};
}

/// Which provider account the cached events of a source belong to, one row per
/// source (absent until an account has connected).
///
/// Lets a restore or sign-in tell "the same account came back" (keep the
/// cache, e.g. after an offline start) from "another account" (clear it). Holds
/// the provider's opaque account id, never a credential or an e-mail.
///
/// The row class is `CalendarCacheOwnerRow`.
@DataClassName('CalendarCacheOwnerRow')
class CalendarCacheOwners extends Table {
  @override
  String get tableName => 'calendar_cache_owners';

  /// `CalendarSource.name`.
  TextColumn get source => text()();

  /// `ProviderAccount.accountId`.
  TextColumn get accountId => text()();

  @override
  Set<Column> get primaryKey => {source};
}
