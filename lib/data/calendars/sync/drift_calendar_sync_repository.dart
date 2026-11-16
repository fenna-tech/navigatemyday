import 'dart:async';

import 'package:navigatemyday/data/calendars/calendar_cache.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// Whether [failure] means the provider session is unusable until the user
/// connects again: the session expired or was revoked (`needsReauth`), a 401
/// that survived the provider's one refresh (`unauthorized`), or the token
/// lacks a scope the app needs (Google 403 `insufficientPermissions`,
/// Microsoft `declined_scope`).
bool failureNeedsReauth(AppFailure failure) => switch (failure) {
  NeedsReauthFailure() || UnauthorizedFailure() => true,
  ForbiddenFailure(:final serverCode) =>
    serverCode == kGoogleInsufficientPermissions ||
        serverCode == kMicrosoftDeclinedScope,
  _ => false,
};

/// The `forbidden` `serverCode` of Microsoft sign-in granting fewer scopes
/// than requested (`MicrosoftCalendarProvider.kDeclinedScope`; repeated here
/// so this file does not import the MSAL plugin, see `build.yaml`; a test
/// keeps the two equal).
const String kMicrosoftDeclinedScope = 'declined_scope';

/// [CalendarSyncRepository] over the providers and a [CalendarCache] (the
/// drift one in production). See `docs/integrations/calendar-sync.md`.
class DriftCalendarSyncRepository implements CalendarSyncRepository {
  /// [providers] holds the providers of the platform (no Apple off iOS).
  /// [onReauthNeeded] is called, once per refresh or write, with the first
  /// failure that needs the user to connect again (see [failureNeedsReauth]).
  DriftCalendarSyncRepository({
    required this._cache,
    required this._providers,
    required this._onReauthNeeded,
  });

  final CalendarCache _cache;
  final Map<CalendarSource, CalendarProvider> _providers;
  final void Function(CalendarSource source, AppFailure failure)
  _onReauthNeeded;

  /// The refresh of each source that is running or queued last, with the
  /// calendars and the fetch window it covers.
  final Map<
    CalendarSource,
    ({Set<String> ids, SyncWindow window, Future<SyncOutcome> future})
  >
  _running = {};

  /// Bumped by [forgetSource]. Work that started under an older number (a
  /// refresh fetch, a write) belongs to a session that is gone and must not
  /// touch the cache.
  final Map<CalendarSource, int> _generations = {};

  int _generationOf(CalendarSource source) => _generations[source] ?? 0;

  bool _isStale(CalendarSource source, int generation) =>
      _generationOf(source) != generation;

  static const AppFailure _forgotten = AppFailure.signedOut(
    debugMessage: 'source was forgotten during the sync',
  );

  // -- forget -----------------------------------------------------------------

  @override
  Future<Result<void, AppFailure>> forgetSource(CalendarSource source) async {
    // First, synchronously: from here on a refresh or write that started
    // earlier finds its generation outdated and leaves the cache alone, and a
    // new refresh starts a run of its own instead of joining an old one.
    _generations[source] = _generationOf(source) + 1;
    _running.remove(source);
    try {
      await _cache.clearSource(source);
      return const Ok(null);
    } on Object catch (e) {
      return Err(AppFailure.storage(debugMessage: e.runtimeType.toString()));
    }
  }

  // -- read -------------------------------------------------------------------

  @override
  Stream<List<CalendarEvent>> watchEvents(
    CalendarSource source,
    Set<String> calendarIds,
  ) => _cache
      .watchEventsFor(source, calendarIds)
      // A broken database must not end the stream the screen listens to.
      .handleError((Object _) {});

  @override
  Future<DateTime?> lastSuccess(CalendarSource source) async {
    try {
      return await _cache.lastSuccess(source);
    } on Object {
      return null;
    }
  }

  // -- refresh ----------------------------------------------------------------

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) {
    final ids = Set<String>.of(calendarIds);
    final window = calendarSyncWindow(nowUtc);
    final generation = _generationOf(source);
    final running = _running[source];
    // The same calendars (or fewer) are already being fetched for the same
    // window (local day): join that run. A caller on another day (midnight
    // passed) needs its own window, so it queues a run instead.
    if (running != null &&
        running.window == window &&
        running.ids.containsAll(ids)) {
      return running.future;
    }
    // Otherwise run after the current one, so a source is never fetched twice
    // at once.
    final previous = running?.future;
    final future = () async {
      if (previous != null) {
        // The earlier run's own callers get its error; this run does not.
        try {
          await previous;
        } on Object {
          // Ignored on purpose, see above.
        }
      }
      return _refresh(source, ids, window, generation);
    }();
    _running[source] = (ids: ids, window: window, future: future);
    // `ignore`: a failed run reports to its callers, not as an unhandled error
    // of this bookkeeping future.
    future.whenComplete(() {
      if (identical(_running[source]?.future, future)) {
        _running.remove(source);
      }
    }).ignore();
    return future;
  }

  Future<SyncOutcome> _refresh(
    CalendarSource source,
    Set<String> ids,
    SyncWindow window,
    int generation,
  ) async {
    final failures = <String, AppFailure>{};
    var anySucceeded = false;
    final provider = _providers[source];
    final order = ids.toList()..sort();

    if (provider == null || !provider.isConfigured) {
      for (final id in order) {
        failures[id] = const AppFailure.notConfigured();
      }
    } else {
      AppFailure? sourceWide;
      for (final id in order) {
        // The source was signed out meanwhile: nothing more to fetch for it.
        if (_isStale(source, generation)) sourceWide ??= _forgotten;
        // The session is gone or the device is offline: the other calendars
        // would fail the same way, so do not ask the provider again.
        if (sourceWide != null) {
          failures[id] = sourceWide;
          continue;
        }
        final failure = await _syncCalendar(
          provider,
          source,
          id,
          window,
          generation,
        );
        if (failure == null) {
          anySucceeded = true;
          continue;
        }
        failures[id] = failure;
        if (_isSourceWide(failure)) sourceWide = failure;
      }
    }

    // A failure of a session that was signed out meanwhile says nothing about
    // the session that may have connected since.
    if (!_isStale(source, generation)) _reportReauth(source, failures.values);
    return SyncOutcome(
      failures: failures,
      anySucceeded: anySucceeded,
      lastSuccessAt: await lastSuccess(source),
    );
  }

  /// Syncs one calendar into the cache. Null on success.
  Future<AppFailure?> _syncCalendar(
    CalendarProvider provider,
    CalendarSource source,
    String calendarId,
    SyncWindow window,
    int generation,
  ) async {
    String? token;
    try {
      final state = await _cache.syncState(source, calendarId);
      // A token belongs to the window it started with: another day (or a
      // time zone or daylight-saving change) means a full fetch again.
      if (state != null &&
          state.windowStart == window.startUtc &&
          state.windowEnd == window.endUtc) {
        token = state.syncToken;
      }
    } on Object catch (e) {
      return AppFailure.storage(debugMessage: e.runtimeType.toString());
    }

    var result = await _fetch(provider, calendarId, window, token);
    // The provider already refetches once when a token expires; if it still
    // answers `gone`, start over without the token.
    if (token != null && result.errorOrNull is GoneFailure) {
      result = await _fetch(provider, calendarId, window, null);
    }

    final page = result.valueOrNull;
    if (page == null) return result.errorOrNull;

    // The source was signed out (or switched) while this was fetched: the page
    // belongs to a session that is gone, and must not fill the cleared cache.
    if (_isStale(source, generation)) return _forgotten;

    final cleaned = _clean(page, window);
    try {
      await _cache.applyPage(
        source,
        calendarId,
        cleaned,
        window: cleaned.fullResync ? window : null,
      );
    } on Object catch (e) {
      return AppFailure.storage(debugMessage: e.runtimeType.toString());
    }
    return null;
  }

  Future<Result<ProviderEventsPage, AppFailure>> _fetch(
    CalendarProvider provider,
    String calendarId,
    ({DateTime startUtc, DateTime endUtc}) window,
    String? token,
  ) async {
    try {
      return await provider.events(
        calendarId: calendarId,
        window: window,
        syncToken: token,
      );
    } on Object catch (e) {
      return Err(mapProviderError(e));
    }
  }

  /// [page] with empty titles normalized and events outside [window] left out
  /// (an event that moved out of the window is removed, not kept stale).
  ProviderEventsPage _clean(
    ProviderEventsPage page,
    ({DateTime startUtc, DateTime endUtc}) window,
  ) {
    final upserts = <CalendarEvent>[];
    final removed = Set<String>.of(page.removedIds);
    for (final event in page.upserts) {
      if (!_overlaps(event, window)) {
        if (!page.fullResync) removed.add(event.id);
        continue;
      }
      upserts.add(_normalized(event));
    }
    return page.copyWith(upserts: upserts, removedIds: removed);
  }

  static bool _overlaps(
    CalendarEvent event,
    ({DateTime startUtc, DateTime endUtc}) window,
  ) {
    final start = event.startsAt.toUtc();
    final end = event.endsAt.toUtc();
    if (!start.isBefore(window.endUtc)) return false;
    return end.isAfter(window.startUtc) || !start.isBefore(window.startUtc);
  }

  static CalendarEvent _normalized(CalendarEvent event) =>
      event.title.isNotEmpty && event.title.trim().isEmpty
      ? event.copyWith(title: '')
      : event;

  static bool _isSourceWide(AppFailure failure) =>
      failureNeedsReauth(failure) ||
      failure is OfflineFailure ||
      failure is SignedOutFailure ||
      failure is NotConfiguredFailure;

  void _reportReauth(CalendarSource source, Iterable<AppFailure> failures) {
    for (final failure in failures) {
      if (failureNeedsReauth(failure)) {
        _onReauthNeeded(source, failure);
        return;
      }
    }
  }

  // -- write ------------------------------------------------------------------

  @override
  Future<Result<CalendarEvent, AppFailure>> createEvent(
    CalendarSource source,
    CalendarEvent event,
  ) async {
    final provider = _providers[source];
    if (provider == null) return const Err(AppFailure.notConfigured());
    if (!event.isWritable) return const Err(_readOnly);

    final generation = _generationOf(source);
    final result = await _write(
      source,
      generation,
      () => provider.createEvent(event),
    );
    final saved = result.valueOrNull;
    if (saved == null) return result;
    final normalized = _normalized(saved);
    await _writeThrough(
      source,
      generation,
      () => _cache.putEvent(source, normalized),
    );
    return Ok(normalized);
  }

  @override
  Future<Result<CalendarEvent, AppFailure>> updateEvent(
    CalendarEvent event,
  ) async {
    final source = calendarSourceOfEventId(event.id);
    final provider = source == null ? null : _providers[source];
    if (source == null || provider == null) {
      return const Err(AppFailure.badRequest(debugMessage: 'unknown event id'));
    }
    final refusal = await _refusal(event);
    if (refusal != null) return Err(refusal);

    final generation = _generationOf(source);
    final result = await _write(
      source,
      generation,
      () => provider.updateEvent(event),
    );
    final saved = result.valueOrNull;
    if (saved == null) return result;
    final normalized = _normalized(saved);
    await _writeThrough(
      source,
      generation,
      () => _cache.putEvent(source, normalized, replacesId: event.id),
    );
    return Ok(normalized);
  }

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) async {
    final source = calendarSourceOfEventId(event.id);
    final provider = source == null ? null : _providers[source];
    if (source == null || provider == null) {
      return const Err(AppFailure.badRequest(debugMessage: 'unknown event id'));
    }
    if (!event.isWritable) return const Err(_readOnly);
    final cached = await _cached(event.id);
    if (cached != null && !cached.isWritable) return const Err(_readOnly);

    final generation = _generationOf(source);
    final result = await _write(
      source,
      generation,
      () => provider.deleteEvent(event),
    );
    if (result.isErr) return result;
    await _writeThrough(source, generation, () => _cache.removeEvent(event.id));
    return const Ok(null);
  }

  /// Why an update of [event] must not be sent, or null.
  Future<AppFailure?> _refusal(CalendarEvent event) async {
    if (!event.isWritable) return _readOnly;
    final cached = await _cached(event.id);
    if (cached == null) return null;
    if (!cached.isWritable) return _readOnly;
    if (cached.calendarId != event.calendarId) {
      return const AppFailure.badRequest(
        debugMessage: 'moving an event to another calendar is not supported',
      );
    }
    return null;
  }

  Future<CalendarEvent?> _cached(String id) async {
    try {
      return await _cache.eventById(id);
    } on Object {
      return null;
    }
  }

  /// Runs a provider write; reports a failure that needs the user to connect
  /// again, and turns anything thrown into a failure.
  Future<Result<T, AppFailure>> _write<T>(
    CalendarSource source,
    int generation,
    Future<Result<T, AppFailure>> Function() call,
  ) async {
    Result<T, AppFailure> result;
    try {
      result = await call();
    } on Object catch (e) {
      result = Err(mapProviderError(e));
    }
    final failure = result.errorOrNull;
    if (failure != null &&
        failureNeedsReauth(failure) &&
        !_isStale(source, generation)) {
      _onReauthNeeded(source, failure);
    }
    return result;
  }

  /// The provider already saved the change, so a cache that cannot follow
  /// must not turn the write into a failure: the next refresh converges.
  ///
  /// Runs after the source's in-flight refresh (and the runs queued behind
  /// it): a page fetched before the write confirmed would otherwise be applied
  /// after it and put the old copy back (or bring a deleted event back).
  /// Skipped when the source was forgotten meanwhile (signed out or switched
  /// account): the write belongs to a session that is gone.
  Future<void> _writeThrough(
    CalendarSource source,
    int generation,
    Future<void> Function() write,
  ) async {
    final refreshing = _running[source]?.future;
    if (refreshing != null) {
      try {
        await refreshing;
      } on Object {
        // A failed refresh changed nothing; the write goes through anyway.
      }
    }
    if (_isStale(source, generation)) return;
    try {
      await write();
    } on Object {
      // Ignored on purpose, see above.
    }
  }

  static const AppFailure _readOnly = AppFailure.forbidden(
    debugMessage: 'calendar is read-only',
  );

  // -- local ------------------------------------------------------------------

  @override
  Future<void> setTravelModeOverride(String eventId, TravelMode? mode) async {
    try {
      await _cache.setTravelModeOverride(eventId, mode);
    } on Object {
      // A local preference: a failed write leaves the old value.
    }
  }
}
