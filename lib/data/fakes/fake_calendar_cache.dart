import 'package:navigatemyday/data/calendars/calendar_cache.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/models/sync_state.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';

/// In-memory [CalendarCache] with the same contract as [DriftCalendarCache].
/// Demo flavor and tests only.
///
/// Set [failure] to make every call throw it, like a broken database.
class FakeCalendarCache implements CalendarCache {
  FakeCalendarCache({this._clock = const SystemClock(), this.failure});

  final Clock _clock;

  /// Thrown by every call when set.
  Object? failure;

  final Map<(CalendarSource, String), Map<String, CalendarEvent>> _events = {};
  final Map<(CalendarSource, String), SyncState> _states = {};

  @override
  Future<List<CalendarEvent>> eventsFor(
    CalendarSource source,
    Set<String> calendarIds,
  ) async {
    _checkFailure();
    final events = [
      for (final id in calendarIds) ...?_events[(source, id)]?.values,
    ];
    events.sort((a, b) {
      final byStart = a.startsAt.compareTo(b.startsAt);
      return byStart != 0 ? byStart : a.id.compareTo(b.id);
    });
    return events;
  }

  @override
  Future<void> applyPage(
    CalendarSource source,
    String calendarId,
    ProviderEventsPage page, {
    SyncWindow? window,
  }) async {
    _checkFailure();
    if (page.fullResync && window == null) {
      throw ArgumentError.value(
        window,
        'window',
        'A full resync needs the window it covered.',
      );
    }
    final key = (source, calendarId);
    final state = _states[key];
    if (!page.fullResync && state == null) {
      throw StateError('An incremental page needs a prior full sync.');
    }
    final now = _clock.now().toUtc();
    final rows = _events.putIfAbsent(key, () => {});
    final overrides = {
      for (final e in rows.values)
        if (e.travelModeOverride != null) e.id: e.travelModeOverride,
    };
    if (page.fullResync) {
      rows.clear();
    } else {
      page.removedIds.forEach(rows.remove);
    }
    for (final event in page.upserts) {
      rows[event.id] = event.copyWith(
        calendarId: calendarId,
        travelModeOverride: event.travelModeOverride ?? overrides[event.id],
      );
    }
    _states[key] = SyncState(
      syncToken: page.nextSyncToken,
      windowStart: page.fullResync ? window!.startUtc : state!.windowStart,
      windowEnd: page.fullResync ? window!.endUtc : state!.windowEnd,
      lastFullSyncAt: page.fullResync ? now : state!.lastFullSyncAt,
      lastSuccessAt: now,
    );
  }

  @override
  Future<SyncState?> syncState(CalendarSource source, String calendarId) async {
    _checkFailure();
    return _states[(source, calendarId)];
  }

  @override
  Future<void> clearSource(CalendarSource source) async {
    _checkFailure();
    _events.removeWhere((key, _) => key.$1 == source);
    _states.removeWhere((key, _) => key.$1 == source);
  }

  @override
  Future<void> clearSyncTokens() async {
    _checkFailure();
    _states.updateAll((_, s) => s.copyWith(syncToken: null));
  }

  @override
  Future<DateTime?> lastSuccess(CalendarSource source) async {
    _checkFailure();
    DateTime? latest;
    _states.forEach((key, state) {
      if (key.$1 != source) return;
      if (latest == null || state.lastSuccessAt.isAfter(latest!)) {
        latest = state.lastSuccessAt;
      }
    });
    return latest;
  }

  void _checkFailure() {
    final f = failure;
    if (f != null) throw f;
  }
}
