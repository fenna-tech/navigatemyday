import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/microsoft/microsoft_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/microsoft/msal_client.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_provider.dart';
import 'package:navigatemyday/data/fakes/fake_msal_client.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

import '../../http/scripted_adapter.dart';
import '../calendar_test_support.dart';
import '../../../support/override_utils.dart';

const _google = CalendarSource.google;
const _ms = CalendarSource.microsoft;
const _apple = CalendarSource.apple;

final _window = (
  startUtc: DateTime.utc(2026, 11, 15, 8),
  endUtc: DateTime.utc(2026, 12, 16, 8),
);

/// A fake whose sign-out can hang, throw, or fail after the plugin dropped
/// its session (the case where the remote call fails but the local session
/// is gone anyway).
class _SignOutProvider extends FakeCalendarProvider {
  _SignOutProvider({required super.source});

  Future<void>? signOutGate;
  Object? signOutThrows;
  bool dropsSessionOnFailure = false;

  @override
  Future<Result<void, AppFailure>> signOut() async {
    await signOutGate;
    final thrown = signOutThrows;
    if (thrown != null) {
      signOutCalls++;
      if (dropsSessionOnFailure) account = null;
      throw thrown;
    }
    final result = await super.signOut();
    if (result.isErr && dropsSessionOnFailure) account = null;
    return result;
  }
}

/// A cache whose owner reads can be held and whose owner writes can fail, to
/// replay the storage races of connect, disconnect and restore.
class _TestCache extends FakeCalendarCache {
  /// Held until completed; used by the next `ownerAccountId` of that source.
  final Map<CalendarSource, Future<void>> ownerGates = {};

  /// The next n `setOwnerAccountId` calls throw.
  int failOwnerWrites = 0;

  @override
  Future<String?> ownerAccountId(CalendarSource source) async {
    final gate = ownerGates.remove(source);
    if (gate != null) await gate;
    return super.ownerAccountId(source);
  }

  @override
  Future<void> setOwnerAccountId(CalendarSource source, String accountId) {
    if (failOwnerWrites > 0) {
      failOwnerWrites--;
      throw StateError('owner write failed');
    }
    return super.setOwnerAccountId(source, accountId);
  }
}

class _Setup {
  _Setup({
    FakeCalendarCache? cache,
    FakeCalendarProvider? google,
    FakeCalendarProvider? microsoft,
    FakeCalendarProvider? apple,
    Duration? restoreTimeout,
    Duration? disconnectTimeout,
    CalendarProvider? microsoftProvider,
  }) : google = google ?? FakeCalendarProvider(source: _google),
       microsoft = microsoft ?? FakeCalendarProvider(source: _ms),
       apple = apple,
       cache = cache ?? FakeCalendarCache() {
    container = ProviderContainer(
      overrides: dedupeOverrides([
        calendarProvidersProvider.overrideWithValue({
          _google: this.google,
          _ms: microsoftProvider ?? this.microsoft,
          _apple: ?apple,
        }),
        calendarCacheProvider.overrideWithValue(this.cache),
        if (restoreTimeout != null)
          calendarRestoreTimeoutProvider.overrideWithValue(restoreTimeout),
        if (disconnectTimeout != null)
          calendarDisconnectTimeoutProvider.overrideWithValue(
            disconnectTimeout,
          ),
      ]),
      retry: noProviderRetry,
    );
  }

  final FakeCalendarProvider google;
  final FakeCalendarProvider microsoft;
  final FakeCalendarProvider? apple;
  final FakeCalendarCache cache;
  late final ProviderContainer container;

  CalendarAccounts get accounts =>
      container.read(calendarAccountsProvider.notifier);

  /// The real sync repository over [cache] and the fake providers (what the
  /// accounts call `forgetSource` on).
  CalendarSyncRepository get repo =>
      container.read(calendarSyncRepositoryProvider);

  AccountStatus status(CalendarSource source) =>
      container.read(calendarAccountsProvider)[source]!;

  Future<void> seedCache(CalendarSource source) => cache.applyPage(
    source,
    'cal-1',
    ProviderEventsPage(
      upserts: [timedEvent('${source.name}:e1')],
      nextSyncToken: 't',
      fullResync: true,
    ),
    window: _window,
  );

  void dispose() => container.dispose();
}

void main() {
  late _Setup setup;

  tearDown(() => setup.dispose());

  group('initial state', () {
    test('a configured provider reads connecting until restored', () async {
      setup = _Setup();
      expect(setup.status(_google).connection, CalendarConnection.connecting);
      expect(setup.status(_google).account, isNull);
      await setup.accounts.restoreAll();
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
    });

    test('stays connecting when restoreAll is never called', () async {
      setup = _Setup();
      await Future<void>.delayed(Duration.zero);
      expect(setup.status(_ms).connection, CalendarConnection.connecting);
    });

    test('a provider without client id is notConfigured', () {
      setup = _Setup(
        microsoft: FakeCalendarProvider(source: _ms, configured: false),
      );
      expect(setup.status(_ms).connection, CalendarConnection.notConfigured);
    });

    test('Apple off iOS (no provider) is unavailable', () {
      setup = _Setup();
      expect(setup.status(_apple).connection, CalendarConnection.unavailable);
    });

    test('every source has an entry', () {
      setup = _Setup(apple: FakeCalendarProvider(source: _apple));
      expect(
        setup.container.read(calendarAccountsProvider).keys,
        containsAll(CalendarSource.values),
      );
      expect(setup.status(_apple).connection, CalendarConnection.connecting);
    });
  });

  group('restoreAll', () {
    test('connects the sources that have a stored account', () async {
      setup = _Setup();
      setup.google.account = accountOf(_google);
      await setup.accounts.restoreAll();

      expect(setup.status(_google).connection, CalendarConnection.connected);
      expect(setup.status(_google).account, accountOf(_google));
      expect(setup.status(_ms).connection, CalendarConnection.signedOut);
      expect(setup.container.read(calendarAccountsProvider).connectedSources, {
        _google,
      });
    });

    test('Apple without OS access is denied', () async {
      setup = _Setup(
        apple: FakeCalendarProvider(source: _apple)
          ..restoreResult = const Err(AppFailure.forbidden()),
      );
      await setup.accounts.restoreAll();
      expect(setup.status(_apple).connection, CalendarConnection.denied);
      expect(setup.status(_apple).lastFailure, isA<ForbiddenFailure>());
    });

    test('an expired session is needsReauth', () async {
      setup = _Setup(
        google: FakeCalendarProvider(source: _google)
          ..restoreResult = const Err(AppFailure.needsReauth()),
      );
      await setup.accounts.restoreAll();
      expect(setup.status(_google).connection, CalendarConnection.needsReauth);
      expect(setup.status(_google).lastFailure, isA<NeedsReauthFailure>());
    });

    test('offline with cached events stays connected', () async {
      setup = _Setup(
        google: FakeCalendarProvider(source: _google)
          ..restoreResult = const Err(AppFailure.offline()),
      );
      await setup.seedCache(_google);
      await setup.accounts.restoreAll();

      final status = setup.status(_google);
      expect(status.connection, CalendarConnection.connected);
      expect(status.account, isNull);
      expect(status.lastFailure, isA<OfflineFailure>());
    });

    test('offline without cached events is signed out', () async {
      setup = _Setup(
        google: FakeCalendarProvider(source: _google)
          ..restoreResult = const Err(AppFailure.offline()),
      );
      await setup.accounts.restoreAll();

      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).lastFailure, isA<OfflineFailure>());
    });

    test('a later restoreAll fills in the account once online', () async {
      setup = _Setup();
      setup.google.restoreResult = const Err(AppFailure.timeout());
      await setup.seedCache(_google);
      await setup.accounts.restoreAll();
      expect(setup.status(_google).account, isNull);

      setup.google
        ..restoreResult = null
        ..account = accountOf(_google);
      await setup.accounts.restoreAll();
      expect(setup.status(_google).account, accountOf(_google));
      expect(setup.status(_google).lastFailure, isNull);
    });

    test('connected sources are not restored again', () async {
      setup = _Setup();
      setup.google.account = accountOf(_google);
      await setup.accounts.restoreAll();
      await setup.accounts.restoreAll();
      expect(setup.google.restoreCalls, 1);
    });

    test('overlapping calls share one run', () async {
      setup = _Setup();
      final gate = Future<void>.delayed(const Duration(milliseconds: 10));
      setup.google.restoreGate = gate;
      await Future.wait([
        setup.accounts.restoreAll(),
        setup.accounts.restoreAll(),
      ]);
      expect(setup.google.restoreCalls, 1);
    });

    test('unavailable and notConfigured sources are not asked', () async {
      setup = _Setup(
        microsoft: FakeCalendarProvider(source: _ms, configured: false),
      );
      await setup.accounts.restoreAll();
      expect(setup.microsoft.restoreCalls, 0);
      expect(setup.status(_ms).connection, CalendarConnection.notConfigured);
    });
  });

  group('restore timeout', () {
    test('B7-T1: a hung restore times out to needsReauth with cached events, '
        'then a sign-in connects again', () async {
      setup = _Setup(restoreTimeout: const Duration(milliseconds: 50));
      // Given a Google session that never answers, and synced events.
      setup.google.restoreGate = Completer<void>().future;
      await setup.seedCache(_google);

      // When the startup restore runs.
      final run = setup.accounts.restoreAll();
      expect(setup.status(_google).connection, CalendarConnection.connecting);

      // Then the restore ends (a hang fails here, not in the test runner).
      await run.timeout(const Duration(seconds: 2));

      // And Google needs sign-in (not connected, despite the cached events),
      // while Microsoft is not held up by the hang.
      expect(setup.status(_google).connection, CalendarConnection.needsReauth);
      expect(setup.status(_google).account, isNull);
      expect(
        setup.status(_ms).connection,
        isNot(CalendarConnection.connecting),
      );

      // When the user signs in again.
      setup.google
        ..restoreGate = null
        ..account = accountOf(_google)
        ..signInAccount = accountOf(_google);
      await setup.accounts.connect(_google);

      // Then Google is connected with the signed-in account.
      expect(setup.status(_google).connection, CalendarConnection.connected);
      expect(setup.status(_google).account, accountOf(_google));
    });
  });

  group('connect', () {
    test('success: connecting, then connected with the account', () async {
      setup = _Setup();
      final seen = <CalendarConnection>[];
      setup.container.listen(
        calendarAccountsProvider,
        (_, next) => seen.add(next[_google]!.connection),
      );

      final result = await setup.accounts.connect(_google);

      expect(result.valueOrNull, isNotNull);
      expect(seen, [
        CalendarConnection.connecting,
        CalendarConnection.connected,
      ]);
      expect(setup.status(_google).account, result.valueOrNull);
      expect(setup.status(_google).lastFailure, isNull);
    });

    test('cancelled returns Err and restores the previous state', () async {
      setup = _Setup();
      setup.google.account = accountOf(_google);
      await setup.accounts.restoreAll();
      final before = setup.status(_google);
      setup.google.signInResult = const Err(AppFailure.cancelled());

      final result = await setup.accounts.connect(_google);

      expect(result.errorOrNull, isA<CancelledFailure>());
      expect(setup.status(_google), before);
    });

    test('cancelled from signed out stays signed out', () async {
      setup = _Setup();
      await setup.accounts.restoreAll();
      setup.google.signInResult = const Err(AppFailure.cancelled());
      await setup.accounts.connect(_google);
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).lastFailure, isNull);
    });

    test('Apple forbidden is denied', () async {
      setup = _Setup(
        apple: FakeCalendarProvider(source: _apple)
          ..signInResult = const Err(AppFailure.forbidden()),
      );
      final result = await setup.accounts.connect(_apple);
      expect(result.errorOrNull, isA<ForbiddenFailure>());
      expect(setup.status(_apple).connection, CalendarConnection.denied);
    });

    test('another failure keeps the previous state and records it', () async {
      setup = _Setup();
      await setup.accounts.restoreAll();
      setup.google.signInResult = const Err(AppFailure.offline());
      final result = await setup.accounts.connect(_google);
      expect(result.errorOrNull, isA<OfflineFailure>());
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).lastFailure, isA<OfflineFailure>());
    });

    test('a failure while expired stays needsReauth', () async {
      setup = _Setup();
      setup.google.account = accountOf(_google);
      await setup.accounts.restoreAll();
      setup.accounts.markNeedsReauth(_google, const AppFailure.needsReauth());
      setup.google.signInResult = const Err(AppFailure.offline());

      await setup.accounts.connect(_google);

      expect(setup.status(_google).connection, CalendarConnection.needsReauth);
      expect(setup.status(_google).account, accountOf(_google));
    });

    test('needsReauth then a good sign-in is connected again', () async {
      setup = _Setup();
      setup.google.account = accountOf(_google);
      await setup.accounts.restoreAll();
      setup.accounts.markNeedsReauth(_google, const AppFailure.needsReauth());

      await setup.accounts.connect(_google);

      expect(setup.status(_google).connection, CalendarConnection.connected);
      expect(setup.status(_google).lastFailure, isNull);
    });

    test('a provider without client id is notConfigured', () async {
      setup = _Setup(
        microsoft: FakeCalendarProvider(source: _ms, configured: false),
      );
      final result = await setup.accounts.connect(_ms);
      expect(result.errorOrNull, isA<NotConfiguredFailure>());
      expect(setup.microsoft.signInCalls, 0);
      expect(setup.status(_ms).connection, CalendarConnection.notConfigured);
    });

    test('an unavailable source cannot connect', () async {
      setup = _Setup();
      final result = await setup.accounts.connect(_apple);
      expect(result.errorOrNull, isA<NotConfiguredFailure>());
      expect(setup.status(_apple).connection, CalendarConnection.unavailable);
    });

    test(
      'a different account clears the cached events of the source',
      () async {
        setup = _Setup();
        setup.google.account = accountOf(_google, id: 'old');
        await setup.accounts.restoreAll();
        await setup.seedCache(_google);
        await setup.seedCache(_ms);
        setup.google.signInAccount = accountOf(_google, id: 'new');

        await setup.accounts.connect(_google);

        expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
        expect(await setup.cache.eventsFor(_ms, {'cal-1'}), hasLength(1));
      },
    );

    test('the same account keeps the cached events', () async {
      setup = _Setup();
      setup.google.account = accountOf(_google);
      await setup.accounts.restoreAll();
      await setup.seedCache(_google);
      setup.google.signInAccount = accountOf(_google);

      await setup.accounts.connect(_google);

      expect(await setup.cache.eventsFor(_google, {'cal-1'}), hasLength(1));
    });

    test('overlapping connects share one sign-in', () async {
      setup = _Setup();
      setup.google.signInGate = Future<void>.delayed(
        const Duration(milliseconds: 10),
      );
      final results = await Future.wait([
        setup.accounts.connect(_google),
        setup.accounts.connect(_google),
      ]);
      expect(setup.google.signInCalls, 1);
      expect(results[0], results[1]);
    });
  });

  group('disconnect', () {
    test('signs out, clears the cache and the account', () async {
      setup = _Setup();
      await setup.accounts.connect(_google);
      await setup.seedCache(_google);
      await setup.seedCache(_ms);

      final result = await setup.accounts.disconnect(_google);

      expect(result.isOk, isTrue);
      expect(setup.google.signOutCalls, 1);
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).account, isNull);
      expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
      expect(await setup.cache.syncState(_google, 'cal-1'), isNull);
      // Other providers are not touched.
      expect(await setup.cache.eventsFor(_ms, {'cal-1'}), hasLength(1));
    });

    test(
      'a failing sign-out still forgets the source and returns Ok',
      () async {
        setup = _Setup();
        await setup.accounts.connect(_google);
        await setup.seedCache(_google);
        setup.google.signOutResult = const Err(AppFailure.unknown());

        final result = await setup.accounts.disconnect(_google);

        expect(result.isOk, isTrue);
        expect(setup.google.signOutCalls, 1);
        expect(setup.status(_google).connection, CalendarConnection.signedOut);
        expect(setup.status(_google).account, isNull);
        expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
        expect(await setup.cache.syncState(_google, 'cal-1'), isNull);
      },
    );

    test('a sign-out that throws still forgets the source', () async {
      final google = _SignOutProvider(source: _google)
        ..signOutThrows = StateError('plugin crashed');
      setup = _Setup(google: google);
      await setup.accounts.connect(_google);
      await setup.seedCache(_google);

      final result = await setup.accounts.disconnect(_google);

      expect(result.isOk, isTrue);
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
    });

    test('a sign-out that never answers is given up on at the deadline from '
        'calendarDisconnectTimeoutProvider', () async {
      final google = _SignOutProvider(source: _google)
        ..signOutGate = Completer<void>().future;
      setup = _Setup(
        google: google,
        disconnectTimeout: const Duration(milliseconds: 20),
      );
      await setup.accounts.connect(_google);
      await setup.seedCache(_google);

      final result = await setup.accounts.disconnect(_google);

      expect(result.isOk, isTrue);
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).account, isNull);
      expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
    });

    test('the disconnect deadline defaults to 15 seconds', () {
      setup = _Setup();
      expect(
        setup.container.read(calendarDisconnectTimeoutProvider),
        const Duration(seconds: 15),
      );
    });

    test('restoreAll after a disconnect does not revive the source', () async {
      setup = _Setup();
      await setup.accounts.connect(_google);
      await setup.accounts.disconnect(_google);

      await setup.accounts.restoreAll();

      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).account, isNull);
    });

    // Fixture note: `dropsSessionOnFailure` drops the plugin session, so this
    // test does not exercise the disconnect marker. The marker is covered by
    // the 'disconnect marker and races' group, where the plugin keeps it.
    test('restoreAll after a disconnect whose remote sign-out failed does not '
        'revive the source', () async {
      final google = _SignOutProvider(source: _google)
        ..dropsSessionOnFailure = true
        ..signOutResult = const Err(AppFailure.offline());
      setup = _Setup(google: google);
      await setup.accounts.connect(_google);

      final result = await setup.accounts.disconnect(_google);
      await setup.accounts.restoreAll();

      expect(result.isOk, isTrue);
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).account, isNull);
    });

    test(
      'Microsoft: restoreAll after a disconnect does not revive it',
      () async {
        final msal = FakeMsalClient();
        final microsoft = MicrosoftCalendarProvider(
          msal: msal,
          clientId: 'client-id',
          httpClientAdapter: ScriptedAdapter((r, i) => const Reply(500)),
        );
        setup = _Setup(microsoftProvider: microsoft);
        await setup.accounts.connect(_ms);
        expect(setup.status(_ms).connection, CalendarConnection.connected);

        final result = await setup.accounts.disconnect(_ms);
        await setup.accounts.restoreAll();

        expect(result.isOk, isTrue);
        expect(msal.signOutCalls, 1);
        expect(setup.status(_ms).connection, CalendarConnection.signedOut);
        expect(setup.status(_ms).account, isNull);
      },
    );

    test('Microsoft: a failing MSAL sign-out still clears the session and '
        'disconnect returns Ok', () async {
      final msal = FakeMsalClient();
      final microsoft = MicrosoftCalendarProvider(
        msal: msal,
        clientId: 'client-id',
        httpClientAdapter: ScriptedAdapter(
          (r, i) => Reply(200, jsonEncode({'value': <Object>[]})),
        ),
      );
      setup = _Setup(microsoftProvider: microsoft);
      await setup.accounts.connect(_ms);
      // With the account label known, listing the calendars costs the token
      // call of the Graph request only.
      var mark = msal.silentScopes.length;
      await microsoft.calendars();
      final withLabel = msal.silentScopes.length - mark;

      msal.signOutError = const MsalError(MsalErrorKind.other);
      final result = await setup.accounts.disconnect(_ms);
      expect(result.isOk, isTrue);
      expect(setup.status(_ms).connection, CalendarConnection.signedOut);
      // MSAL kept its account, but the disconnect marker keeps restoreAll from
      // asking it (no silent token call).
      expect(msal.signedIn, isTrue);
      mark = msal.silentScopes.length;
      await setup.accounts.restoreAll();
      expect(setup.status(_ms).connection, CalendarConnection.signedOut);
      expect(msal.silentScopes.length, mark);

      // The label is gone: it has to be read from MSAL again.
      mark = msal.silentScopes.length;
      await microsoft.calendars();
      expect(msal.silentScopes.length - mark, withLabel + 1);
    });

    test(
      'Microsoft provider: signOut clears the session on every path',
      () async {
        final msal = FakeMsalClient();
        final microsoft = MicrosoftCalendarProvider(
          msal: msal,
          clientId: 'client-id',
          httpClientAdapter: ScriptedAdapter(
            (r, i) => Reply(200, jsonEncode({'value': <Object>[]})),
          ),
        );
        Future<int> labelCost() async {
          final mark = msal.silentScopes.length;
          await microsoft.calendars();
          return msal.silentScopes.length - mark;
        }

        await microsoft.restore();
        final withLabel = await labelCost();
        for (final error in <MsalError?>[
          null,
          const MsalError(MsalErrorKind.noAccount),
          const MsalError(MsalErrorKind.other),
          const MsalError(MsalErrorKind.offline),
        ]) {
          msal.signedIn = true;
          await microsoft.restore();
          expect(await labelCost(), withLabel, reason: 'label known: $error');
          msal.signOutError = error;
          await microsoft.signOut();
          msal.signedIn = true;
          expect(await labelCost(), withLabel + 1, reason: 'cleared: $error');
        }
      },
    );

    test('a cache that cannot be cleared is a storage failure', () async {
      setup = _Setup();
      await setup.accounts.connect(_google);
      setup.cache.failure = const AppFailure.storage();

      final result = await setup.accounts.disconnect(_google);

      expect(result.errorOrNull, isA<StorageFailure>());
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
    });

    test('an unavailable source fails with notConfigured', () async {
      setup = _Setup();
      final result = await setup.accounts.disconnect(_apple);
      expect(result.errorOrNull, isA<NotConfiguredFailure>());
    });
  });

  group('disconnect while a sign-in is pending', () {
    test('connect completes with Err(cancelled) while the SDK call is pending, '
        'and the late result is ignored and signed out', () async {
      setup = _Setup();
      await setup.accounts.restoreAll();
      final signIn = Completer<void>();
      setup.google.signInGate = signIn.future;
      final connecting = setup.accounts.connect(_google);
      await pumpEventQueue();
      expect(setup.status(_google).connection, CalendarConnection.connecting);

      final result = await setup.accounts.disconnect(_google);

      expect(result.isOk, isTrue);
      expect(setup.google.signOutCalls, 1);
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      // The page's await returns although the SDK has not answered.
      final connectResult = await connecting.timeout(
        const Duration(seconds: 1),
      );
      expect(connectResult.errorOrNull, isA<CancelledFailure>());

      // The sign-in sheet is closed later with an account.
      signIn.complete();
      await pumpEventQueue();

      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).account, isNull);
      // Signed out again, best effort: the plugin session does not survive.
      expect(setup.google.signOutCalls, 2);
      expect(setup.google.account, isNull);
      // No account was recorded for the late sign-in.
      expect(await setup.cache.ownerAccountId(_google), isNot('fake-google'));

      await setup.accounts.restoreAll();
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
    });

    test('a late sign-in failure is ignored without a sign-out', () async {
      setup = _Setup();
      final signIn = Completer<void>();
      setup.google
        ..signInGate = signIn.future
        ..signInResult = const Err(AppFailure.offline());
      final connecting = setup.accounts.connect(_google);
      await pumpEventQueue();
      await setup.accounts.disconnect(_google);
      expect((await connecting).errorOrNull, isA<CancelledFailure>());

      signIn.complete();
      await pumpEventQueue();

      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).lastFailure, isNull);
      expect(setup.google.signOutCalls, 1);
    });

    test(
      'a connect after the disconnect is not blocked by the old one',
      () async {
        setup = _Setup();
        final first = Completer<void>();
        setup.google.signInGate = first.future;
        final stale = setup.accounts.connect(_google);
        await pumpEventQueue();
        await setup.accounts.disconnect(_google);
        await stale;

        setup.google.signInGate = null;
        final result = await setup.accounts.connect(_google);
        expect(result.isOk, isTrue);
        expect(setup.status(_google).connection, CalendarConnection.connected);

        // The old sheet answers now: the new session stays.
        first.complete();
        await pumpEventQueue();
        expect(setup.status(_google).connection, CalendarConnection.connected);
        expect(setup.google.signOutCalls, 1);
      },
    );
  });

  group('connect and restore overlap', () {
    test('a restore that ends while the sign-in runs does not set state', () async {
      setup = _Setup();
      final signIn = Completer<void>();
      setup.google
        ..signInGate = signIn.future
        ..restoreResult = const Ok(null);
      final connecting = setup.accounts.connect(_google);
      await setup.accounts.restoreAll();

      // The restore found nobody, but the user is signing in: still connecting.
      expect(setup.status(_google).connection, CalendarConnection.connecting);

      signIn.complete();
      await connecting;
      expect(setup.status(_google).connection, CalendarConnection.connected);
    });

    test(
      'a restore failure that ends while the sign-in runs does not set state',
      () async {
        setup = _Setup();
        final signIn = Completer<void>();
        setup.google
          ..signInGate = signIn.future
          ..restoreResult = const Err(AppFailure.needsReauth());
        final connecting = setup.accounts.connect(_google);
        await setup.accounts.restoreAll();
        expect(setup.status(_google).connection, CalendarConnection.connecting);
        expect(setup.status(_google).lastFailure, isNull);

        signIn.complete();
        await connecting;
        expect(setup.status(_google).connection, CalendarConnection.connected);
      },
    );

    test(
      'an offline restore (cache check) that ends during sign-in is ignored',
      () async {
        setup = _Setup();
        await setup.seedCache(_google);
        final signIn = Completer<void>();
        setup.google
          ..signInGate = signIn.future
          ..restoreResult = const Err(AppFailure.offline());
        final connecting = setup.accounts.connect(_google);
        await setup.accounts.restoreAll();
        expect(setup.status(_google).connection, CalendarConnection.connecting);

        signIn.complete();
        await connecting;
        expect(setup.status(_google).connection, CalendarConnection.connected);
        expect(setup.status(_google).account, isNotNull);
      },
    );

    for (final scripted in <(String, Result<ProviderAccount?, AppFailure>)>[
      ('found nobody', const Ok(null)),
      ('expired', const Err(AppFailure.needsReauth())),
      ('offline', const Err(AppFailure.offline())),
    ]) {
      test(
        'a restore that ${scripted.$1} while the sign-in is running is dropped',
        () async {
          setup = _Setup();
          await setup.seedCache(_google);
          final restore = Completer<void>();
          final signIn = Completer<void>();
          setup.google
            ..restoreGate = restore.future
            ..restoreResult = scripted.$2
            ..signInGate = signIn.future;
          final restoring = setup.accounts.restoreAll();
          await pumpEventQueue();
          final connecting = setup.accounts.connect(_google);
          await pumpEventQueue();

          restore.complete();
          await restoring;
          expect(
            setup.status(_google).connection,
            CalendarConnection.connecting,
          );
          expect(setup.status(_google).lastFailure, isNull);

          signIn.complete();
          await connecting;
          expect(
            setup.status(_google).connection,
            CalendarConnection.connected,
          );
          expect(setup.status(_google).account, isNotNull);
        },
      );
    }

    test(
      'a restore that ends after the sign-in finished does not undo it',
      () async {
        setup = _Setup();
        final restore = Completer<void>();
        setup.google
          ..restoreGate = restore.future
          ..restoreResult = const Ok(null);
        final restoring = setup.accounts.restoreAll();
        await pumpEventQueue();

        final result = await setup.accounts.connect(_google);
        expect(result.isOk, isTrue);
        expect(setup.status(_google).connection, CalendarConnection.connected);

        restore.complete();
        await restoring;
        expect(setup.status(_google).connection, CalendarConnection.connected);
        expect(setup.status(_google).account, isNotNull);
      },
    );

    test(
      'a failed restore that ends after the sign-in does not undo it',
      () async {
        setup = _Setup();
        final restore = Completer<void>();
        setup.google
          ..restoreGate = restore.future
          ..restoreResult = const Err(AppFailure.needsReauth());
        final restoring = setup.accounts.restoreAll();
        await pumpEventQueue();

        await setup.accounts.connect(_google);
        restore.complete();
        await restoring;

        expect(setup.status(_google).connection, CalendarConnection.connected);
        expect(setup.status(_google).lastFailure, isNull);
      },
    );

    test('a cancelled sign-in leaves the restore in charge', () async {
      setup = _Setup();
      final restore = Completer<void>();
      setup.google
        ..restoreGate = restore.future
        ..account = accountOf(_google);
      final restoring = setup.accounts.restoreAll();
      await pumpEventQueue();
      setup.google.signInResult = const Err(AppFailure.cancelled());

      final result = await setup.accounts.connect(_google);
      expect(result.errorOrNull, isA<CancelledFailure>());
      // Not stuck loading.
      expect(
        setup.status(_google).connection,
        isNot(CalendarConnection.connecting),
      );

      restore.complete();
      await restoring;
      expect(setup.status(_google).connection, CalendarConnection.connected);
    });

    test(
      'a restore that ends after a disconnect does not bring the account back',
      () async {
        setup = _Setup();
        final restore = Completer<void>();
        setup.google
          ..restoreGate = restore.future
          ..restoreResult = Ok(accountOf(_google));
        final restoring = setup.accounts.restoreAll();
        await pumpEventQueue();

        await setup.accounts.disconnect(_google);
        expect(setup.status(_google).connection, CalendarConnection.signedOut);

        restore.complete();
        await restoring;
        expect(setup.status(_google).connection, CalendarConnection.signedOut);
        expect(setup.status(_google).account, isNull);
      },
    );
  });

  group('in-flight refresh vs disconnect or account switch', () {
    test('a refresh in flight does not refill a disconnected source', () async {
      setup = _Setup();
      await setup.accounts.connect(_google);
      final gate = Completer<void>();
      setup.google.onEvents = (call) async {
        await gate.future;
        return Ok(
          ProviderEventsPage(
            upserts: [timedEvent('google:cal-1:e1')],
            nextSyncToken: 't',
            fullResync: true,
          ),
        );
      };
      final refresh = setup.repo.refresh(_google, {
        'cal-1',
      }, nowUtc: localInstant(11, 15));
      await pumpEventQueue();

      await setup.accounts.disconnect(_google);
      gate.complete();
      final outcome = await refresh;

      expect(outcome.anySucceeded, isFalse);
      expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
      expect(await setup.cache.syncState(_google, 'cal-1'), isNull);
      expect(await setup.cache.lastSuccess(_google), isNull);
    });

    test(
      'a refresh of the old account does not fill the new account',
      () async {
        setup = _Setup();
        setup.google.account = accountOf(_google, id: 'old');
        await setup.accounts.restoreAll();
        final gate = Completer<void>();
        setup.google.onEvents = (call) async {
          await gate.future;
          return Ok(
            ProviderEventsPage(
              upserts: [timedEvent('google:cal-1:old-event')],
              nextSyncToken: 't',
              fullResync: true,
            ),
          );
        };
        final refresh = setup.repo.refresh(_google, {
          'cal-1',
        }, nowUtc: localInstant(11, 15));
        await pumpEventQueue();

        setup.google.signInAccount = accountOf(_google, id: 'new');
        await setup.accounts.connect(_google);
        gate.complete();
        await refresh;

        expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
        expect(await setup.cache.ownerAccountId(_google), 'new');
      },
    );
  });

  group('cache account identity', () {
    test('a restore of another account clears the cache', () async {
      setup = _Setup();
      await setup.seedCache(_google);
      await setup.cache.setOwnerAccountId(_google, 'old');
      setup.google.account = accountOf(_google, id: 'new');

      await setup.accounts.restoreAll();

      expect(setup.status(_google).connection, CalendarConnection.connected);
      expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
      expect(await setup.cache.ownerAccountId(_google), 'new');
    });

    test('a restore of the same account keeps the cache', () async {
      setup = _Setup();
      await setup.seedCache(_google);
      await setup.cache.setOwnerAccountId(_google, 'acct-1');
      setup.google.account = accountOf(_google);

      await setup.accounts.restoreAll();

      expect(await setup.cache.eventsFor(_google, {'cal-1'}), hasLength(1));
    });

    /// The state after an offline launch: a good earlier session left events
    /// and the owner; the restore failed offline, so the source is `connected`
    /// without an account.
    Future<void> offlineStart() async {
      await setup.seedCache(_google);
      await setup.cache.setOwnerAccountId(_google, 'acct-1');
      setup.google.restoreResult = const Err(AppFailure.offline());
      await setup.accounts.restoreAll();
      expect(setup.status(_google).connection, CalendarConnection.connected);
      expect(setup.status(_google).account, isNull);
    }

    test(
      'the same account restored after an offline start keeps the cache',
      () async {
        setup = _Setup();
        await offlineStart();

        setup.google
          ..restoreResult = null
          ..account = accountOf(_google);
        await setup.accounts.restoreAll();

        expect(setup.status(_google).account, accountOf(_google));
        expect(await setup.cache.eventsFor(_google, {'cal-1'}), hasLength(1));
      },
    );

    test(
      'signing in as the same account after an offline start keeps the cache',
      () async {
        setup = _Setup();
        await offlineStart();

        setup.google.signInAccount = accountOf(_google);
        await setup.accounts.connect(_google);

        expect(setup.status(_google).account, accountOf(_google));
        expect(await setup.cache.eventsFor(_google, {'cal-1'}), hasLength(1));
      },
    );

    test(
      'signing in as another account after an offline start clears the cache',
      () async {
        setup = _Setup();
        await offlineStart();

        setup.google.signInAccount = accountOf(_google, id: 'other');
        await setup.accounts.connect(_google);

        expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
        expect(await setup.cache.ownerAccountId(_google), 'other');
      },
    );

    test('the first sign-in records the account', () async {
      setup = _Setup();
      expect(await setup.cache.ownerAccountId(_google), isNull);

      await setup.accounts.connect(_google);

      expect(await setup.cache.ownerAccountId(_google), 'fake-google');
    });

    test('events of an unrecorded owner are not trusted', () async {
      setup = _Setup();
      await setup.seedCache(_google);
      expect(await setup.cache.ownerAccountId(_google), isNull);
      setup.google.account = accountOf(_google);

      await setup.accounts.restoreAll();

      expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
      expect(await setup.cache.ownerAccountId(_google), 'acct-1');
    });

    test(
      'a restore that finds nobody leaves the cache and its owner',
      () async {
        setup = _Setup();
        await setup.seedCache(_google);
        await setup.cache.setOwnerAccountId(_google, 'acct-1');

        await setup.accounts.restoreAll();

        expect(setup.status(_google).connection, CalendarConnection.signedOut);
        expect(await setup.cache.eventsFor(_google, {'cal-1'}), hasLength(1));
        expect(await setup.cache.ownerAccountId(_google), 'acct-1');
      },
    );

    test('disconnect forgets the owner', () async {
      setup = _Setup();
      await setup.accounts.connect(_google);
      final owner = await setup.cache.ownerAccountId(_google);
      expect(owner, isNotNull);

      await setup.accounts.disconnect(_google);

      // Only the disconnect marker is left, no account.
      expect(await setup.cache.ownerAccountId(_google), isNot(owner));
    });

    test(
      'a cache that cannot be read is retried at the next connect',
      () async {
        setup = _Setup();
        await setup.seedCache(_google);
        await setup.cache.setOwnerAccountId(_google, 'old');
        setup.google.account = accountOf(_google, id: 'new');
        setup.cache.failure = const AppFailure.storage();

        // Storage is down: nothing can be compared; the state still follows.
        await setup.accounts.restoreAll();
        expect(setup.status(_google).connection, CalendarConnection.connected);

        setup.cache.failure = null;
        setup.google.signInAccount = accountOf(_google, id: 'new');
        await setup.accounts.connect(_google);

        expect(await setup.cache.eventsFor(_google, {'cal-1'}), isEmpty);
        expect(await setup.cache.ownerAccountId(_google), 'new');
      },
    );
  });

  group('markNeedsReauth', () {
    test('a connected source becomes needsReauth, account kept', () async {
      setup = _Setup();
      await setup.accounts.connect(_google);
      final account = setup.status(_google).account;

      setup.accounts.markNeedsReauth(_google, const AppFailure.needsReauth());

      expect(setup.status(_google).connection, CalendarConnection.needsReauth);
      expect(setup.status(_google).account, account);
      expect(setup.status(_google).lastFailure, isA<NeedsReauthFailure>());
    });

    test('other states are left alone', () async {
      setup = _Setup();
      await setup.accounts.restoreAll();
      setup.accounts.markNeedsReauth(_google, const AppFailure.needsReauth());
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).lastFailure, isNull);
    });
  });

  group('disconnect marker and races (R11 review)', () {
    test('a connect that finishes while restoreAll reads the disconnect marker '
        'is not set to signedOut', () async {
      final cache = _TestCache();
      // The user disconnected Google in an earlier run.
      setup = _Setup(cache: cache);
      await setup.accounts.connect(_google);
      await setup.accounts.disconnect(_google);
      setup.dispose();

      setup = _Setup(cache: cache);
      final gate = Completer<void>();
      cache.ownerGates[_google] = gate.future;
      final restoring = setup.accounts.restoreAll();
      await pumpEventQueue();
      expect(setup.status(_google).connection, CalendarConnection.connecting);

      final result = await setup.accounts.connect(_google);
      expect(result.isOk, isTrue);
      expect(setup.status(_google).connection, CalendarConnection.connected);

      gate.complete();
      await restoring;

      expect(setup.status(_google).connection, CalendarConnection.connected);
      expect(setup.status(_google).account, isNotNull);
    });

    test('a connect after a disconnect ends it even when the account id could '
        'not be recorded: the next launch restores the session', () async {
      final cache = _TestCache();
      setup = _Setup(cache: cache);
      await setup.accounts.connect(_google);
      await setup.accounts.disconnect(_google);

      cache.failOwnerWrites = 1; // the write of the account id fails
      final result = await setup.accounts.connect(_google);
      expect(result.isOk, isTrue);
      setup.dispose();

      // Next launch: the plugin holds the session.
      final google = FakeCalendarProvider(source: _google)
        ..account = accountOf(_google);
      setup = _Setup(cache: cache, google: google);
      await setup.accounts.restoreAll();

      expect(google.restoreCalls, 1);
      expect(setup.status(_google).connection, CalendarConnection.connected);
      expect(setup.status(_google).account, accountOf(_google));
    });

    test('Google: a sign-out that failed and kept the plugin session does not '
        'bring the source back at restoreAll', () async {
      final google = _SignOutProvider(source: _google)
        ..signOutResult = const Err(AppFailure.offline());
      setup = _Setup(google: google);
      await setup.accounts.connect(_google);

      final result = await setup.accounts.disconnect(_google);
      expect(result.isOk, isTrue);
      expect(google.account, isNotNull, reason: 'the plugin kept its session');
      final restores = google.restoreCalls;
      await setup.accounts.restoreAll();

      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(setup.status(_google).account, isNull);
      expect(google.restoreCalls, restores);
    });

    test('Google: a sign-out that timed out and kept the plugin session does '
        'not bring the source back at restoreAll', () async {
      final google = _SignOutProvider(source: _google)
        ..signOutGate = Completer<void>().future;
      setup = _Setup(
        google: google,
        disconnectTimeout: const Duration(milliseconds: 20),
      );
      await setup.accounts.connect(_google);

      final result = await setup.accounts.disconnect(_google);
      expect(result.isOk, isTrue);
      expect(google.account, isNotNull, reason: 'the plugin kept its session');
      final restores = google.restoreCalls;
      await setup.accounts.restoreAll();

      expect(setup.status(_google).connection, CalendarConnection.signedOut);
      expect(google.restoreCalls, restores);
    });

    test('Microsoft: an MSAL sign-out that failed and kept the session does '
        'not bring the source back at restoreAll', () async {
      final msal = FakeMsalClient();
      final microsoft = MicrosoftCalendarProvider(
        msal: msal,
        clientId: 'client-id',
        httpClientAdapter: ScriptedAdapter((r, i) => const Reply(500)),
      );
      setup = _Setup(microsoftProvider: microsoft);
      await setup.accounts.connect(_ms);
      msal.signOutError = const MsalError(MsalErrorKind.other);

      final result = await setup.accounts.disconnect(_ms);
      expect(result.isOk, isTrue);
      expect(msal.signedIn, isTrue, reason: 'MSAL kept its account');
      final silentCalls = msal.silentScopes.length;
      await setup.accounts.restoreAll();

      expect(setup.status(_ms).connection, CalendarConnection.signedOut);
      expect(setup.status(_ms).account, isNull);
      expect(msal.silentScopes.length, silentCalls, reason: 'no restore');
    });

    test('a connect during a disconnect waits for it and is not wiped by its '
        'clearing', () async {
      final gate = Completer<void>();
      final google = _SignOutProvider(source: _google);
      setup = _Setup(google: google);
      await setup.accounts.connect(_google);
      await setup.seedCache(_google);
      final signIns = google.signInCalls;
      google.signOutGate = gate.future;

      final disconnecting = setup.accounts.disconnect(_google);
      await pumpEventQueue();
      final connecting = setup.accounts.connect(_google);
      await pumpEventQueue();
      // Not signed in yet: the sign-out is still running.
      expect(google.signInCalls, signIns);

      gate.complete();
      expect((await disconnecting).isOk, isTrue);
      final result = await connecting;

      expect(result.isOk, isTrue);
      expect(google.signInCalls, signIns + 1);
      expect(setup.status(_google).connection, CalendarConnection.connected);
      expect(setup.status(_google).account, isNotNull);
      // The marker is gone: the next launch restores the new session.
      setup.dispose();
      setup = _Setup(cache: setup.cache, google: google);
      await setup.accounts.restoreAll();
      expect(setup.status(_google).connection, CalendarConnection.connected);
    });

    test('a second disconnect cancels the connect that waits and shares the '
        'running disconnect', () async {
      final gate = Completer<void>();
      final google = _SignOutProvider(source: _google);
      setup = _Setup(google: google);
      await setup.accounts.connect(_google);
      final signIns = google.signInCalls;
      google.signOutGate = gate.future;

      final first = setup.accounts.disconnect(_google);
      await pumpEventQueue();
      final connecting = setup.accounts.connect(_google);
      final second = setup.accounts.disconnect(_google);
      expect((await connecting).errorOrNull, isA<CancelledFailure>());
      gate.complete();
      await Future.wait([first, second]);

      expect(google.signOutCalls, 1); // one shared disconnect
      expect(google.signInCalls, signIns);
      expect(setup.status(_google).connection, CalendarConnection.signedOut);
    });

    test('a restore that starts during a disconnect does not bring back a '
        'session whose sign-out failed', () async {
      final gate = Completer<void>();
      final google = _SignOutProvider(source: _google)
        ..signOutResult = const Err(AppFailure.offline());
      setup = _Setup(google: google);
      await setup.accounts.connect(_google);
      google.signOutGate = gate.future;

      final disconnecting = setup.accounts.disconnect(_google);
      await pumpEventQueue();
      await setup.accounts.restoreAll();
      gate.complete();
      await disconnecting;
      await pumpEventQueue();

      expect(setup.status(_google).connection, CalendarConnection.signedOut);
    });

    test('a sign-out that answers late after a new connect does not leave a '
        'dead session shown as connected', () async {
      final gate = Completer<void>();
      final google = _SignOutProvider(source: _google)
        ..signOutGate = gate.future;
      setup = _Setup(
        google: google,
        disconnectTimeout: const Duration(milliseconds: 20),
      );
      await setup.accounts.connect(_google);
      await setup.accounts.disconnect(_google); // gives up at the deadline

      final result = await setup.accounts.connect(_google);
      expect(result.isOk, isTrue);
      expect(setup.status(_google).connection, CalendarConnection.connected);

      // The old sign-out lands now and ends the new session in the plugin.
      gate.complete();
      await pumpEventQueue();

      expect(google.account, isNull);
      expect(setup.status(_google).connection, CalendarConnection.needsReauth);
    });
  });
}
