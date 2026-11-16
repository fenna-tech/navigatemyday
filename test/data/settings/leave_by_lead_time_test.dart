// The leave-by lead time (M14-2): the choices, normalization and persistence.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/settings/drift_settings_repository.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';

import '../../fixtures/settings_fixtures.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('normalizeLeaveByLead', () {
    test('the choices are 5, 10, 15, 20 and 30 and the default is 10', () {
      expect(kLeaveByLeadChoices, [5, 10, 15, 20, 30]);
      expect(kDefaultLeaveByLeadMinutes, 10);
    });

    test('every valid choice maps to itself', () {
      for (final minutes in kLeaveByLeadChoices) {
        expect(normalizeLeaveByLead(minutes), minutes);
      }
    });

    test('an invalid value maps to 10', () {
      for (final minutes in [-5, 0, 1, 7, 12, 25, 31, 60, 1000]) {
        expect(normalizeLeaveByLead(minutes), 10, reason: '$minutes');
      }
    });
  });

  test('a fresh install has the default lead time', () {
    expect(fxFreshSettings().leaveByLeadMinutes, 10);
  });

  group('DriftSettingsRepository lead time', () {
    late AppDatabase db;

    DriftSettingsRepository repo() => DriftSettingsRepository(
      db,
      platform: TargetPlatform.iOS,
      systemUses24HourTime: () => false,
    );

    setUp(() => db = AppDatabase.inMemory());
    tearDown(() => db.close());

    test('a saved lead time is read back', () async {
      final r = repo();
      await r.load();
      await r.save(fxFreshSettings().copyWith(leaveByLeadMinutes: 20));

      expect((await repo().load()).valueOrNull!.leaveByLeadMinutes, 20);
    });

    test('a stored value that is not a choice reads as 10', () async {
      final r = repo();
      await r.load();
      await r.save(fxFreshSettings().copyWith(leaveByLeadMinutes: 15));
      await db.customStatement(
        'UPDATE app_settings SET leave_by_lead_minutes = 7',
      );

      expect((await repo().load()).valueOrNull!.leaveByLeadMinutes, 10);
    });
  });
}
