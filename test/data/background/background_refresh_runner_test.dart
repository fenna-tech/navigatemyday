// runBackgroundRefresh (M14-4): reschedules leave-by reminders from the
// on-device cache without a UI, never cancelling what it cannot see.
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
import 'package:navigatemyday/data/fakes/fake_notification_scheduler.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/data/notifications/reminder_payload.dart';
import 'package:navigatemyday/data/notifications/scheduled_reminder.dart';
import 'package:navigatemyday/data/reminders/reminder_planner.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';

import '../../fixtures/reminder_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

/// A sync repository whose refresh is scripted.
class _ScriptedSyncRepository extends FakeCalendarSyncRepository {
  /// Thrown by [refresh] when set.
  Object? throwOnRefresh;

  /// When set, [refresh] waits for it (a hanging headless sign-in).
  Completer<void>? hang;

  @override
  Future<SyncOutcome> refresh(
    CalendarSource source,
    Set<String> calendarIds, {
    required DateTime nowUtc,
  }) async {
    final error = throwOnRefresh;
    if (error != null) {
      refreshes.add((source: source, calendarIds: Set.of(calendarIds)));
      throw error;
    }
    final gate = hang;
    if (gate != null) {
      refreshes.add((source: source, calendarIds: Set.of(calendarIds)));
      await gate.future;
    }
    return super.refresh(source, calendarIds, nowUtc: nowUtc);
  }
}

/// A settings repository that never answers.
class _HangingSettingsRepository extends FakeSettingsRepository {
  @override
  Future<Result<AppSettings, AppFailure>> load() =>
      Completer<Result<AppSettings, AppFailure>>().future;
}

/// A settings repository that throws.
class _ThrowingSettingsRepository extends FakeSettingsRepository {
  @override
  Future<Result<AppSettings, AppFailure>> load() => throw StateError('db');
}

void main() {
  late DateTime now;
  late FakeNotificationScheduler scheduler;
  late RecordingEtaEstimator eta;
  late FakeCalendarCache cache;
  late _ScriptedSyncRepository repo;
  late FakeCalendarAccounts accounts;

  const google = CalendarSource.google;
  final window = (startUtc: DateTime.utc(2020), endUtc: DateTime.utc(2100));

  setUp(() {
    now = reminderNow();
    scheduler = FakeNotificationScheduler();
    eta = RecordingEtaEstimator(fallback: 20);
    cache = FakeCalendarCache(clock: FixedClock(now));
    repo = _ScriptedSyncRepository();
    accounts = FakeCalendarAccounts();
  });

  DateTime inHours(int h) => now.add(Duration(hours: h));

  AppSettings settings({
    bool enabled = true,
    CalendarSource source = google,
    CalendarChoice? choice = const CalendarChoice(
      primaryId: 'google_primary',
      extraIds: {'google_extra'},
    ),
  }) =>
      reminderSettings(enabled: enabled)
          .copyWith(activeSource: source, choicesBySource: {source: ?choice});

  ProviderContainer containerFor(SettingsRepository settingsRepo) {
    final container = ProviderContainer(
      overrides: dedupeOverrides([
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        etaEstimatorProvider.overrideWithValue(eta),
        clockProvider.overrideWithValue(FixedClock(now)),
        calendarCacheProvider.overrideWithValue(cache),
        calendarSyncRepositoryProvider.overrideWithValue(repo),
        calendarAccountsProvider.overrideWith(() => accounts),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Seeds the cache as a finished sync would.
  Future<void> seedCache(
    List<CalendarEvent> events, {
    String calendarId = 'google_primary',
    CalendarSource source = google,
  }) => cache.applyPage(
    source,
    calendarId,
    ProviderEventsPage(upserts: events, fullResync: true),
    window: window,
  );

  /// A pending reminder for [eventId] planned for an event starting in 5
  /// hours (the start the tests give their cached events).
  Future<void> seedPending(String eventId) => scheduler.schedule(
    ScheduledReminder(
      id: reminderIdFor(eventId),
      title: 'old',
      body: 'old',
      fireAtUtc: inHours(30),
      payload: encodeReminderPayload(eventId: eventId, startsAt: inHours(5)),
    ),
  );

  Set<int> idsOf(Iterable<String> eventIds) => {
    for (final id in eventIds) reminderIdFor(id),
  };

  Future<bool> run(
    AppSettings s, {
    Duration timeout = kBackgroundRefreshTimeout,
    Duration liveSyncTimeout = kBackgroundLiveSyncTimeout,
    Duration eventsHookTimeout = kBackgroundEventsHookTimeout,
    BackgroundEventsHook? onEvents,
  }) => runBackgroundRefresh(
    containerFor(FakeSettingsRepository(stored: s)),
    timeout: timeout,
    liveSyncTimeout: liveSyncTimeout,
    eventsHookTimeout: eventsHookTimeout,
    onEvents: onEvents,
  );

  group('RM-1 toggle off', () {
    test('cancels every pending reminder and still refreshes and reads the '
        'cache', () async {
      await seedPending('a');
      await seedPending('b');
      await seedCache([reminderEvent('c', startsAtUtc: inHours(5))]);

      expect(await run(settings(enabled: false)), isTrue);

      expect(scheduler.scheduled, isEmpty);
      expect(accounts.restoreCalls, 1);
      expect(repo.refreshes, isNotEmpty);
    });
  });

  group('nothing trustworthy keeps the schedule', () {
    test('no events and no prior sync leaves the schedule untouched', () async {
      await seedPending('pending');

      expect(await run(settings()), isTrue);

      expect(scheduler.scheduled.keys, [reminderIdFor('pending')]);
      expect(eta.calls, isEmpty);
    });

    test('no calendar chosen leaves the schedule untouched', () async {
      await seedPending('pending');

      expect(await run(settings(choice: null)), isTrue);

      expect(scheduler.scheduled.keys, [reminderIdFor('pending')]);
      expect(repo.refreshes, isEmpty);
    });

    test('unreadable settings leave the schedule untouched', () async {
      await seedPending('pending');
      final c = containerFor(
        FakeSettingsRepository(readFailure: const AppFailure.storage()),
      );

      expect(await runBackgroundRefresh(c), isTrue);

      expect(scheduler.scheduled.keys, [reminderIdFor('pending')]);
      expect(repo.refreshes, isEmpty);
    });

    test('a broken cache leaves the schedule untouched', () async {
      await seedPending('pending');
      cache.failure = StateError('disk');

      expect(await run(settings()), isTrue);

      expect(scheduler.scheduled.keys, [reminderIdFor('pending')]);
    });

    test('an empty cache that did sync schedules nothing and cancels '
        'nothing it cannot see', () async {
      await seedCache(const []);
      await seedPending('group-event');

      expect(await run(settings()), isTrue);

      expect(scheduler.scheduled.keys, [reminderIdFor('group-event')]);
    });
  });

  group('reschedule from the cache', () {
    test(
      'schedules reminders for cached events of the chosen calendars',
      () async {
        await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
        await seedCache([
          reminderEvent('x', startsAtUtc: inHours(6)),
        ], calendarId: 'google_extra');
        await seedCache([
          reminderEvent('other', startsAtUtc: inHours(7)),
        ], calendarId: 'google_not_chosen');

        expect(await run(settings()), isTrue);

        expect(scheduler.scheduled.keys.toSet(), idsOf(['a', 'x']));
      },
    );

    test('refreshes the active source first: restores the session and syncs '
        'the chosen calendars', () async {
      await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);

      await run(settings());

      expect(accounts.restoreCalls, 1);
      expect(repo.refreshes, hasLength(1));
      expect(repo.refreshes.single.source, google);
      expect(repo.refreshes.single.calendarIds, {
        'google_primary',
        'google_extra',
      });
    });

    test('does not refresh a source that is not connected', () async {
      accounts = FakeCalendarAccounts({
        for (final source in CalendarSource.values)
          source: fxStatus(source, CalendarConnection.signedOut),
      });
      await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);

      await run(settings());

      expect(accounts.restoreCalls, 1);
      expect(repo.refreshes, isEmpty);
      expect(scheduler.scheduled.keys, [reminderIdFor('a')]);
    });

    test(
      'Apple Calendar is read from the cache without a live refresh',
      () async {
        await seedCache(
          [reminderEvent('a', startsAtUtc: inHours(5))],
          calendarId: 'apple_cal',
          source: CalendarSource.apple,
        );

        await run(
          settings(
            source: CalendarSource.apple,
            choice: const CalendarChoice(primaryId: 'apple_cal'),
          ),
        );

        expect(accounts.restoreCalls, 0);
        expect(repo.refreshes, isEmpty);
        expect(scheduler.scheduled.keys, [reminderIdFor('a')]);
      },
    );
  });

  group('live sync failure falls back to the cache', () {
    test('a throwing live sync uses the cache', () async {
      await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
      repo.throwOnRefresh = StateError('offline');

      expect(await run(settings()), isTrue);

      expect(scheduler.scheduled.keys, [reminderIdFor('a')]);
    });

    test('a failed sync outcome uses the cache', () async {
      await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
      repo.refreshFailure = const AppFailure.offline();

      expect(await run(settings()), isTrue);

      expect(scheduler.scheduled.keys, [reminderIdFor('a')]);
    });

    test('a live sync that hangs is cut off at liveSyncTimeout and the cache '
        'is used', () async {
      await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
      repo.hang = Completer<void>();
      addTearDown(() => repo.hang!.complete());

      final done = await run(
        settings(),
        liveSyncTimeout: const Duration(milliseconds: 30),
      );

      expect(done, isTrue);
      expect(scheduler.scheduled.keys, [reminderIdFor('a')]);
    });
  });

  group('non-authoritative sync', () {
    test('never cancels an id that belongs to no cached event', () async {
      await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
      await seedPending('group-event'); // a group event the cache cannot see

      await run(settings());

      expect(scheduler.scheduled.keys.toSet(), idsOf(['a', 'group-event']));
    });

    test('still cancels a cached event that no longer qualifies', () async {
      await seedCache([
        reminderEvent('a', startsAtUtc: inHours(5), location: null),
      ]);
      await seedPending('a');

      await run(settings());

      expect(scheduler.scheduled, isEmpty);
    });

    test(
      'an event without an ETA keeps its pending reminder (RM-10)',
      () async {
        await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
        await seedPending('a');
        eta.fallback = null;

        await run(settings());

        expect(scheduler.scheduled[reminderIdFor('a')]!.title, 'old');
      },
    );

    test('replaces a stale reminder of a cached event', () async {
      await seedCache([
        reminderEvent('a', title: 'Fresh', startsAtUtc: inHours(5)),
      ]);
      await seedPending('a');

      await run(settings());

      expect(
        scheduler.scheduled[reminderIdFor('a')]!.title,
        'Leave in 10 min for Fresh',
      );
    });
  });

  group('time limits and errors', () {
    test('a run that exceeds the timeout returns true', () async {
      await seedPending('pending');
      final c = containerFor(_HangingSettingsRepository());

      final result = await runBackgroundRefresh(
        c,
        timeout: const Duration(milliseconds: 30),
      );

      expect(result, isTrue);
      expect(scheduler.scheduled.keys, [reminderIdFor('pending')]);
    });

    test('an unexpected error returns false', () async {
      final c = containerFor(_ThrowingSettingsRepository());

      expect(await runBackgroundRefresh(c), isFalse);
    });
  });

  group('B12 onEvents hook', () {
    for (final on in [true, false]) {
      test('B12-R3b: the hook gets both cached events and the loaded settings '
          'with leave-by reminders ${on ? 'on' : 'off'}', () async {
        await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
        await seedCache([
          reminderEvent('x', startsAtUtc: inHours(6)),
        ], calendarId: 'google_extra');
        final seen =
            <
              ({
                List<CalendarEvent> events,
                AppSettings settings,
                bool cancelled,
              })
            >[];
        final s = settings(enabled: on);

        final result = await run(
          s,
          onEvents: (events, loaded, isCancelled) async {
            seen.add((
              events: events,
              settings: loaded,
              cancelled: isCancelled(),
            ));
          },
        );

        expect(result, isTrue);
        expect(seen, hasLength(1));
        expect(
          seen.single.events.map((e) => e.id),
          unorderedEquals(['a', 'x']),
        );
        expect(seen.single.settings, s);
        expect(seen.single.cancelled, isFalse);
        if (on) {
          expect(scheduler.scheduled.keys.toSet(), idsOf(['a', 'x']));
        } else {
          // RM-1 still cancels everything, and the calendars were refreshed.
          expect(scheduler.scheduled, isEmpty);
          expect(repo.refreshes, isNotEmpty);
        }
      });
    }

    // Each row is a run with nothing trustworthy to publish from.
    final nothingToPublish =
        <
          ({String label, Future<bool> Function(BackgroundEventsHook hook) act})
        >[
          (
            label: 'a cache that never synced',
            act: (hook) async {
              await seedPending('pending');
              return runBackgroundRefresh(
                containerFor(FakeSettingsRepository(stored: settings())),
                onEvents: hook,
              );
            },
          ),
          (
            label: 'a run cut off by its timeout',
            act: (hook) async {
              await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
              final gate = Completer<void>();
              repo.hang = gate;
              final result = await runBackgroundRefresh(
                containerFor(FakeSettingsRepository(stored: settings())),
                timeout: const Duration(milliseconds: 30),
                onEvents: hook,
              );
              // The late sync finishes after the run ended: no hook call.
              gate.complete();
              for (var i = 0; i < 10; i++) {
                await Future<void>.delayed(Duration.zero);
              }
              return result;
            },
          ),
          (
            label: 'no calendar chosen',
            act: (hook) async {
              await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
              return runBackgroundRefresh(
                containerFor(
                  FakeSettingsRepository(stored: settings(choice: null)),
                ),
                onEvents: hook,
              );
            },
          ),
          (
            label: 'unreadable settings',
            act: (hook) async => runBackgroundRefresh(
              containerFor(
                FakeSettingsRepository(readFailure: const AppFailure.storage()),
              ),
              onEvents: hook,
            ),
          ),
        ];

    for (final row in nothingToPublish) {
      test('B12-R4b: the hook is not called for ${row.label}', () async {
        final calls = <int>[];

        final result = await row.act((events, loaded, isCancelled) async {
          calls.add(events.length);
        });

        expect(result, isTrue);
        expect(calls, isEmpty);
      });
    }

    Future<void> throwing(
      List<CalendarEvent> events,
      AppSettings loaded,
      bool Function() isCancelled,
    ) => throw StateError('hook');
    Future<void> failing(
      List<CalendarEvent> events,
      AppSettings loaded,
      bool Function() isCancelled,
    ) => Future<void>.error(StateError('hook'));

    for (final (label, hook) in [
      ('a hook that throws', throwing),
      ('a hook whose future fails', failing),
    ]) {
      test('B12-R4b: $label does not fail the run, and the reminders are still '
          'scheduled', () async {
        await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);

        expect(await run(settings(), onEvents: hook), isTrue);
        expect(scheduler.scheduled.keys, [reminderIdFor('a')]);
      });
    }

    test('B12-R4c: reminders off cancels every reminder even when the event '
        'load is cut off by the timeout', () async {
      await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
      await seedPending('p');
      repo.hang = Completer<void>();
      addTearDown(() => repo.hang!.complete());
      final calls = <int>[];

      final result = await run(
        settings(enabled: false),
        timeout: const Duration(milliseconds: 30),
        onEvents: (events, loaded, isCancelled) async {
          calls.add(events.length);
        },
      );

      expect(result, isTrue);
      expect(scheduler.scheduled, isEmpty);
      expect(calls, isEmpty);
    });

    test('B12-R4d: a hook that outlives eventsHookTimeout is abandoned and the '
        'run still succeeds', () async {
      await seedCache([reminderEvent('a', startsAtUtc: inHours(5))]);
      await seedCache([
        reminderEvent('x', startsAtUtc: inHours(6)),
      ], calendarId: 'google_extra');
      final gate = Completer<void>();
      addTearDown(() => gate.complete());
      late bool Function() isHookCancelled;

      final result = await run(
        settings(),
        // Outer run timeout is well above the test timeout, so only
        // eventsHookTimeout can end the hook in time.
        timeout: const Duration(seconds: 20),
        eventsHookTimeout: const Duration(milliseconds: 30),
        onEvents: (events, loaded, isCancelled) async {
          isHookCancelled = isCancelled;
          await gate.future;
        },
      );

      expect(result, isTrue);
      expect(scheduler.scheduled.keys.toSet(), idsOf(['a', 'x']));
      expect(isHookCancelled(), isTrue);
    }, timeout: const Timeout(Duration(seconds: 5)));
  });
}
