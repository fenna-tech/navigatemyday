// Regression tests for the review fixes to the Leave-by flow in Settings:
// the "Allow" hint is a real semantics button, and a pending notification
// request is never repeated or applied after the user changed their mind.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/settings_fixtures.dart';
import 'support/settings_test_support.dart';

const _toggleTitle = 'Leave-by alerts';

/// An OS prompt that stays open until [answer] is called.
class _SlowPermissionService extends FakePermissionService {
  _SlowPermissionService({
    super.notifications,
    super.notificationsRequestResult,
  });

  Completer<void>? _open;
  int prompts = 0;

  Future<void> answer() async {
    _open!.complete();
    _open = null;
  }

  @override
  Future<AppPermissionStatus> requestNotifications() async {
    prompts++;
    _open = Completer<void>();
    await _open!.future;
    return super.requestNotifications();
  }
}

void main() {
  late _SlowPermissionService permissions;
  late TestSettings settings;

  void setUpSettings({
    bool enabled = true,
    AppPermissionStatus notifications = AppPermissionStatus.denied,
    AppPermissionStatus requestResult = AppPermissionStatus.granted,
  }) {
    permissions = _SlowPermissionService(
      notifications: notifications,
      notificationsRequestResult: requestResult,
    );
    settings = TestSettings(
      settings: fxDemoSettings().copyWith(leaveByReminders: enabled),
      permissions: permissions,
    );
  }

  Future<void> pump(WidgetTester tester) async {
    await useTallSurface(tester);
    await tester.pumpWidget(
      settings.scope(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('the Allow hint through semantics', () {
    testWidgetsOn('is a button with the Allow label', (tester) async {
      final handle = tester.ensureSemantics();
      setUpSettings();
      await pump(tester);

      final node = tester.getSemantics(find.bySemanticsLabel('Allow'));

      expect(node.flagsCollection.isButton, isTrue);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    testWidgetsOn('activating it through semantics asks for permission', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      setUpSettings();
      await pump(tester);

      tester.semantics.tap(find.semantics.byLabel('Allow'));
      await tester.pump();

      expect(permissions.prompts, 1);
      permissions.answer();
      await tester.pumpAndSettle();
      expect(find.text('Allow notifications to get reminders'), findsNothing);
      handle.dispose();
    });

    testWidgetsOn('is exposed once, not as a merged duplicate', (tester) async {
      final handle = tester.ensureSemantics();
      setUpSettings();
      await pump(tester);

      expect(find.bySemanticsLabel('Allow'), findsOneWidget);
      handle.dispose();
    });
  });

  group('a pending notification request', () {
    testWidgetsOn('a double toggle-on asks only once and shows at most one '
        'recovery sheet', (tester) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.notDetermined,
        requestResult: AppPermissionStatus.denied,
      );
      await pump(tester);

      await tester.tap(switchInRow(_toggleTitle));
      await tester.pump();
      await tester.tap(switchInRow(_toggleTitle));
      await tester.pump();
      expect(permissions.prompts, 1);

      permissions.answer();
      await tester.pumpAndSettle();

      expect(permissions.prompts, 1);
      expect(find.byType(PermissionRecoverySheet), findsOneWidget);
      expect(settings.leaveByReminders, isFalse);
    });

    testWidgetsOn('a toggle-on while the Allow request is pending asks only '
        'once', (tester) async {
      setUpSettings(requestResult: AppPermissionStatus.denied);
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pump();
      // The switch is on, so a tap turns it off, and another turns it on
      // again, both while the first request is still open.
      await tester.tap(switchInRow(_toggleTitle));
      await tester.pump();
      await tester.tap(switchInRow(_toggleTitle));
      await tester.pump();
      expect(permissions.prompts, 1);

      permissions.answer();
      await tester.pumpAndSettle();

      expect(permissions.prompts, 1);
      expect(find.byType(PermissionRecoverySheet), findsOneWidget);
    });

    testWidgetsOn('tapping Allow twice asks only once and shows at most one '
        'recovery sheet', (tester) async {
      setUpSettings(requestResult: AppPermissionStatus.denied);
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pump();
      await tester.tap(find.text('Allow'));
      await tester.pump();

      permissions.answer();
      await tester.pumpAndSettle();

      expect(permissions.prompts, 1);
      expect(find.byType(PermissionRecoverySheet), findsOneWidget);
    });

    testWidgetsOn('a second request is allowed once the first has finished', (
      tester,
    ) async {
      setUpSettings(requestResult: AppPermissionStatus.denied);
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pump();
      permissions.answer();
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10)); // dismiss the sheet
      await tester.pumpAndSettle();
      expect(find.byType(PermissionRecoverySheet), findsNothing);

      await tester.tap(find.text('Allow'));
      await tester.pump();

      expect(permissions.prompts, 2);
      permissions.answer();
      await tester.pumpAndSettle();
    });

    testWidgetsOn('toggling off while the request is pending, then the '
        'request granting, leaves the setting off', (tester) async {
      setUpSettings(requestResult: AppPermissionStatus.granted);
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pump();
      await tester.tap(switchInRow(_toggleTitle)); // user turns it off
      await tester.pump();
      expect(settings.leaveByReminders, isFalse);

      permissions.answer(); // the OS grants
      await tester.pumpAndSettle();

      expect(settings.leaveByReminders, isFalse);
      expect(
        tester.widget<CupertinoSwitch>(switchInRow(_toggleTitle)).value,
        isFalse,
      );
    });

    testWidgetsOn('a toggle-on request that grants after the user turned the '
        'switch off does not turn it back on', (tester) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.notDetermined,
      );
      await pump(tester);

      await tester.tap(switchInRow(_toggleTitle)); // asks, stays pending
      await tester.pump();
      // The switch reads on (something else enabled it), and the user turns
      // it off before the OS has answered.
      settings.notifier.setLeaveByReminders(true);
      await tester.pump();
      await tester.tap(switchInRow(_toggleTitle));
      await tester.pump();
      expect(settings.leaveByReminders, isFalse);

      permissions.answer(); // the OS grants
      await tester.pumpAndSettle();

      expect(settings.leaveByReminders, isFalse);
      expect(permissions.prompts, 1);
    });

    testWidgetsOn('a toggle-on whose request is granted turns it on', (
      tester,
    ) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.notDetermined,
      );
      await pump(tester);

      await tester.tap(switchInRow(_toggleTitle));
      await tester.pump();
      expect(settings.leaveByReminders, isFalse); // not before the answer
      permissions.answer();
      await tester.pumpAndSettle();

      expect(settings.leaveByReminders, isTrue);
    });

    testWidgetsOn('leaving the page while the request is pending changes '
        'nothing and throws nothing', (tester) async {
      setUpSettings(
        enabled: false,
        notifications: AppPermissionStatus.notDetermined,
      );
      await pump(tester);

      await tester.tap(switchInRow(_toggleTitle));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      permissions.answer();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(settings.leaveByReminders, isFalse);
    });
  });
}
