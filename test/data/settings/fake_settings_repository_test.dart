import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';

import '../../fixtures/settings_fixtures.dart';

void main() {
  test('a fresh fake loads the defaults and keeps them stored', () async {
    final fake = FakeSettingsRepository();
    final loaded = (await fake.load()).valueOrNull!;
    expect(loaded, fake.defaults);
    expect(loaded.hasOnboarded, isFalse);
    expect(fake.stored, loaded);
    expect(fake.loadCount, 1);
  });

  test('save replaces the stored value and is recorded', () async {
    final fake = FakeSettingsRepository();
    expect((await fake.save(fxCustomSettings())).isOk, isTrue);
    expect((await fake.load()).valueOrNull, fxCustomSettings());
    expect(fake.saved, [fxCustomSettings()]);
  });

  test('S-R44: a write failure returns the Err and stores nothing', () async {
    final fake = FakeSettingsRepository(
      stored: fxFreshSettings(),
      writeFailure: const AppFailure.storage(),
    );
    final result = await fake.save(fxCustomSettings());
    expect(result.errorOrNull, isA<StorageFailure>());
    expect(fake.saved, isEmpty);
    expect((await fake.load()).valueOrNull, fxFreshSettings());
  });

  test(
    'S-R6: a read failure returns the Err; loadOrDefaults falls back',
    () async {
      final fake = FakeSettingsRepository(
        readFailure: const AppFailure.storage(),
      );
      expect((await fake.load()).errorOrNull, isA<StorageFailure>());
      expect(await fake.loadOrDefaults(), fake.defaults);
    },
  );

  test(
    'S-R40: the demo starts with the sample choices, Google, onboarded',
    () async {
      final fake = FakeSettingsRepository.demo(platform: TargetPlatform.iOS);
      final loaded = (await fake.load()).valueOrNull!;
      expect(loaded.choicesBySource, fxDemoChoices());
      expect(loaded.activeSource, CalendarSource.google);
      expect(loaded.hasOnboarded, isTrue);
      // US Holidays stays hidden: no read-only calendar is an extra.
      final extras = loaded.choicesBySource.values.expand((c) => c.extraIds);
      expect(extras, isNot(contains('apple_holidays')));
      expect(extras, isNot(contains('google_holidays')));
      expect(extras, isNot(contains('ms_holidays')));
    },
  );
}
