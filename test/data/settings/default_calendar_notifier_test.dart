// SettingsNotifier.setDefaultCalendar (V-SET-10, V-SET-18).
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

import '../../support/override_utils.dart';

void main() {
  late FakeSettingsRepository repo;
  late ProviderContainer container;

  AppSettings fresh() =>
      AppSettings.initial(platform: TargetPlatform.iOS, use24HourTime: false);

  void start(AppSettings initial) {
    repo = FakeSettingsRepository(stored: initial);
    container = ProviderContainer(
      overrides: dedupeOverrides([
        initialSettingsProvider.overrideWithValue(initial),
        settingsRepositoryProvider.overrideWithValue(repo),
        calendarsBySourceProvider.overrideWith(
          (ref) async => const <CalendarSource, List<CalendarInfo>>{},
        ),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
  }

  SettingsNotifier notifier() =>
      container.read(settingsNotifierProvider.notifier);
  AppSettings state() => container.read(settingsNotifierProvider);

  setUp(() => start(fresh()));

  test('writes the id for the source and persists it', () async {
    notifier().setDefaultCalendar(CalendarSource.google, 'g-2');
    expect(state().defaultCalendarIds, {CalendarSource.google: 'g-2'});
    expect(state().storedDefaultCalendarId(CalendarSource.google), 'g-2');
    await pumpEventQueue();
    expect(repo.saved, hasLength(1));
    expect(repo.stored!.defaultCalendarIds, {CalendarSource.google: 'g-2'});
  });

  test('keeps the other sources and the checked calendars', () async {
    start(
      fresh().copyWith(
        choicesBySource: {
          CalendarSource.google: const CalendarChoice(
            primaryId: 'g-1',
            extraIds: {'g-2'},
          ),
        },
        defaultCalendarIds: {CalendarSource.microsoft: 'ms-1'},
      ),
    );
    notifier().setDefaultCalendar(CalendarSource.google, 'g-2');
    expect(state().defaultCalendarIds, {
      CalendarSource.microsoft: 'ms-1',
      CalendarSource.google: 'g-2',
    });
    expect(state().choicesBySource[CalendarSource.google]!.primaryId, 'g-1');
  });

  test('V-SET-18: the same value is not written again', () async {
    notifier().setDefaultCalendar(CalendarSource.google, 'g-2');
    await pumpEventQueue();
    notifier().setDefaultCalendar(CalendarSource.google, 'g-2');
    await pumpEventQueue();
    expect(repo.saved, hasLength(1));
  });

  test(
    'V-SET-18: clearing an entry that is not stored writes nothing',
    () async {
      notifier().setDefaultCalendar(CalendarSource.google, '');
      await pumpEventQueue();
      expect(state().defaultCalendarIds, isEmpty);
      expect(repo.saved, isEmpty);
    },
  );

  test('an empty id removes the entry and writes once', () async {
    notifier().setDefaultCalendar(CalendarSource.google, 'g-2');
    notifier().setDefaultCalendar(CalendarSource.apple, 'a-1');
    notifier().setDefaultCalendar(CalendarSource.google, '');
    await pumpEventQueue();
    expect(state().defaultCalendarIds, {CalendarSource.apple: 'a-1'});
    expect(repo.stored!.defaultCalendarIds, {CalendarSource.apple: 'a-1'});
  });

  test(
    'S-R44: a failed write keeps the in-memory value and does not throw',
    () async {
      repo.writeFailure = const AppFailure.storage(debugMessage: 'disk');
      notifier().setDefaultCalendar(CalendarSource.google, 'g-2');
      await pumpEventQueue();
      expect(state().defaultCalendarIds, {CalendarSource.google: 'g-2'});
      expect(repo.saved, isEmpty);
    },
  );
}
