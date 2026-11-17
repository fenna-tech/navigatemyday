// Leave-by alerts in Settings > Reminders (M14-5, V-SET-5, V-SET-6, V-SET-7):
// the master toggle (turning it off asks first), the lead-time chips and the
// notification permission state (status row or banner).
//
// Changed with Settings v2: the "Allow" hint row and the lead-time action
// sheet became the permission banner and five chips; a refused request no
// longer keeps the toggle off or opens the recovery sheet (the toggle stays as
// the user set it and the warning banner shows).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/settings/pages/reminders_settings_page.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/settings_fixtures.dart';
import 'support/settings_test_support.dart';

const _toggleTitle = 'Leave-by alerts';
const _notAskedBanner = 'Allow notifications to get leave-by alerts';
const _deniedBanner =
    'Notifications are off. Turn them on in Settings to get leave-by alerts.';
const _leadLabel = 'Remind me';

void main() {
  late FakePermissionService permissions;
  late FakeSettingsRepository repository;
  late TestSettings settings;

  /// Builds the harness. [enabled] is the stored toggle, [notifications] the
  /// OS status, [requestResult] what the OS prompt ends with.
  void setUpSettings({
    bool enabled = true,
    AppPermissionStatus notifications = AppPermissionStatus.granted,
    AppPermissionStatus requestResult = AppPermissionStatus.granted,
  }) {
    permissions = FakePermissionService(
      notifications: notifications,
      notificationsRequestResult: requestResult,
    );
    final stored = fxDemoSettings().copyWith(leaveByReminders: enabled);
    repository = FakeSettingsRepository(stored: stored);
    settings = TestSettings(
      settings: stored,
      permissions: permissions,
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
  }

  Future<void> pump(WidgetTester tester, {double textScale = 1.0}) async {
    await useTallSurface(tester);
    await tester.pumpWidget(
      settings.scope(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const RemindersSettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapToggle(WidgetTester tester) async {
    await tapToggleRow(tester, find.text(_toggleTitle));
    await tester.pumpAndSettle();
  }

  /// Taps the toggle while it is on and confirms "Turn off reminders?".
  Future<void> turnOff(WidgetTester tester) async {
    await tapToggle(tester);
    expect(find.text('Turn off reminders?'), findsOneWidget);
    await tapAppButton(tester, 'Turn off');
  }

  Finder chip(int minutes) => find.text('$minutes min');

  group('toggle on', () {
    testWidgetsOn('applies at once, asks the OS once when it is undecided and '
        'then shows "Allowed"', (tester) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.granted,
      );
      await pump(tester);

      await tapToggle(tester);

      expect(settings.leaveByReminders, isTrue);
      expect(toggleValue(tester, _toggleTitle), isTrue);
      expect(permissions.requests, [FakePermissionRequest.notifications]);
      expect(repository.stored!.leaveByReminders, isTrue);
      expect(find.text('Allowed'), findsOneWidget);
      expect(find.text(_notAskedBanner), findsNothing);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('with permission already granted saves it on without '
        'asking', (tester) async {
      setUpSettings(enabled: false);
      await pump(tester);

      await tapToggle(tester);

      expect(settings.leaveByReminders, isTrue);
      expect(permissions.requests, isEmpty);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('with permission refused the toggle stays on and the '
        'warning banner shows (no recovery sheet)', (tester) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.denied,
      );
      await pump(tester);

      await tapToggle(tester);

      expect(settings.leaveByReminders, isTrue);
      expect(toggleValue(tester, _toggleTitle), isTrue);
      expect(find.text(_deniedBanner), findsOneWidget);
      expect(find.text('Open settings'), findsOneWidget);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('V-SET-6: the warning banner "Open settings" opens the OS '
        'settings', (tester) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.denied,
        requestResult: AppPermissionStatus.denied,
      );
      await pump(tester);

      await tester.tap(find.text('Open settings'));
      await tester.pump();

      expect(permissions.openSettingsCalls, 1);
    });
  });

  group('toggle off', () {
    testWidgetsOn('V-SET-7: asks first; Cancel keeps it on, "Turn off" saves '
        'it off and never prompts', (tester) async {
      setUpSettings(notifications: AppPermissionStatus.notDetermined);
      await pump(tester);

      await tapToggle(tester);
      expect(find.text('Turn off reminders?'), findsOneWidget);
      expect(settings.leaveByReminders, isTrue);
      await tapAppButton(tester, 'Cancel');
      expect(settings.leaveByReminders, isTrue);

      await turnOff(tester);

      expect(settings.leaveByReminders, isFalse);
      expect(repository.stored!.leaveByReminders, isFalse);
      expect(permissions.requests, isEmpty);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('works even when permission is denied, without a prompt', (
      tester,
    ) async {
      setUpSettings(notifications: AppPermissionStatus.denied);
      await pump(tester);

      await turnOff(tester);

      expect(settings.leaveByReminders, isFalse);
      expect(permissions.requests, isEmpty);
    });
  });

  group('notification permission row (V-SET-6)', () {
    testWidgetsOn('granted shows the "Notifications, Allowed" row and no '
        'banner', (tester) async {
      setUpSettings();
      await pump(tester);

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Allowed'), findsOneWidget);
      expect(find.text(_notAskedBanner), findsNothing);
      expect(find.text(_deniedBanner), findsNothing);
    });

    testWidgetsOn('denied shows the warning banner with "Open settings"', (
      tester,
    ) async {
      setUpSettings(notifications: AppPermissionStatus.denied);
      await pump(tester);

      expect(find.text(_deniedBanner), findsOneWidget);
      expect(find.text('Open settings'), findsOneWidget);
      expect(find.text('Allowed'), findsNothing);
    });

    testWidgetsOn('not asked yet shows the banner with "Allow"', (
      tester,
    ) async {
      setUpSettings(notifications: AppPermissionStatus.notDetermined);
      await pump(tester);

      expect(find.text(_notAskedBanner), findsOneWidget);
      expect(find.text('Allow'), findsOneWidget);
    });

    testWidgetsOn('shows whatever the toggle says: the permission is not '
        'tied to the toggle', (tester) async {
      setUpSettings(enabled: false, notifications: AppPermissionStatus.denied);
      await pump(tester);

      expect(find.text(_deniedBanner), findsOneWidget);
      expect(toggleValue(tester, _toggleTitle), isFalse);
    });

    testWidgetsOn('follows the OS: banner when permission is revoked, the '
        '"Allowed" row when it is granted again', (tester) async {
      setUpSettings();
      await pump(tester);
      expect(find.text('Allowed'), findsOneWidget);

      permissions.notifications = AppPermissionStatus.denied;
      await tester.pumpAndSettle();
      expect(find.text(_deniedBanner), findsOneWidget);
      expect(find.text('Allowed'), findsNothing);

      permissions.notifications = AppPermissionStatus.granted;
      await tester.pumpAndSettle();
      expect(find.text(_deniedBanner), findsNothing);
      expect(find.text('Allowed'), findsOneWidget);
    });

    testWidgetsOn('Allow asks for permission and shows "Allowed" when it is '
        'granted', (tester) async {
      setUpSettings(
        notifications: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.granted,
      );
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();

      expect(permissions.requests, [FakePermissionRequest.notifications]);
      expect(find.text(_notAskedBanner), findsNothing);
      expect(find.text('Allowed'), findsOneWidget);
      expect(settings.leaveByReminders, isTrue);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('Allow refused shows the warning banner and keeps the '
        'toggle on', (tester) async {
      setUpSettings(
        notifications: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.denied,
      );
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();

      expect(find.text(_deniedBanner), findsOneWidget);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
      expect(settings.leaveByReminders, isTrue);
    });
  });

  group('lead-time chips (V-SET-5)', () {
    testWidgetsOn('are shown but disabled while the toggle is off', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      setUpSettings(enabled: false);
      await pump(tester);

      expect(find.text(_leadLabel), findsOneWidget);
      expect(chip(10), findsOneWidget);
      final node = tester.getSemantics(
        find.bySemanticsLabel('10 minutes before leave-by'),
      );
      expect(node.flagsCollection.isEnabled.name, isNot('isTrue'));

      // A tap changes nothing while they are off.
      await tester.tap(chip(20), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(settings.state.leaveByLeadMinutes, 10);
      handle.dispose();
    });

    testWidgetsOn('show the label, five choices and the current lead time '
        'while on', (tester) async {
      setUpSettings();
      await pump(tester);

      expect(find.text(_leadLabel), findsOneWidget);
      for (final minutes in [5, 10, 15, 20, 30]) {
        expect(chip(minutes), findsOneWidget, reason: '$minutes');
      }
    });

    testWidgetsOn('are enabled and disabled with the toggle', (tester) async {
      final handle = tester.ensureSemantics();
      setUpSettings();
      await pump(tester);

      bool enabled() =>
          tester
              .getSemantics(find.bySemanticsLabel('10 minutes before leave-by'))
              .flagsCollection
              .isEnabled
              .name ==
          'isTrue';
      expect(enabled(), isTrue);

      await turnOff(tester);
      expect(enabled(), isFalse);

      await tapToggle(tester); // on again (permission granted)
      expect(enabled(), isTrue);
      handle.dispose();
    });

    testWidgetsOn('tapping 20 persists leaveByLeadMinutes = 20', (
      tester,
    ) async {
      setUpSettings();
      await pump(tester);

      await tester.tap(chip(20), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(settings.state.leaveByLeadMinutes, 20);
      expect(repository.stored!.leaveByLeadMinutes, 20);
    });

    testWidgetsOn('the lead time survives turning the toggle off and on', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      setUpSettings();
      settings.notifier.setLeaveByLeadMinutes(30);
      await pump(tester);

      await turnOff(tester);
      await tapToggle(tester);

      expect(settings.state.leaveByLeadMinutes, 30);
      final node = tester.getSemantics(
        find.bySemanticsLabel('30 minutes before leave-by'),
      );
      expect(node.flagsCollection.isSelected.name, 'isTrue');
      handle.dispose();
    });

    testWidgetsOn('the notifier maps an invalid lead time to 10', (
      tester,
    ) async {
      setUpSettings();
      settings.notifier.setLeaveByLeadMinutes(20);
      settings.notifier.setLeaveByLeadMinutes(7);

      expect(settings.state.leaveByLeadMinutes, 10);
    });
  });

  group('accessibility', () {
    testWidgetsOn('each chip is a button labelled "<n> minutes before '
        'leave-by" and only the current one is selected', (tester) async {
      final handle = tester.ensureSemantics();
      setUpSettings();
      await pump(tester);

      for (final minutes in [5, 10, 15, 20, 30]) {
        final node = tester.getSemantics(
          find.bySemanticsLabel('$minutes minutes before leave-by'),
        );
        expect(node.flagsCollection.isButton, isTrue, reason: '$minutes');
        expect(
          node.flagsCollection.isSelected.name == 'isTrue',
          minutes == 10,
          reason: '$minutes',
        );
      }
      handle.dispose();
    });

    testWidgetsOn('the selected chip follows the chosen lead time', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      setUpSettings();
      settings.notifier.setLeaveByLeadMinutes(20);
      await pump(tester);

      final node = tester.getSemantics(
        find.bySemanticsLabel('20 minutes before leave-by'),
      );
      expect(node.flagsCollection.isSelected.name, 'isTrue');
      handle.dispose();
    });

    testWidgetsOn('the page meets the tap target and contrast guidelines '
        'with the banner and the chips visible', (tester) async {
      final handle = tester.ensureSemantics();
      setUpSettings(notifications: AppPermissionStatus.denied);
      await pump(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgetsOn('at 2.0 text scale the page does not overflow', (
      tester,
    ) async {
      setUpSettings(notifications: AppPermissionStatus.denied);
      await pump(tester, textScale: 2.0);

      expect(tester.takeException(), isNull);
      expect(find.text(_deniedBanner), findsOneWidget);
      expect(find.text(_leadLabel), findsOneWidget);
    });

    testWidgetsOn('at 2.0 text scale the chips still select', (tester) async {
      setUpSettings();
      await pump(tester, textScale: 2.0);

      await tester.ensureVisible(chip(20));
      await tester.tap(chip(20), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(settings.state.leaveByLeadMinutes, 20);
    });
  });
}
