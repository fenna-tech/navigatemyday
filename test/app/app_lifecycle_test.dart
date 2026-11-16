// App resume: the calendar sessions are restored again, then the events of
// the active source are refreshed (lib/main.dart `_refreshCalendars`).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/main.dart';

import '../fixtures/settings_fixtures.dart';
import '../support/calendar_test_overrides.dart';

/// Records `restoreAll` in a log shared with the repository.
class _LoggingAccounts extends FakeCalendarAccounts {
  _LoggingAccounts(this.log);

  final List<String> log;

  @override
  Future<void> restoreAll() async {
    log.add('restore');
    await super.restoreAll();
  }
}

/// Records `refresh` in the shared log.
class _LoggingRepository extends SyncFakeCalendarSyncRepository {
  _LoggingRepository(this.log);

  final List<String> log;

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) {
    log.add('refresh');
    return super.refresh(source, calendarIds, nowUtc: nowUtc);
  }
}

late List<String> _log;
late _LoggingAccounts _accounts;

Future<void> _pumpApp(WidgetTester tester, {bool hasOnboarded = true}) async {
  _log = [];
  _accounts = _LoggingAccounts(_log);
  final fx = fxCalendar(repository: _LoggingRepository(_log));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...fxSettingsOverrides(
          settings: fxDemoSettings(hasOnboarded: hasOnboarded),
        ),
        secureStoreProvider.overrideWithValue(FakeSecureStore()),
        ...fx.overrides,
        calendarAccountsProvider.overrideWith(() => _accounts),
      ],
      child: const NavigateMyDayApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _resume(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('resume restores the accounts, then refreshes the events', (
    tester,
  ) async {
    await _pumpApp(tester);
    _log.clear();

    await _resume(tester);

    expect(_log, ['restore', 'refresh']);
    expect(_accounts.restoreCalls, greaterThanOrEqualTo(1));
  });

  testWidgets('resume while onboarding is shown restores but does not '
      'refresh the events', (tester) async {
    await _pumpApp(tester, hasOnboarded: false);
    _log.clear();

    await _resume(tester);

    expect(_log, isNot(contains('refresh')));
    expect(_log.where((e) => e == 'restore').length, lessThanOrEqualTo(1));
  });

  testWidgets('resume keeps a connected account connected, with no Connect '
      'prompt', (tester) async {
    await _pumpApp(tester);
    final states = <CalendarConnection?>[];
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NavigateMyDayApp)),
    );
    final subscription = container.listen(calendarAccountsProvider, (_, next) {
      states.add(next[CalendarSource.google]?.connection);
    });
    addTearDown(subscription.close);
    expect(
      container
          .read(calendarAccountsProvider)[CalendarSource.google]
          ?.connection,
      CalendarConnection.connected,
    );

    await _resume(tester);

    expect(states, everyElement(CalendarConnection.connected));
    expect(
      container
          .read(calendarAccountsProvider)[CalendarSource.google]
          ?.connection,
      CalendarConnection.connected,
    );
    expect(find.text('Connect'), findsNothing);
  });
}
