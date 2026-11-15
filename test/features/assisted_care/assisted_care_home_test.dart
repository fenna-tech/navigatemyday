import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';

Widget createTestApp(SettingsController controller) {
  return ProviderScope(
    overrides: [
      settingsControllerProvider.overrideWithValue(controller),
      groupsRepositoryProvider.overrideWithValue(FakeGroupsRepository.empty()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: AppShell(settingsController: controller),
    ),
  );
}

void main() {
  group('Assisted Care Mode (S2) Widget Tests', () {
    late SettingsController settingsController;

    setUp(() {
      settingsController = SettingsController();
      settingsController.setAssistedCareEnabled(true);
      settingsController.setShowPageBar(false);
    });

    tearDown(() {
      settingsController.dispose();
    });

    testWidgets(
      'renders AssistedCareHomePage and hides bottom tab bar when enabled without page bar',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(createTestApp(settingsController));
        await tester.pumpAndSettle();

        expect(find.byType(AssistedCareHomePage), findsOneWidget);
        expect(find.text('Your next stop'), findsOneWidget);
        expect(find.text('Take me there'), findsOneWidget);
        expect(find.text('LATER TODAY'), findsOneWidget);
        expect(find.text('SAVED PLACES · CARE GROUP'), findsOneWidget);

        // Bottom tab bar labels must be absent
        expect(find.text('Next Up'), findsNothing);
        expect(find.text('Events'), findsNothing);
        expect(find.text('Places'), findsNothing);
        expect(find.text('Settings'), findsNothing);
      },
    );

    testWidgets(
      'tapping Take me there shows SnackBar "Starting directions to Dentist Appointment..."',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(createTestApp(settingsController));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Take me there'));
        await tester.pump();

        expect(
          find.text('Starting directions to Dentist Appointment...'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'tapping a quick place card (Home) shows SnackBar "Starting directions to Home..."',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(createTestApp(settingsController));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Home'));
        await tester.pump();

        expect(find.text('Starting directions to Home...'), findsOneWidget);
      },
    );

    testWidgets(
      'when settingsController.setShowLaterToday(false) is called, LATER TODAY is hidden',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(createTestApp(settingsController));
        await tester.pumpAndSettle();

        expect(find.text('LATER TODAY'), findsOneWidget);

        settingsController.setShowLaterToday(false);
        await tester.pumpAndSettle();

        expect(find.text('LATER TODAY'), findsNothing);
      },
    );

    testWidgets(
      'tapping the Settings gear (Open settings) pushes SettingsPage',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(createTestApp(settingsController));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsPage), findsNothing);

        await tester.tap(find.byTooltip('Open settings'));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsPage), findsOneWidget);
      },
    );
  });
}
