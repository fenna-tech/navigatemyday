// Settings > Navigation > Announce destination (M12, V-SET-4: the row moved
// from the long Settings page to the Navigation page). The v3 -> v4 migration is covered in
// test/data/db/app_database_migration_test.dart.
import 'dart:ui' show Tristate;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show MaterialApp;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/settings/drift_settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/settings/pages/navigation_settings_page.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/settings_fixtures.dart';
import 'support/settings_test_support.dart';

const _title = 'Announce destination';
const _subtitle = "Say where you're going before Maps opens";

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late FakeSettingsRepository repository;

  TestSettings build({bool announce = false}) {
    final settings = fxDemoSettings().copyWith(announceDestination: announce);
    repository = FakeSettingsRepository(stored: settings);
    return TestSettings(
      settings: settings,
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
  }

  Future<void> pump(WidgetTester tester, TestSettings s) async {
    await useTallSurface(tester);
    await tester.pumpWidget(s.app(const NavigationSettingsPage()));
    await tester.pumpAndSettle();
  }

  bool switchValue(WidgetTester tester) =>
      tester.widget<CupertinoSwitch>(switchInRow(_title)).value;

  group('Settings Announce destination row', () {
    testWidgetsOn('renders with its subtitle', (tester) async {
      await pump(tester, build());

      expect(find.text(_title), findsOneWidget);
      expect(find.text(_subtitle), findsOneWidget);
      expect(switchInRow(_title), findsOneWidget);
    });

    // S-R18 changed (spec 6.4): Leave-by alerts moved to Reminders, so the
    // row now closes the Navigation page, after the travel mode and Maps app.
    testWidgetsOn('sits last on the Navigation page, after the travel mode '
        'and the Maps app choices', (tester) async {
      await pump(tester, build());

      final announce = tester.getTopLeft(find.text(_title)).dy;
      expect(announce, greaterThan(tester.getTopLeft(find.text('Drive')).dy));
      expect(
        announce,
        greaterThan(tester.getTopLeft(find.text('Google Maps')).dy),
      );
      expect(find.text('Leave-by alerts'), findsNothing);
    });

    testWidgetsOn('reads as one merged toggle with title and subtitle', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, build(announce: true));

      final node = tester.getSemantics(find.text(_title));
      final data = node.getSemanticsData();
      expect(data.label, contains(_title));
      expect(data.label, contains(_subtitle));
      expect(data.flagsCollection.isToggled, Tristate.isTrue);
      handle.dispose();
    });

    testWidgetsOn('defaults to off', (tester) async {
      final s = TestSettings();
      await pump(tester, s);

      expect(s.state.announceDestination, isFalse);
      expect(switchValue(tester), isFalse);
    });

    testWidgetsOn('shows on when the setting is on', (tester) async {
      await pump(tester, build(announce: true));
      expect(switchValue(tester), isTrue);
    });

    testWidgetsOn('toggling updates the setting and persists it', (
      tester,
    ) async {
      final s = build();
      await pump(tester, s);

      await tapToggleRow(tester, find.text(_title));
      await tester.pumpAndSettle();

      expect(switchValue(tester), isTrue);
      expect(s.state.announceDestination, isTrue);
      expect(repository.saved.last.announceDestination, isTrue);

      await tapToggleRow(tester, find.text(_title));
      await tester.pumpAndSettle();

      expect(switchValue(tester), isFalse);
      expect(s.state.announceDestination, isFalse);
      expect(repository.saved.last.announceDestination, isFalse);
    });

    testWidgetsOn('toggling changes nothing else', (tester) async {
      final s = build();
      await pump(tester, s);
      final before = s.state;

      await tapToggleRow(tester, find.text(_title));
      await tester.pumpAndSettle();

      expect(s.state, before.copyWith(announceDestination: true));
      expect(s.leaveByReminders, before.leaveByReminders);
    });

    testWidgetsOn('the row stays visible and tappable at a large text scale', (
      tester,
    ) async {
      final s = build();
      await useTallSurface(tester);
      await tester.pumpWidget(
        s.scope(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2.0)),
              child: child!,
            ),
            home: const NavigationSettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_title), findsOneWidget);
      await tester.ensureVisible(find.text(_title));
      await tapToggleRow(tester, find.text(_title));
      await tester.pumpAndSettle();
      expect(s.state.announceDestination, isTrue);
    });
  });

  group('DriftSettingsRepository announceDestination', () {
    test('round-trips through the database', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      final repo = DriftSettingsRepository(
        db,
        platform: TargetPlatform.iOS,
        systemUses24HourTime: () => false,
      );

      expect((await repo.load()).valueOrNull!.announceDestination, isFalse);

      await repo.save(
        (await repo.load()).valueOrNull!.copyWith(announceDestination: true),
      );
      expect((await repo.load()).valueOrNull!.announceDestination, isTrue);

      await repo.save(
        (await repo.load()).valueOrNull!.copyWith(announceDestination: false),
      );
      expect((await repo.load()).valueOrNull!.announceDestination, isFalse);
    });
  });
}
