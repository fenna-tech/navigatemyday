import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/ui/app_button.dart';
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
import 'package:navigatemyday/features/settings/pages/about_settings_page.dart';
import 'package:navigatemyday/features/settings/pages/calendars_settings_page.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';

import 'support/settings_test_support.dart';

/// A v2 `AppButton` by label (it lays out its label twice: normal and
/// loading, so `find.text` and `find.widgetWithText` match twice).
Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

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
      expect(_button('Open iOS Settings'), findsOneWidget);
      expect(_button('Grant Full Access (Preview)'), findsOneWidget);
    });

    testWidgetsOn('tapping Open iOS Settings calls the permission service '
        'and shows no SnackBar (S-R37)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        controller.app(const Scaffold(body: PermissionRecoverySheet())),
      );

      await tester.tap(_button('Open iOS Settings'));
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

      expect(_button('Grant Full Access (Preview)'), findsOneWidget);
      expect(
        controller.permissionState,
        equals(CalendarPermissionState.writeOnly),
      );

      // The v2 sheet scrolls; the preview button can sit below the fold.
      await tester.ensureVisible(_button('Grant Full Access (Preview)'));
      await tester.tap(_button('Grant Full Access (Preview)'));
      await tester.pumpAndSettle();

      expect(
        controller.permissionState,
        equals(CalendarPermissionState.fullAccess),
      );
      expect(_button('Grant Full Access (Preview)'), findsNothing);
    });
  });

  group('CalendarsSettingsPage and CalendarPickerPage (S13, V-SET-8..11)', () {
    late TestSettings controller;

    setUp(() {
      controller = TestSettings();
    });

    testWidgetsOn(
      'Calendars page renders the source rows and the Default and Choose '
      'rows, and selecting a source switches it',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(controller.app(const CalendarsSettingsPage()));
        await tester.pumpAndSettle();

        expect(find.text('Calendars'), findsOneWidget);
        expect(find.text('Apple'), findsOneWidget);
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('Microsoft'), findsOneWidget);
        expect(find.text('Default for new events'), findsOneWidget);
        expect(find.text('Choose calendars'), findsOneWidget);
        // Account state is the row text; Google is connected in the fixture.
        expect(find.text('google@example.test'), findsOneWidget);

        await tester.tap(find.text('Apple'));
        await tester.pumpAndSettle();
        expect(controller.activeSource, equals(CalendarSource.apple));
      },
    );

    testWidgetsOn(
      'picker renders the active source calendars as checkbox rows, with a '
      'lock on the read-only one',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(controller.app(const CalendarPickerPage()));
        await tester.pumpAndSettle();

        expect(find.text('Choose calendars'), findsOneWidget);
        expect(find.text('Primary'), findsOneWidget);
        expect(find.text('Family'), findsOneWidget);
        expect(find.byIcon(AppIcons.readOnly.regular), findsOneWidget);
        expect(find.byType(CupertinoSwitch), findsNothing);

        // The source is switched on the Calendars page, not here.
        controller.setActiveSource(CalendarSource.apple);
        await tester.pumpAndSettle();
        expect(find.text('Work'), findsOneWidget);
        expect(find.text('Personal'), findsOneWidget);
        expect(find.text('US Holidays'), findsOneWidget);
        expect(find.byIcon(AppIcons.readOnly.regular), findsOneWidget);
      },
    );

    testWidgetsOn('Calendars page shows the warning banner when Apple access '
        'is restricted', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      controller.setPermissionState(CalendarPermissionState.writeOnly);

      await tester.pumpWidget(controller.app(const CalendarsSettingsPage()));
      await tester.pumpAndSettle();
      // The banner is scoped to the Apple source (S-R27, Q12).
      expect(find.text('Fix access'), findsNothing);
      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();

      expect(find.text('Calendar access is restricted'), findsOneWidget);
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

    testWidgetsOn('renders theme cards, the mode segments and the display '
        'toggles', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(controller.app(const AppearancePage()));

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('COLOR THEME'), findsOneWidget);
      expect(find.text('MODE'), findsOneWidget);
      for (final scheme in ['Earth', 'Forest', 'Coast', 'Dusk']) {
        expect(find.text(scheme), findsOneWidget, reason: scheme);
      }
      expect(find.text('CONTRAST & DENSITY'), findsNothing);
      expect(find.text('APP ICON'), findsNothing);

      // Mode segments
      await tapSegment(tester, 'Dark');
      await tester.pumpAndSettle();
      expect(controller.themePreference, equals(AppThemePreference.dark));

      // Display toggles; "Show navigation pill" moved to Assisted Care.
      expect(find.text('24-hour time'), findsOneWidget);
      expect(find.text('Always show navigation'), findsOneWidget);
      expect(find.text('Emphasize places'), findsNothing);
      expect(find.text('Show navigation pill'), findsNothing);

      await tapToggleRow(tester, find.text('24-hour time'));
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

        expect(find.text('COLOR THEME'), findsOneWidget);
        expect(find.text('MODE'), findsOneWidget);
      },
    );
  });

  group('SettingsPage (S12) Widget Tests', () {
    late TestSettings settingsController;

    setUp(() {
      settingsController = TestSettings();
    });

    testWidgetsOn('renders the seven root rows with their values', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(settingsController.app(const SettingsPage()));

      expect(find.text('Settings'), findsOneWidget);
      for (final row in [
        'Navigation',
        'Reminders',
        'Calendars',
        'Groups',
        'Assisted Care',
        'Appearance',
        'About & support',
      ]) {
        expect(find.text(row), findsOneWidget, reason: row);
      }
      // Values (V-SET-2) for the demo settings.
      expect(find.text('Driving'), findsOneWidget);
      expect(find.text('On, 10 min'), findsOneWidget);
      expect(find.text('Google'), findsOneWidget);
      expect(find.text('No groups'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      expect(find.text('Earth'), findsOneWidget);
      // The old sections and rows moved to their pages.
      for (final gone in [
        'NAVIGATION',
        'SUPPORT & SETUP',
        'Travel mode',
        'Maps app',
        'Leave-by alerts',
        'Calendar source',
        'Replay onboarding',
        'Permission recovery preview',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
    });

    testWidgetsOn('tapping Replay onboarding on About updates controller', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        settingsController.app(const AboutSettingsPage()),
      );

      expect(settingsController.hasOnboarded, isTrue);
      await tester.tap(find.text('Replay onboarding'));
      await tester.pumpAndSettle();
      expect(settingsController.hasOnboarded, isFalse);
    });

    testWidgetsOn('tapping Permission recovery preview on About opens sheet', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        settingsController.app(const AboutSettingsPage()),
      );

      await tester.tap(find.text('Permission recovery preview'));
      await tester.pumpAndSettle();
      expect(find.text('Allow full calendar access'), findsOneWidget);
    });
  });

  group('SettingsPage Groups row (G-R36, V-SET-2)', () {
    late TestSettings settingsController;

    setUp(() => settingsController = TestSettings());

    testWidgetsOn('production starts with No groups', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(settingsController.app(const SettingsPage()));
      expect(find.text('No groups'), findsOneWidget);
    });

    testWidgetsOn('value follows the synced group count', (tester) async {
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
      expect(find.text('1 group'), findsOneWidget);
      await container
          .read(groupsNotifierProvider.notifier)
          .createGroup('Second');
      await tester.pump();
      expect(find.text('2 groups'), findsOneWidget);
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
