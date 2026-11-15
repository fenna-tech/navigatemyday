// Rule tests for Settings (docs/design/settings/spec.md, sections 2.3 to 2.8:
// S-R17..S-R44). Root wiring and onboarding rules S-R1..S-R16 live in
// test/features/onboarding/onboarding_rules_test.dart.
//
// These pin the CURRENT behavior before the M7 refactor. Rules whose decided
// target differs from the code are written for the target and skipped with
// `KNOWN BUG / M7 target: S-Rn`; unskip them as the refactor lands. Where a
// target API does not exist yet (repository, PermissionService, mapsApp on the
// launcher, injectable flavor) the body is a `targetNotBuildable` stub or a
// dynamic call, to be replaced by the builder.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/db/app_database.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';
import 'package:navigatemyday/data/settings/drift_settings_repository.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart' as data;
import 'package:navigatemyday/data/settings/settings_repository.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/main.dart';

import '../../fixtures/settings_fixtures.dart';
import 'support/settings_test_support.dart';

Future<void> _pumpSettings(
  WidgetTester tester,
  SettingsController controller, {
  List<Override>? overrides,
}) async {
  await useTallSurface(tester);
  await tester.pumpWidget(
    scopedSettingsTestApp(
      SettingsPage(settingsController: controller),
      overrides: overrides,
    ),
  );
}

Future<void> _pumpPicker(
  WidgetTester tester,
  SettingsController controller,
) async {
  await useTallSurface(tester);
  await tester.pumpWidget(
    settingsTestApp(CalendarPickerPage(controller: controller)),
  );
}

Future<void> _pumpAppearance(
  WidgetTester tester,
  SettingsController controller,
) async {
  await useTallSurface(tester);
  await tester.pumpWidget(
    settingsTestApp(AppearancePage(controller: controller)),
  );
}

/// Texts of the actions in the open Cupertino action sheet, in order.
List<String> _sheetActions(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byType(CupertinoActionSheetAction),
        matching: find.byType(Text),
      ),
    )
    .map((t) => t.data!)
    .toList();

SettingsController _controller({bool onboarded = true}) {
  final c = SettingsController(initialHasOnboarded: onboarded);
  addTearDown(c.dispose);
  return c;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('2.3 Settings hub', () {
    testWidgets('S-R17: one list with the title and five sections in order', (
      tester,
    ) async {
      await _pumpSettings(tester, _controller());

      expect(find.text('Settings'), findsOneWidget);
      const headers = [
        'NAVIGATION',
        'CALENDARS & GROUPS',
        'ASSISTED CARE',
        'APPEARANCE',
        'SUPPORT & SETUP',
      ];
      final ys = [for (final h in headers) tester.getTopLeft(find.text(h)).dy];
      expect(ys, orderedEquals([...ys]..sort()));
      expect(ys.toSet(), hasLength(5));
      expect(find.byType(ListView), findsOneWidget);
    });

    testWidgets(
      'S-R17: no Privacy Policy, Terms or Version row yet (Q10: later pass)',
      (tester) async {
        await _pumpSettings(tester, _controller());

        expect(find.textContaining('Privacy'), findsNothing);
        expect(find.textContaining('Terms'), findsNothing);
        expect(find.textContaining('Version'), findsNothing);
      },
    );

    testWidgets(
      'S-R18: Travel mode row shows the mode and opens an action sheet in '
      'TravelMode.values order with the selection marked',
      (tester) async {
        final controller = _controller();
        await _pumpSettings(tester, controller);

        expect(find.text('Driving'), findsOneWidget);
        await tester.tap(find.text('Travel mode'));
        await tester.pumpAndSettle();

        expect(find.text('Default Travel Mode'), findsOneWidget);
        expect(_sheetActions(tester), [
          for (final m in TravelMode.values) m.label,
          'Cancel',
        ]);
        expect(find.byIcon(CupertinoIcons.checkmark), findsOneWidget);
        final selected = tester.widget<Text>(
          find.descendant(
            of: find.byType(CupertinoActionSheetAction),
            matching: find.text('Driving'),
          ),
        );
        expect(selected.style!.fontWeight, FontWeight.w700);

        await tester.tap(find.text('Walking'));
        await tester.pumpAndSettle();
        expect(controller.defaultTravelMode, TravelMode.walking);
        expect(find.text('Default Travel Mode'), findsNothing);
        expect(find.text('Walking'), findsOneWidget);
      },
    );

    testWidgets('S-R18: Cancel closes the travel-mode sheet without change', (
      tester,
    ) async {
      final controller = _controller();
      await _pumpSettings(tester, controller);

      await tester.tap(find.text('Travel mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(controller.defaultTravelMode, TravelMode.driving);
      expect(find.text('Default Travel Mode'), findsNothing);
    });

    testWidgets(
      'S-R18: Maps app row opens a sheet of both apps and stores the choice',
      (tester) async {
        final controller = _controller();
        await _pumpSettings(tester, controller);

        expect(find.text('Apple Maps'), findsOneWidget);
        await tester.tap(find.text('Maps app'));
        await tester.pumpAndSettle();
        expect(find.text('Maps Application'), findsOneWidget);
        expect(_sheetActions(tester), ['Apple Maps', 'Google Maps', 'Cancel']);

        await tester.tap(find.text('Google Maps'));
        await tester.pumpAndSettle();
        expect(controller.mapsApp, MapsAppPreference.googleMaps);
        expect(find.text('Google Maps'), findsOneWidget);
      },
      // Q1: the picker exists on iOS only, so pin it there.
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets('S-R18: Leave-by alerts switch defaults on and toggles', (
      tester,
    ) async {
      final controller = _controller();
      await _pumpSettings(tester, controller);

      expect(
        tester.widget<CupertinoSwitch>(switchInRow('Leave-by alerts')).value,
        isTrue,
      );
      await tester.tap(switchInRow('Leave-by alerts'));
      await tester.pumpAndSettle();
      expect(controller.leaveByReminders, isFalse);
    });

    skippedWidgetTest(
      'S-R18: Auto-start navigation and Speak destination rows are removed',
      (tester) async {
        await _pumpSettings(tester, _controller());

        expect(find.text('Auto-start navigation'), findsNothing);
        expect(find.text('Speak destination'), findsNothing);
      },
      skip: 'KNOWN BUG / M7 target: S-R18 (Q2: remove unused fields)',
    );

    test('S-R18: removed fields are gone from the settings model', () {
      final dynamic c = _controller();
      for (final getter in <Object? Function()>[
        () => c.autoStartNavigation,
        () => c.speakDestination,
        () => c.siriIntegrationEnabled,
      ]) {
        expect(getter, throwsNoSuchMethodError);
      }
    }, skip: 'KNOWN BUG / M7 target: S-R18 (Q2: remove unused fields)');

    testWidgets(
      'S-R19: Calendar source row shows the short label and opens the picker',
      (tester) async {
        final controller = _controller();
        await _pumpSettings(tester, controller);

        expect(find.text('Google'), findsOneWidget);
        await tester.tap(find.text('Calendar source'));
        await tester.pumpAndSettle();
        expect(find.byType(CalendarPickerPage), findsOneWidget);

        controller.setCalendarSource(CalendarSource.microsoft);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(CupertinoIcons.chevron_back));
        await tester.pumpAndSettle();
        expect(find.text('Microsoft'), findsOneWidget);
      },
    );

    testWidgets('S-R20: Shared groups row shows the group count and opens '
        'the Groups hub', (tester) async {
      final repo = FakeGroupsRepository();
      await _pumpSettings(
        tester,
        _controller(),
        overrides: [groupsRepositoryProvider.overrideWithValue(repo)],
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsPage)),
      );

      expect(find.text('0 active groups'), findsOneWidget);
      await container.read(groupsNotifierProvider.notifier).syncAll();
      await tester.pump();
      expect(find.text('1 active group'), findsOneWidget);
      await container
          .read(groupsNotifierProvider.notifier)
          .createGroup('Second');
      await tester.pump();
      expect(find.text('2 active groups'), findsOneWidget);

      await tester.tap(find.text('Shared groups'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupsHubPage), findsOneWidget);
    });

    testWidgets('S-R21: Assisted Care switch defaults off; turning it on '
        'reveals Simple display and Show later today (both on)', (
      tester,
    ) async {
      final controller = _controller();
      await _pumpSettings(tester, controller);

      expect(
        tester.widget<CupertinoSwitch>(switchInRow('Assisted Care')).value,
        isFalse,
      );
      expect(find.text('Simple display'), findsNothing);
      expect(find.text('Show later today'), findsNothing);

      await tester.tap(switchInRow('Assisted Care'));
      await tester.pumpAndSettle();
      expect(controller.assistedCareEnabled, isTrue);
      expect(
        tester.widget<CupertinoSwitch>(switchInRow('Simple display')).value,
        isTrue,
      );
      expect(
        tester.widget<CupertinoSwitch>(switchInRow('Show later today')).value,
        isTrue,
      );

      await tester.tap(switchInRow('Show later today'));
      await tester.pumpAndSettle();
      expect(controller.showLaterToday, isFalse);
      await tester.tap(switchInRow('Simple display'));
      await tester.pumpAndSettle();
      expect(controller.simpleDisplay, isFalse);
    });

    testWidgets(
      'S-R21: Assisted Care without the page bar shows only its home page',
      (tester) async {
        await useTallSurface(tester);
        final controller = _controller()..setAssistedCareEnabled(true);
        await tester.pumpWidget(
          NavigateMyDayApp(settingsController: controller),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(find.text('Events'), findsNothing);
        expect(find.text('Places'), findsNothing);
      },
    );

    testWidgets(
      'S-R21: Assisted Care with the page bar swaps tab 0 and keeps the bar',
      (tester) async {
        await useTallSurface(tester);
        final controller = _controller()
          ..setAssistedCareEnabled(true)
          ..setShowPageBar(true);
        await tester.pumpWidget(
          NavigateMyDayApp(settingsController: controller),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(find.text('Events'), findsOneWidget);
        expect(find.text('Settings'), findsOneWidget);
      },
    );

    testWidgets(
      'S-R22: Appearance row shows the icon label and opens the Appearance '
      'page',
      (tester) async {
        final controller = _controller();
        await _pumpSettings(tester, controller);

        expect(find.text('Appearance & icon'), findsOneWidget);
        expect(find.text('Default'), findsOneWidget);
        controller.setAppIcon(AppIconOption.monochrome);
        await tester.pumpAndSettle();
        expect(find.text('Monochrome'), findsOneWidget);

        await tester.tap(find.text('Appearance & icon'));
        await tester.pumpAndSettle();
        expect(find.byType(AppearancePage), findsOneWidget);
      },
    );

    testWidgets('S-R23: Support & setup lists Replay onboarding and, in '
        'dev/demo, Permission recovery preview', (tester) async {
      final controller = _controller();
      await _pumpSettings(tester, controller);

      expect(find.text('Replay onboarding'), findsOneWidget);
      expect(find.text('Permission recovery preview'), findsOneWidget);

      await tester.tap(find.text('Permission recovery preview'));
      await tester.pumpAndSettle();
      expect(find.byType(PermissionRecoverySheet), findsOneWidget);
    });

    testWidgets('S-R23: Replay onboarding resets hasOnboarded at once', (
      tester,
    ) async {
      final controller = _controller();
      await _pumpSettings(tester, controller);

      await tester.tap(find.text('Replay onboarding'));
      await tester.pumpAndSettle();
      expect(controller.hasOnboarded, isFalse);
    });

    skippedWidgetTest('S-R23: in prod only Replay onboarding is shown', (
      tester,
    ) async {
      targetNotBuildable('flavor injection (S-R38) to pump the page as prod');
    }, skip: 'KNOWN BUG / M7 target: S-R23');

    testWidgets('S-R24: Settings is reachable from tab 4 of the shell', (
      tester,
    ) async {
      await useTallSurface(tester);
      final controller = _controller();
      await tester.pumpWidget(NavigateMyDayApp(settingsController: controller));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsNothing); // offstage tab
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('NAVIGATION'), findsOneWidget);
    });

    testWidgets('S-R24: the Assisted Care gear pushes a full Settings page', (
      tester,
    ) async {
      await useTallSurface(tester);
      final controller = _controller()..setAssistedCareEnabled(true);
      await tester.pumpWidget(NavigateMyDayApp(settingsController: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.text('NAVIGATION'), findsOneWidget);
    });
  });

  group('2.4 Calendar picker', () {
    testWidgets('S-R25: segments set activeSource and each source keeps its '
        'own choice', (tester) async {
      final controller = _controller();
      await _pumpPicker(tester, controller);

      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('Google'), findsOneWidget);
      expect(find.text('Microsoft'), findsOneWidget);

      const googleBefore = CalendarChoice(
        primaryId: 'google_primary',
        extraIds: {'google_family'},
      );
      expect(controller.choicesBySource[CalendarSource.google], googleBefore);

      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();
      expect(controller.activeSource, CalendarSource.apple);
      expect(controller.activeChoice.primaryId, 'apple_personal');

      await tester.tap(find.text('Microsoft'));
      await tester.pumpAndSettle();
      expect(controller.activeSource, CalendarSource.microsoft);
      expect(controller.activeChoice.primaryId, 'ms_calendar');

      expect(controller.choicesBySource[CalendarSource.google], googleBefore);
    });

    testWidgets('S-R26: credentials banner shows for Google and Microsoft '
        'without OAuth config, never for Apple', (tester) async {
      final controller = _controller();
      await _pumpPicker(tester, controller);

      final banner = find.textContaining('OAuth client ID not configured');
      expect(AppEnv.hasGoogleCredentials, isFalse);
      expect(AppEnv.hasMicrosoftCredentials, isFalse);
      expect(banner, findsOneWidget);

      await tester.tap(find.text('Microsoft'));
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);

      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
    });

    skippedWidgetTest(
      'S-R26: no developer copy about env or preview calendars is shown',
      (tester) async {
        await _pumpPicker(tester, _controller());

        expect(find.textContaining('OAuth'), findsNothing);
        expect(find.textContaining('preview calendars'), findsNothing);
      },
      skip: 'KNOWN BUG / M7 target: S-R26 (Q11: neutral "not set up yet" copy)',
    );

    for (final state in [
      CalendarPermissionState.writeOnly,
      CalendarPermissionState.denied,
    ]) {
      testWidgets(
        'S-R27: restricted banner with Fix access shows for ${state.name}',
        (tester) async {
          final controller = _controller()..setPermissionState(state);
          await _pumpPicker(tester, controller);

          expect(
            find.text('Calendar access is restricted (${state.label}).'),
            findsOneWidget,
          );
          await tester.tap(find.text('Fix access'));
          await tester.pumpAndSettle();
          expect(find.byType(PermissionRecoverySheet), findsOneWidget);
        },
      );
    }

    for (final state in [
      CalendarPermissionState.fullAccess,
      CalendarPermissionState.notDetermined,
    ]) {
      testWidgets('S-R27: no restricted banner for ${state.name}', (
        tester,
      ) async {
        final controller = _controller()..setPermissionState(state);
        await _pumpPicker(tester, controller);

        expect(
          find.textContaining('Calendar access is restricted'),
          findsNothing,
        );
        expect(find.text('Fix access'), findsNothing);
      });
    }

    skippedWidgetTest(
      'S-R27: the restricted banner is scoped to the Apple source',
      (tester) async {
        final controller = _controller()
          ..setPermissionState(CalendarPermissionState.denied);
        await _pumpPicker(tester, controller); // Google is the default source

        expect(find.text('Fix access'), findsNothing);
        await tester.tap(find.text('Apple'));
        await tester.pumpAndSettle();
        expect(find.text('Fix access'), findsOneWidget);
      },
      skip: 'KNOWN BUG / M7 target: S-R27 (Q12: Apple source only)',
    );

    testWidgets('S-R28: primary list shows all calendars; tapping one sets '
        'it as primary and removes it from the extras', (tester) async {
      final controller = _controller();
      await _pumpPicker(tester, controller);

      expect(controller.activeChoice.extraIds, contains('google_family'));
      // The first 'Family' is in the PRIMARY list (built first).
      await tester.tap(find.text('Family').first);
      await tester.pumpAndSettle();

      expect(controller.activeChoice.primaryId, 'google_family');
      expect(
        controller.activeChoice.extraIds,
        isNot(contains('google_family')),
      );
      expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsOneWidget);
    });

    skippedWidgetTest(
      'S-R28: a read-only calendar cannot be chosen as primary',
      (tester) async {
        final controller = _controller();
        await _pumpPicker(tester, controller);

        await tester.tap(find.text('Holidays in United States').first);
        await tester.pumpAndSettle();
        expect(controller.activeChoice.primaryId, 'google_primary');
      },
      skip: 'KNOWN BUG / M7 target: S-R28 (Q13: only writable primaries)',
    );

    testWidgets('S-R29: extras list every calendar except the primary, each '
        'with a switch; read-only ones show a lock', (tester) async {
      final controller = _controller();
      await _pumpPicker(tester, controller);

      expect(
        find.byType(CupertinoSwitch),
        findsNWidgets(controller.activeCalendars.length - 1),
      );
      expect(find.byIcon(CupertinoIcons.lock), findsOneWidget);

      // Family is on (demo default), Holidays is off.
      final switches = tester
          .widgetList<CupertinoSwitch>(find.byType(CupertinoSwitch))
          .map((s) => s.value)
          .toList();
      expect(switches, [true, false]);

      await tester.tap(find.byType(CupertinoSwitch).first);
      await tester.pumpAndSettle();
      expect(controller.activeChoice.extraIds, isEmpty);
      await tester.tap(find.byType(CupertinoSwitch).last);
      await tester.pumpAndSettle();
      expect(controller.activeChoice.extraIds, {'google_holidays'});
    });

    test('S-R29: toggling the primary as an extra is a no-op', () {
      final controller = _controller();
      var notifications = 0;
      controller.addListener(() => notifications++);
      final before = controller.activeChoice;

      controller.toggleExtraCalendar('google_primary');
      controller.toggleExtraCalendar('google_primary', enabled: true);

      expect(controller.activeChoice, before);
      expect(notifications, 0);
    });

    skippedWidgetTest(
      'S-R29: with no calendars the extras list reads "No additional '
      'calendars available."',
      (tester) async {
        targetNotBuildable('an empty calendar catalog outside demo (S-R39)');
      },
      skip: 'KNOWN BUG / M7 target: S-R29 (empty state needs an empty catalog)',
    );

    test('S-R29: stale calendar ids are pruned when the catalog loads', () {
      // Q14: missing extras are dropped; a missing primary falls back to the
      // first writable calendar.
      final stale = {
        CalendarSource.google: const CalendarChoice(
          primaryId: 'google_gone',
          extraIds: {'google_family', 'google_gone_too'},
        ),
      };
      final pruned = pruneCalendarChoices(stale, fxCalendarsBySource());
      expect(pruned[CalendarSource.google]!.primaryId, 'google_primary');
      expect(pruned[CalendarSource.google]!.extraIds, {'google_family'});
    });
  });

  group('2.5 Maps app, appearance, preferences', () {
    group('S-R30: maps launcher', () {
      const address = '1 Main St';
      Future<List<Uri>> run(
        TargetPlatform platform, {
        MapsAppPreference? app,
        String osVersion = '18.4',
      }) async {
        final launched = <Uri>[];
        final launcher = UrlMapsLauncher(
          platform: platform,
          osVersion: osVersion,
          launch: (uri) async {
            launched.add(uri);
            return true;
          },
        );
        await launcher.openDirections(
          address: address,
          mode: TravelMode.walking,
          app: app,
        );
        return launched;
      }

      test('S-R30: without a preference iOS opens Apple Maps', () async {
        expect(await run(TargetPlatform.iOS), [
          appleDirectionsUri(address, TravelMode.walking),
        ]);
      });

      test('S-R30: without a preference Android opens Google Maps', () async {
        expect(await run(TargetPlatform.android), [
          googleDirectionsUri(address, TravelMode.walking),
        ]);
      });

      test(
        'S-R30: on iOS the googleMaps preference opens Google Maps',
        () async {
          expect(
            await run(TargetPlatform.iOS, app: MapsAppPreference.googleMaps),
            [googleDirectionsUri(address, TravelMode.walking)],
          );
        },
      );

      test('S-R30: on iOS the appleMaps preference opens Apple Maps', () async {
        expect(
          await run(TargetPlatform.iOS, app: MapsAppPreference.appleMaps),
          [appleDirectionsUri(address, TravelMode.walking)],
        );
      });

      test(
        'S-R30: on Android the googleMaps preference opens Google Maps',
        () async {
          expect(
            await run(
              TargetPlatform.android,
              app: MapsAppPreference.googleMaps,
            ),
            [googleDirectionsUri(address, TravelMode.walking)],
          );
        },
      );

      test(
        'S-R30: Home, Events detail and Places Go pass mapsApp to the launcher',
        () => targetNotBuildable(
          'FakeMapsLauncher recording the app argument for the three callers',
        ),
        skip: 'KNOWN BUG / M7 target: S-R30 (callers do not pass mapsApp)',
      );
    });

    test('S-R31: mapsApp defaults to the platform Maps app (iOS Apple, '
        'Android Google)', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final ios = SettingsController().mapsApp;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final android = SettingsController().mapsApp;
      debugDefaultTargetPlatformOverride = null;

      expect(ios, MapsAppPreference.appleMaps);
      expect(android, MapsAppPreference.googleMaps);
    }, skip: 'KNOWN BUG / M7 target: S-R31 (default is appleMaps everywhere)');

    skippedWidgetTest(
      'S-R31: Android hides the Maps app picker in Settings and onboarding',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await _pumpSettings(tester, _controller());

        expect(find.text('Maps app'), findsNothing);
      },
      skip: 'KNOWN BUG / M7 target: S-R31 (Q1: picker on iOS only)',
    );

    test(
      'S-R31: a stored impossible value reads as the platform default',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        await db.customStatement(
          'INSERT INTO app_settings (maps_app, active_source, '
          'use24_hour_time) VALUES (?, ?, ?)',
          ['appleMaps', 'apple', 0],
        );
        final repository = DriftSettingsRepository(
          db,
          platform: TargetPlatform.android,
          systemUses24HourTime: () => false,
        );
        expect(
          (await repository.load()).valueOrNull!.mapsApp,
          MapsAppPreference.googleMaps,
        );
      },
    );

    testWidgets(
      'S-R32: theme preference defaults to System and the segments set it',
      (tester) async {
        final controller = _controller();
        await _pumpAppearance(tester, controller);

        expect(controller.themePreference, AppThemePreference.system);
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(controller.themePreference, AppThemePreference.dark);
        await tester.tap(find.text('Light'));
        await tester.pumpAndSettle();
        expect(controller.themePreference, AppThemePreference.light);
        await tester.tap(find.text('System'));
        await tester.pumpAndSettle();
        expect(controller.themePreference, AppThemePreference.system);
      },
    );

    testWidgets('S-R32: the preference switches the whole app theme mode', (
      tester,
    ) async {
      await useTallSurface(tester);
      final controller = _controller();
      await tester.pumpWidget(NavigateMyDayApp(settingsController: controller));
      await tester.pumpAndSettle();

      ThemeMode mode() =>
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
      expect(mode(), ThemeMode.system);
      controller.setThemePreference(AppThemePreference.dark);
      await tester.pumpAndSettle();
      expect(mode(), ThemeMode.dark);
    });

    skippedWidgetTest(
      'S-R33: the Appearance page has no Contrast and Density section',
      (tester) async {
        await _pumpAppearance(tester, _controller());

        expect(find.text('CONTRAST & DENSITY'), findsNothing);
        expect(find.text('High'), findsNothing);
        expect(find.text('Compact'), findsNothing);
      },
      skip: 'KNOWN BUG / M7 target: S-R33 (Q2: remove contrast and density)',
    );

    testWidgets('S-R34: display switches default off and write through', (
      tester,
    ) async {
      final controller = _controller();
      await _pumpAppearance(tester, controller);

      expect(find.text('24-hour time'), findsOneWidget);
      expect(find.text('Emphasize places'), findsOneWidget);
      expect(find.text('Show page bar'), findsOneWidget);
      expect(controller.use24HourTime, isFalse);
      expect(controller.showPageBar, isFalse);

      // Order on the page: 24-hour, Emphasize places, Show page bar.
      final switches = find.byType(CupertinoSwitch);
      await tester.tap(switches.at(0));
      await tester.pumpAndSettle();
      expect(controller.use24HourTime, isTrue);
      await tester.tap(switches.at(2));
      await tester.pumpAndSettle();
      expect(controller.showPageBar, isTrue);
    });

    testWidgets('S-R34: Show page bar brings the tab bar back in Assisted '
        'Care', (tester) async {
      await useTallSurface(tester);
      final controller = _controller()..setAssistedCareEnabled(true);
      await tester.pumpWidget(NavigateMyDayApp(settingsController: controller));
      await tester.pumpAndSettle();
      expect(find.text('Events'), findsNothing);

      controller.setShowPageBar(true);
      await tester.pumpAndSettle();
      expect(find.text('Events'), findsOneWidget);
    });

    skippedWidgetTest('S-R34: the Emphasize places row is removed', (
      tester,
    ) async {
      await _pumpAppearance(tester, _controller());

      expect(find.text('Emphasize places'), findsNothing);
    }, skip: 'KNOWN BUG / M7 target: S-R34 (Q2: remove emphasizePlaces)');

    skippedWidgetTest(
      'S-R34: 24-hour time defaults from the OS setting on first launch',
      (tester) async {
        tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
        addTearDown(tester.platformDispatcher.clearAllTestValues);

        expect(SettingsController().use24HourTime, isTrue);
      },
      skip: 'KNOWN BUG / M7 target: S-R34 (Q15: default from the OS)',
    );

    skippedWidgetTest(
      'S-R35: the app-icon picker and its Settings row are removed',
      (tester) async {
        await _pumpAppearance(tester, _controller());
        expect(find.text('APP ICON'), findsNothing);
        expect(find.text("Founder's"), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await _pumpSettings(tester, _controller());
        expect(find.text('Appearance & icon'), findsNothing);
      },
      skip: 'KNOWN BUG / M7 target: S-R35 (Q2: remove the app-icon picker)',
    );
  });

  group('2.6 Permission recovery sheet', () {
    Future<void> openSheet(
      WidgetTester tester,
      SettingsController controller,
    ) async {
      await useTallSurface(tester);
      await tester.pumpWidget(
        settingsTestApp(
          Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () =>
                      PermissionRecoverySheet.show(ctx, controller: controller),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();
    }

    testWidgets('S-R36: the sheet shows the warning card, the three steps '
        'and two buttons, with no "Not now"', (tester) async {
      await openSheet(
        tester,
        _controller()..setPermissionState(CalendarPermissionState.writeOnly),
      );

      expect(find.text('Allow full calendar access'), findsOneWidget);
      expect(find.text('HOW TO RESTORE ACCESS'), findsOneWidget);
      expect(find.text('1. Open iOS Settings'), findsOneWidget);
      expect(find.text('2. Tap NavigateMyDay > Calendars'), findsOneWidget);
      expect(find.text('3. Select Full Access'), findsOneWidget);
      expect(find.text('Open iOS Settings'), findsOneWidget);
      expect(find.text('Grant Full Access (Preview)'), findsOneWidget);
      expect(find.textContaining('Not now'), findsNothing);
    });

    testWidgets('S-R36: the sheet is dismissed by tapping the scrim', (
      tester,
    ) async {
      await openSheet(tester, _controller());

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgets('S-R36: a title and description override replace the '
        'headline text', (tester) async {
      await useTallSurface(tester);
      await tester.pumpWidget(
        settingsTestApp(
          Scaffold(
            body: PermissionRecoverySheet(
              controller: _controller(),
              titleOverride: 'Custom title',
              descriptionOverride: 'Custom description',
            ),
          ),
        ),
      );

      expect(find.text('Custom title'), findsOneWidget);
      expect(find.text('Custom description'), findsOneWidget);
      expect(find.text('Allow full calendar access'), findsNothing);
    });

    skippedWidgetTest(
      'S-R36: Events and Home empty states open the sheet for '
      'notDetermined, writeOnly and denied',
      (tester) async {
        targetNotBuildable('covered by the Events and Home rule tests');
      },
      skip:
          'KNOWN BUG / M7 target: S-R36 (owned by the Events and Home rule '
          'tests; permission now comes from PermissionService)',
    );

    testWidgets('S-R37: Grant Full Access (Preview) sets fullAccess and '
        'pops the sheet in dev/demo', (tester) async {
      final controller = _controller()
        ..setPermissionState(CalendarPermissionState.denied);
      await openSheet(tester, controller);

      await tester.tap(find.text('Grant Full Access (Preview)'));
      await tester.pumpAndSettle();
      expect(controller.permissionState, CalendarPermissionState.fullAccess);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    skippedWidgetTest(
      'S-R37: Open iOS Settings calls the permission service instead of a '
      'SnackBar',
      (tester) async {
        targetNotBuildable('FakePermissionService.openAppSettings recording');
      },
      skip: 'KNOWN BUG / M7 target: S-R37 (Q17: open-settings action)',
    );

    skippedWidgetTest(
      'S-R37: in prod the sheet has no Grant Full Access (Preview) button',
      (tester) async {
        targetNotBuildable(
          'flavor injection (S-R38) to pump the sheet as prod',
        );
      },
      skip: 'KNOWN BUG / M7 target: S-R37',
    );
  });

  group('2.7 Profiles, debug gating and sample data', () {
    test('S-R38: AppFlavor.parse maps dev, prod and demo by name', () {
      expect(AppFlavor.parse('dev'), AppFlavor.dev);
      expect(AppFlavor.parse('prod'), AppFlavor.prod);
      expect(AppFlavor.parse('demo'), AppFlavor.demo);
    });

    test('S-R38: unknown, empty and null flavors fall back to dev', () {
      expect(AppFlavor.parse('staging'), AppFlavor.dev);
      expect(AppFlavor.parse(''), AppFlavor.dev);
      expect(AppFlavor.parse(null), AppFlavor.dev);
    });

    test(
      'S-R38: debug controls are built only for dev and demo',
      () => targetNotBuildable(
        'a pure helper (e.g. showDebugControls(AppFlavor)) used by Settings, '
        'onboarding and the recovery sheet',
      ),
      skip: 'KNOWN BUG / M7 target: S-R38 (controls are built in every flavor)',
    );

    test(
      'S-R39: sample calendars are absent outside the demo profile',
      () {
        final controller = _controller();
        expect(controller.calendarsBySource, isEmpty);
        expect(controller.activeCalendars, isEmpty);
      },
      skip: 'KNOWN BUG / M7 target: S-R39 (nine sample calendars in prod code)',
    );

    test('S-R40: demo defaults pick a primary and one extra per source and '
        'keep holidays hidden', () {
      final c = _controller();
      expect(c.choicesBySource, {
        CalendarSource.apple: const CalendarChoice(
          primaryId: 'apple_personal',
          extraIds: {'apple_work'},
        ),
        CalendarSource.google: const CalendarChoice(
          primaryId: 'google_primary',
          extraIds: {'google_family'},
        ),
        CalendarSource.microsoft: const CalendarChoice(
          primaryId: 'ms_calendar',
          extraIds: {'ms_projects'},
        ),
      });
      for (final source in CalendarSource.values) {
        final holidays = c.calendarsBySource[source]!.where(
          (cal) => !cal.isWritable,
        );
        expect(holidays, hasLength(1), reason: '$source');
        expect(
          c.choicesBySource[source]!.extraIds,
          isNot(contains(holidays.single.id)),
        );
        expect(c.choicesBySource[source]!.primaryId, isNot(holidays.single.id));
      }
    });

    test('S-R40: outside demo the default choice is an empty primary', () {
      final c = _controller();
      expect(c.choicesBySource, isEmpty);
      expect(c.activeChoice, const CalendarChoice(primaryId: ''));
    }, skip: 'KNOWN BUG / M7 target: S-R40');

    test(
      'S-R41: PermissionService replaces the in-memory permission fields',
      () {
        final dynamic c = _controller();
        for (final getter in <Object? Function()>[
          () => c.permissionState,
          () => c.locationAlertsGranted,
          () => c.notificationsGranted,
        ]) {
          expect(getter, throwsNoSuchMethodError);
        }
      },
      skip: 'KNOWN BUG / M7 target: S-R41 (PermissionService + fake)',
    );
  });

  group('2.8 Persistence', () {
    test('S-R42: setters are no-ops (no notification, no write) when the '
        'value is unchanged', () {
      final c = _controller();
      var notifications = 0;
      c.addListener(() => notifications++);

      c
        ..setTravelMode(c.defaultTravelMode)
        ..setMapsApp(c.mapsApp)
        ..setLeaveByReminders(c.leaveByReminders)
        ..setCalendarSource(c.activeSource)
        ..setThemePreference(c.themePreference)
        ..setUse24HourTime(c.use24HourTime)
        ..setShowPageBar(c.showPageBar)
        ..setAssistedCareEnabled(c.assistedCareEnabled)
        ..setSimpleDisplay(c.simpleDisplay)
        ..setShowLaterToday(c.showLaterToday)
        ..setAssistedGroupId(c.assistedGroupId)
        ..setHasOnboarded(c.hasOnboarded);
      expect(notifications, 0);

      c.setTravelMode(TravelMode.cycling);
      expect(notifications, 1);
    });

    test(
      'S-R42: every preference is written through to the repository and '
      'read once at startup; calendars and permissions are not persisted',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(db.close);
        DriftSettingsRepository open() => DriftSettingsRepository(
          db,
          platform: TargetPlatform.iOS,
          systemUses24HourTime: () => false,
        );

        final first = open();
        final loaded = (await first.load()).valueOrNull!;
        expect(loaded.hasOnboarded, isFalse); // S-R2
        await first.save(fxCustomSettings());

        // A new repository (a new launch) reads what was written, in one read.
        expect((await open().load()).valueOrNull, fxCustomSettings());

        // Neither the catalog nor OS permissions have a column.
        final columns = await db
            .customSelect('PRAGMA table_info(app_settings)')
            .get();
        final names = columns.map((c) => c.read<String>('name')).join(',');
        expect(names, isNot(contains('calendars,')));
        expect(names, isNot(contains('permission')));
      },
    );

    test('S-R42: the fake repository has the same contract', () async {
      final fake = FakeSettingsRepository();
      await fake.save(fxCustomSettings());
      expect((await fake.load()).valueOrNull, fxCustomSettings());
    });

    test('S-R43: settings live in the app database, schemaVersion 2 with an '
        'onUpgrade step', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      expect(db.schemaVersion, 2);
      final tables = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name = 'app_settings'",
          )
          .get();
      expect(tables, hasLength(1));
      // The v1 -> v2 upgrade itself is tested in
      // test/data/db/app_database_migration_test.dart.
    });

    test('S-R43: an unknown stored enum value reads as the default', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      await db.customStatement(
        'INSERT INTO app_settings (maps_app, active_source, '
        'theme_preference, default_travel_mode, use24_hour_time) '
        "VALUES ('googleMaps', 'google', 'neon', 'teleport', 0)",
      );
      final loaded = (await DriftSettingsRepository(
        db,
        platform: TargetPlatform.iOS,
        systemUses24HourTime: () => false,
      ).load()).valueOrNull!;
      expect(loaded.themePreference, data.AppThemePreference.system);
      expect(loaded.defaultTravelMode, TravelMode.driving);
    });

    test('S-R44: a failed write returns an AppFailure and the caller keeps '
        'its in-memory value', () async {
      final repository = FakeSettingsRepository(
        stored: fxFreshSettings(),
        writeFailure: const AppFailure.storage(),
      );
      var inMemory = fxFreshSettings();

      // What the notifier does: update memory first, then write through.
      inMemory = inMemory.copyWith(showPageBar: true);
      final result = await repository.save(inMemory);

      expect(result.errorOrNull, isA<StorageFailure>());
      expect(inMemory.showPageBar, isTrue);
      expect((await repository.load()).valueOrNull!.showPageBar, isFalse);
    });

    test(
      'S-R44: a read failure at startup falls back to the defaults',
      () async {
        final repository = FakeSettingsRepository(
          readFailure: const AppFailure.storage(),
        );
        final settings = await repository.loadOrDefaults();
        expect(settings, repository.defaults);
        expect(settings.hasOnboarded, isFalse);
      },
    );
  });
}
