// SettingsNotifier.markCoachMarkSeen and the replay rule (V-ONB-9).
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

import '../../support/override_utils.dart';

void main() {
  late FakeSettingsRepository repo;
  late ProviderContainer container;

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
  AppSettings fresh() =>
      AppSettings.initial(platform: TargetPlatform.iOS, use24HourTime: false);

  group('markCoachMarkSeen', () {
    test('sets the flag and persists it', () async {
      start(fresh().copyWith(hasOnboarded: true));
      expect(state().coachMarkSeen, isFalse);
      notifier().markCoachMarkSeen();
      expect(state().coachMarkSeen, isTrue);
      await pumpEventQueue();
      expect(repo.saved, hasLength(1));
      expect(repo.stored!.coachMarkSeen, isTrue);
    });

    test('is a no-op when already seen', () async {
      start(fresh().copyWith(hasOnboarded: true, coachMarkSeen: true));
      notifier().markCoachMarkSeen();
      await pumpEventQueue();
      expect(repo.saved, isEmpty);
    });
  });

  group('replayOnboarding', () {
    test(
      'sets coachMarkSeen, stored, and never stores hasOnboarded false',
      () async {
        start(fresh().copyWith(hasOnboarded: true));
        notifier().replayOnboarding();
        expect(state().hasOnboarded, isFalse);
        expect(state().coachMarkSeen, isTrue);
        await pumpEventQueue();
        expect(repo.saved, isNotEmpty);
        expect(repo.saved.every((s) => s.hasOnboarded), isTrue);
        expect(repo.stored!.coachMarkSeen, isTrue);
        expect(repo.stored!.hasOnboarded, isTrue);
      },
    );

    test('does nothing before onboarding is done', () async {
      start(fresh());
      notifier().replayOnboarding();
      await pumpEventQueue();
      expect(state().coachMarkSeen, isFalse);
      expect(repo.saved, isEmpty);
    });
  });
}
