import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/ui/home_header.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';

import 'support/settings_test_support.dart';

void main() {
  // Every test runs on iOS (`testWidgetsOn`): Apple Calendar and the Maps
  // picker exist there only (S-R11, S-R31).
  group('PermissionRecoverySheet (S15) Widget Tests', () {
    late TestSettings controller;

    setUp(() {
      controller = TestSettings();
      controller.setPermissionState(CalendarPermissionState.writeOnly);
    });

    testWidgetsOn('renders warning card, 3-step guide, and action buttons', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        controller.app(const Scaffold(body: PermissionRecoverySheet())),
      );

      expect(find.text('Allow full calendar access'), findsOneWidget);
      expect(find.text('HOW TO RESTORE ACCESS'), findsOneWidget);
      expect(find.text('1. Open iOS Settings'), findsOneWidget);
      expect(find.text('2. Tap NavigateMyDay > Calendars'), findsOneWidget);
      expect(find.text('3. Select Full Access'), findsOneWidget);
      expect(find.text('Open iOS Settings'), findsOneWidget);
      expect(find.text('Grant Full Access (Preview)'), findsOneWidget);
    });

    testWidgetsOn('tapping Open iOS Settings calls the permission service '
        'and shows no SnackBar (S-R37)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        controller.app(const Scaffold(body: PermissionRecoverySheet())),
      );

      await tester.tap(find.text('Open iOS Settings'));
      await tester.pump();

      expect(controller.permissions.openSettingsCalls, 1);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Opening iOS Settings...'), findsNothing);
    });

    testWidgetsOn('tapping Grant Full Access updates controller and pops', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        controller.app(
          Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    PermissionRecoverySheet.show(ctx);
                  },
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Grant Full Access (Preview)'), findsOneWidget);
      expect(
        controller.permissionState,
        equals(CalendarPermissionState.writeOnly),
      );

      await tester.tap(find.text('Grant Full Access (Preview)'));
      await tester.pumpAndSettle();

      expect(
        controller.permissionState,
        equals(CalendarPermissionState.fullAccess),
      );
      expect(find.text('Grant Full Access (Preview)'), findsNothing);
    });
  });

  group('CalendarPickerPage (S13) Widget Tests', () {
    late TestSettings controller;

    setUp(() {
      controller = TestSettings();
    });

    testWidgetsOn(
      'renders provider segments, primary & extra calendars, and handles selection',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(controller.app(const CalendarPickerPage()));

        expect(find.text('Calendar Source'), findsOneWidget);
        expect(find.text('Apple'), findsOneWidget);
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('Microsoft'), findsOneWidget);
        expect(find.text('PRIMARY CALENDAR'), findsOneWidget);
        expect(find.text('EXTRA CALENDARS'), findsOneWidget);

        // Verify Google default calendars
        expect(find.text('Primary'), findsOneWidget);
        expect(find.text('Family'), findsWidgets);

        // Tap an extra calendar row to toggle it
        final switchFinder = find.byType(CupertinoSwitch);
        expect(switchFinder, findsWidgets);
        await tester.tap(switchFinder.first);
        await tester.pumpAndSettle();

        // Switch to Apple Calendar
        await tester.tap(find.text('Apple'));
        await tester.pumpAndSettle();
        expect(controller.activeSource, equals(CalendarSource.apple));
        expect(find.text('Work'), findsWidgets);
        expect(find.text('Personal'), findsOneWidget);
        expect(find.text('US Holidays'), findsWidgets);
        // Non-writable calendar has lock icon
        expect(find.byIcon(AppIcons.lock.regular), findsOneWidget);
      },
    );

    testWidgetsOn('shows warning banner when permission is restricted', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      controller.setPermissionState(CalendarPermissionState.writeOnly);

      await tester.pumpWidget(controller.app(const CalendarPickerPage()));
      // The banner is scoped to the Apple source (S-R27, Q12).
      expect(find.text('Fix access'), findsNothing);
      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();

      expect(
        find.text('Calendar access is restricted (Write Only).'),
        findsOneWidget,
      );
      expect(find.text('Fix access'), findsOneWidget);

      await tester.tap(find.text('Fix access'));
      await tester.pumpAndSettle();

      expect(find.text('Allow full calendar access'), findsOneWidget);
    });
  });

  group('AppearancePage (S14) Widget Tests', () {
    late TestSettings controller;

    setUp(() {
      controller = TestSettings();
    });

    testWidgetsOn('renders theme and display options', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(controller.app(const AppearancePage()));

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('THEME'), findsOneWidget);
      expect(find.text('CONTRAST & DENSITY'), findsNothing);
      expect(find.text('DISPLAY'), findsOneWidget);
      expect(find.text('APP ICON'), findsNothing);

      // Theme toggle
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(controller.themePreference, equals(AppThemePreference.dark));

      // Display toggles
      expect(find.text('24-hour time'), findsOneWidget);
      expect(find.text('Emphasize places'), findsNothing);
      expect(find.text('Show navigation pill'), findsOneWidget);

      final switches = find.byType(CupertinoSwitch);
      await tester.tap(switches.first);
      await tester.pumpAndSettle();
      expect(controller.use24HourTime, isTrue);
    });

    testWidgetsOn(
      'renders under dark theme with uppercased localized headers',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          controller.scope(
            MaterialApp(
              theme: AppTheme.dark,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const AppearancePage(),
            ),
          ),
        );

        expect(find.text('THEME'), findsOneWidget);
        expect(find.text('DISPLAY'), findsOneWidget);
      },
    );
  });

  group('SettingsPage (S12) Widget Tests', () {
    late TestSettings settingsController;

    setUp(() {
      settingsController = TestSettings();
    });

    testWidgetsOn('renders all grouped settings rows and badges', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(settingsController.app(const SettingsPage()));

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('NAVIGATION'), findsOneWidget);
      expect(find.text('CALENDARS & GROUPS'), findsOneWidget);
      expect(find.text('ASSISTED CARE'), findsOneWidget);
      expect(find.text('APPEARANCE'), findsOneWidget);
      expect(find.text('SUPPORT & SETUP'), findsOneWidget);

      expect(find.text('Travel mode'), findsOneWidget);
      expect(find.text('Maps app'), findsOneWidget);
      expect(find.text('Leave-by alerts'), findsOneWidget);
      expect(find.text('Auto-start navigation'), findsNothing);
      expect(find.text('Speak destination'), findsNothing);
      expect(find.text('Calendar source'), findsOneWidget);
      expect(find.text('Shared groups'), findsOneWidget);
      expect(find.text('Assisted Care'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Replay onboarding'), findsOneWidget);
      expect(find.text('Permission recovery preview'), findsOneWidget);
    });

    testWidgetsOn('tapping Replay onboarding updates controller', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(settingsController.app(const SettingsPage()));

      expect(settingsController.hasOnboarded, isTrue);
      await tester.tap(find.text('Replay onboarding'));
      await tester.pumpAndSettle();
      expect(settingsController.hasOnboarded, isFalse);
    });

    testWidgetsOn('tapping Permission recovery preview opens sheet', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(settingsController.app(const SettingsPage()));

      await tester.tap(find.text('Permission recovery preview'));
      await tester.pumpAndSettle();
      expect(find.text('Allow full calendar access'), findsOneWidget);
    });
  });

  group('SettingsPage Shared groups row (G-R36)', () {
    late TestSettings settingsController;

    setUp(() => settingsController = TestSettings());

    testWidgetsOn('production starts with 0 active groups', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(settingsController.app(const SettingsPage()));
      expect(find.text('0 active groups'), findsOneWidget);
    });

    testWidgetsOn('subtitle follows the synced group count', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = FakeGroupsRepository();
      settingsController = TestSettings(
        overrides: [groupsRepositoryProvider.overrideWithValue(repo)],
      );
      await tester.pumpWidget(settingsController.app(const SettingsPage()));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsPage)),
      );
      await container.read(groupsNotifierProvider.notifier).syncAll();
      await tester.pump();
      expect(find.text('1 active group'), findsOneWidget);
      await container
          .read(groupsNotifierProvider.notifier)
          .createGroup('Second');
      await tester.pump();
      expect(find.text('2 active groups'), findsOneWidget);
    });
  });

  group('OnboardingFlow (S0) Widget Tests', () {
    late TestSettings controller;

    setUp(() {
      controller = TestSettings(onboarded: false);
    });

    testWidgetsOn('progresses through 4 steps to completion', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(controller.app(const OnboardingFlow()));

      // Step 1: Welcome
      expect(find.text('Step 1 of 4'), findsOneWidget);
      expect(find.text('Know when to leave'), findsOneWidget);
      expect(find.text('Apple, Google, or Outlook'), findsOneWidget);
      expect(find.text('Smart leave-by reminders'), findsOneWidget);
      expect(find.text('Shared groups & Assisted Care'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Step 2: Calendar Selection
      expect(find.text('Step 2 of 4'), findsOneWidget);
      expect(find.text('Connect Your Calendar'), findsOneWidget);
      expect(find.text('Apple Calendar'), findsOneWidget);
      expect(find.text('Google Calendar'), findsOneWidget);
      expect(find.text('Microsoft Outlook'), findsOneWidget);

      await tester.tap(find.text('Apple Calendar'));
      await tester.pumpAndSettle();
      expect(controller.activeSource, equals(CalendarSource.apple));

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Step 3: Location & Leave-By Alerts
      expect(find.text('Step 3 of 4'), findsOneWidget);
      expect(find.text('Location & Leave-By Alerts'), findsOneWidget);
      expect(find.text('Allow Location'), findsOneWidget);
      expect(find.text('Allow Leave-By Alerts'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Step 4: Maps & Mode
      expect(find.text('Step 4 of 4'), findsOneWidget);
      expect(find.text('Maps & Mode'), findsOneWidget);
      expect(find.text('Apple Maps'), findsOneWidget);
      expect(find.text('Google Maps'), findsOneWidget);
      expect(find.text('Assisted Care Mode'), findsOneWidget);
      expect(find.text('Finish setup'), findsOneWidget);

      // Tap Finish setup
      await tester.tap(find.text('Finish setup'));
      await tester.pumpAndSettle();
      expect(controller.hasOnboarded, isTrue);
    });

    testWidgetsOn('Join a shared group invokes callback', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      bool joinTapped = false;
      await tester.pumpWidget(
        controller.app(
          OnboardingFlow(
            onJoinGroup: () {
              joinTapped = true;
            },
          ),
        ),
      );

      await tester.tap(find.text('Join a shared group'));
      await tester.pumpAndSettle();
      expect(joinTapped, isTrue);
    });
  });

  group('NavigateMyDayApp Theme and Flow Integration Tests', () {
    testWidgetsOn('shows OnboardingFlow when !hasOnboarded', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = TestSettings(onboarded: false);
      await tester.pumpWidget(controller.root());
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingFlow), findsOneWidget);
      expect(find.text('Know when to leave'), findsOneWidget);

      controller.completeOnboarding();
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingFlow), findsNothing);
      expect(find.byType(HomeHeader), findsOneWidget);
    });
  });
}
