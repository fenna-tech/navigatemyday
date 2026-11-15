// Rule tests for root wiring and onboarding (docs/design/settings/spec.md,
// sections 2.1 and 2.2: S-R1..S-R16). Settings rules S-R17+ live in
// test/features/settings/settings_rules_test.dart.
//
// These pin the CURRENT behavior before the M7 refactor. Rules whose decided
// target differs from the code are written for the target and skipped with
// `KNOWN BUG / M7 target: S-Rn`; unskip them as the refactor lands.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/settings_fixtures.dart';
import '../settings/support/settings_test_support.dart';

Future<void> _pumpFlow(
  WidgetTester tester,
  TestSettings controller, {
  VoidCallback? onJoinGroup,
}) async {
  await useTallSurface(tester);
  await tester.pumpWidget(
    controller.app(OnboardingFlow(onJoinGroup: onJoinGroup)),
  );
}

Future<void> _continue(WidgetTester tester, [int times = 1]) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }
}

int _shellTabIndex(WidgetTester tester) => tester
    .widget<IndexedStack>(
      find
          .descendant(
            of: find.byType(AppShell),
            matching: find.byType(IndexedStack),
          )
          .first,
    )
    .index!;

/// The four progress pills (height 4), in tree order.
List<Color?> _pillColors(WidgetTester tester) => tester
    .widgetList<Container>(
      find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.constraints?.maxHeight == 4 &&
            w.decoration is BoxDecoration,
      ),
    )
    .map((c) => (c.decoration! as BoxDecoration).color)
    .toList();

void main() {
  // The full app builds one AppDatabase per pump (no override seam on the root).
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // The test host is Android; Apple Calendar and the Maps picker are iOS.
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  group('2.1 Root wiring and the onboarding gate', () {
    testWidgets(
      'S-R1: root shows OnboardingFlow while !hasOnboarded, else AppShell, '
      'rebuilt on every settings change',
      (tester) async {
        await useTallSurface(tester);
        final controller = TestSettings(onboarded: true);

        await tester.pumpWidget(controller.root());
        await tester.pumpAndSettle();
        expect(find.byType(AppShell), findsOneWidget);
        expect(find.byType(OnboardingFlow), findsNothing);

        controller.setHasOnboarded(false);
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingFlow), findsOneWidget);
        expect(find.byType(AppShell), findsNothing);

        controller.setHasOnboarded(true);
        await tester.pumpAndSettle();
        expect(find.byType(AppShell), findsOneWidget);
        expect(find.byType(OnboardingFlow), findsNothing);
      },
    );

    testWidgets(
      'S-R1: replaying onboarding drops AppShell state; completing recreates '
      'it at tab 0',
      (tester) async {
        await useTallSurface(tester);
        final controller = TestSettings(onboarded: true);

        await tester.pumpWidget(controller.root());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(_shellTabIndex(tester), 3);

        controller.replayOnboarding();
        await tester.pumpAndSettle();
        expect(find.byType(AppShell), findsNothing);

        controller.completeOnboarding();
        await tester.pumpAndSettle();
        expect(_shellTabIndex(tester), 0);
      },
    );

    test('S-R2: hasOnboarded defaults to false on a fresh install', () {
      final controller = TestSettings();
      expect(controller.hasOnboarded, isFalse);
    }, skip: 'KNOWN BUG / M7 target: S-R2');

    test('S-R3: completeOnboarding sets hasOnboarded and is a no-op when '
        'already true', () {
      final controller = TestSettings(onboarded: false);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.completeOnboarding();
      expect(controller.hasOnboarded, isTrue);
      expect(notifications, 1);

      controller.completeOnboarding();
      expect(controller.hasOnboarded, isTrue);
      expect(notifications, 1);
    });

    testWidgets('S-R3: Finish setup on step 4 completes onboarding', (
      tester,
    ) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);

      await _continue(tester, 3);
      expect(find.text('Finish setup'), findsOneWidget);
      expect(controller.hasOnboarded, isFalse);

      await tester.tap(find.text('Finish setup'));
      await tester.pumpAndSettle();
      expect(controller.hasOnboarded, isTrue);
    });

    testWidgets(
      'S-R3: Join a shared group without a callback completes onboarding',
      (tester) async {
        final controller = TestSettings(onboarded: false);
        await _pumpFlow(tester, controller);

        await tester.tap(find.text('Join a shared group'));
        await tester.pumpAndSettle();
        expect(controller.hasOnboarded, isTrue);
      },
    );

    testWidgets(
      'S-R3: Join a shared group with a callback hands over to the callback',
      (tester) async {
        final controller = TestSettings(onboarded: false);
        var joined = 0;
        await _pumpFlow(tester, controller, onJoinGroup: () => joined++);

        await tester.tap(find.text('Join a shared group'));
        await tester.pumpAndSettle();
        expect(joined, 1);
        expect(controller.hasOnboarded, isFalse);
      },
    );

    testWidgets(
      'S-R4: Join a shared group completes onboarding, then opens the Groups '
      'hub',
      (tester) async {
        await useTallSurface(tester);
        final controller = TestSettings(onboarded: false);
        await tester.pumpWidget(controller.root());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Join a shared group'));
        await tester.pumpAndSettle();
        expect(controller.hasOnboarded, isTrue);
        expect(find.byType(GroupsHubPage), findsOneWidget);
      },
    );

    test('S-R5: replayOnboarding sets hasOnboarded false only when true and '
        'keeps earlier choices', () {
      final controller = TestSettings(onboarded: true);
      controller
        ..setActiveSource(CalendarSource.apple)
        ..setMapsApp(MapsAppPreference.googleMaps)
        ..setAssistedCareEnabled(true);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.replayOnboarding();
      expect(controller.hasOnboarded, isFalse);
      expect(notifications, 1);
      expect(controller.activeSource, CalendarSource.apple);
      expect(controller.mapsApp, MapsAppPreference.googleMaps);
      expect(controller.assistedCareEnabled, isTrue);

      controller.replayOnboarding();
      expect(notifications, 1, reason: 'already false: no-op');
    });

    testWidgets('S-R5: replay restarts the flow at step 1 with the previous '
        'selection shown', (tester) async {
      await useTallSurface(tester);
      final controller = TestSettings(onboarded: true)
        ..setActiveSource(CalendarSource.microsoft);
      await tester.pumpWidget(controller.root());
      await tester.pumpAndSettle();

      controller.replayOnboarding();
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 4'), findsOneWidget);

      await _continue(tester);
      expect(
        find.descendant(
          of: find.widgetWithText(InkWell, 'Microsoft Outlook'),
          matching: find.byIcon(CupertinoIcons.checkmark_circle_fill),
        ),
        findsOneWidget,
      );
    });

    test(
      'S-R6: startup loads settings before the first frame and falls back to '
      'defaults when the read fails',
      () => targetNotBuildable(
        'main() override of the settings provider from a SettingsRepository',
      ),
      skip: 'KNOWN BUG / M7 target: S-R6 (Q5: fall back to defaults)',
    );

    testWidgets(
      'S-R7: root configures localization, light/dark themes and themeMode',
      (tester) async {
        await useTallSurface(tester);
        final controller = TestSettings(onboarded: true);
        await tester.pumpWidget(controller.root());
        await tester.pumpAndSettle();

        MaterialApp app() =>
            tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(
          app().localizationsDelegates,
          orderedEquals(AppLocalizations.localizationsDelegates),
        );
        expect(
          app().supportedLocales,
          orderedEquals(AppLocalizations.supportedLocales),
        );
        expect(app().theme!.brightness, Brightness.light);
        expect(app().darkTheme!.brightness, Brightness.dark);
        expect(app().theme!.extension<AppPalette>(), isNotNull);
        expect(app().themeMode, ThemeMode.system);

        controller.setThemePreference(AppThemePreference.dark);
        await tester.pumpAndSettle();
        expect(app().themeMode, ThemeMode.dark);

        controller.setThemePreference(AppThemePreference.light);
        await tester.pumpAndSettle();
        expect(app().themeMode, ThemeMode.light);
      },
    );
  });

  group('2.2 Onboarding flow', () {
    testWidgets('S-R8: four steps in order; the step is local, choices are '
        'applied at once', (tester) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);

      expect(find.text('Know when to leave'), findsOneWidget);
      await _continue(tester);
      expect(find.text('Connect Your Calendar'), findsOneWidget);
      await tester.tap(find.text('Apple Calendar'));
      await tester.pumpAndSettle();
      expect(controller.activeSource, CalendarSource.apple);
      await _continue(tester);
      expect(find.text('Location & Leave-By Alerts'), findsOneWidget);
      await _continue(tester);
      expect(find.text('Maps & Mode'), findsOneWidget);
      await tester.tap(find.text('Google Maps'));
      await tester.pumpAndSettle();
      expect(controller.mapsApp, MapsAppPreference.googleMaps);

      // A relaunch (fresh widget) restarts at step 1; the choices survive in
      // the controller.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(controller.app(const OnboardingFlow()));
      expect(find.text('Step 1 of 4'), findsOneWidget);
      expect(controller.activeSource, CalendarSource.apple);
      expect(controller.mapsApp, MapsAppPreference.googleMaps);
    });

    testWidgets('S-R9: back chevron on steps 2-4 only, step label, four '
        'progress pills', (tester) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);
      final palette = tester.element(find.byType(OnboardingFlow)).palette;

      for (var step = 1; step <= 4; step++) {
        expect(find.text('Step $step of 4'), findsOneWidget);
        expect(
          find.byIcon(CupertinoIcons.chevron_back),
          step == 1 ? findsNothing : findsOneWidget,
        );
        final colors = _pillColors(tester);
        expect(colors, hasLength(4));
        for (var i = 0; i < 4; i++) {
          expect(
            colors[i],
            i < step ? palette.primary : palette.border,
            reason: 'pill $i on step $step',
          );
        }
        if (step < 4) await _continue(tester);
      }
      expect(find.text('Finish setup'), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.chevron_back));
      await tester.pumpAndSettle();
      expect(find.text('Step 3 of 4'), findsOneWidget);
      expect(controller.hasOnboarded, isFalse);
    });

    testWidgets('S-R9: there is no Skip and no system-back handling', (
      tester,
    ) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);

      expect(find.textContaining('Skip'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(OnboardingFlow),
          matching: find.byType(PopScope),
        ),
        findsNothing,
      );
    });

    testWidgets(
      'S-R10: step 1 shows the compass, headline, three feature cards, '
      'Continue and Join a shared group',
      (tester) async {
        final controller = TestSettings(onboarded: false);
        await _pumpFlow(tester, controller);

        expect(find.byIcon(CupertinoIcons.compass_fill), findsOneWidget);
        expect(find.text('Know when to leave'), findsOneWidget);
        expect(find.text('Apple, Google, or Outlook'), findsOneWidget);
        expect(find.text('Smart leave-by reminders'), findsOneWidget);
        expect(find.text('Shared groups & Assisted Care'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);
        expect(find.text('Join a shared group'), findsOneWidget);
      },
    );

    testWidgets('S-R11: step 2 lists three providers; a tap only sets '
        'activeSource; Continue is always enabled', (tester) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);
      await _continue(tester);

      expect(find.text('Apple Calendar'), findsOneWidget);
      expect(find.text('Google Calendar'), findsOneWidget);
      expect(find.text('Microsoft Outlook'), findsOneWidget);
      expect(controller.activeSource, CalendarSource.google);

      final before = (
        controller.permissionState,
        controller.choicesBySource,
        controller.calendarsBySource,
      );
      for (final entry in {
        'Microsoft Outlook': CalendarSource.microsoft,
        'Apple Calendar': CalendarSource.apple,
      }.entries) {
        await tester.tap(find.text(entry.key));
        await tester.pumpAndSettle();
        expect(controller.activeSource, entry.value);
        expect(
          find.descendant(
            of: find.widgetWithText(InkWell, entry.key),
            matching: find.byIcon(CupertinoIcons.checkmark_circle_fill),
          ),
          findsOneWidget,
        );
      }
      expect(controller.permissionState, before.$1);
      expect(controller.choicesBySource, before.$2);
      expect(controller.calendarsBySource, before.$3);

      final continueButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Continue'),
      );
      expect(continueButton.onPressed, isNotNull);
    });

    for (final (platform, expectedSource, hasApple) in [
      (TargetPlatform.iOS, CalendarSource.apple, true),
      (TargetPlatform.android, CalendarSource.google, false),
    ]) {
      testWidgets(
        'S-R11: default source and the Apple card follow the platform '
        '($platform)',
        (tester) async {
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          final controller = TestSettings(
            settings: fxFreshSettings(platform: platform),
          );
          await _pumpFlow(tester, controller);
          await _continue(tester);

          expect(controller.activeSource, expectedSource);
          expect(
            find.text('Apple Calendar'),
            hasApple ? findsOneWidget : findsNothing,
          );
        },
      );
    }

    testWidgets(
      'S-R12: in dev/demo, step 2 shows Preview .writeOnly recovery, which '
      'opens the recovery sheet',
      (tester) async {
        final controller = TestSettings(onboarded: false);
        await _pumpFlow(tester, controller);
        await _continue(tester);

        await tester.tap(find.text('Preview .writeOnly recovery'));
        await tester.pumpAndSettle();
        expect(find.text('Allow full calendar access'), findsOneWidget);
      },
    );

    testWidgets('S-R12: in prod the preview button is not built', (
      tester,
    ) async {
      final controller = TestSettings(
        onboarded: false,
        overrides: [appFlavorProvider.overrideWithValue(AppFlavor.prod)],
      );
      await _pumpFlow(tester, controller);
      await _continue(tester);

      expect(find.text('Preview .writeOnly recovery'), findsNothing);
    });

    testWidgets('S-R13: step 3 has Location and Leave-By switches and an '
        'always-enabled Continue', (tester) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);
      await _continue(tester, 2);

      expect(find.text('Allow Location'), findsOneWidget);
      expect(find.text('Allow Leave-By Alerts'), findsOneWidget);
      expect(find.byType(CupertinoSwitch), findsNWidgets(2));
      final continueButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Continue'),
      );
      expect(continueButton.onPressed, isNotNull);
    });

    testWidgets('S-R13: a switch reads on only when the OS permission is '
        'granted', (tester) async {
      final controller = TestSettings(
        onboarded: false,
        permissions: FakePermissionService.undecided(),
      );
      await _pumpFlow(tester, controller);
      await _continue(tester, 2);

      Iterable<bool> values() => tester
          .widgetList<CupertinoSwitch>(find.byType(CupertinoSwitch))
          .map((s) => s.value);
      expect(values(), everyElement(isFalse));

      controller.permissions
        ..location = AppPermissionStatus.granted
        ..notifications = AppPermissionStatus.granted;
      await tester.pumpAndSettle();
      expect(values(), everyElement(isTrue));
    });

    testWidgets('S-R13: turning a switch on requests the permission and '
        'shows the returned status', (tester) async {
      final controller = TestSettings(
        onboarded: false,
        permissions: FakePermissionService.undecided(),
      );
      await _pumpFlow(tester, controller);
      await _continue(tester, 2);

      await tester.tap(find.byType(CupertinoSwitch).first);
      await tester.pumpAndSettle();
      expect(controller.permissions.requests, [FakePermissionRequest.location]);
      expect(
        tester
            .widget<CupertinoSwitch>(find.byType(CupertinoSwitch).first)
            .value,
        isTrue,
      );
    });

    testWidgets('S-R13 (Q8): a refused request leaves the switch off and '
        'opens the recovery sheet', (tester) async {
      final controller = TestSettings(
        onboarded: false,
        permissions: FakePermissionService.undecided()
          ..notificationsRequestResult = AppPermissionStatus.denied,
      );
      await _pumpFlow(tester, controller);
      await _continue(tester, 2);

      await tester.tap(find.byType(CupertinoSwitch).last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch).last).value,
        isFalse,
      );
      expect(find.text('Allow full calendar access'), findsOneWidget);
    });

    testWidgets('S-R14: the privacy card makes no unverified "locally" claim', (
      tester,
    ) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);
      await _continue(tester, 2);

      expect(find.textContaining('locally'), findsNothing);
    });

    testWidgets('S-R15: step 4 controls bind to mapsApp, travel mode and '
        'Assisted Care and apply at once', (tester) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);
      await _continue(tester, 3);

      expect(find.text('PREFERRED MAPS APP'), findsOneWidget);
      expect(find.text('DEFAULT TRAVEL MODE'), findsOneWidget);
      expect(find.text('ASSISTED CARE'), findsOneWidget);

      await tester.tap(find.text('Google Maps'));
      await tester.pumpAndSettle();
      expect(controller.mapsApp, MapsAppPreference.googleMaps);

      for (final mode in ['Walking', 'Transit', 'Cycling', 'Driving']) {
        await tester.tap(find.text(mode));
        await tester.pumpAndSettle();
      }
      expect(controller.defaultTravelMode.label, 'Driving');
      await tester.tap(find.text('Cycling'));
      await tester.pumpAndSettle();
      expect(controller.defaultTravelMode.label, 'Cycling');

      expect(controller.assistedCareEnabled, isFalse);
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pumpAndSettle();
      expect(controller.assistedCareEnabled, isTrue);
    });

    testWidgets('S-R15: travel-mode segments follow TravelMode.values order', (
      tester,
    ) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);
      await _continue(tester, 3);

      final xs = [
        for (final mode in ['Driving', 'Walking', 'Transit', 'Cycling'])
          tester.getTopLeft(find.text(mode)).dx,
      ];
      expect(xs, orderedEquals([...xs]..sort()));
    });

    testWidgets(
      'S-R15: the Assisted Care subtitle does not promise high contrast',
      (tester) async {
        final controller = TestSettings(onboarded: false);
        await _pumpFlow(tester, controller);
        await _continue(tester, 3);

        expect(find.textContaining('High contrast'), findsNothing);
      },
    );

    testWidgets('S-R15 (Q1): on Android step 4 has no Maps app control', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);
      await _continue(tester, 3);

      expect(find.text('PREFERRED MAPS APP'), findsNothing);
      expect(find.text('Apple Maps'), findsNothing);
      expect(find.text('DEFAULT TRAVEL MODE'), findsOneWidget);
    });

    testWidgets('S-R16: step content rebuilds when settings change '
        'underneath it', (tester) async {
      final controller = TestSettings(onboarded: false);
      await _pumpFlow(tester, controller);
      await _continue(tester);

      Finder checkIn(String title) => find.descendant(
        of: find.widgetWithText(InkWell, title),
        matching: find.byIcon(CupertinoIcons.checkmark_circle_fill),
      );
      expect(checkIn('Google Calendar'), findsOneWidget);

      controller.setActiveSource(CalendarSource.microsoft);
      await tester.pumpAndSettle();
      expect(checkIn('Microsoft Outlook'), findsOneWidget);
      expect(checkIn('Google Calendar'), findsNothing);
    });
  });
}
