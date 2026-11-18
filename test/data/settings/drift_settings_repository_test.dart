import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/settings/drift_settings_repository.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../../fixtures/settings_fixtures.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  var systemUses24Hour = false;

  DriftSettingsRepository repo({
    TargetPlatform platform = TargetPlatform.iOS,
    AppDatabase? database,
  }) => DriftSettingsRepository(
    database ?? db,
    platform: platform,
    systemUses24HourTime: () => systemUses24Hour,
  );

  Future<void> exec(String sql) => db.customStatement(sql);

  setUp(() {
    db = AppDatabase.inMemory();
    systemUses24Hour = false;
  });
  tearDown(() => db.close());

  group('load: nothing stored (empty)', () {
    test('S-R2: onboarding has not been completed', () async {
      final result = await repo().load();
      expect(result.valueOrNull!.hasOnboarded, isFalse);
    });

    test('returns the fresh-install defaults for the platform', () async {
      final ios = await repo().load();
      expect(ios.valueOrNull, fxFreshSettings());
      expect(ios.valueOrNull!.mapsApp, MapsAppPreference.appleMaps);
      expect(ios.valueOrNull!.activeSource, CalendarSource.apple);
      expect(ios.valueOrNull!.choicesBySource, isEmpty);
      expect(ios.valueOrNull!.defaultTravelMode, TravelMode.driving);

      final android = await repo(
        platform: TargetPlatform.android,
        database: AppDatabase.inMemory(),
      ).load();
      expect(android.valueOrNull!.mapsApp, MapsAppPreference.googleMaps);
      expect(android.valueOrNull!.activeSource, CalendarSource.google);
    });

    test('Q15: 24-hour time defaults from the OS clock format', () async {
      systemUses24Hour = true;
      expect((await repo().load()).valueOrNull!.use24HourTime, isTrue);
    });

    test(
      'Q15: the OS default is stored, so a later OS change is ignored',
      () async {
        systemUses24Hour = true;
        await repo().load();
        systemUses24Hour = false;
        expect((await repo().load()).valueOrNull!.use24HourTime, isTrue);
      },
    );

    test('the defaults getter reads the OS clock format each time', () {
      systemUses24Hour = false;
      final r = repo();
      expect(r.defaults.use24HourTime, isFalse);
      systemUses24Hour = true;
      expect(r.defaults.use24HourTime, isTrue);
    });
  });

  group('B11-R4: autoStartNavigation persistence', () {
    test('B11-R4: DriftSettingsRepository.load on an empty database defaults '
        'autoStartNavigation to false', () async {
      final loaded = (await repo().load()).valueOrNull!;
      expect(loaded.autoStartNavigation, isFalse);
      expect(loaded, fxFreshSettings());
    });

    test('B11-R4: DriftSettingsRepository save then load round-trips '
        'autoStartNavigation true', () async {
      final r = repo();
      await r.load();
      await r.save(fxFreshSettings().copyWith(autoStartNavigation: true));
      expect((await repo().load()).valueOrNull!.autoStartNavigation, isTrue);
    });

    test('B11-R4: DriftSettingsRepository saving false after true loads '
        'false', () async {
      final r = repo();
      await r.load();
      await r.save(fxFreshSettings().copyWith(autoStartNavigation: true));
      await r.save(fxFreshSettings().copyWith(autoStartNavigation: false));
      expect((await repo().load()).valueOrNull!.autoStartNavigation, isFalse);
    });
  });

  group('save and load (success)', () {
    test('S-R42: every persisted field round-trips', () async {
      final r = repo();
      await r.load();
      final custom = fxCustomSettings();
      expect((await r.save(custom)).isOk, isTrue);
      expect((await repo().load()).valueOrNull, custom);
    });

    test('the colour scheme round-trips for every value', () async {
      final r = repo();
      for (final scheme in AppColorScheme.values) {
        await r.save(fxFreshSettings().copyWith(colorScheme: scheme));
        expect((await r.load()).valueOrNull!.colorScheme, scheme);
      }
    });

    test('alwaysShowNavigation round-trips (V-NAV-28)', () async {
      final r = repo();
      expect((await r.load()).valueOrNull!.alwaysShowNavigation, isFalse);
      await r.save(fxFreshSettings().copyWith(alwaysShowNavigation: true));
      expect((await r.load()).valueOrNull!.alwaysShowNavigation, isTrue);
    });

    test('V-SET-10: defaultCalendarIds round-trips per source', () async {
      final r = repo();
      expect((await r.load()).valueOrNull!.defaultCalendarIds, isEmpty);
      const ids = {
        CalendarSource.google: 'g-main',
        CalendarSource.microsoft: 'ms-2',
      };
      await r.save(fxFreshSettings().copyWith(defaultCalendarIds: ids));
      expect((await repo().load()).valueOrNull!.defaultCalendarIds, ids);
      final row = await db.select(db.storedSettings).getSingle();
      expect(row.defaultCalendarIds, '{"google":"g-main","microsoft":"ms-2"}');
      await r.save(fxFreshSettings());
      expect((await r.load()).valueOrNull!.defaultCalendarIds, isEmpty);
    });

    test('V-SET-10: the choices and the default are stored apart', () async {
      final r = repo();
      final settings = fxFreshSettings().copyWith(
        choicesBySource: fxDemoChoices(),
        defaultCalendarIds: {CalendarSource.google: 'google_family'},
      );
      await r.save(settings);
      final loaded = (await r.load()).valueOrNull!;
      expect(loaded.choicesBySource, fxDemoChoices());
      expect(loaded.defaultCalendarIds, {
        CalendarSource.google: 'google_family',
      });
    });

    test('V-ONB-9: coachMarkSeen round-trips and defaults to false', () async {
      final r = repo();
      expect((await r.load()).valueOrNull!.coachMarkSeen, isFalse);
      await r.save(fxFreshSettings().copyWith(coachMarkSeen: true));
      expect((await repo().load()).valueOrNull!.coachMarkSeen, isTrue);
      await r.save(fxFreshSettings());
      expect((await repo().load()).valueOrNull!.coachMarkSeen, isFalse);
    });

    test('a second save replaces the first (one row)', () async {
      final r = repo();
      await r.save(fxFreshSettings());
      await r.save(fxFreshSettings().copyWith(hasOnboarded: true));
      expect(await db.select(db.storedSettings).get(), hasLength(1));
      expect((await r.load()).valueOrNull!.hasOnboarded, isTrue);
    });

    test(
      'S-R2: completing onboarding persists across a new repository',
      () async {
        final r = repo();
        final initial = (await r.load()).valueOrNull!;
        await r.save(initial.copyWith(hasOnboarded: true));
        expect((await repo().load()).valueOrNull!.hasOnboarded, isTrue);
      },
    );

    test('a null assistedGroupId stays null', () async {
      final r = repo();
      await r.save(fxCustomSettings());
      await r.save(fxCustomSettings().copyWith(assistedGroupId: null));
      expect((await r.load()).valueOrNull!.assistedGroupId, isNull);
    });

    test('calendar choices keep each source and the extras', () async {
      final r = repo();
      final settings = fxFreshSettings().copyWith(
        choicesBySource: fxDemoChoices(),
      );
      await r.save(settings);
      final loaded = (await r.load()).valueOrNull!;
      expect(loaded.choicesBySource, fxDemoChoices());
      expect(loaded.choicesBySource[CalendarSource.google]!.extraIds, {
        'google_family',
      });
    });

    test('S-R42: calendars and permissions are not stored', () async {
      final columns = await db
          .customSelect('PRAGMA table_info(app_settings)')
          .get();
      final names = columns.map((c) => c.read<String>('name')).toSet();
      expect(names, isNot(contains('calendars')));
      expect(names.where((n) => n.contains('permission')), isEmpty);
      expect(names, isNot(contains('auto_start_navigation')));
      expect(names, isNot(contains('speak_destination')));
      expect(names, isNot(contains('siri_integration_enabled')));
      expect(names, isNot(contains('contrast_preference')));
      expect(names, isNot(contains('density_preference')));
      expect(names, isNot(contains('emphasize_places')));
      expect(names, isNot(contains('app_icon')));
    });
  });

  group('load: malformed stored values', () {
    Future<void> insertRaw({
      String mapsApp = 'googleMaps',
      String activeSource = 'google',
      String travel = 'driving',
      String theme = 'system',
      String scheme = 'earth',
      String choices = '{}',
    }) => db.customStatement(
      'INSERT INTO app_settings (maps_app, active_source, '
      'default_travel_mode, theme_preference, color_scheme, '
      'calendar_choices, use24_hour_time) VALUES (?, ?, ?, ?, ?, ?, 0)',
      [mapsApp, activeSource, travel, theme, scheme, choices],
    );

    test('unknown enum names read as the default for that field', () async {
      await insertRaw(
        mapsApp: 'bingMaps',
        activeSource: 'yahoo',
        travel: 'teleport',
        theme: 'neon',
        scheme: 'neon',
      );
      final loaded = (await repo().load()).valueOrNull!;
      expect(loaded.mapsApp, MapsAppPreference.appleMaps);
      expect(loaded.activeSource, CalendarSource.apple);
      expect(loaded.defaultTravelMode, TravelMode.driving);
      expect(loaded.themePreference, AppThemePreference.system);
      expect(loaded.colorScheme, AppColorScheme.earth);
    });

    test(
      'S-R31: an impossible stored Maps app reads as the platform default',
      () async {
        await insertRaw(mapsApp: 'appleMaps');
        final loaded = (await repo(
          platform: TargetPlatform.android,
        ).load()).valueOrNull!;
        expect(loaded.mapsApp, MapsAppPreference.googleMaps);
      },
    );

    test('S-R31: a possible stored Maps app is kept on iOS', () async {
      await insertRaw(mapsApp: 'googleMaps');
      expect(
        (await repo().load()).valueOrNull!.mapsApp,
        MapsAppPreference.googleMaps,
      );
    });

    test('Q7: a stored Apple source on Android reads as Google', () async {
      await insertRaw(activeSource: 'apple');
      final loaded = (await repo(
        platform: TargetPlatform.android,
      ).load()).valueOrNull!;
      expect(loaded.activeSource, CalendarSource.google);
    });

    test('V-SET-10: malformed default ids read as none', () async {
      for (final bad in ['{not json', '[1, 2]', '', 'null']) {
        await insertRaw();
        await db.customStatement(
          'UPDATE app_settings SET default_calendar_ids = ?',
          [bad],
        );
        final loaded = (await repo().load()).valueOrNull!;
        expect(loaded.defaultCalendarIds, isEmpty, reason: bad);
        await db.customStatement('DELETE FROM app_settings');
      }
    });

    test(
      'V-SET-10: unknown sources, non-strings and empty ids are dropped',
      () async {
        await insertRaw();
        await db.customStatement(
          'UPDATE app_settings SET default_calendar_ids = ?',
          ['{"yahoo": "x", "google": 7, "apple": "", "microsoft": "ms-1"}'],
        );
        final loaded = (await repo().load()).valueOrNull!;
        expect(loaded.defaultCalendarIds, {CalendarSource.microsoft: 'ms-1'});
      },
    );

    test('S-R43: malformed choices JSON reads as no choices', () async {
      await insertRaw(choices: '{not json');
      expect((await repo().load()).valueOrNull!.choicesBySource, isEmpty);
    });

    test('S-R43: choices of the wrong shape read as no choices', () async {
      await insertRaw(choices: '[1, 2]');
      expect((await repo().load()).valueOrNull!.choicesBySource, isEmpty);
    });

    test(
      'S-R43: an unknown source or a bad entry is skipped, the rest kept',
      () async {
        await insertRaw(
          choices:
              '{"yahoo": {"primaryId": "x", "extraIds": []},'
              ' "google": {"primaryId": 7},'
              ' "microsoft": {"primaryId": "ms_calendar", "extraIds": ["a"]}}',
        );
        final loaded = (await repo().load()).valueOrNull!;
        expect(loaded.choicesBySource.keys, [CalendarSource.microsoft]);
        expect(loaded.choicesBySource[CalendarSource.microsoft]!.extraIds, {
          'a',
        });
      },
    );
  });

  group('failures (auth and throttling do not apply: local storage only)', () {
    AppDatabase broken([String message = 'no disk']) {
      final database = AppDatabase(
        NativeDatabase.memory(setup: (_) => throw StateError(message)),
      );
      addTearDown(database.close);
      return database;
    }

    test(
      'S-R44: a failed write returns an AppFailure.storage, no throw',
      () async {
        final result = await repo(database: broken()).save(fxCustomSettings());
        expect(result.isErr, isTrue);
        expect(result.errorOrNull, isA<StorageFailure>());
      },
    );

    test('S-R6: a failed read returns an AppFailure.storage', () async {
      final result = await repo(database: broken()).load();
      expect(result.errorOrNull, isA<StorageFailure>());
    });

    test(
      'S-R6: loadOrDefaults falls back to the defaults on a read failure',
      () async {
        final settings = await repo(database: broken()).loadOrDefaults();
        expect(settings, fxFreshSettings());
        expect(settings.hasOnboarded, isFalse);
      },
    );

    test(
      'the failure keeps the exception type only, never the message',
      () async {
        final failure = (await repo(
          database: broken('secret group group_family_care'),
        ).save(fxCustomSettings())).errorOrNull!;
        expect(failure.debugMessage, isNot(contains('group_family_care')));
        expect(failure.toString(), 'StorageFailure');
      },
    );

    test('mapSettingsStorageError passes an AppFailure through', () {
      const failure = AppFailure.offline();
      expect(mapSettingsStorageError(failure), same(failure));
    });

    test('a failed first write does not fail the load', () async {
      await exec(
        'CREATE TRIGGER block_insert BEFORE INSERT ON app_settings '
        "BEGIN SELECT RAISE(ABORT, 'blocked'); END",
      );
      final result = await repo().load();
      expect(result.valueOrNull, fxFreshSettings());
      expect(await db.select(db.storedSettings).get(), isEmpty);
    });

    test('a failed load blocks saves until a later load succeeds', () async {
      await repo().save(fxCustomSettings());
      final r = repo();
      await exec('ALTER TABLE app_settings RENAME TO app_settings_x');
      expect((await r.load()).errorOrNull, isA<StorageFailure>());
      final refused = await r.save(fxFreshSettings());
      expect(refused.errorOrNull, isA<StorageFailure>());
      await exec('ALTER TABLE app_settings_x RENAME TO app_settings');
      expect(
        (await db.select(db.storedSettings).get()).single.hasOnboarded,
        fxCustomSettings().hasOnboarded,
      );
      expect((await r.load()).valueOrNull, fxCustomSettings());
      expect((await r.save(fxFreshSettings())).isOk, isTrue);
    });
  });
}
