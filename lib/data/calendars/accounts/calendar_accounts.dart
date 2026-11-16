import 'dart:async';

import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/calendars/accounts/models/account_status.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';
import 'package:navigatemyday/data/result.dart';

export 'package:navigatemyday/data/calendars/accounts/models/account_status.dart';

// Hand-written (not `@Riverpod`) on purpose: it reads the cache provider,
// whose database provider imports `drift_flutter` and crashes
// riverpod_generator's analyzer (see build.yaml). Same as the Places and
// Settings providers. It is used exactly like a generated one.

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
  final Map<CalendarSource, Future<Result<ProviderAccount, AppFailure>>>
  _connecting = {};
  Future<void>? _restoring;
  // Sources whose first restore has not completed; they read `connecting`.
  final Set<CalendarSource> _unrestored = {};
  bool _disposed = false;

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
  /// call fills the account in. Overlapping calls share one run.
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
        _ => false,
      };

  Future<void> _restore(CalendarSource source) async {
    final provider = _providers[source]!;
    final before = state[source]!;
    final first = _unrestored.remove(source);
    // An interactive sign-in already running owns the state.
    if (first && _connecting.containsKey(source)) return;
    final result = await _call(provider.restore);
    switch (result) {
      case Ok(:final value):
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
        await _applyRestoreFailure(source, before, error);
    }
  }

  Future<void> _applyRestoreFailure(
    CalendarSource source,
    AccountStatus before,
    AppFailure failure,
  ) async {
    switch (failure) {
      case CancelledFailure():
        if (before.connection == CalendarConnection.connecting &&
            !_connecting.containsKey(source)) {
          _set(
            source,
            AccountStatus(
              source: source,
              connection: CalendarConnection.signedOut,
            ),
          );
        }
      case NotConfiguredFailure():
        _set(
          source,
          _status(source, CalendarConnection.notConfigured, failure),
        );
      case SignedOutFailure():
        _set(source, _status(source, CalendarConnection.signedOut, failure));
      case NeedsReauthFailure() || UnauthorizedFailure():
        _set(
          source,
          _status(source, CalendarConnection.needsReauth, failure, before),
        );
      case ForbiddenFailure():
        _set(
          source,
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
          _set(
            source,
            _status(source, CalendarConnection.connected, failure, before),
          );
        } else {
          _set(source, _status(source, CalendarConnection.signedOut, failure));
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
  /// one before, the cached events of the source are cleared. A dismissed
  /// prompt (`Err(cancelled)`) restores the previous state. `Err(forbidden)`
  /// from Apple means `denied`; other failures keep the previous state and
  /// are recorded in [AccountStatus.lastFailure]. Overlapping calls for one
  /// source share one sign-in.
  Future<Result<ProviderAccount, AppFailure>> connect(CalendarSource source) {
    final running = _connecting[source];
    if (running != null) return running;
    // A block body: returning the removed future would make it wait for
    // itself.
    final future = _connect(source).whenComplete(() {
      _connecting.remove(source);
    });
    _connecting[source] = future;
    return future;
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
    final result = await _call(provider.signIn);
    switch (result) {
      case Ok(:final value):
        // Another account: the old account's events must not linger.
        if (before.account?.accountId != value.accountId) {
          await _clearCache(source);
        }
        _set(
          source,
          AccountStatus(
            source: source,
            connection: CalendarConnection.connected,
            account: value,
          ),
        );
      case Err(:final error):
        _set(source, _afterConnectFailure(source, before, error));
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

  /// Signs out of [source], revokes what the provider can revoke, and removes
  /// its cached events and sync state. The source becomes `signedOut`.
  ///
  /// If the provider cannot sign out, nothing changes and its failure is
  /// returned. If only the cache cannot be cleared, the source is signed out
  /// and `Err(storage)` is returned.
  ///
  /// Apple Calendar cannot be revoked from the app: the user turns access off
  /// in iOS Settings, and the next [restoreAll] connects it again while access
  /// is granted.
  Future<Result<void, AppFailure>> disconnect(CalendarSource source) async {
    final provider = _providers[source];
    if (provider == null) {
      return const Err(
        AppFailure.notConfigured(debugMessage: 'provider unavailable'),
      );
    }
    final result = await _call(provider.signOut);
    if (result.isErr) return result;
    final cleared = await _clearCache(source);
    _set(
      source,
      AccountStatus(source: source, connection: CalendarConnection.signedOut),
    );
    return cleared
        ? const Ok<void, AppFailure>(null)
        : const Err<void, AppFailure>(AppFailure.storage());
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

  Future<bool> _clearCache(CalendarSource source) async {
    try {
      await ref.read(calendarCacheProvider).clearSource(source);
      return true;
    } on Object {
      return false;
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
