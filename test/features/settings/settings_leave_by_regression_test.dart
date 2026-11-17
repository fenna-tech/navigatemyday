// Regression tests for the review fixes to the Leave-by flow in Settings >
// Reminders: the banner's "Allow" is a real semantics button, and a pending
// notification request is never repeated or applied after the user changed
// their mind. Changed with Settings v2 (V-SET-6): turning the toggle on applies
// at once and the OS answer only changes the status row or banner, and turning
// it off asks first.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/features/settings/pages/reminders_settings_page.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';

import '../../fixtures/settings_fixtures.dart';
import 'support/settings_test_support.dart';

const _toggleTitle = 'Leave-by alerts';
const _deniedBanner =
    'Notifications are off. Turn them on in Settings to get leave-by alerts.';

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
    AppPermissionStatus notifications = AppPermissionStatus.notDetermined,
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
          home: const RemindersSettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapToggleNoSettle(WidgetTester tester) async {
    await tapToggleRow(tester, find.text(_toggleTitle));
    await tester.pump();
  }

  /// Taps the toggle while it is on and confirms "Turn off reminders?" (the
  /// sheet's own button), settling the sheet but not any pending request.
  Future<void> confirmTurnOff(WidgetTester tester) async {
    await tapToggleNoSettle(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.widgetWithText(AppButton, 'Turn off').first);
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('the Allow action through semantics', () {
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
      expect(
        find.text('Allow notifications to get leave-by alerts'),
        findsNothing,
      );
      expect(find.text('Allowed'), findsOneWidget);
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
    testWidgetsOn('a toggle-on asks once; a refusal then shows one warning '
        'banner and the toggle stays on', (tester) async {
      setUpSettings(enabled: false, requestResult: AppPermissionStatus.denied);
      await pump(tester);

      await tapToggleNoSettle(tester);
      expect(permissions.prompts, 1);
      expect(settings.leaveByReminders, isTrue); // applied at once

      permissions.answer();
      await tester.pumpAndSettle();

      expect(permissions.prompts, 1);
      expect(find.text(_deniedBanner), findsOneWidget);
      expect(find.byType(PermissionRecoverySheet), findsNothing);
      expect(settings.leaveByReminders, isTrue);
    });

    testWidgetsOn('a toggle-on while the Allow request is pending asks only '
        'once', (tester) async {
      setUpSettings(enabled: false, requestResult: AppPermissionStatus.denied);
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pump();
      await tapToggleNoSettle(tester); // on, while the prompt is open
      expect(permissions.prompts, 1);

      permissions.answer();
      await tester.pumpAndSettle();

      expect(permissions.prompts, 1);
      expect(find.text(_deniedBanner), findsOneWidget);
    });

    testWidgetsOn('tapping Allow twice asks only once', (tester) async {
      setUpSettings(requestResult: AppPermissionStatus.denied);
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pump();
      await tester.tap(find.text('Allow'));
      await tester.pump();

      permissions.answer();
      await tester.pumpAndSettle();

      expect(permissions.prompts, 1);
      expect(find.text(_deniedBanner), findsOneWidget);
    });

    testWidgetsOn('a second request is allowed once the first has finished '
        'without an answer', (tester) async {
      // The OS dismissed the prompt without deciding: the banner stays.
      setUpSettings(requestResult: AppPermissionStatus.notDetermined);
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pump();
      permissions.answer();
      await tester.pumpAndSettle();
      expect(find.text('Allow'), findsOneWidget);

      await tester.tap(find.text('Allow'));
      await tester.pump();

      expect(permissions.prompts, 2);
      permissions.answer();
      await tester.pumpAndSettle();
    });

    testWidgetsOn('turning it off while the request is pending, then the '
        'request granting, leaves the setting off', (tester) async {
      setUpSettings(requestResult: AppPermissionStatus.granted);
      await pump(tester);

      await tester.tap(find.text('Allow'));
      await tester.pump();
      await confirmTurnOff(tester); // user turns it off (V-SET-7)
      expect(settings.leaveByReminders, isFalse);

      permissions.answer(); // the OS grants
      await tester.pumpAndSettle();

      expect(settings.leaveByReminders, isFalse);
      expect(toggleValue(tester, _toggleTitle), isFalse);
      expect(find.text('Allowed'), findsOneWidget);
    });

    testWidgetsOn('a toggle-on request that grants after the user turned the '
        'switch off does not turn it back on', (tester) async {
      setUpSettings(enabled: false);
      await pump(tester);

      await tapToggleNoSettle(tester); // on; asks, stays pending
      expect(settings.leaveByReminders, isTrue);
      await confirmTurnOff(tester); // off before the OS has answered
      expect(settings.leaveByReminders, isFalse);

      permissions.answer(); // the OS grants
      await tester.pumpAndSettle();

      expect(settings.leaveByReminders, isFalse);
      expect(permissions.prompts, 1);
    });

    testWidgetsOn('a toggle-on whose request is granted keeps it on and '
        'shows "Allowed"', (tester) async {
      setUpSettings(enabled: false);
      await pump(tester);

      await tapToggleNoSettle(tester);
      expect(settings.leaveByReminders, isTrue); // not held back by the OS
      expect(find.text('Allowed'), findsNothing);
      permissions.answer();
      await tester.pumpAndSettle();

      expect(settings.leaveByReminders, isTrue);
      expect(find.text('Allowed'), findsOneWidget);
    });

    testWidgetsOn('leaving the page while the request is pending changes '
        'nothing and throws nothing', (tester) async {
      setUpSettings(enabled: false);
      await pump(tester);

      await tapToggleNoSettle(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      permissions.answer();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(settings.leaveByReminders, isTrue);
    });
  });
}
