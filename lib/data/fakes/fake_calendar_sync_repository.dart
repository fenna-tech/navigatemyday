import 'dart:async';

import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/fakes/sample_events.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// In-memory [CalendarSyncRepository]. Demo flavor and tests only.
///
/// Holds [events] and serves those filed under the requested calendar ids
/// (the source is not checked). A refresh succeeds without doing anything;
/// writes change the held events and apply the same rules as the real
/// repository (read-only is `forbidden`, a calendar change is `badRequest`).
/// Set [refreshFailure] or [writeFailure] to make those calls fail.
class FakeCalendarSyncRepository implements CalendarSyncRepository {
  FakeCalendarSyncRepository({
    Iterable<CalendarEvent> events = const [],
    this.clock = const SystemClock(),
  }) {
    for (final event in events) {
      _events[event.id] = event;
    }
  }

  /// The storyboard sample events (`buildSampleEvents`) relative to [clock]'s
  /// "now": the demo profile.
  FakeCalendarSyncRepository.demo({Clock clock = const SystemClock()})
    : this(events: buildSampleEvents(clock.now()), clock: clock);

  final Clock clock;

  /// When set, [refresh] reports this failure for every requested calendar.
  AppFailure? refreshFailure;

  /// When set, every write returns this failure.
  AppFailure? writeFailure;

  /// When set, [forgetSource] returns this failure.
  AppFailure? forgetFailure;

  /// Sources passed to [forgetSource], in order.
  final List<CalendarSource> forgotten = [];

  /// Refresh calls, in order.
  final List<({CalendarSource source, Set<String> calendarIds})> refreshes = [];

  final Map<String, CalendarEvent> _events = {};
  final Map<CalendarSource, DateTime> _lastSuccess = {};
  final StreamController<void> _changed = StreamController<void>.broadcast(
    sync: true,
  );
  int _created = 0;

  /// The held events by start time.
  List<CalendarEvent> get events => _sorted(_events.values);

  /// Closes the watch streams. Optional in tests.
  void dispose() => _changed.close();

  @override
  Stream<List<CalendarEvent>> watchEvents(
    CalendarSource source,
    Set<String> calendarIds,
  ) {
    late final StreamController<List<CalendarEvent>> controller;
    StreamSubscription<void>? subscription;
    List<CalendarEvent> current() => _sorted(
      _events.values.where((e) => calendarIds.contains(e.calendarId)),
    );
    controller = StreamController<List<CalendarEvent>>(
      onListen: () {
        subscription = _changed.stream.listen((_) {
          if (!controller.isClosed) controller.add(current());
        });
        controller.add(current());
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) async {
    refreshes.add((source: source, calendarIds: Set.of(calendarIds)));
    final failure = refreshFailure;
    if (failure != null) {
      return SyncOutcome(
        failures: {for (final id in calendarIds) id: failure},
        anySucceeded: false,
        lastSuccessAt: _lastSuccess[source],
      );
    }
    if (calendarIds.isNotEmpty) _lastSuccess[source] = nowUtc.toUtc();
    return SyncOutcome(
      failures: const {},
      anySucceeded: calendarIds.isNotEmpty,
      lastSuccessAt: _lastSuccess[source],
    );
  }

  @override
  Future<Result<CalendarEvent, AppFailure>> createEvent(
    CalendarSource source,
    CalendarEvent event,
  ) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    if (!event.isWritable) return const Err(AppFailure.forbidden());
    final saved = event.copyWith(id: 'demo-${source.name}-${++_created}');
    _events[saved.id] = saved;
    _notify();
    return Ok(saved);
  }

  @override
  Future<Result<CalendarEvent, AppFailure>> updateEvent(
    CalendarEvent event,
  ) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final held = _events[event.id];
    if (!event.isWritable || (held != null && !held.isWritable)) {
      return const Err(AppFailure.forbidden());
    }
    if (held != null && held.calendarId != event.calendarId) {
      return const Err(AppFailure.badRequest());
    }
    _events[event.id] = event.copyWith(
      travelModeOverride: event.travelModeOverride ?? held?.travelModeOverride,
    );
    _notify();
    return Ok(_events[event.id]!);
  }

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) async {
    final failure = writeFailure;
    if (failure != null) return Err(failure);
    final held = _events[event.id];
    if (!event.isWritable || (held != null && !held.isWritable)) {
      return const Err(AppFailure.forbidden());
    }
    _events.remove(event.id);
    _notify();
    return const Ok(null);
  }

  @override
  Future<void> setTravelModeOverride(String eventId, TravelMode? mode) async {
    final held = _events[eventId];
    if (held == null) return;
    _events[eventId] = held.copyWith(travelModeOverride: mode);
    _notify();
  }

  /// Records the call and forgets the last sync time of [source]. The held
  /// events are not filed by source, so none is removed.
  @override
  Future<Result<void, AppFailure>> forgetSource(CalendarSource source) async {
    forgotten.add(source);
    _lastSuccess.remove(source);
    final failure = forgetFailure;
    return failure == null ? const Ok(null) : Err(failure);
  }

  @override
  Future<DateTime?> lastSuccess(CalendarSource source) async =>
      _lastSuccess[source];

  void _notify() {
    if (!_changed.isClosed) _changed.add(null);
  }

  static List<CalendarEvent> _sorted(Iterable<CalendarEvent> events) {
    final list = events.toList();
    list.sort((a, b) {
      final byStart = a.startsAt.compareTo(b.startsAt);
      return byStart != 0 ? byStart : a.id.compareTo(b.id);
    });
    return list;
  }
}
