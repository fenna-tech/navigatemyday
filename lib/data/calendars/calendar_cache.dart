import 'package:drift/drift.dart';

import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/models/sync_state.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// The fetch window a full sync covered: UTC instants.
typedef SyncWindow = ({DateTime startUtc, DateTime endUtc});

/// On-device store of provider events and incremental-sync state.
///
/// Lets the last synced events show when a fetch fails (offline), and keeps
/// the sync tokens between launches. Holds no credentials.
///
/// Methods throw on a storage failure; the repository that uses the cache maps
/// that to `AppFailure.storage`.
abstract interface class CalendarCache {
  /// The cached events of [source] filed under [calendarIds], by start time.
  /// Empty when [calendarIds] is empty. The window is not applied: the caller
  /// filters.
  Future<List<CalendarEvent>> eventsFor(
    CalendarSource source,
    Set<String> calendarIds,
  );

  /// Like [eventsFor], and emits again whenever any of those rows change
  /// (a sync, a write-through, a travel mode override, a sign-out). Emits the
  /// current rows first. Not filtered by window, for the same reason.
  Stream<List<CalendarEvent>> watchEventsFor(
    CalendarSource source,
    Set<String> calendarIds,
  );

  /// The cached copy of the event with [id], or null.
  Future<CalendarEvent?> eventById(String id);

  /// Write-through after a successful provider write: inserts or replaces
  /// [event] under its own `calendarId`, in one transaction, without touching
  /// the sync state (the next sync converges either way).
  ///
  /// When [replacesId] differs from `event.id` (the provider changed the id,
  /// as EventKit does for a recurring occurrence) the old row is removed in the
  /// same transaction. The travel mode override of the replaced or previous row
  /// survives when [event] carries none.
  Future<void> putEvent(
    CalendarSource source,
    CalendarEvent event, {
    String? replacesId,
  });

  /// Write-through after a successful delete. Unknown ids are ignored.
  Future<void> removeEvent(String id);

  /// Sets (or, with null, clears) the app-local travel mode override of the
  /// event with [id]. Unknown ids are ignored. Never sent to a provider.
  Future<void> setTravelModeOverride(String id, TravelMode? mode);

  /// Applies one provider result for [calendarId] in a single transaction, so a
  /// reader never sees half of it.
  ///
  /// - `page.fullResync`: every cached row of the calendar is replaced by
  ///   [ProviderEventsPage.upserts], and [window] (required) and the sync
  ///   token are stored.
  /// - otherwise: [ProviderEventsPage.removedIds] are deleted and the upserts
  ///   are inserted or replaced. Needs a stored sync state (throws
  ///   [StateError] without one).
  ///
  /// Rows are filed under [calendarId]. The app-local travel mode override of
  /// an event survives an update that does not carry one.
  Future<void> applyPage(
    CalendarSource source,
    String calendarId,
    ProviderEventsPage page, {
    SyncWindow? window,
  });

  /// The sync state of one calendar, or null before its first full sync.
  Future<SyncState?> syncState(CalendarSource source, String calendarId);

  /// Sign-out: removes every event, sync state and the account marker of
  /// [source].
  Future<void> clearSource(CalendarSource source);

  /// The provider account id the cached events of [source] belong to, or null
  /// when none was recorded (before the first connect, or after
  /// [clearSource]). Opaque id, not an e-mail.
  Future<String?> ownerAccountId(CalendarSource source);

  /// Records that the cache of [source] belongs to [accountId]. Does not touch
  /// the events: the caller clears them first when the account changed.
  Future<void> setOwnerAccountId(CalendarSource source, String accountId);

  /// Daily reset: forgets every sync token (all sources) so the next sync of
  /// each calendar is a full fetch. Cached events stay until that fetch
  /// replaces them.
  Future<void> clearSyncTokens();

  /// The most recent successful sync of any calendar of [source], or null.
  Future<DateTime?> lastSuccess(CalendarSource source);
}

/// [CalendarCache] over the drift [AppDatabase] (tables `cached_events`,
/// `calendar_sync_states` and `calendar_cache_owners`).
class DriftCalendarCache implements CalendarCache {
  /// [clock] stamps `fetchedAt` and the sync times.
  DriftCalendarCache(this._db, {this._clock = const SystemClock()});

  final AppDatabase _db;
  final Clock _clock;

  @override
  Future<List<CalendarEvent>> eventsFor(
    CalendarSource source,
    Set<String> calendarIds,
  ) async {
    if (calendarIds.isEmpty) return const [];
    final rows = <CachedEventRow>[];
    for (final chunk in _chunks(calendarIds.toList())) {
      rows.addAll(
        await (_db.select(_db.cachedEvents)
              ..where(
                (t) => t.source.equals(source.name) & t.calendarId.isIn(chunk),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.startsAtMs)]))
            .get(),
      );
    }
    final events = [for (final row in rows) _fromRow(row)];
    events.sort(_byStartThenId);
    return events;
  }

  @override
  Stream<List<CalendarEvent>> watchEventsFor(
    CalendarSource source,
    Set<String> calendarIds,
  ) {
    if (calendarIds.isEmpty) return Stream.value(const <CalendarEvent>[]);
    // SQLite caps the bound variables of one statement (see [_chunks]). A
    // list that fits is filtered in SQL; a longer one cannot be one `IN (...)`
    // and is filtered here instead (the watched query then covers the whole
    // source, so unrelated rows of the source re-emit it, which is harmless).
    final fits = calendarIds.length <= _maxBoundIds;
    final query = _db.select(_db.cachedEvents)
      ..where(
        (t) => fits
            ? t.source.equals(source.name) & t.calendarId.isIn(calendarIds)
            : t.source.equals(source.name),
      );
    return query.watch().map((rows) {
      final events = [
        for (final row in rows)
          if (fits || calendarIds.contains(row.calendarId)) _fromRow(row),
      ];
      events.sort(_byStartThenId);
      return events;
    });
  }

  @override
  Future<CalendarEvent?> eventById(String id) async {
    final row = await (_db.select(
      _db.cachedEvents,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<void> putEvent(
    CalendarSource source,
    CalendarEvent event, {
    String? replacesId,
  }) => _db.transaction(() async {
    final replaced = replacesId != null && replacesId != event.id
        ? replacesId
        : null;
    final rows = await (_db.select(
      _db.cachedEvents,
    )..where((t) => t.id.isIn([event.id, ?replaced]))).get();
    // The same event's override wins over the replaced row's.
    String? kept;
    for (final row in rows) {
      if (row.travelModeOverride == null) continue;
      if (row.id == event.id || kept == null) kept = row.travelModeOverride;
    }
    if (replaced != null) {
      await (_db.delete(
        _db.cachedEvents,
      )..where((t) => t.id.equals(replaced))).go();
    }
    await _db
        .into(_db.cachedEvents)
        .insertOnConflictUpdate(
          _toCompanion(
            source,
            event.calendarId,
            event,
            _clock.now().toUtc(),
            kept,
          ),
        );
  });

  @override
  Future<void> removeEvent(String id) async {
    await (_db.delete(_db.cachedEvents)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> setTravelModeOverride(String id, TravelMode? mode) async {
    await (_db.update(_db.cachedEvents)..where((t) => t.id.equals(id))).write(
      CachedEventsCompanion(travelModeOverride: Value(mode?.name)),
    );
  }

  @override
  Future<void> applyPage(
    CalendarSource source,
    String calendarId,
    ProviderEventsPage page, {
    SyncWindow? window,
  }) async {
    if (page.fullResync && window == null) {
      throw ArgumentError.value(
        window,
        'window',
        'A full resync needs the window it covered.',
      );
    }
    await _db.transaction(() async {
      final now = _clock.now().toUtc();
      final state =
          await (_db.select(_db.calendarSyncStates)..where(
                (t) =>
                    t.source.equals(source.name) &
                    t.calendarId.equals(calendarId),
              ))
              .getSingleOrNull();
      if (!page.fullResync && state == null) {
        throw StateError('An incremental page needs a prior full sync.');
      }

      // App-local overrides of this calendar's events, kept across updates.
      final overrides = <String, String>{
        for (final row
            in await (_db.select(_db.cachedEvents)..where(
                  (t) =>
                      t.source.equals(source.name) &
                      t.calendarId.equals(calendarId) &
                      t.travelModeOverride.isNotNull(),
                ))
                .get())
          row.id: row.travelModeOverride!,
      };

      if (page.fullResync) {
        await (_db.delete(_db.cachedEvents)..where(
              (t) =>
                  t.source.equals(source.name) &
                  t.calendarId.equals(calendarId),
            ))
            .go();
      } else {
        for (final chunk in _chunks(page.removedIds.toList())) {
          await (_db.delete(_db.cachedEvents)
                ..where((t) => t.source.equals(source.name) & t.id.isIn(chunk)))
              .go();
        }
      }

      await _db.batch((batch) {
        batch.insertAllOnConflictUpdate(_db.cachedEvents, [
          for (final event in page.upserts)
            _toCompanion(source, calendarId, event, now, overrides[event.id]),
        ]);
      });

      final syncStates = _db.calendarSyncStates;
      await _db
          .into(syncStates)
          .insertOnConflictUpdate(
            CalendarSyncStatesCompanion.insert(
              source: source.name,
              calendarId: calendarId,
              syncToken: Value(page.nextSyncToken),
              windowStart: page.fullResync
                  ? window!.startUtc
                  : state!.windowStart,
              windowEnd: page.fullResync ? window!.endUtc : state!.windowEnd,
              lastFullSyncAt: page.fullResync ? now : state!.lastFullSyncAt,
              lastSuccessAt: now,
            ),
          );
    });
  }

  @override
  Future<SyncState?> syncState(CalendarSource source, String calendarId) async {
    final row =
        await (_db.select(_db.calendarSyncStates)..where(
              (t) =>
                  t.source.equals(source.name) &
                  t.calendarId.equals(calendarId),
            ))
            .getSingleOrNull();
    return row == null ? null : _stateFromRow(row);
  }

  @override
  Future<void> clearSource(CalendarSource source) => _db.transaction(() async {
    await (_db.delete(
      _db.cachedEvents,
    )..where((t) => t.source.equals(source.name))).go();
    await (_db.delete(
      _db.calendarSyncStates,
    )..where((t) => t.source.equals(source.name))).go();
    await (_db.delete(
      _db.calendarCacheOwners,
    )..where((t) => t.source.equals(source.name))).go();
  });

  @override
  Future<String?> ownerAccountId(CalendarSource source) async {
    final row = await (_db.select(
      _db.calendarCacheOwners,
    )..where((t) => t.source.equals(source.name))).getSingleOrNull();
    return row?.accountId;
  }

  @override
  Future<void> setOwnerAccountId(CalendarSource source, String accountId) => _db
      .into(_db.calendarCacheOwners)
      .insertOnConflictUpdate(
        CalendarCacheOwnersCompanion.insert(
          source: source.name,
          accountId: accountId,
        ),
      );

  @override
  Future<void> clearSyncTokens() => _db
      .update(_db.calendarSyncStates)
      .write(const CalendarSyncStatesCompanion(syncToken: Value(null)));

  @override
  Future<DateTime?> lastSuccess(CalendarSource source) async {
    final rows = await (_db.select(
      _db.calendarSyncStates,
    )..where((t) => t.source.equals(source.name))).get();
    DateTime? latest;
    for (final row in rows) {
      if (latest == null || row.lastSuccessAt.isAfter(latest)) {
        latest = row.lastSuccessAt;
      }
    }
    return latest;
  }
}

int _byStartThenId(CalendarEvent a, CalendarEvent b) {
  final byStart = a.startsAt.compareTo(b.startsAt);
  return byStart != 0 ? byStart : a.id.compareTo(b.id);
}

const int _maxBoundIds = 500;

/// SQLite caps the number of bound variables per statement (999 on old
/// builds), so big `IN (...)` lists are split.
Iterable<List<T>> _chunks<T>(List<T> items, [int size = _maxBoundIds]) sync* {
  for (var i = 0; i < items.length; i += size) {
    yield items.sublist(i, i + size > items.length ? items.length : i + size);
  }
}

/// Timed events keep their UTC instant; all-day events keep only their local
/// date, stored as that date at 00:00 UTC (so a change of device time zone
/// never moves the day).
int _encodeTime(DateTime value, {required bool isAllDay}) => isAllDay
    ? DateTime.utc(value.year, value.month, value.day).millisecondsSinceEpoch
    : value.toUtc().millisecondsSinceEpoch;

DateTime _decodeTime(int value, {required bool isAllDay}) {
  final utc = DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
  return isAllDay ? DateTime(utc.year, utc.month, utc.day) : utc;
}

CachedEventsCompanion _toCompanion(
  CalendarSource source,
  String calendarId,
  CalendarEvent event,
  DateTime fetchedAt,
  String? keptOverride,
) => CachedEventsCompanion.insert(
  id: event.id,
  source: source.name,
  calendarId: calendarId,
  title: event.title,
  location: Value(event.location),
  latitude: Value(event.latitude),
  longitude: Value(event.longitude),
  startsAtMs: _encodeTime(event.startsAt, isAllDay: event.isAllDay),
  endsAtMs: _encodeTime(event.endsAt, isAllDay: event.isAllDay),
  isAllDay: Value(event.isAllDay),
  calendarName: event.calendarName,
  colorValue: event.colorValue,
  isWritable: Value(event.isWritable),
  groupName: Value(event.groupName),
  travelModeOverride: Value(event.travelModeOverride?.name ?? keptOverride),
  fetchedAt: fetchedAt,
);

CalendarEvent _fromRow(CachedEventRow row) {
  TravelMode? override;
  for (final mode in TravelMode.values) {
    if (mode.name == row.travelModeOverride) override = mode;
  }
  return CalendarEvent(
    id: row.id,
    title: row.title,
    location: row.location,
    latitude: row.latitude,
    longitude: row.longitude,
    startsAt: _decodeTime(row.startsAtMs, isAllDay: row.isAllDay),
    endsAt: _decodeTime(row.endsAtMs, isAllDay: row.isAllDay),
    isAllDay: row.isAllDay,
    calendarId: row.calendarId,
    calendarName: row.calendarName,
    colorValue: row.colorValue,
    isWritable: row.isWritable,
    groupName: row.groupName,
    travelModeOverride: override,
  );
}

SyncState _stateFromRow(CalendarSyncStateRow row) => SyncState(
  syncToken: row.syncToken,
  windowStart: row.windowStart,
  windowEnd: row.windowEnd,
  lastFullSyncAt: row.lastFullSyncAt,
  lastSuccessAt: row.lastSuccessAt,
);
