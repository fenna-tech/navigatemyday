// After runBackgroundRefresh returns (its overall timeout included) the work
// still in flight must not read a provider or touch the scheduler, because the
// caller disposes the container right away.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/background/background_refresh_runner.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/data/reminders/reminder_sync.dart';
import 'package:navigatemyday/data/reminders/reminder_sync_provider.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';

import '../../fixtures/reminder_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

class _SlowSettingsRepository extends FakeSettingsRepository {
  _SlowSettingsRepository({super.stored});

  final Completer<void> release = Completer<void>();

  @override
  Future<Result<AppSettings, AppFailure>> load() async {
    await release.future;
    return super.load();
  }
}

class _SlowAccounts extends FakeCalendarAccounts {
  final Completer<void> release = Completer<void>();

  @override
  Future<void> restoreAll() async {
    await super.restoreAll();
    await release.future;
  }
}

class _SlowSyncRepository extends FakeCalendarSyncRepository {
  final Completer<void> release = Completer<void>();

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) async {
    await release.future;
    return super.refresh(source, calendarIds, nowUtc: nowUtc);
  }
}

class _SlowCache extends FakeCalendarCache {
  _SlowCache({super.clock});

  final Completer<void> release = Completer<void>();

  @override
  Future<List<CalendarEvent>> eventsFor(
    CalendarSource source,
    Set<String> calendarIds,
  ) async {
    await release.future;
    return super.eventsFor(source, calendarIds);
  }
}

void main() {
  late DateTime now;
  late RecordingNotificationScheduler scheduler;
  late RecordingEtaEstimator eta;

  // Provider build counters: a provider read after the run ended shows up
  // as a build that never happened before.
  var cacheBuilds = 0;
  var syncRepoBuilds = 0;
  var reminderSyncBuilds = 0;

  const timeout = Duration(milliseconds: 40);
  const google = CalendarSource.google;

  setUp(() {
    now = reminderNow();
    scheduler = RecordingNotificationScheduler();
    eta = RecordingEtaEstimator(fallback: 20);
    cacheBuilds = 0;
    syncRepoBuilds = 0;
    reminderSyncBuilds = 0;
  });

  AppSettings settings() => reminderSettings().copyWith(
    activeSource: google,
    choicesBySource: {
      google: const CalendarChoice(primaryId: 'google_primary'),
    },
  );

  ProviderContainer containerFor({
    required FakeSettingsRepository settingsRepo,
    FakeCalendarCache? cache,
    FakeCalendarSyncRepository? repo,
    FakeCalendarAccounts? accounts,
  }) {
    final theCache = cache ?? FakeCalendarCache(clock: FixedClock(now));
    final theRepo = repo ?? FakeCalendarSyncRepository();
    final container = ProviderContainer(
      overrides: dedupeOverrides([
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        etaEstimatorProvider.overrideWithValue(eta),
        clockProvider.overrideWithValue(FixedClock(now)),
        calendarCacheProvider.overrideWith((ref) {
          cacheBuilds++;
          return theCache;
        }),
        calendarSyncRepositoryProvider.overrideWith((ref) {
          syncRepoBuilds++;
          return theRepo;
        }),
        calendarAccountsProvider.overrideWith(
          () => accounts ?? FakeCalendarAccounts(),
        ),
        reminderSyncProvider.overrideWith((ref) {
          reminderSyncBuilds++;
          return ReminderSync(
            scheduler: scheduler,
            eta: eta,
            clock: FixedClock(now),
          );
        }),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Lets everything that was released run to its end.
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  test('a slow settings read that finishes after the timeout reads no '
      'provider and calls no scheduler', () async {
    final repo = _SlowSettingsRepository(stored: settings());
    final c = containerFor(settingsRepo: repo);

    expect(await runBackgroundRefresh(c, timeout: timeout), isTrue);
    repo.release.complete();
    await settle();

    expect(reminderSyncBuilds, 0);
    expect(cacheBuilds, 0);
    expect(syncRepoBuilds, 0);
    expect(scheduler.ops, isEmpty);
  });

  test('a slow session restore that finishes after the timeout reads no '
      'later provider and calls no scheduler', () async {
    final accounts = _SlowAccounts();
    final c = containerFor(
      settingsRepo: FakeSettingsRepository(stored: settings()),
      accounts: accounts,
    );

    expect(await runBackgroundRefresh(c, timeout: timeout), isTrue);
    expect(syncRepoBuilds, 0);
    accounts.release.complete();
    await settle();

    expect(syncRepoBuilds, 0);
    expect(cacheBuilds, 0);
    expect(scheduler.ops, isEmpty);
  });

  test('a slow live sync that finishes after the timeout does not go on to '
      'the cache or the scheduler', () async {
    final repo = _SlowSyncRepository();
    final c = containerFor(
      settingsRepo: FakeSettingsRepository(stored: settings()),
      repo: repo,
    );

    expect(await runBackgroundRefresh(c, timeout: timeout), isTrue);
    expect(cacheBuilds, 0);
    repo.release.complete();
    await settle();

    expect(cacheBuilds, 0);
    expect(scheduler.ops, isEmpty);
  });

  test('a slow cache read that finishes after the timeout makes no scheduler '
      'calls', () async {
    final cache = _SlowCache(clock: FixedClock(now));
    await cache.applyPage(
      google,
      'google_primary',
      ProviderEventsPage(
        upserts: [
          reminderEvent('a', startsAtUtc: now.add(const Duration(hours: 5))),
        ],
        fullResync: true,
      ),
      window: (startUtc: DateTime.utc(2020), endUtc: DateTime.utc(2100)),
    );
    final c = containerFor(
      settingsRepo: FakeSettingsRepository(stored: settings()),
      cache: cache,
    );

    expect(await runBackgroundRefresh(c, timeout: timeout), isTrue);
    cache.release.complete();
    await settle();

    expect(scheduler.ops, isEmpty);
    expect(eta.calls, isEmpty);
  });

  test('a slow ETA lookup that finishes after the timeout schedules and '
      'cancels nothing', () async {
    final cache = FakeCalendarCache(clock: FixedClock(now));
    await cache.applyPage(
      google,
      'google_primary',
      ProviderEventsPage(
        upserts: [
          reminderEvent('a', startsAtUtc: now.add(const Duration(hours: 5))),
        ],
        fullResync: true,
      ),
      window: (startUtc: DateTime.utc(2020), endUtc: DateTime.utc(2100)),
    );
    eta.gate = Completer<void>();
    final c = containerFor(
      settingsRepo: FakeSettingsRepository(stored: settings()),
      cache: cache,
    );

    expect(await runBackgroundRefresh(c, timeout: timeout), isTrue);
    expect(eta.calls, hasLength(1)); // the lookup was under way
    scheduler.ops.clear();
    eta.gate!.complete();
    await settle();

    expect(scheduler.writes, isEmpty);
    expect(scheduler.ops, isEmpty);
    expect(scheduler.scheduled, isEmpty);
  });

  test(
    'the toggle-off cancelAll is not run after the timeout either',
    () async {
      final repo = _SlowSettingsRepository(
        stored: settings().copyWith(leaveByReminders: false),
      );
      final c = containerFor(settingsRepo: repo);

      expect(await runBackgroundRefresh(c, timeout: timeout), isTrue);
      repo.release.complete();
      await settle();

      expect(scheduler.ops, isEmpty);
    },
  );

  test('a run that finishes in time still schedules (control)', () async {
    final cache = FakeCalendarCache(clock: FixedClock(now));
    await cache.applyPage(
      google,
      'google_primary',
      ProviderEventsPage(
        upserts: [
          reminderEvent('a', startsAtUtc: now.add(const Duration(hours: 5))),
        ],
        fullResync: true,
      ),
      window: (startUtc: DateTime.utc(2020), endUtc: DateTime.utc(2100)),
    );
    final c = containerFor(
      settingsRepo: FakeSettingsRepository(stored: settings()),
      cache: cache,
    );

    expect(await runBackgroundRefresh(c), isTrue);

    expect(scheduler.scheduled, hasLength(1));
  });
}
