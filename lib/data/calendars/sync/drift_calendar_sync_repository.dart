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
/// connects again: the session expired or was revoked (`needsReauth`), or the
/// token lacks a scope the app needs (Google 403 `insufficientPermissions`,
/// Microsoft `declined_scope`).
bool failureNeedsReauth(AppFailure failure) => switch (failure) {
  NeedsReauthFailure() => true,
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

  /// The refresh of each source that is running or queued last.
  final Map<CalendarSource, ({Set<String> ids, Future<SyncOutcome> future})>
  _running = {};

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
    final running = _running[source];
    // The same calendars (or fewer) are already being fetched: join that run.
    if (running != null && running.ids.containsAll(ids)) return running.future;
    // Other calendars: run after the current one, so a source is never
    // fetched twice at once.
    final previous = running?.future;
    final future = () async {
      if (previous != null) await previous;
      return _refresh(source, ids, nowUtc);
    }();
    _running[source] = (ids: ids, future: future);
    unawaited(
      future.whenComplete(() {
        if (identical(_running[source]?.future, future)) {
          _running.remove(source);
        }
      }),
    );
    return future;
  }

  Future<SyncOutcome> _refresh(
    CalendarSource source,
    Set<String> ids,
    DateTime nowUtc,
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
      final window = calendarSyncWindow(nowUtc);
      AppFailure? sourceWide;
      for (final id in order) {
        // The session is gone or the device is offline: the other calendars
        // would fail the same way, so do not ask the provider again.
        if (sourceWide != null) {
          failures[id] = sourceWide;
          continue;
        }
        final failure = await _syncCalendar(provider, source, id, window);
        if (failure == null) {
          anySucceeded = true;
          continue;
        }
        failures[id] = failure;
        if (_isSourceWide(failure)) sourceWide = failure;
      }
    }

    _reportReauth(source, failures.values);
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
    ({DateTime startUtc, DateTime endUtc}) window,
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
      failure is NotConfiguredFailure ||
      failure is UnauthorizedFailure;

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

    final result = await _write(source, () => provider.createEvent(event));
    final saved = result.valueOrNull;
    if (saved == null) return result;
    final normalized = _normalized(saved);
    await _writeThrough(() => _cache.putEvent(source, normalized));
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

    final result = await _write(source, () => provider.updateEvent(event));
    final saved = result.valueOrNull;
    if (saved == null) return result;
    final normalized = _normalized(saved);
    await _writeThrough(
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

    final result = await _write(source, () => provider.deleteEvent(event));
    if (result.isErr) return result;
    await _writeThrough(() => _cache.removeEvent(event.id));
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
    Future<Result<T, AppFailure>> Function() call,
  ) async {
    Result<T, AppFailure> result;
    try {
      result = await call();
    } on Object catch (e) {
      result = Err(mapProviderError(e));
    }
    final failure = result.errorOrNull;
    if (failure != null && failureNeedsReauth(failure)) {
      _onReauthNeeded(source, failure);
    }
    return result;
  }

  /// The provider already saved the change, so a cache that cannot follow
  /// must not turn the write into a failure: the next refresh converges.
  Future<void> _writeThrough(Future<void> Function() write) async {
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
