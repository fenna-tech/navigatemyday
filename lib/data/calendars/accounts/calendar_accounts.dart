import 'dart:async';

import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/accounts/models/account_status.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';
import 'package:navigatemyday/data/result.dart';

export 'package:navigatemyday/data/calendars/accounts/models/account_status.dart';

// Hand-written (not `@Riverpod`) on purpose: it reads the cache provider,
// whose database provider imports `drift_flutter` and crashes
// riverpod_generator's analyzer (see build.yaml). Same as the Places and
// Settings providers. It is used exactly like a generated one.

/// How long a silent session restore of one source may take (B7). When
/// [CalendarProvider.restore] has not answered by then the source becomes
/// `needsReauth` (keeping the known account), so no screen waits on
/// "Checking…" for good; a later answer of that restore is ignored. Tests
/// override it with a short duration.
final calendarRestoreTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 15),
);

/// How long the remote sign-out of [CalendarAccounts.disconnect] may take.
/// When the provider has not answered by then it is given up on: the source is
/// forgotten locally all the same and a late answer is ignored. Tests override
/// it with a short duration.
final calendarDisconnectTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 15),
);

/// The connection state of every calendar provider: `ref.watch` the state for
/// screens, call the methods through `.notifier`.
///
/// There is an entry for every [CalendarSource]. Call [restoreAll] once at
/// startup (and again when the app resumes). Until the first restore of a
/// source completes, a configured and available source reads `connecting`
/// (so screens show a loading state, not "connect"); then it becomes what
/// the restore yields. If [restoreAll] is never called the state stays
/// `connecting`: callers must call it (`main.dart` does).
///
/// Holds no credentials (the sign-in plugins keep them) and persists nothing:
/// the state is rebuilt by [restoreAll].
final calendarAccountsProvider =
    NotifierProvider<CalendarAccounts, Map<CalendarSource, AccountStatus>>(
      CalendarAccounts.new,
    );

class CalendarAccounts extends Notifier<Map<CalendarSource, AccountStatus>> {
  late Map<CalendarSource, CalendarProvider> _providers;
  // The interactive sign-ins in progress. A completer, not the sign-in future
  // itself: the SDK cannot cancel a sign-in, so [disconnect] completes it
  // (cancelled) while the SDK call is still pending.
  final Map<CalendarSource, Completer<Result<ProviderAccount, AppFailure>>>
  _connecting = {};
  // The disconnects in progress. A [connect] that arrives meanwhile waits for
  // them, so it cannot be wiped by the clearing that follows the sign-out.
  final Map<CalendarSource, Future<Result<void, AppFailure>>> _disconnects = {};
  Future<void>? _restoring;
  // Sources whose first restore has not completed; they read `connecting`.
  final Set<CalendarSource> _unrestored = {};
  // Bumped when an interactive connect succeeds or a disconnect starts. A
  // silent restore that began earlier is out of date and must not set the
  // state.
  final Map<CalendarSource, int> _epochs = {};
  bool _disposed = false;

  int _epochOf(CalendarSource source) => _epochs[source] ?? 0;

  static const _restoreTimeoutMessage = 'session restore timed out';

  /// Written as the cache owner of a source the user disconnected (Apple
  /// excepted). [restoreAll] skips such a source, also when the plugin still
  /// holds a session because its sign-out failed, until the next successful
  /// [connect] records a real account id instead. Stored in the cache's owner
  /// table, so there is no new storage; never equal to a provider account id.
  static const _disconnectedMarker = 'nmd:disconnected-by-user';

  /// Replaces the marker when a connect could not record the account id (see
  /// [_endDisconnect]): not a disconnect any more, and not an account either,
  /// so the next [_reconcileAccount] forgets whatever the cache holds.
  static const _unknownOwner = 'nmd:unknown-owner';

  @override
  Map<CalendarSource, AccountStatus> build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    _providers = ref.watch(calendarProvidersProvider);
    _unrestored.clear();
    return {
      for (final source in CalendarSource.values) source: _initial(source),
    };
  }

  AccountStatus _initial(CalendarSource source) {
    final provider = _providers[source];
    final connection = provider == null
        ? CalendarConnection.unavailable
        : !provider.isConfigured
        ? CalendarConnection.notConfigured
        : CalendarConnection.connecting;
    if (connection == CalendarConnection.connecting) _unrestored.add(source);
    return AccountStatus(source: source, connection: connection);
  }

  // -- restore ----------------------------------------------------------------

  /// Silently restores the sessions of every provider (no UI), at startup and
  /// when the app resumes. Sources that are connected, connecting, expired
  /// (`needsReauth`), not configured or unavailable are left alone.
  ///
  /// Offline, a source with cached events stays connected (without
  /// [AccountStatus.account]) so its cached events remain usable; the next
  /// call fills the account in. A restore that does not answer within
  /// [calendarRestoreTimeoutProvider] makes the source `needsReauth` (never
  /// `connected`); the next call tries that source again. Overlapping calls
  /// share one run.
  Future<void> restoreAll() =>
      _restoring ??= _restoreAll().whenComplete(() => _restoring = null);

  Future<void> _restoreAll() async {
    await Future.wait([
      for (final source in CalendarSource.values)
        if (_unrestored.contains(source) || _needsRestore(state[source]!))
          _restore(source),
    ]);
  }

  static bool _needsRestore(AccountStatus status) =>
      switch (status.connection) {
        CalendarConnection.signedOut || CalendarConnection.denied => true,
        CalendarConnection.connected => status.account == null,
        // Our restore deadline (a provider's own timeout never yields
        // needsReauth), not an expired session: try silently again.
        CalendarConnection.needsReauth => status.lastFailure is TimeoutFailure,
        _ => false,
      };

  Future<void> _restore(CalendarSource source) async {
    final provider = _providers[source]!;
    final before = state[source]!;
    _unrestored.remove(source);
    // An interactive sign-in or a disconnect already running owns the state.
    if (_connecting.containsKey(source) || _disconnects.containsKey(source)) {
      return;
    }
    final epoch = _epochOf(source);
    // A connect or disconnect that starts while the restore runs owns the
    // state from then on, also after it has finished: the restore's answer is
    // older than what the user did. A connect that has finished is no longer
    // in `_connecting`, but its success bumped the epoch (see [_connect]).
    bool superseded() =>
        _epochOf(source) != epoch ||
        _connecting.containsKey(source) ||
        _disconnects.containsKey(source);

    // The user disconnected this source: do not ask the provider, whatever
    // session its plugin may still hold.
    if (await _wasDisconnected(source)) {
      if (!superseded() && before.connection != CalendarConnection.signedOut) {
        _set(
          source,
          AccountStatus(
            source: source,
            connection: CalendarConnection.signedOut,
          ),
        );
      }
      return;
    }
    if (superseded()) return;

    final Result<ProviderAccount?, AppFailure> result;
    try {
      // `timeout` drops the late answer of a restore that hung.
      result = await _call(provider.restore)
          .timeout(ref.read(calendarRestoreTimeoutProvider));
    } on TimeoutException {
      // Never `connected`, also with cached events: the session is unknown and
      // the user can sign in again.
      if (!superseded()) {
        _set(
          source,
          _status(
            source,
            CalendarConnection.needsReauth,
            const AppFailure.timeout(debugMessage: _restoreTimeoutMessage),
            before,
          ),
        );
      }
      return;
    }
    if (superseded()) return;
    switch (result) {
      case Ok(:final value):
        if (value != null) {
          await _reconcileAccount(source, value);
          if (superseded()) return;
        }
        _set(
          source,
          value == null
              ? AccountStatus(
                  source: source,
                  connection: CalendarConnection.signedOut,
                )
              : AccountStatus(
                  source: source,
                  connection: CalendarConnection.connected,
                  account: value,
                ),
        );
      case Err(:final error):
        await _applyRestoreFailure(source, before, error, superseded);
    }
  }

  Future<void> _applyRestoreFailure(
    CalendarSource source,
    AccountStatus before,
    AppFailure failure,
    bool Function() superseded,
  ) async {
    void set(AccountStatus status) {
      if (!superseded()) _set(source, status);
    }

    switch (failure) {
      case CancelledFailure():
        if (before.connection == CalendarConnection.connecting) {
          set(
            AccountStatus(
              source: source,
              connection: CalendarConnection.signedOut,
            ),
          );
        }
      case NotConfiguredFailure():
        set(_status(source, CalendarConnection.notConfigured, failure));
      case SignedOutFailure():
        set(_status(source, CalendarConnection.signedOut, failure));
      case NeedsReauthFailure() || UnauthorizedFailure():
        set(_status(source, CalendarConnection.needsReauth, failure, before));
      case ForbiddenFailure():
        set(
          source == CalendarSource.apple
              ? _status(source, CalendarConnection.denied, failure)
              : _status(
                  source,
                  CalendarConnection.needsReauth,
                  failure,
                  before,
                ),
        );
      default:
        // Offline, a timeout, a server error: we cannot tell if the session is
        // still good. With synced events on the device keep using them.
        final cached = await _hasCachedEvents(source);
        if (cached || before.connection == CalendarConnection.connected) {
          set(_status(source, CalendarConnection.connected, failure, before));
        } else {
          set(_status(source, CalendarConnection.signedOut, failure));
        }
    }
  }

  Future<bool> _hasCachedEvents(CalendarSource source) async {
    try {
      return await ref.read(calendarCacheProvider).lastSuccess(source) != null;
    } on Object {
      return false;
    }
  }

  // -- connect / disconnect ---------------------------------------------------

  /// Interactive sign-in (call it from a user gesture): the provider's
  /// account picker or OS prompt, also asking for the calendar scopes.
  ///
  /// On success the source is `connected`; if the account differs from the
  /// one the cached events belong to (see [_reconcileAccount]), the cached
  /// events of the source are cleared. A dismissed
  /// prompt (`Err(cancelled)`) restores the previous state. `Err(forbidden)`
  /// from Apple means `denied`; other failures keep the previous state and
  /// are recorded in [AccountStatus.lastFailure]. Overlapping calls for one
  /// source share one sign-in.
  ///
  /// A [disconnect] while the sign-in is pending completes the returned future
  /// with `Err(cancelled)` at once; the SDK call cannot be aborted, so its late
  /// answer is dropped (see [_connect]).
  Future<Result<ProviderAccount, AppFailure>> connect(CalendarSource source) {
    final running = _connecting[source];
    if (running != null) return running.future;
    final completer = Completer<Result<ProviderAccount, AppFailure>>();
    _connecting[source] = completer;
    unawaited(() async {
      Result<ProviderAccount, AppFailure> result;
      try {
        // A disconnect in progress finishes first: its clearing would wipe
        // this sign-in, and its late sign-out could end the new session.
        final disconnecting = _disconnects[source];
        if (disconnecting != null) await disconnecting;
        // Another disconnect cancelled this connect while it waited.
        result = !identical(_connecting[source], completer)
            ? const Err(AppFailure.cancelled(debugMessage: 'disconnected'))
            : await _connect(source);
      } on Object catch (e) {
        result = Err(mapProviderError(e));
      }
      // A disconnect (and perhaps a newer connect) may have replaced it.
      if (identical(_connecting[source], completer)) _connecting.remove(source);
      if (!completer.isCompleted) completer.complete(result);
    }());
    return completer.future;
  }

  Future<Result<ProviderAccount, AppFailure>> _connect(
    CalendarSource source,
  ) async {
    final provider = _providers[source];
    if (provider == null) {
      return const Err(
        AppFailure.notConfigured(debugMessage: 'provider unavailable'),
      );
    }
    final before = state[source]!;
    if (!provider.isConfigured) {
      const failure = AppFailure.notConfigured();
      _set(source, _status(source, CalendarConnection.notConfigured, failure));
      return const Err(failure);
    }

    _set(
      source,
      AccountStatus(
        source: source,
        connection: CalendarConnection.connecting,
        account: before.account,
      ),
    );
    final epoch = _epochOf(source);
    final result = await _call(provider.signIn);
    if (_epochOf(source) != epoch) {
      // A disconnect came in while the sign-in sheet was open. Its answer is
      // older than what the user did: set nothing. A session it created must
      // not survive (the next `restoreAll` would find it), unless a newer
      // sign-in or connection owns the plugin now.
      if (result.isOk &&
          !_connecting.containsKey(source) &&
          state[source]?.connection != CalendarConnection.connected) {
        await _call(provider.signOut);
      }
      return const Err(
        AppFailure.cancelled(debugMessage: 'disconnected during sign-in'),
      );
    }
    switch (result) {
      case Ok(:final value):
        // A restore that is still running answers an older question.
        _epochs[source] = _epochOf(source) + 1;
        // Another account: the old account's events must not linger.
        await _reconcileAccount(source, value);
        await _endDisconnect(source);
        _set(
          source,
          AccountStatus(
            source: source,
            connection: CalendarConnection.connected,
            account: value,
          ),
        );
      case Err(:final error):
        var next = _afterConnectFailure(source, before, error);
        // `before` was the startup `connecting` of a restore that is still
        // running (or whose answer this connect made obsolete): do not leave
        // the source loading for good. `signedOut` is asked again by the next
        // `restoreAll`.
        if (next.connection == CalendarConnection.connecting) {
          next = next.copyWith(connection: CalendarConnection.signedOut);
        }
        _set(source, next);
    }
    return result;
  }

  AccountStatus _afterConnectFailure(
    CalendarSource source,
    AccountStatus before,
    AppFailure failure,
  ) {
    return switch (failure) {
      CancelledFailure() => before,
      NotConfiguredFailure() => _status(
        source,
        CalendarConnection.notConfigured,
        failure,
      ),
      ForbiddenFailure() when source == CalendarSource.apple => _status(
        source,
        CalendarConnection.denied,
        failure,
      ),
      _ => _status(source, before.connection, failure, before),
    };
  }

  /// Forgets [source] on this device: its cached events, sync state and
  /// account. The source becomes `signedOut` and [restoreAll] does not ask the
  /// provider again until the user connects.
  ///
  /// The remote sign-out (revoking what the provider can revoke) runs under
  /// [calendarDisconnectTimeoutProvider]. A failure or timeout of it is
  /// ignored: the local state is cleared and the result is `Ok`. It is
  /// `Err(storage)` only when the cache could not be cleared (the source is
  /// signed out all the same).
  ///
  /// An interactive sign-in that is pending is cancelled: its [connect] future
  /// completes with `Err(cancelled)` and the SDK's late answer is dropped. The
  /// OS sign-in sheet itself stays open until the user closes it.
  ///
  /// Apple Calendar cannot be revoked from the app: the user turns access off
  /// in iOS Settings, and the next [restoreAll] connects it again while access
  /// is granted.
  ///
  /// A [connect] that comes in while the disconnect runs waits for it (the
  /// per-source guard `_disconnects`), then signs in on a clean slate. Calls
  /// that overlap share one disconnect.
  Future<Result<void, AppFailure>> disconnect(CalendarSource source) {
    final provider = _providers[source];
    if (provider == null) {
      return Future.value(
        const Err(
          AppFailure.notConfigured(debugMessage: 'provider unavailable'),
        ),
      );
    }
    // A restore or sign-in that is still running must not bring the account
    // back.
    _epochs[source] = _epochOf(source) + 1;
    final pending = _connecting.remove(source);
    if (pending != null && !pending.isCompleted) {
      pending.complete(
        const Err(AppFailure.cancelled(debugMessage: 'disconnected')),
      );
    }
    return _disconnects[source] ??= _disconnect(source, provider).whenComplete(
      () {
        // A block body: returning the removed future would make it wait on itself.
        _disconnects.remove(source);
      },
    );
  }

  Future<Result<void, AppFailure>> _disconnect(
    CalendarSource source,
    CalendarProvider provider,
  ) async {
    final deadline = ref.read(calendarDisconnectTimeoutProvider);
    final signOut = _call(provider.signOut);
    try {
      // The result is ignored on purpose: the user's choice to disconnect
      // wins over a provider that cannot be reached.
      await signOut.timeout(deadline);
    } on TimeoutException {
      // Forget it locally all the same; see [_afterLateSignOut].
      unawaited(_afterLateSignOut(source, provider, signOut));
    }
    final cleared = await _forget(source);
    await _markDisconnected(source);
    // A restore that began while this ran must not set the state afterwards.
    _epochs[source] = _epochOf(source) + 1;
    _set(
      source,
      AccountStatus(source: source, connection: CalendarConnection.signedOut),
    );
    return cleared
        ? const Ok<void, AppFailure>(null)
        : const Err<void, AppFailure>(AppFailure.storage());
  }

  /// A sign-out that missed its deadline answers late. If the user has signed
  /// in again meanwhile, that answer may have ended the new session in the
  /// plugin: check it silently and, when it is gone, ask the user to sign in
  /// (`needsReauth`) instead of showing `connected` over a dead session.
  Future<void> _afterLateSignOut(
    CalendarSource source,
    CalendarProvider provider,
    Future<Object?> signOut,
  ) async {
    await signOut;
    if (_disposed ||
        state[source]?.connection != CalendarConnection.connected) {
      return;
    }
    final epoch = _epochOf(source);
    final Result<ProviderAccount?, AppFailure> result;
    try {
      result = await _call(provider.restore)
          .timeout(ref.read(calendarRestoreTimeoutProvider));
    } on TimeoutException {
      return;
    }
    if (_disposed ||
        _epochOf(source) != epoch ||
        state[source]?.connection != CalendarConnection.connected) {
      return;
    }
    final AppFailure? gone = switch (result) {
      Ok(value: null) => const AppFailure.needsReauth(
        debugMessage: 'session ended by a late sign-out',
      ),
      Err(:final error)
          when error is SignedOutFailure || error is NeedsReauthFailure =>
        error,
      _ => null,
    };
    if (gone != null) markNeedsReauth(source, gone);
  }

  // -- from sync --------------------------------------------------------------

  /// Called by the sync repository when a provider says the session expired
  /// or a scope is missing. A `connected` source becomes `needsReauth` (its
  /// cached events stay); other states are left alone.
  void markNeedsReauth(CalendarSource source, AppFailure failure) {
    if (_disposed) return;
    final current = state[source];
    if (current == null || current.connection != CalendarConnection.connected) {
      return;
    }
    _set(
      source,
      _status(source, CalendarConnection.needsReauth, failure, current),
    );
  }

  // -- plumbing ---------------------------------------------------------------

  /// Removes everything cached for [source] through the sync repository, which
  /// also stops a refresh or write that is still in flight from putting events
  /// back. False when the cache could not be cleared.
  Future<bool> _forget(CalendarSource source) async {
    try {
      final result = await ref
          .read(calendarSyncRepositoryProvider)
          .forgetSource(source);
      return result.isOk;
    } on Object {
      return false;
    }
  }

  Future<bool> _wasDisconnected(CalendarSource source) async {
    if (source == CalendarSource.apple) return false;
    try {
      return await ref.read(calendarCacheProvider).ownerAccountId(source) ==
          _disconnectedMarker;
    } on Object {
      return false;
    }
  }

  /// Best effort: when the marker cannot be written the source may come back
  /// at the next launch, as before.
  Future<void> _markDisconnected(CalendarSource source) async {
    // Apple's access is the OS permission, which the app cannot revoke.
    if (source == CalendarSource.apple) return;
    try {
      await ref
          .read(calendarCacheProvider)
          .setOwnerAccountId(source, _disconnectedMarker);
    } on Object {
      // See above.
    }
  }

  /// Ends a disconnect when the user signed in again. [_reconcileAccount]
  /// normally overwrites the marker with the account id, but it swallows
  /// storage errors, and a marker left behind would sign the source out at the
  /// next launch although the user connected it. When the marker is still
  /// there, it is replaced with [_unknownOwner] (not an account id, so the next
  /// reconcile forgets the cache instead of trusting it). Best effort.
  Future<void> _endDisconnect(CalendarSource source) async {
    if (source == CalendarSource.apple) return;
    try {
      final cache = ref.read(calendarCacheProvider);
      if (await cache.ownerAccountId(source) == _disconnectedMarker) {
        await cache.setOwnerAccountId(source, _unknownOwner);
      }
    } on Object {
      // Nothing more can be done when the storage fails.
    }
  }

  /// Makes sure the cached events of [source] belong to [account].
  ///
  /// The cache records the account id it belongs to. A restore or sign-in with
  /// another id forgets the cache ([_forget]) and records the new id. The same
  /// id keeps it: coming back after an offline start (the status had no
  /// account), a sign-out of the app's state, or a session restore all find the
  /// recorded id equal. An unrecorded owner with events in the cache (the
  /// marker could not be written earlier) is treated as another account:
  /// showing a stranger's events is worse than fetching again.
  ///
  /// A storage error is ignored: nothing can be compared, and the next restore
  /// or connect tries again. When clearing fails the old id stays recorded for
  /// the same reason.
  Future<void> _reconcileAccount(
    CalendarSource source,
    ProviderAccount account,
  ) async {
    try {
      final cache = ref.read(calendarCacheProvider);
      var owner = await cache.ownerAccountId(source);
      // Signing in again ends a disconnect: the marker is not an account.
      if (owner == _disconnectedMarker) owner = null;
      if (owner == account.accountId) return;
      if (owner != null || await cache.lastSuccess(source) != null) {
        if (!await _forget(source)) return;
      }
      await cache.setOwnerAccountId(source, account.accountId);
    } on Object {
      // See above.
    }
  }

  /// Runs a provider call. Providers return failures, but anything that does
  /// throw is mapped here so it never reaches the UI.
  Future<Result<T, AppFailure>> _call<T>(
    Future<Result<T, AppFailure>> Function() call,
  ) async {
    try {
      return await call();
    } on Object catch (e) {
      return Err(mapProviderError(e));
    }
  }

  /// A status for [source], keeping the account of [keep] when given.
  static AccountStatus _status(
    CalendarSource source,
    CalendarConnection connection,
    AppFailure failure, [
    AccountStatus? keep,
  ]) => AccountStatus(
    source: source,
    connection: connection,
    account: keep?.account,
    lastFailure: failure,
  );

  void _set(CalendarSource source, AccountStatus status) {
    if (_disposed) return;
    state = {...state, source: status};
  }
}

/// Convenience reads of the accounts state.
extension CalendarAccountsState on Map<CalendarSource, AccountStatus> {
  /// The sources with an account signed in.
  Set<CalendarSource> get connectedSources => {
    for (final entry in entries)
      if (entry.value.connection == CalendarConnection.connected) entry.key,
  };
}
