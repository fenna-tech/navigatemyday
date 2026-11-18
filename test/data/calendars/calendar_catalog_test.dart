import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/calendars/empty_calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/models/calendar_choice.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/provider_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';

import '../../fixtures/settings_fixtures.dart';
import '../../support/override_utils.dart';

void main() {
  group('catalogs', () {
    test('S-R39: the dev and prod catalog has no calendars', () async {
      final result = await const EmptyCalendarCatalog().load();
      expect(result.valueOrNull, isEmpty);
    });

    test('S-R39: the demo catalog has nine sample calendars', () async {
      final loaded = (await FakeCalendarCatalog().load()).valueOrNull!;
      expect(loaded.keys, containsAll(CalendarSource.values));
      expect(loaded.values.every((list) => list.length == 3), isTrue);
      expect(loaded, fxCalendarsBySource());
    });

    test('each source has one read-only holiday calendar', () async {
      final loaded = (await FakeCalendarCatalog().load()).valueOrNull!;
      for (final list in loaded.values) {
        expect(list.where((c) => !c.isWritable), hasLength(1));
      }
    });

    test('a fake failure is returned as an Err', () async {
      final fake = FakeCalendarCatalog(failure: const AppFailure.offline());
      expect((await fake.load()).errorOrNull, isA<OfflineFailure>());
      expect(fake.loadCount, 1);
    });

    test('the empty fake returns an empty map', () async {
      expect((await FakeCalendarCatalog.empty().load()).valueOrNull, isEmpty);
    });
  });

  group('provider binding', () {
    test('S-R39: demo binds the fake; dev and prod the live catalog, else '
        'an empty one', () {
      expect(
        calendarCatalogForFlavor(AppFlavor.demo),
        isA<FakeCalendarCatalog>(),
      );
      for (final flavor in [AppFlavor.dev, AppFlavor.prod]) {
        expect(calendarCatalogForFlavor(flavor), isA<EmptyCalendarCatalog>());
        expect(
          calendarCatalogForFlavor(
            flavor,
            live: () => ProviderCalendarCatalog(const {}),
          ),
          isA<ProviderCalendarCatalog>(),
        );
      }
      // The demo flavor never builds the live catalog.
      expect(
        calendarCatalogForFlavor(
          AppFlavor.demo,
          live: () => throw StateError('not for demo'),
        ),
        isA<FakeCalendarCatalog>(),
      );
    });

    test('the provider follows the current flavor (dev in tests)', () {
      final container = ProviderContainer(retry: noProviderRetry);
      addTearDown(container.dispose);
      expect(
        container.read(calendarCatalogProvider),
        isA<ProviderCalendarCatalog>(),
      );
    });

    test('the provider binds the fake in the demo flavor', () {
      final container = ProviderContainer(
        overrides: [appFlavorProvider.overrideWithValue(AppFlavor.demo)],
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      expect(
        container.read(calendarCatalogProvider),
        isA<FakeCalendarCatalog>(),
      );
    });

    test('dev lists the calendars of the live providers', () async {
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          liveCalendarProvidersProvider.overrideWithValue({
            CalendarSource.google: FakeCalendarProvider(
              source: CalendarSource.google,
              calendarList: const [
                CalendarInfo(
                  id: 'g1',
                  name: 'G',
                  accountLabel: 'me',
                  colorValue: 1,
                ),
              ],
            ),
          }),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      final loaded =
          (await container.read(calendarCatalogProvider).load()).valueOrNull!;
      expect(loaded[CalendarSource.google]!.single.id, 'g1');
    });
  });

  group('pruneCalendarChoice (S-R29, Q14)', () {
    final google = fxCalendarsBySource()[CalendarSource.google]!;

    test('keeps a choice whose ids all exist (same instance)', () {
      final choice = fxDemoChoices()[CalendarSource.google]!;
      expect(pruneCalendarChoice(choice, google), same(choice));
    });

    test('an empty primary stays empty (no fallback)', () {
      const choice = CalendarChoice(primaryId: '');
      expect(pruneCalendarChoice(choice, google), same(choice));
    });

    test('drops extras that no longer exist', () {
      const choice = CalendarChoice(
        primaryId: 'google_primary',
        extraIds: {'google_family', 'google_gone'},
      );
      expect(
        pruneCalendarChoice(choice, google),
        const CalendarChoice(
          primaryId: 'google_primary',
          extraIds: {'google_family'},
        ),
      );
    });

    test('a missing primary falls back to the first writable calendar', () {
      const choice = CalendarChoice(primaryId: 'google_gone');
      expect(pruneCalendarChoice(choice, google).primaryId, 'google_primary');
    });

    test('the fallback skips a read-only calendar listed first', () {
      final calendars = [google[2], google[1], google[0]];
      const choice = CalendarChoice(primaryId: 'google_gone');
      expect(pruneCalendarChoice(choice, calendars).primaryId, 'google_family');
    });

    test('with no writable calendar a missing primary becomes empty', () {
      final readOnly = [google[2]];
      const choice = CalendarChoice(primaryId: 'google_gone');
      expect(pruneCalendarChoice(choice, readOnly).primaryId, '');
    });

    test('the fallback primary is removed from the extras', () {
      const choice = CalendarChoice(
        primaryId: 'google_gone',
        extraIds: {'google_primary', 'google_family'},
      );
      expect(
        pruneCalendarChoice(choice, google),
        const CalendarChoice(
          primaryId: 'google_primary',
          extraIds: {'google_family'},
        ),
      );
    });

    test('an existing read-only primary is left alone', () {
      const choice = CalendarChoice(primaryId: 'google_holidays');
      expect(pruneCalendarChoice(choice, google), same(choice));
    });

    test('an empty catalog leaves the choice untouched', () {
      final choice = fxDemoChoices()[CalendarSource.google]!;
      expect(pruneCalendarChoice(choice, const []), same(choice));
    });
  });

  group('pruneCalendarChoices', () {
    test('returns the same map when nothing is stale', () {
      final choices = fxDemoChoices();
      expect(
        pruneCalendarChoices(choices, fxCalendarsBySource()),
        same(choices),
      );
    });

    test('prunes every source against its own calendars', () {
      final choices = {
        CalendarSource.google: const CalendarChoice(
          primaryId: 'google_primary',
          extraIds: {'apple_work'},
        ),
        CalendarSource.apple: const CalendarChoice(
          primaryId: 'apple_gone',
          extraIds: {'apple_work', 'google_family'},
        ),
      };
      final pruned = pruneCalendarChoices(choices, fxCalendarsBySource());
      expect(
        pruned[CalendarSource.google],
        const CalendarChoice(primaryId: 'google_primary'),
      );
      expect(
        pruned[CalendarSource.apple],
        const CalendarChoice(primaryId: 'apple_work'),
      );
    });

    test('a source missing from the catalog keeps its choice', () {
      final choices = {
        CalendarSource.microsoft: const CalendarChoice(
          primaryId: 'ms_calendar',
          extraIds: {'ms_projects'},
        ),
      };
      final catalog = {
        CalendarSource.google: fxCalendarsBySource()[CalendarSource.google]!,
      };
      expect(pruneCalendarChoices(choices, catalog), same(choices));
    });

    test('an empty choices map stays empty', () {
      const choices = <CalendarSource, CalendarChoice>{};
      expect(
        pruneCalendarChoices(choices, fxCalendarsBySource()),
        same(choices),
      );
    });
  });
}
