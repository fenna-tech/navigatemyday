// Leave-by alerts in Settings (M14-5): the toggle and its notification
// permission flow, the "Allow" hint, and the lead-time row.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/settings_fixtures.dart';
import 'support/settings_test_support.dart';

const _toggleTitle = 'Leave-by alerts';
const _hint = 'Allow notifications to get reminders';
const _leadLabel = 'Remind me';
const _leadValue10 = '10 min before leave-by';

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
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapToggle(WidgetTester tester) async {
    await tester.tap(switchInRow(_toggleTitle));
    await tester.pumpAndSettle();
  }

  bool toggleValue(WidgetTester tester) =>
      tester.widget<CupertinoSwitch>(switchInRow(_toggleTitle)).value;

  group('toggle on', () {
    testWidgetsOn('with permission granted saves it on and asks once', (
      tester,
    ) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.granted,
      );
      await pump(tester);

      await tapToggle(tester);

      expect(settings.leaveByReminders, isTrue);
      expect(toggleValue(tester), isTrue);
      expect(permissions.requests, [FakePermissionRequest.notifications]);
      expect(repository.stored!.leaveByReminders, isTrue);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('with permission already granted saves it on', (
      tester,
    ) async {
      setUpSettings(enabled: false);
      await pump(tester);

      await tapToggle(tester);

      expect(settings.leaveByReminders, isTrue);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('with permission refused keeps it off and shows the '
        'notifications recovery sheet', (tester) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.denied,
      );
      await pump(tester);

      await tapToggle(tester);

      expect(settings.leaveByReminders, isFalse);
      expect(toggleValue(tester), isFalse);
      expect(find.byType(PermissionRecoverySheet), findsOneWidget);
      expect(find.text('Allow notifications'), findsOneWidget);
      expect(
        find.text(
          'NavigateMyDay needs notifications to remind you when it is time '
          'to leave.',
        ),
        findsOneWidget,
      );
      // The calendar copy of the same sheet is not shown.
      expect(find.text('Allow full calendar access'), findsNothing);
      expect(repository.saved.where((s) => s.leaveByReminders), isEmpty);
    });

    testWidgetsOn('refused: the sheet can open the OS settings', (
      tester,
    ) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.denied,
        requestResult: AppPermissionStatus.denied,
      );
      await pump(tester);
      await tapToggle(tester);

      await tester.tap(find.text('Open iOS Settings'));
      await tester.pump();

      expect(permissions.openSettingsCalls, 1);
    });
  });

  group('toggle off', () {
    testWidgetsOn('saves it off and never prompts', (tester) async {
      setUpSettings(notifications: AppPermissionStatus.notDetermined);
      await pump(tester);

      await tapToggle(tester);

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

      await tapToggle(tester);

      expect(settings.leaveByReminders, isFalse);
      expect(permissions.requests, isEmpty);
    });
  });

  group('permission hint row', () {
    testWidgetsOn('is hidden while the toggle is on and permission granted', (
      tester,
    ) async {
      setUpSettings();
      await pump(tester);

      expect(find.text(_hint), findsNothing);
    });

    testWidgetsOn('shows while the toggle is on and permission is denied', (
      tester,
    ) async {
      setUpSettings(notifications: AppPermissionStatus.denied);
      await pump(tester);

      expect(find.text(_hint), findsOneWidget);
      expect(find.text('Allow'), findsOneWidget);
    });

    testWidgetsOn('shows while the toggle is on and permission undecided', (
      tester,
    ) async {
      setUpSettings(notifications: AppPermissionStatus.notDetermined);
      await pump(tester);

      expect(find.text(_hint), findsOneWidget);
    });

    testWidgetsOn('is hidden while the toggle is off, whatever the '
        'permission', (tester) async {
      setUpSettings(enabled: false, notifications: AppPermissionStatus.denied);
      await pump(tester);

      expect(find.text(_hint), findsNothing);
      expect(find.text('Allow'), findsNothing);
    });

    testWidgetsOn('appears when permission is revoked and goes away when it '
        'is granted again', (tester) async {
      setUpSettings();
      await pump(tester);
      expect(find.text(_hint), findsNothing);

      permissions.notifications = AppPermissionStatus.denied;
      await tester.pumpAndSettle();
      expect(find.text(_hint), findsOneWidget);

      permissions.notifications = AppPermissionStatus.granted;
      await tester.pumpAndSettle();
      expect(find.text(_hint), findsNothing);
    });

    testWidgetsOn('Allow asks for permission and hides the hint when it is '
        'granted', (tester) async {
      setUpSettings(
        notifications: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.granted,
      );
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();

      expect(permissions.requests, [FakePermissionRequest.notifications]);
      expect(find.text(_hint), findsNothing);
      expect(settings.leaveByReminders, isTrue);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
    });

    testWidgetsOn('Allow refused shows the recovery sheet and keeps the '
        'toggle on', (tester) async {
      setUpSettings(
        notifications: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.denied,
      );
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();

      expect(find.byType(PermissionRecoverySheet), findsOneWidget);
      expect(settings.leaveByReminders, isTrue);
    });
  });

  group('lead-time row', () {
    testWidgetsOn('is hidden while the toggle is off', (tester) async {
      setUpSettings(enabled: false);
      await pump(tester);

      expect(find.text(_leadLabel), findsNothing);
      expect(find.text(_leadValue10), findsNothing);
    });

    testWidgetsOn('shows the label and the current lead time while on', (
      tester,
    ) async {
      setUpSettings();
      await pump(tester);

      expect(find.text(_leadLabel), findsOneWidget);
      expect(find.text(_leadValue10), findsOneWidget);
    });

    testWidgetsOn('appears and disappears with the toggle', (tester) async {
      setUpSettings();
      await pump(tester);

      await tapToggle(tester); // off
      expect(find.text(_leadLabel), findsNothing);

      await tapToggle(tester); // on again (permission granted)
      expect(find.text(_leadLabel), findsOneWidget);
    });

    testWidgetsOn('tapping it lists the choices and marks the current one', (
      tester,
    ) async {
      setUpSettings();
      await pump(tester);

      await tester.tap(find.text(_leadLabel));
      await tester.pumpAndSettle();

      expect(find.text('Remind me before leave-by'), findsOneWidget);
      for (final minutes in [5, 10, 15, 20, 30]) {
        expect(find.text('$minutes min before leave-by'), findsWidgets);
      }
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgetsOn('picking 20 persists leaveByLeadMinutes = 20', (
      tester,
    ) async {
      setUpSettings();
      await pump(tester);

      await tester.tap(find.text(_leadLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20 min before leave-by').last);
      await tester.pumpAndSettle();

      expect(settings.state.leaveByLeadMinutes, 20);
      expect(repository.stored!.leaveByLeadMinutes, 20);
      expect(find.text('20 min before leave-by'), findsOneWidget);
      expect(find.text('Remind me before leave-by'), findsNothing);
    });

    testWidgetsOn('Cancel leaves the lead time as it was', (tester) async {
      setUpSettings();
      await pump(tester);

      await tester.tap(find.text(_leadLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(settings.state.leaveByLeadMinutes, 10);
      expect(find.text(_leadValue10), findsOneWidget);
    });

    testWidgetsOn('the lead time survives turning the toggle off and on', (
      tester,
    ) async {
      setUpSettings();
      settings.notifier.setLeaveByLeadMinutes(30);
      await pump(tester);

      await tapToggle(tester);
      await tapToggle(tester);

      expect(find.text('30 min before leave-by'), findsOneWidget);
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
    testWidgetsOn('the lead row has a button label with its current value', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      setUpSettings();
      await pump(tester);

      final label = find.bySemanticsLabel('$_leadLabel, $_leadValue10');
      expect(label, findsOneWidget);
      final data = tester.getSemantics(label);
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.label, '$_leadLabel, $_leadValue10');
      handle.dispose();
    });

    testWidgetsOn('the lead row label follows the chosen lead time', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      setUpSettings();
      settings.notifier.setLeaveByLeadMinutes(20);
      await pump(tester);

      expect(
        find.bySemanticsLabel('$_leadLabel, 20 min before leave-by'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgetsOn('the leave-by section meets the tap target and contrast '
        'guidelines with the hint and the lead row visible', (tester) async {
      final handle = tester.ensureSemantics();
      setUpSettings(notifications: AppPermissionStatus.denied);
      await pump(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgetsOn('at 2.0 text scale the leave-by rows do not overflow', (
      tester,
    ) async {
      setUpSettings(notifications: AppPermissionStatus.denied);
      await pump(tester, textScale: 2.0);

      expect(tester.takeException(), isNull);
      expect(find.text(_hint), findsOneWidget);
      expect(find.text(_leadLabel), findsOneWidget);
    });

    testWidgetsOn('at 2.0 text scale the lead row still opens its picker', (
      tester,
    ) async {
      setUpSettings();
      await pump(tester, textScale: 2.0);

      await tester.tap(find.text(_leadLabel));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Remind me before leave-by'), findsOneWidget);
    });
  });
}
