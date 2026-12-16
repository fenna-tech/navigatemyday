import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_reading.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/models/events_sync_status.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

// Hand-written (not `@riverpod`) on purpose: it reads
// `calendarSyncRepositoryProvider` and `calendarAccountsProvider`, which reach
// `drift_flutter` through the cache provider and crash riverpod_generator's
// analyzer (see build.yaml). Same as the Settings and Places providers; it is
// used exactly like a generated one (`ref.watch(eventsProvider)` is the list,
// `ref.read(eventsProvider.notifier)` the notifier).

/// Whether [event] belongs in the Events list and on Home (R9, D1, H-R2):
/// every group event (one with a `groupName`), plus events on [choice]'s
/// primary or extra calendars.
bool isEventVisible(CalendarEvent event, CalendarChoice choice) {
  if (event.groupName != null) return true;
  return event.calendarId == choice.primaryId ||
      choice.extraIds.contains(event.calendarId);
}

/// Memo key of an ETA: the trimmed destination and the travel mode.
typedef _EtaKey = (String, TravelMode);

/// A memoized ETA answer and when it was stored (for [Events] freshness).
typedef _EtaEntry = ({int? minutes, DateTime storedAt});

/// How long a memoized ETA is served before a background re-estimate starts.
/// The estimator's own cache (10 min, 2 min near the event) sits underneath.
const Duration _etaFreshFor = Duration(minutes: 2);

/// Events state: the events to show (unmodifiable), plus the derived views
/// and mutations the Events screens use.
///
/// Where events come from (calendar integration):
///
/// - **Calendar events** of the active source: the cached events of the
///   chosen calendars, streamed from [calendarSyncRepositoryProvider]
///   (`watchEvents`, which never waits for the network). The stream is
///   subscribed again when the active source or its calendar choice changes.
/// - **Group events** (D1, destination is the group): a local in-memory list
///   (`InMemoryEventsRepository`), unchanged legacy behavior. They never go to
///   a calendar provider. In the demo profile the list is seeded with the
///   group events of [eventsRepositoryProvider] (the sample "Care Team
///   Check-in"); other profiles start it empty. The sample events of calendars
///   come from the fake sync repository instead, so only group events are
///   taken from the seed. When both lists hold an id, the local one wins.
///
/// The state is the merge of both. It is a plain list (the old `Events`
/// shape), so callers keep `ref.watch(eventsProvider)`; a new list instance is
/// published after every stream event, local change, settings change, "now"
/// change, catalog change and finished refresh.
///
/// [refresh] fills the cache from the providers; see it for when it runs.
/// Mutations are asynchronous and return a [Result].
///
/// "Now" comes from [currentNowProvider], refreshed on app resume and at local
/// midnight (R28). ETAs are derived on read from [etaEstimatorProvider]
/// ([etaMinutes]), never stored.
///
/// The getters ([events], [groupedEvents], [etaMinutes], ...) read the
/// snapshot in `state`.
///
/// Listeners are notified on every settings change (R7): the notifier listens
/// to [settingsNotifierProvider] and republishes, and likewise when the
/// calendar catalog finishes loading.
///
/// Auto-disposed like before: `AppShell` keeps it alive for the session. A
/// notifier that is disposed drops its local group events.
class Events extends Notifier<List<CalendarEvent>> {
  late CalendarSyncRepository _repository;
  late EtaEstimator _eta;
  late DateTime _now;

  /// Group events (D1). Created once, on the first build, so it survives
  /// rebuilds of this notifier.
  InMemoryEventsRepository? _local;

  /// The last events of the active source's chosen calendars, from the cache.
  List<CalendarEvent> _providerEvents = const <CalendarEvent>[];
  StreamSubscription<List<CalendarEvent>>? _subscription;

  /// Active source and calendar ids of the current subscription.
  String? _subscribedKey;

  bool _alive = false;
  bool _hasLoadedCache = false;

  /// Whether the events cache stream has emitted once for the current
  /// subscription (M-8, V-HOME-12). False from (re)subscribe until then; a
  /// source with no chosen calendar has no stream and counts as loaded.
  bool get hasLoadedCache => _hasLoadedCache;

  /// ETAs by (trimmed destination, mode), filled by [_eta]; the synchronous
  /// reads ([etaMinutesFor]) serve from it. Cleared when the estimator or the
  /// events change so ETAs refresh with the data.
  final Map<_EtaKey, _EtaEntry> _etaMemo = <_EtaKey, _EtaEntry>{};
  final Set<_EtaKey> _etaPending = <_EtaKey>{};
  Future<SyncOutcome?>? _refreshing;
  String? _refreshingKey;
  bool _rerun = false;
  SyncOutcome? _lastOutcome;
  DateTime? _lastSuccessAt;
  bool _isRefreshing = false;

  /// The undoable pending delete (V-EV-19/20): hidden from the published
  /// state until it is committed or undone. At most one.
  ///
  /// It lives only in this auto-dispose notifier: disposing the notifier drops
  /// a pending delete without committing it (the event reappears, as after
  /// Undo or a killed app).
  CalendarEvent? _pending;

  /// Ids whose delete is in flight (V-EV-20), each with the [_key] of the
  /// source and choice it was deleted from. Hidden from the published state
  /// until the merged list of that same key no longer holds them; the list of
  /// another source or choice (which never held the id) says nothing.
  final Map<String, String> _committing = <String, String>{};

  /// For each id in [_committing], the refresh pass that must end before it
  /// may leave [_committing]; null while its delete is in flight. A pass that
  /// started before the delete may have read the provider before it and put
  /// the event back into the cache, so only a pass started after it counts.
  final Map<String, int?> _committingUntilPass = <String, int?>{};

  /// Refresh passes started and ended so far; passes run one at a time.
  int _passesStarted = 0;
  int _passesEnded = 0;

  @override
  List<CalendarEvent> build() {
    _alive = true;
    // A new estimator (or a rebuild) invalidates every memoized ETA. Pending
    // lookups of the old estimator still complete into the memo; they are
    // dropped from the pending set so the new estimator is asked again.
    _etaMemo.clear();
    _etaPending.clear();
    ref.onDispose(() {
      _alive = false;
      unawaited(_subscription?.cancel());
      _subscription = null;
    });

    _repository = ref.watch(calendarSyncRepositoryProvider);
    _eta = ref.watch(etaEstimatorProvider);
    _now = ref.read(currentNowProvider);
    _local ??= InMemoryEventsRepository([
      for (final event in ref.watch(eventsRepositoryProvider).loadEvents())
        if (event.groupName != null) event,
    ]);

    // "Now" moved (resume, midnight, R28): the window and the labels follow,
    // and a new local day needs a refresh (the daily reset of the sync).
    ref.listen(currentNowProvider, (_, next) {
      _now = next;
      _publish();
      unawaited(refresh());
    });
    ref.listen(settingsNotifierProvider, (_, _) => _onSettingsChanged());
    ref.listen(calendarsBySourceProvider, (_, _) => _publish());
    // A source that has just connected has nothing cached yet.
    ref.listen(calendarAccountsProvider, (previous, next) {
      final source = _settings.activeSource;
      final wasConnected =
          previous?[source]?.connection == CalendarConnection.connected;
      final isConnected =
          next[source]?.connection == CalendarConnection.connected;
      if (isConnected && !wasConnected) unawaited(refresh());
    });

    _subscribe();
    scheduleMicrotask(() {
      if (_alive) unawaited(refresh());
    });
    return _merge();
  }

  /// The current settings, read at use (not watched: changes republish).
  AppSettings get _settings => ref.read(settingsNotifierProvider);

  /// The calendars of the active source from the catalog; empty until loaded.
  List<CalendarInfo> get activeCalendars =>
      ref.read(calendarsBySourceProvider).of(_settings.activeSource);

  // -- sources ----------------------------------------------------------------

  /// The calendar ids of the active source's choice: primary, then extras.
  static Set<String> _calendarIds(AppSettings settings) {
    final choice = settings.activeChoice;
    return {
      if (choice.primaryId.isNotEmpty) choice.primaryId,
      ...choice.extraIds,
    };
  }

  static String _key(AppSettings settings) {
    final ids = _calendarIds(settings).toList()..sort();
    return '${settings.activeSource.name}\u0000${ids.join('\u0000')}';
  }

  /// (Re)subscribes to the cache of the active source and choice. Events and
  /// the sync outcome of an earlier source or choice are dropped.
  void _subscribe() {
    final settings = _settings;
    final key = _key(settings);
    if (key != _subscribedKey) {
      _subscribedKey = key;
      _providerEvents = const <CalendarEvent>[];
      _lastOutcome = null;
      _lastSuccessAt = null;
      // A source or calendar switch drops the undoable pending delete (treated
      // as an Undo: the event simply reappears, V-EV-20). In-flight commits
      // stay hidden until the new cache no longer holds them.
      _pending = null;
    }
    unawaited(_subscription?.cancel());
    _subscription = null;
    _hasLoadedCache = false;

    final ids = _calendarIds(settings);
    if (ids.isEmpty) {
      // No stream to wait for.
      _hasLoadedCache = true;
      return;
    }
    late final StreamSubscription<List<CalendarEvent>> current;
    current = _repository
        .watchEvents(settings.activeSource, ids)
        .listen(
          (events) {
            if (!_alive) return;
            _providerEvents = events;
            _hasLoadedCache = true;
            _publish();
          },
          onError: (Object error) {
            debugPrint('Calendar events stream failed: ${error.runtimeType}');
            // Do not leave Home on the skeleton when the cache never loads.
            if (!_alive || !identical(current, _subscription)) return;
            if (!_hasLoadedCache) {
              _hasLoadedCache = true;
              _publish();
            }
          },
        );
    _subscription = current;
  }

  void _onSettingsChanged() {
    if (!_alive) return;
    if (_key(_settings) != _subscribedKey) {
      _subscribe();
      unawaited(refresh());
    }
    _publish();
  }

  /// The calendar events plus the local group events, as a new list, without
  /// the events of a pending or committing delete (V-EV-19/20). Also prunes
  /// [_committing]: an id deleted from the subscribed source and choice that
  /// its loaded merged list no longer holds is done, once a refresh pass that
  /// started after its delete has ended ([_committingUntilPass]).
  List<CalendarEvent> _merge() {
    final local = _local!.loadEvents();
    final localIds = {for (final event in local) event.id};
    final source = <CalendarEvent>[
      for (final event in _providerEvents)
        if (!localIds.contains(event.id)) event,
      ...local,
    ];
    if (_committing.isNotEmpty && _hasLoadedCache) {
      final current = _subscribedKey;
      final sourceIds = {for (final event in source) event.id};
      _committing.removeWhere((id, key) {
        final pass = _committingUntilPass[id];
        return key == current &&
            !sourceIds.contains(id) &&
            pass != null &&
            _passesEnded >= pass;
      });
      _committingUntilPass.removeWhere((id, _) => !_committing.containsKey(id));
    }
    final pendingId = _pending?.id;
    return List<CalendarEvent>.unmodifiable([
      for (final event in source)
        if (event.id != pendingId && !_committing.containsKey(event.id)) event,
    ]);
  }

  void _publish() {
    if (_alive) state = _merge();
  }

  // -- refresh ----------------------------------------------------------------

  /// What the last [refresh] of the active source and choice reported, or null
  /// before one finished (or when none ran). For the stale notice: a
  /// non-empty `failures` means some cached events are out of date.
  SyncOutcome? get lastOutcome => _lastOutcome;

  /// The latest successful sync of the active source's calendars, from the
  /// last [lastOutcome]; null before one finished.
  DateTime? get lastSuccessAt => _lastSuccessAt;

  /// Fills the cache from the active source's provider (the window, the
  /// daily reset and partial failures are the repository's, see
  /// `CalendarSyncRepository.refresh`) and returns its outcome. Null when
  /// nothing was refreshed: the source is not `connected`, no calendar is
  /// chosen, or the call threw.
  ///
  /// Single flight: a call while one runs joins it, unless the active source
  /// or choice changed meanwhile or a write succeeded meanwhile
  /// ([_refreshAfterWrite]), in which case one more run follows. The
  /// state is republished when it finishes, so [lastOutcome] and
  /// [lastSuccessAt] changes reach listeners.
  ///
  /// Runs when this notifier is built, when the app resumes (`main.dart`),
  /// when the active source connects, when the source or choice changes, when
  /// "now" changes, after every successful write, and from pull-to-refresh.
  Future<SyncOutcome?> refresh() {
    if (!_alive) return Future<SyncOutcome?>.value();
    final running = _refreshing;
    if (running != null) {
      if (_key(_settings) != _refreshingKey) _rerun = true;
      return running;
    }
    // _refreshingKey stays null while _refreshOnce returns early (no
    // calendars, not connected, disposed). A joiner arriving in that window
    // compares its key against null, so it always sets _rerun and the loop
    // runs once more with the newer settings; nothing is lost.
    final future = _refreshLoop().whenComplete(() {
      _refreshing = null;
      _refreshingKey = null;
    });
    _refreshing = future;
    return future;
  }

  Future<SyncOutcome?> _refreshLoop() async {
    SyncOutcome? outcome;
    do {
      _rerun = false;
      _passesStarted++;
      outcome = await _refreshOnce();
      _passesEnded++;
      // A committed delete waiting for this pass may leave [_committing].
      if (_committingUntilPass.isNotEmpty) _publish();
    } while (_rerun && _alive);
    return outcome;
  }

  /// The refresh after a successful write. A refresh already in flight may
  /// have read the provider before the write, so one more pass follows it
  /// instead of only joining it.
  void _refreshAfterWrite() {
    if (_refreshing != null) _rerun = true;
    unawaited(refresh());
  }

  Future<SyncOutcome?> _refreshOnce() async {
    if (!_alive) return null;
    final settings = _settings;
    final source = settings.activeSource;
    final ids = _calendarIds(settings);
    if (ids.isEmpty) return null;
    final connection = ref.read(calendarAccountsProvider)[source]?.connection;
    if (connection != CalendarConnection.connected) return null;

    final key = _key(settings);
    _refreshingKey = key;
    // Published when a refresh starts, so watchers see `isRefreshing` (Y3).
    _isRefreshing = true;
    _publish();
    final nowUtc = ref.read(clockProvider).now().toUtc();
    final SyncOutcome outcome;
    try {
      outcome = await _repository.refresh(source, ids, nowUtc: nowUtc);
    } on Object catch (error) {
      debugPrint('Calendar refresh failed: ${error.runtimeType}');
      _endRefreshing();
      return null;
    }
    // Another source or choice is shown now: this outcome is not about it.
    if (!_alive) return outcome;
    if (key != _subscribedKey) {
      _endRefreshing();
      return outcome;
    }
    _lastOutcome = outcome;
    _lastSuccessAt = outcome.lastSuccessAt ?? _lastSuccessAt;
    // Stale, not removed: the next read still serves the old value while a
    // background re-estimate runs (no flicker to null).
    final stale = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    _etaMemo.updateAll((_, e) => (minutes: e.minutes, storedAt: stale));
    _endRefreshing();
    return outcome;
  }

  /// Clears [isRefreshing] and republishes (the end of a refresh run).
  void _endRefreshing() {
    _isRefreshing = false;
    _publish();
  }

  /// Whether [refresh] is fetching from the provider right now (Y3). The
  /// state is republished when a run starts and when it ends, so
  /// `ref.watch(eventsProvider)` widgets rebuild. A refresh that returns at
  /// once (source not connected, no calendar chosen) never sets it.
  bool get isRefreshing => _isRefreshing;

  /// Whether a refresh has finished for the current source and calendar
  /// choice, or a successful sync of it is known (Y3, V-EV-5).
  bool get hasSyncedOnce => _lastOutcome != null || _lastSuccessAt != null;

  /// The skeleton predicate (Y3, V-EV-5): nothing to show yet and still
  /// waiting, either for the cache stream's first event or for the first
  /// refresh of this source and choice.
  bool get isFirstLoad =>
      state.isEmpty && (!hasLoadedCache || (isRefreshing && !hasSyncedOnce));

  /// What the last refresh says about the cached events, for the sync banners
  /// (Y6, V-EV-21, V-SYS-4/5/11). [EventsSyncStatus.ok] before a refresh
  /// finished or when it synced every calendar; a successful refresh clears
  /// an earlier failure. [EventsSyncStatus.offline] means every failure was
  /// offline or a timeout.
  ///
  /// With mixed failures the highest-priority non-offline kind wins:
  /// needsReauth > adminConsent > denied > failed (V-SYS-4).
  EventsSyncStatus get syncStatus {
    final outcome = _lastOutcome;
    if (outcome == null || outcome.failures.isEmpty) {
      return EventsSyncStatus.ok;
    }
    final kinds = <EventsSyncStatus>{
      for (final failure in outcome.failures.values) _classify(failure),
    };
    for (final kind in const [
      EventsSyncStatus.needsReauth,
      EventsSyncStatus.adminConsent,
      EventsSyncStatus.denied,
      EventsSyncStatus.failed,
    ]) {
      if (kinds.contains(kind)) return kind;
    }
    return EventsSyncStatus.offline;
  }

  static EventsSyncStatus _classify(AppFailure failure) => switch (failure) {
    OfflineFailure() || TimeoutFailure() => EventsSyncStatus.offline,
    NeedsReauthFailure() ||
    UnauthorizedFailure() ||
    SignedOutFailure() => EventsSyncStatus.needsReauth,
    ForbiddenFailure(:final serverCode) =>
      serverCode == 'admin_consent_required'
          ? EventsSyncStatus.adminConsent
          : EventsSyncStatus.denied,
    _ => EventsSyncStatus.failed,
  };

  // -- reads ------------------------------------------------------------------

  DateTime get now => _now;
  List<CalendarEvent> get events => state;

  /// ETA in minutes to [location] using [mode] from [etaEstimatorProvider];
  /// null when the location is missing or blank, or when the estimator has no
  /// estimate yet or at all (R19, R43). Pending and unavailable both give
  /// null; use [etaReadingFor] to tell them apart.
  ///
  /// Synchronous: it serves from a memo of the estimator's answers. An
  /// estimator that answers in the same frame (`SynchronousFuture`, as the
  /// fixed and "no estimate" ones do) gives its value on the first read. A
  /// slower one gives null until its answer arrives, then the state is
  /// republished so listeners read again.
  ///
  /// Freshness: an answer older than two minutes is still served (no flicker
  /// to null) while a background re-estimate runs; a changed value is
  /// republished when it arrives. Reads never publish.
  ///
  /// [eventStart] is passed to the estimator (it shortens its own cache near
  /// the event). The memo is keyed by (destination, mode), so when several
  /// events share a destination the [eventStart] of the read that starts the
  /// request is the one used.
  int? etaMinutesFor({
    required String? location,
    required TravelMode mode,
    DateTime? eventStart,
  }) => etaReadingFor(
    location: location,
    mode: mode,
    eventStart: eventStart,
  ).minutes;

  /// The ETA to [location] using [mode] as a tri-state (M-7, V-HOME-8), with
  /// the side effects and freshness rules of [etaMinutesFor]; reads never
  /// publish.
  ///
  /// - [EtaKnown] when the memo holds a minute value for (destination, mode),
  ///   including a stale one while a re-estimate runs (no flicker).
  /// - [EtaPending] when there is no memo entry and the lookup is in flight.
  /// - [EtaUnavailable] otherwise: a missing or blank location, or a memo entry
  ///   without minutes (the estimate failed or was empty), also while a
  ///   re-estimate runs, so an unavailable ETA never flashes a spinner.
  EtaReading etaReadingFor({
    required String? location,
    required TravelMode mode,
    DateTime? eventStart,
  }) {
    if (location == null) return const EtaUnavailable();
    final destination = location.trim();
    if (destination.isEmpty) return const EtaUnavailable();
    final key = (destination, mode);
    final entry = _etaMemo[key];
    if (entry == null) {
      if (_etaPending.add(key)) _lookUpEta(key, eventStart);
    } else {
      final age = ref.read(clockProvider).now().difference(entry.storedAt);
      if (age > _etaFreshFor && _etaPending.add(key)) {
        _lookUpEta(key, eventStart);
      }
    }
    // Re-read: an estimator that answers in the same frame has stored by now.
    final current = _etaMemo[key];
    if (current == null) {
      return _etaPending.contains(key)
          ? const EtaPending()
          : const EtaUnavailable();
    }
    final minutes = current.minutes;
    return minutes == null ? const EtaUnavailable() : EtaKnown(minutes);
  }

  /// Asks the estimator for [key] and memoizes the answer. Never publishes
  /// while the caller is still reading (reads happen during build); an answer
  /// that arrives later is published on a microtask, unless it equals the
  /// memoized one.
  void _lookUpEta(_EtaKey key, DateTime? eventStart) {
    final estimator = _eta;
    var reading = true;
    void store(int? minutes) {
      // Dropped when the notifier was rebuilt or disposed meanwhile.
      if (!_alive || !identical(estimator, _eta) || !_etaPending.remove(key)) {
        return;
      }
      final previous = _etaMemo[key];
      _etaMemo[key] = (
        minutes: minutes,
        storedAt: ref.read(clockProvider).now(),
      );
      final changed = previous == null || previous.minutes != minutes;
      // A first answer read synchronously needs no publish (the reader has it).
      // A changed re-estimate does, even when it resolved during the read.
      if (changed && (!reading || previous != null)) {
        scheduleMicrotask(_publish);
      }
    }

    try {
      estimator
          .estimateMinutes(
            destination: key.$1,
            mode: key.$2,
            eventStart: eventStart,
          )
          .then<void>(store, onError: (Object _) => store(null));
    } on Object {
      // Estimators must not throw; be safe.
      store(null);
    }
    reading = false;
  }

  /// [event]'s ETA, derived on read for its effective travel mode (override,
  /// else the default setting) and its location; never stored (R19, R20,
  /// D9).
  int? etaMinutes(CalendarEvent event) => etaMinutesFor(
    location: event.etaDestination,
    mode: effectiveTravelMode(event),
    eventStart: event.isAllDay ? null : event.startsAt,
  );

  /// Chronological events grouped by local day within the window
  /// [today 00:00, today + 31 days 00:00) (local), i.e. through today + 30
  /// days 23:59:59.999 (R1, R2, R4, D2).
  ///
  /// An event is listed when it overlaps the window. All-day events (local
  /// dates, exclusive end, R16) are listed under every window day they
  /// cover, and so are timed events that cross two or more local midnights
  /// (D2 follow-up). A timed event crossing at most one midnight is listed
  /// once, under the local date of max(start, today 00:00): one that started
  /// before today and is still running shows under today, and one that
  /// crosses one midnight shows only under its start day. Events that
  /// already finished today stay listed.
  /// Timed instants are compared as instants and converted to local only for
  /// the day key and header (R42). Within a day the order is R3's, with
  /// all-day events always first ([_allDayFirst]).
  List<EventDayGroup> get groupedEvents {
    final localNow = _now.toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final windowEnd = DateTime(today.year, today.month, today.day + 31);

    final visibleEvents = state.where(_isVisible).toList();
    visibleEvents.sort((a, b) {
      final startComparison = a.startsAt.compareTo(b.startsAt);
      if (startComparison != 0) return startComparison;
      if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
      return a.endsAt.compareTo(b.endsAt);
    });

    final eventsByDay = <DateTime, List<CalendarEvent>>{};
    for (final event in visibleEvents) {
      for (final day in _listedDays(event, today, windowEnd)) {
        eventsByDay.putIfAbsent(day, () => <CalendarEvent>[]).add(event);
      }
    }

    final days = eventsByDay.keys.toList()..sort();
    final groups = <EventDayGroup>[
      for (final day in days)
        EventDayGroup(
          dateKey: EventTimeFormat.dateKey(day),
          headerLabel: _formatHeaderLabel(day, today),
          events: List<CalendarEvent>.unmodifiable(
            _allDayFirst(eventsByDay[day]!),
          ),
        ),
    ];

    return List<EventDayGroup>.unmodifiable(groups);
  }

  /// [dayEvents] (already in R3 order) with every all-day event moved ahead
  /// of the timed ones, keeping the order within each part. All-day events
  /// always sort first within their day (R3, R16), including ahead of a
  /// timed event that started on an earlier day and is listed under this one.
  static List<CalendarEvent> _allDayFirst(List<CalendarEvent> dayEvents) => [
    ...dayEvents.where((e) => e.isAllDay),
    ...dayEvents.where((e) => !e.isAllDay),
  ];

  /// The local days (00:00) in [[today], [windowEnd]) under which [event] is
  /// listed (R2, R4, D2).
  Iterable<DateTime> _listedDays(
    CalendarEvent event,
    DateTime today,
    DateTime windowEnd,
  ) sync* {
    if (event.isAllDay) {
      // Local dates with an exclusive end: every day d with d < endsAt,
      // starting at the start date. A zero-length event covers its start day.
      final start = event.startsAt;
      final startDay = DateTime(start.year, start.month, start.day);
      final end = event.endsAt.isAfter(startDay)
          ? event.endsAt
          : DateTime(startDay.year, startDay.month, startDay.day + 1);
      var day = startDay.isBefore(today) ? today : startDay;
      while (day.isBefore(end) && day.isBefore(windowEnd)) {
        yield day;
        day = DateTime(day.year, day.month, day.day + 1);
      }
      return;
    }

    // Timed: the local days whose [00:00, next 00:00) overlaps
    // [startsAt, endsAt). An end exactly at 00:00 does not cover that day; a
    // zero-length event covers its start day.
    final localStart = event.startsAt.toLocal();
    final startDay = DateTime(
      localStart.year,
      localStart.month,
      localStart.day,
    );
    final coveredDays = <DateTime>[startDay];
    var nextDay = DateTime(startDay.year, startDay.month, startDay.day + 1);
    // Stops at the window end once the count is known (long events).
    while (event.endsAt.isAfter(nextDay) &&
        (coveredDays.length < 3 || nextDay.isBefore(windowEnd))) {
      coveredDays.add(nextDay);
      nextDay = DateTime(nextDay.year, nextDay.month, nextDay.day + 1);
    }

    // Two or more midnights crossed (three or more days covered): listed on
    // every window day it covers, like an all-day event (D2 follow-up).
    if (coveredDays.length >= 3) {
      for (final day in coveredDays) {
        if (!day.isBefore(today) && day.isBefore(windowEnd)) yield day;
      }
      return;
    }

    // At most one midnight crossed: listed once, under max(start date, today).
    final startsInWindow =
        !event.startsAt.isBefore(today) && event.startsAt.isBefore(windowEnd);
    final runningAtToday =
        event.startsAt.isBefore(today) && event.endsAt.isAfter(today);
    if (startsInWindow) {
      yield startDay;
    } else if (runningAtToday) {
      yield today;
    }
  }

  /// Whether [event] belongs in the list (R9, D1); see [isEventVisible].
  bool _isVisible(CalendarEvent event) =>
      isEventVisible(event, _settings.activeChoice);

  /// The active source's primary calendar, then its extra calendars in the
  /// source's calendar order: the calendars the list shows (R9, R33).
  List<CalendarInfo> get _visibleCalendars {
    final choice = _settings.activeChoice;
    final calendars = activeCalendars;
    return [
      ...calendars.where((c) => c.id == choice.primaryId),
      ...calendars.where(
        (c) => c.id != choice.primaryId && choice.extraIds.contains(c.id),
      ),
    ];
  }

  /// Returns the active travel mode for the event, prioritizing event override.
  TravelMode effectiveTravelMode(CalendarEvent event) {
    return event.travelModeOverride ?? _settings.defaultTravelMode;
  }

  // -- mutations --------------------------------------------------------------

  /// Whether [id] is one of the local group events.
  bool _isLocal(String id) => _local!.loadEvents().any((e) => e.id == id);

  /// Sets ([mode]) or clears (null) the event's travel mode override; a no-op
  /// for an unknown id. The ETA follows on read (R19).
  ///
  /// Local only: a calendar event's override is kept by the sync repository
  /// (never sent to a provider), a group event's in the local list.
  Future<void> setTravelModeOverride(String eventId, TravelMode? mode) async {
    final local = _local!.loadEvents().where((e) => e.id == eventId);
    if (local.isNotEmpty) {
      _local!.updateEvent(local.first.copyWith(travelModeOverride: mode));
      _publish();
      return;
    }
    if (!state.any((e) => e.id == eventId)) return;
    await _repository.setTravelModeOverride(eventId, mode);
  }

  /// Adds a new event. A group event (`groupName` set, D1) goes to the local
  /// list; any other is created at the active source's provider, which
  /// assigns the real id (the id of [event] is ignored) and the saved event is
  /// returned. Needs the network for calendar events: a failure leaves
  /// everything unchanged.
  Future<Result<CalendarEvent, AppFailure>> addEvent(
    CalendarEvent event,
  ) async {
    if (event.groupName != null) {
      _local!.addEvent(event);
      _publish();
      return Ok<CalendarEvent, AppFailure>(event);
    }
    final result = await _repository.createEvent(_settings.activeSource, event);
    if (result.isOk) _refreshAfterWrite();
    return result;
  }

  /// Updates the event with the id of [updated]: a local group event in the
  /// local list (`Err(notFound)` if it is not there), any other at its
  /// provider, which rejects a changed calendar (`Err(badRequest)`) or a
  /// read-only event (`Err(forbidden)`).
  Future<Result<CalendarEvent, AppFailure>> updateEvent(
    CalendarEvent updated,
  ) async {
    if (_isLocal(updated.id)) {
      _local!.updateEvent(updated);
      _publish();
      return Ok<CalendarEvent, AppFailure>(updated);
    }
    if (updated.groupName != null) {
      return const Err<CalendarEvent, AppFailure>(AppFailure.notFound());
    }
    final result = await _repository.updateEvent(updated);
    if (result.isOk) _refreshAfterWrite();
    return result;
  }

  /// Deletes an event by id: `Err(notFound)` for an unknown id,
  /// `Err(forbidden)` when it is not writable, otherwise the local list or the
  /// provider removes it.
  Future<Result<void, AppFailure>> deleteEvent(String id) async {
    final matches = state.where((e) => e.id == id);
    if (matches.isEmpty) {
      return const Err<void, AppFailure>(AppFailure.notFound());
    }
    final event = matches.first;
    if (!event.isWritable) {
      return const Err<void, AppFailure>(AppFailure.forbidden());
    }
    if (_isLocal(id)) {
      _local!.deleteEvent(id);
      _publish();
      return const Ok<void, AppFailure>(null);
    }
    final result = await _repository.deleteEvent(event);
    if (result.isOk) _refreshAfterWrite();
    return result;
  }

  // -- pending delete (V-EV-19, V-EV-20) ---------------------------------------

  /// Id of the undoable pending delete, or null (V-EV-19/20).
  String? get pendingDeleteId => _pending?.id;

  /// The hidden event of the pending delete (all its fields, so Undo can show
  /// it again), or null (V-EV-19/20).
  CalendarEvent? get pendingDeleteEvent => _pending;

  /// Hides [id] at once: the published state (and so every reader of
  /// [eventsProvider]: the list, Home, reminders, Siri) no longer has it
  /// (V-EV-19/20). Nothing is persisted; a killed app keeps the event.
  ///
  /// `Err(notFound)` for an id not in the current visible state and
  /// `Err(forbidden)` for a read-only event; then nothing changes.
  ///
  /// Callers commit an earlier pending delete first ([commitPendingDelete]).
  /// If one still exists this asserts in debug and commits it (unawaited)
  /// before taking the new one, so at most one delete is pending.
  Result<void, AppFailure> beginPendingDelete(String id) {
    final matches = state.where((e) => e.id == id);
    if (matches.isEmpty) {
      return const Err<void, AppFailure>(AppFailure.notFound());
    }
    final event = matches.first;
    if (!event.isWritable) {
      return const Err<void, AppFailure>(AppFailure.forbidden());
    }
    assert(
      _pending == null,
      'Call commitPendingDelete() before beginPendingDelete() (V-EV-20).',
    );
    if (_pending != null) unawaited(commitPendingDelete());
    _pending = event;
    _publish();
    return const Ok<void, AppFailure>(null);
  }

  /// Undo (V-EV-20): shows the event again and returns true when [id] is the
  /// pending delete; false when it is not (already committed, or unknown).
  bool undoPendingDelete(String id) {
    if (_pending?.id != id) return false;
    _pending = null;
    _publish();
    return true;
  }

  /// Commits the pending delete (V-EV-20): `Ok(null)` at once when none is
  /// pending.
  ///
  /// Before the first await it moves the id from the pending slot to the
  /// in-flight set, so [beginPendingDelete] works again right away. Then it
  /// deletes like [deleteEvent]: a local group event from the local list, any
  /// other at its provider, followed by a refresh.
  ///
  /// On `Err` the event reappears and the failure is returned (the caller
  /// shows the error toast). On `Ok` the event stays hidden until the merged
  /// list of the source and choice it was deleted from no longer holds it
  /// (also after switching away and back) and a refresh pass that started
  /// after the delete has ended, so the row never flashes back before that
  /// cache drops it, nor when an older refresh writes it back; a local
  /// deletion is final at once.
  Future<Result<void, AppFailure>> commitPendingDelete() async {
    final event = _pending;
    if (event == null) return const Ok<void, AppFailure>(null);
    final id = event.id;
    _pending = null;
    // The pending delete never outlives a switch, so it belongs to the
    // subscribed source and choice.
    _committing[id] = _subscribedKey ?? _key(_settings);
    _committingUntilPass[id] = null;
    if (_isLocal(id)) {
      _local!.deleteEvent(id);
      _committing.remove(id);
      _committingUntilPass.remove(id);
      _publish();
      return const Ok<void, AppFailure>(null);
    }
    // Published before the network call: the page rebuilds without the
    // pending delete, so its "Undo delete" action is gone while it runs.
    _publish();
    Result<void, AppFailure> result;
    try {
      result = await _repository.deleteEvent(event);
    } on Object catch (error) {
      debugPrint('Calendar event delete failed: ${error.runtimeType}');
      result = const Err<void, AppFailure>(AppFailure.unknown());
    }
    if (!_alive) return result;
    if (result.isOk) {
      // Kept hidden until a refresh pass that starts after the delete ends:
      // the next one ([_refreshAfterWrite] starts or queues it).
      if (_committing.containsKey(id)) {
        _committingUntilPass[id] = _passesStarted + 1;
      }
      _refreshAfterWrite();
    } else {
      _committing.remove(id);
      _committingUntilPass.remove(id);
    }
    _publish();
    return result;
  }

  /// Replaces the local list (group events, D1) only; calendar events are not
  /// touched. For tests.
  void setEvents(List<CalendarEvent> events) {
    final local = _local!;
    for (final event in local.loadEvents()) {
      local.deleteEvent(event.id);
    }
    events.forEach(local.addEvent);
    _publish();
  }

  /// Formats the time range according to 12-hour/24-hour preferences or all-day.
  String formatTimeRange(CalendarEvent event) {
    if (event.isAllDay) {
      return 'All day';
    }

    return timeFormat.timeRange(event.startsAt, event.endsAt);
  }

  /// Date/time formatter for the current locale and 24-hour setting.
  EventTimeFormat get timeFormat =>
      EventTimeFormat(use24HourTime: _settings.use24HourTime);

  /// Editor destinations (R33, D1): the writable calendars among the ones
  /// the list shows (primary first, then extras), followed by the group.
  List<({String id, String name, bool isGroup})> get writableDestinations {
    final destinations = <({String id, String name, bool isGroup})>[];

    for (final calendar in _visibleCalendars) {
      if (calendar.isWritable) {
        destinations.add((
          id: calendar.id,
          name: calendar.name,
          isGroup: false,
        ));
      }
    }

    destinations.add((
      id: _settings.assistedGroupId ?? 'group_family_care',
      name: 'Family Care',
      isGroup: true,
    ));

    return List.unmodifiable(destinations);
  }

  /// [date] and [today] are local.
  String _formatHeaderLabel(DateTime date, DateTime today) {
    final dDate = DateTime(date.year, date.month, date.day);
    final dToday = DateTime(today.year, today.month, today.day);
    final dTomorrow = DateTime(today.year, today.month, today.day + 1);

    final dateFormatted = timeFormat.headerDate(dDate);

    if (dDate == dToday) {
      return 'Today · $dateFormatted';
    } else if (dDate == dTomorrow) {
      return 'Tomorrow · $dateFormatted';
    } else {
      return dateFormatted;
    }
  }
}

/// The [Events] provider. Auto-disposed;  keeps it alive.
final eventsProvider =
    NotifierProvider.autoDispose<Events, List<CalendarEvent>>(Events.new);
