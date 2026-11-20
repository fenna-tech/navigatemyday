// Shared overrides for tests that mount Events, Home, Settings or the app
// shell (calendar integration).
//
// `eventsProvider` reads its calendar events from
// `calendarSyncRepositoryProvider` and gates the screens on
// `calendarAccountsProvider`. Without these overrides a test would build the
// real drift-backed repository (no plugins in unit tests). `fxCalendarOverrides`
// gives every test a seeded in-memory repository and accounts that are already
// connected, so most tests change only by adding it to their overrides.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/events/events_repository.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';

/// A connected account for [source], labelled `<source>@example.test`.
ProviderAccount fxAccount(CalendarSource source) => ProviderAccount(
  source: source,
  accountId: 'acct-${source.name}',
  label: '${source.name}@example.test',
);

/// The state of a source: [connection] and, when connected, an account.
AccountStatus fxStatus(
  CalendarSource source,
  CalendarConnection connection, {
  AppFailure? lastFailure,
  bool withAccount = true,
}) => AccountStatus(
  source: source,
  connection: connection,
  account: withAccount && connection == CalendarConnection.connected
      ? fxAccount(source)
      : null,
  lastFailure: lastFailure,
);

/// Every source connected (the default of [fxCalendarOverrides]).
Map<CalendarSource, AccountStatus> fxConnectedAccounts() => {
  for (final source in CalendarSource.values)
    source: fxStatus(source, CalendarConnection.connected),
};

/// [CalendarAccounts] with a scripted state that records the calls the UI
/// makes and does no I/O. [connect] answers [connectResult] (after
/// [connectGate] completes, when set) and then marks the source connected on
/// success; [disconnect] marks it signed out; [restoreAll] only counts.
class FakeCalendarAccounts extends CalendarAccounts {
  FakeCalendarAccounts([Map<CalendarSource, AccountStatus>? initial])
    : _initial = initial ?? fxConnectedAccounts();

  final Map<CalendarSource, AccountStatus> _initial;

  final List<CalendarSource> connectCalls = [];
  final List<CalendarSource> disconnectCalls = [];
  int restoreCalls = 0;

  /// When set, [connect] waits for it (the `connecting` state shows meanwhile).
  Completer<void>? connectGate;

  /// What [connect] returns; null means success with [fxAccount].
  Result<ProviderAccount, AppFailure>? connectResult;

  /// What [disconnect] returns. Limits: the real disconnect only returns
  /// `Ok` or `Err(storage)` (cache clear failed). `notConfigured` is what it
  /// returns for an unavailable source, and this fake does not model that.
  /// Any other failure here is outside the real contract, so do not script
  /// one. Remote sign-out failures are swallowed by the real disconnect and
  /// are not visible as a result of their own.
  Result<void, AppFailure> disconnectResult = const Ok<void, AppFailure>(null);

  @override
  Map<CalendarSource, AccountStatus> build() => Map.of(_initial);

  /// Sets one source's state, as a restore or sync would.
  void setStatus(AccountStatus status) {
    state = {...state, status.source: status};
  }

  /// Sets [source]'s connection (with an account when connected).
  void setConnection(
    CalendarSource source,
    CalendarConnection connection, {
    AppFailure? lastFailure,
  }) => setStatus(fxStatus(source, connection, lastFailure: lastFailure));

  @override
  Future<void> restoreAll() async {
    restoreCalls++;
  }

  /// When set, [disconnect] waits for it before it answers (the busy state of
  /// the disconnect shows meanwhile).
  Completer<void>? disconnectGate;

  /// The interactive sign-ins in progress, one per source. A [disconnect]
  /// completes the pending one with `Err(cancelled)`, as the real accounts do
  /// (the SDK cannot be aborted, so its late answer is dropped).
  final Map<CalendarSource, Completer<Result<ProviderAccount, AppFailure>>>
  _pending = {};

  @override
  Future<Result<ProviderAccount, AppFailure>> connect(CalendarSource source) {
    connectCalls.add(source);
    setStatus(fxStatus(source, CalendarConnection.connecting));
    final answer = Completer<Result<ProviderAccount, AppFailure>>();
    _pending[source] = answer;
    unawaited(_finishConnect(source, answer));
    return answer.future;
  }

  Future<void> _finishConnect(
    CalendarSource source,
    Completer<Result<ProviderAccount, AppFailure>> answer,
  ) async {
    final gate = connectGate;
    if (gate != null) await gate.future;
    // A disconnect answered first: its `cancelled` stands, this one is late.
    if (answer.isCompleted) return;
    _pending.remove(source);
    final result =
        connectResult ?? Ok<ProviderAccount, AppFailure>(fxAccount(source));
    switch (result) {
      case Ok():
        setConnection(source, CalendarConnection.connected);
      case Err(:final error):
        setConnection(source, CalendarConnection.signedOut, lastFailure: error);
    }
    answer.complete(result);
  }

  /// Always ends `signedOut`, whatever [disconnectResult] says: the local
  /// forget does not depend on the remote sign-out (R11-R19). The result is
  /// returned unchanged, so script only the real contract outcomes (see
  /// [disconnectResult]).
  @override
  Future<Result<void, AppFailure>> disconnect(CalendarSource source) async {
    disconnectCalls.add(source);
    final pending = _pending.remove(source);
    if (pending != null && !pending.isCompleted) {
      pending.complete(
        const Err<ProviderAccount, AppFailure>(
          AppFailure.cancelled(debugMessage: 'disconnected'),
        ),
      );
    }
    final gate = disconnectGate;
    if (gate != null) await gate.future;
    setConnection(source, CalendarConnection.signedOut);
    return disconnectResult;
  }
}

/// [FakeCalendarSyncRepository] whose watch streams deliver synchronously:
/// the current events arrive as soon as the stream is listened to, and every
/// change is delivered at once. With it a test can read `eventsProvider`
/// straight after the container is built, as the pre-sync tests did, without
/// awaiting the stream. Use the plain fake to test the real asynchronous
/// timing.
class SyncFakeCalendarSyncRepository extends FakeCalendarSyncRepository {
  SyncFakeCalendarSyncRepository({super.events, super.clock});

  final List<_Watcher> _watchers = [];

  @override
  Stream<List<CalendarEvent>> watchEvents(
    CalendarSource source,
    Set<String> calendarIds,
  ) => _SyncWatchStream(this, Set.of(calendarIds));

  List<CalendarEvent> _current(Set<String> calendarIds) => [
    for (final event in events)
      if (calendarIds.contains(event.calendarId)) event,
  ];

  void _emit() {
    for (final watcher in List.of(_watchers)) {
      watcher.sink.add(_current(watcher.ids));
    }
  }

  @override
  Future<Result<CalendarEvent, AppFailure>> createEvent(
    CalendarSource source,
    CalendarEvent event,
  ) async {
    final result = await super.createEvent(source, event);
    _emit();
    return result;
  }

  @override
  Future<Result<CalendarEvent, AppFailure>> updateEvent(
    CalendarEvent event,
  ) async {
    final result = await super.updateEvent(event);
    _emit();
    return result;
  }

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) async {
    final result = await super.deleteEvent(event);
    _emit();
    return result;
  }

  @override
  Future<void> setTravelModeOverride(String eventId, TravelMode? mode) async {
    await super.setTravelModeOverride(eventId, mode);
    _emit();
  }
}

typedef _Watcher = ({
  Set<String> ids,
  StreamController<List<CalendarEvent>> sink,
});

/// A stream that hands its first value to the listener before `listen`
/// returns (a `StreamController` always defers events added from `onListen`).
class _SyncWatchStream extends Stream<List<CalendarEvent>> {
  _SyncWatchStream(this._repository, this._ids);

  final SyncFakeCalendarSyncRepository _repository;
  final Set<String> _ids;

  @override
  StreamSubscription<List<CalendarEvent>> listen(
    void Function(List<CalendarEvent> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final controller = StreamController<List<CalendarEvent>>(sync: true);
    final watcher = (ids: _ids, sink: controller);
    controller.onCancel = () => _repository._watchers.remove(watcher);
    final subscription = controller.stream.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
    _repository._watchers.add(watcher);
    controller.add(_repository._current(_ids));
    return subscription;
  }
}

/// The pieces a test can read back or drive after building [fxCalendarOverrides].
class FxCalendar {
  FxCalendar._(this.repository, this.accounts, this.overrides);

  /// The repository that serves the calendar events.
  final FakeCalendarSyncRepository repository;

  /// The accounts the screens read; drive it with `setConnection`.
  final FakeCalendarAccounts accounts;

  /// Pass these to the `ProviderContainer` / `ProviderScope`.
  final List<Override> overrides;
}

/// Overrides for calendar sync and accounts.
///
/// [events] is split as the app does: events with a `groupName` are group
/// events (the local list, seeded through `eventsRepositoryProvider`); every
/// other event is served by the fake sync repository under its calendar id.
/// [eventsRepository] replaces the group-event seed (the group events of
/// [events]). The accounts start as [accounts] (every source connected by
/// default).
FxCalendar fxCalendar({
  Iterable<CalendarEvent> events = const [],
  EventsRepository? eventsRepository,
  FakeCalendarSyncRepository? repository,
  Map<CalendarSource, AccountStatus>? accounts,
}) {
  final all = events.toList();
  final repo =
      repository ??
      SyncFakeCalendarSyncRepository(
        events: all.where((e) => e.groupName == null),
      );
  final fakeAccounts = FakeCalendarAccounts(accounts);
  final overrides = <Override>[
    calendarSyncRepositoryProvider.overrideWithValue(repo),
    calendarAccountsProvider.overrideWith(() => fakeAccounts),
    eventsRepositoryProvider.overrideWithValue(
      eventsRepository ??
          InMemoryEventsRepository(
            all.where((e) => e.groupName != null).toList(),
          ),
    ),
  ];
  return FxCalendar._(repo, fakeAccounts, overrides);
}

/// Just the override list of [fxCalendar].
List<Override> fxCalendarOverrides({
  Iterable<CalendarEvent> events = const [],
  EventsRepository? eventsRepository,
  Map<CalendarSource, AccountStatus>? accounts,
}) => fxCalendar(
  events: events,
  eventsRepository: eventsRepository,
  accounts: accounts,
).overrides;
