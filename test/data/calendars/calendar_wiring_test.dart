import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/apple/apple_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_cache.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_live_overrides.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/google/google_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/microsoft/microsoft_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/sync/calendar_sync_repository_provider.dart';
import 'package:navigatemyday/data/calendars/sync/drift_calendar_sync_repository.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/db/app_database_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fake_eventkit_api.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

import 'calendar_test_support.dart';
import '../../support/override_utils.dart';

void main() {
  group('providers by flavor', () {
    test('demo: connected fakes for the sources of the platform', () async {
      final android = calendarProvidersForFlavor(
        AppFlavor.demo,
        platform: TargetPlatform.android,
      );
      expect(android.keys.toSet(), {
        CalendarSource.google,
        CalendarSource.microsoft,
      });
      final ios = calendarProvidersForFlavor(
        AppFlavor.demo,
        platform: TargetPlatform.iOS,
      );
      expect(ios.keys.toSet(), CalendarSource.values.toSet());
      for (final provider in ios.values) {
        expect(provider, isA<FakeCalendarProvider>());
        expect((await provider.restore()).valueOrNull, isNotNull);
        expect((await provider.calendars()).valueOrNull, isNotEmpty);
      }
    });

    test('dev and prod use what is wired, nothing otherwise', () {
      for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
        expect(
          calendarProvidersForFlavor(flavor, platform: TargetPlatform.iOS),
          isEmpty,
        );
        final wired = {
          CalendarSource.google: FakeCalendarProvider(
            source: CalendarSource.google,
          ),
        };
        expect(
          calendarProvidersForFlavor(
            flavor,
            platform: TargetPlatform.iOS,
            live: () => wired,
          ),
          wired,
        );
      }
    });

    test('demo never builds the live providers', () {
      final providers = calendarProvidersForFlavor(
        AppFlavor.demo,
        platform: TargetPlatform.android,
        live: () => throw StateError('not for demo'),
      );
      expect(providers, isNotEmpty);
    });

    test('the live overrides build the real providers per platform', () {
      final android = ProviderContainer(
        overrides: calendarLiveOverrides(platform: TargetPlatform.android),
        retry: noProviderRetry,
      );
      addTearDown(android.dispose);
      final androidProviders = android.read(calendarProvidersProvider);
      expect(androidProviders.keys.toSet(), {
        CalendarSource.google,
        CalendarSource.microsoft,
      });
      expect(
        androidProviders[CalendarSource.google],
        isA<GoogleCalendarProvider>(),
      );
      expect(
        androidProviders[CalendarSource.microsoft],
        isA<MicrosoftCalendarProvider>(),
      );

      final ios = ProviderContainer(
        overrides: calendarLiveOverrides(
          platform: TargetPlatform.iOS,
          eventKit: FakeEventKitApi(),
        ),
        retry: noProviderRetry,
      );
      addTearDown(ios.dispose);
      expect(
        ios.read(calendarProvidersProvider)[CalendarSource.apple],
        isA<AppleCalendarProvider>(),
      );
    });

    test('without client ids the live providers are notConfigured', () {
      final container = ProviderContainer(
        overrides: calendarLiveOverrides(platform: TargetPlatform.android),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      final accounts = container.read(calendarAccountsProvider);
      expect(
        accounts[CalendarSource.google]!.connection,
        CalendarConnection.notConfigured,
      );
      expect(
        accounts[CalendarSource.microsoft]!.connection,
        CalendarConnection.notConfigured,
      );
      expect(
        accounts[CalendarSource.apple]!.connection,
        CalendarConnection.unavailable,
      );
    });
  });

  group('the demo flavor', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: dedupeOverrides([
          appFlavorProvider.overrideWithValue(AppFlavor.demo),
          // The demo must never open the database.
          appDatabaseProvider.overrideWith(
            (ref) => throw StateError('the demo must not open the database'),
          ),
        ]),
        retry: noProviderRetry,
      );
    });

    tearDown(() => container.dispose());

    test('selects the fakes everywhere', () {
      expect(container.read(calendarCacheProvider), isA<FakeCalendarCache>());
      expect(
        container.read(calendarSyncRepositoryProvider),
        isA<FakeCalendarSyncRepository>(),
      );
      expect(
        container.read(calendarCatalogProvider),
        isA<FakeCalendarCatalog>(),
      );
      expect(
        container.read(calendarProvidersProvider).values,
        everyElement(isA<FakeCalendarProvider>()),
      );
    });

    test('every available source restores as connected', () async {
      await container.read(calendarAccountsProvider.notifier).restoreAll();
      final accounts = container.read(calendarAccountsProvider);
      final available = container.read(calendarProvidersProvider).keys;
      for (final source in available) {
        expect(
          accounts[source]!.connection,
          CalendarConnection.connected,
          reason: '$source',
        );
      }
    });

    test('the sync repository serves the sample events', () async {
      final repo = container.read(calendarSyncRepositoryProvider);
      final events = await repo.watchEvents(CalendarSource.google, {
        'google_primary',
      }).first;
      expect(events, isNotEmpty);
    });
  });

  group('dev and prod', () {
    late AppDatabase db;
    late FakeCalendarProvider google;
    late ProviderContainer container;

    setUp(() {
      db = AppDatabase.inMemory();
      google = FakeCalendarProvider(
        source: CalendarSource.google,
        account: accountOf(CalendarSource.google),
      );
      container = ProviderContainer(
        overrides: dedupeOverrides([
          appDatabaseProvider.overrideWithValue(db),
          liveCalendarProvidersProvider.overrideWithValue({
            CalendarSource.google: google,
          }),
        ]),
        retry: noProviderRetry,
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('select the drift cache and the real repository', () {
      expect(container.read(calendarCacheProvider), isA<DriftCalendarCache>());
      expect(
        container.read(calendarSyncRepositoryProvider),
        isA<DriftCalendarSyncRepository>(),
      );
    });

    test('a session the provider reports expired marks the account', () async {
      final accounts = container.read(calendarAccountsProvider.notifier);
      await accounts.restoreAll();
      expect(
        container
            .read(calendarAccountsProvider)[CalendarSource.google]!
            .connection,
        CalendarConnection.connected,
      );
      google.onEvents = (_) => const Err(AppFailure.needsReauth());

      final outcome = await container
          .read(calendarSyncRepositoryProvider)
          .refresh(CalendarSource.google, {
            'cal-1',
          }, nowUtc: DateTime.utc(2026, 11, 15, 12));

      expect(outcome.failures['cal-1'], isA<NeedsReauthFailure>());
      expect(
        container
            .read(calendarAccountsProvider)[CalendarSource.google]!
            .connection,
        CalendarConnection.needsReauth,
      );
    });

    test('disconnect empties what the repository shows', () async {
      final accounts = container.read(calendarAccountsProvider.notifier);
      await accounts.restoreAll();
      final repo = container.read(calendarSyncRepositoryProvider);
      google.onEvents = (_) => Ok(
        ProviderEventsPage(
          upserts: [timedEvent('google:cal-1:e1')],
          nextSyncToken: 't',
          fullResync: true,
        ),
      );
      await repo.refresh(CalendarSource.google, {
        'cal-1',
      }, nowUtc: DateTime.utc(2026, 11, 15, 12));
      expect(
        await repo.watchEvents(CalendarSource.google, {'cal-1'}).first,
        hasLength(1),
      );

      await accounts.disconnect(CalendarSource.google);

      expect(
        await repo.watchEvents(CalendarSource.google, {'cal-1'}).first,
        isEmpty,
      );
      expect(await repo.lastSuccess(CalendarSource.google), isNull);
    });
  });
}
