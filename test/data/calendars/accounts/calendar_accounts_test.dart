import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

import '../calendar_test_support.dart';

const _google = CalendarSource.google;
const _ms = CalendarSource.microsoft;
const _apple = CalendarSource.apple;

final _window = (
  startUtc: DateTime.utc(2026, 11, 15, 8),
  endUtc: DateTime.utc(2026, 12, 16, 8),
);

class _Setup {
  _Setup({
    FakeCalendarProvider? google,
    FakeCalendarProvider? microsoft,
    FakeCalendarProvider? apple,
  }) : google = google ?? FakeCalendarProvider(source: _google),
       microsoft = microsoft ?? FakeCalendarProvider(source: _ms),
       apple = apple,
       cache = FakeCalendarCache() {
    container = ProviderContainer(
      overrides: [
        calendarProvidersProvider.overrideWithValue({
          _google: this.google,
          _ms: this.microsoft,
          _apple: ?apple,
        }),
        calendarCacheProvider.overrideWithValue(cache),
      ],
    );
  }

  final FakeCalendarProvider google;
  final FakeCalendarProvider microsoft;
  final FakeCalendarProvider? apple;
  final FakeCalendarCache cache;
  late final ProviderContainer container;

  CalendarAccounts get accounts =>
      container.read(calendarAccountsProvider.notifier);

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

    test('a failing sign-out changes nothing', () async {
      setup = _Setup();
      await setup.accounts.connect(_google);
      await setup.seedCache(_google);
      setup.google.signOutResult = const Err(AppFailure.unknown());

      final result = await setup.accounts.disconnect(_google);

      expect(result.errorOrNull, isA<UnknownFailure>());
      expect(setup.status(_google).connection, CalendarConnection.connected);
      expect(await setup.cache.eventsFor(_google, {'cal-1'}), hasLength(1));
    });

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
}
