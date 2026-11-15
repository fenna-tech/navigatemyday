import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/groups/controllers/groups_controller.dart';
import 'package:navigatemyday/features/groups/group_detail_page.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_members_sheet.dart';

Widget createTestApp(Widget child) {
  return MaterialApp(theme: AppTheme.light, home: child);
}

void main() {
  group('Groups UI (S8–S11) Widget Tests', () {
    late GroupsController controller;

    setUp(() {
      controller = GroupsController();
    });

    tearDown(() {
      controller.dispose();
    });

    testWidgets('AppShell navigates to GroupsHubPage from Settings tab', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(theme: AppTheme.light, home: const AppShell()),
        ),
      );
      await tester.pumpAndSettle();

      // Tap settings tab (index 3)
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      // Verify Shared groups entry card is present
      expect(find.text('Shared groups'), findsOneWidget);
      expect(find.text('1 active group'), findsOneWidget);

      // Tap Shared groups card to push GroupsHubPage
      await tester.tap(find.text('Shared groups'));
      await tester.pumpAndSettle();

      // Verify GroupsHubPage is shown
      expect(find.text('YOUR GROUPS'), findsOneWidget);
      expect(find.text('Family Care'), findsOneWidget);
      expect(find.text('JOIN A GROUP'), findsOneWidget);
      expect(find.text('Join group'), findsOneWidget);
    });

    testWidgets('GroupsHubPage displays groups and supports create dialog', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestApp(GroupsHubPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Verify Family Care is rendered
      expect(find.text('Family Care'), findsOneWidget);
      expect(find.text('Owner · 3 members'), findsOneWidget);

      // Tap + button to open Create Group dialog
      await tester.tap(find.byIcon(CupertinoIcons.add));
      await tester.pumpAndSettle();

      expect(find.text('Create group'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Create'), findsOneWidget);

      // Enter group name
      await tester.enterText(
        find.widgetWithText(
          CupertinoTextField,
          'e.g. Care Team, Vacation, Family',
        ),
        'New Roadtrip',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      // Should have created and navigated to GroupDetailPage
      expect(find.text('New Roadtrip'), findsOneWidget);
    });

    testWidgets('GroupsHubPage allows scanning sample QR code and joining', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestApp(GroupsHubPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Tap Scan QR code
      await tester.tap(find.text('Scan QR code'));
      await tester.pumpAndSettle();

      expect(find.text('Use code XK92P4'), findsOneWidget);
      await tester.tap(find.text('Use code XK92P4'));
      await tester.pumpAndSettle();

      // TextField has code XK92P4
      expect(find.text('XK92P4'), findsOneWidget);

      // Toggle "Join as viewer"
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pumpAndSettle();

      // Tap Join group
      await tester.tap(find.text('Join group'));
      await tester.pumpAndSettle();

      // Joined group detail page shown
      expect(find.text('Shared Group (XK92P4)'), findsOneWidget);
    });

    testWidgets('GroupDetailPage displays Events, Places, and Day sheet tabs', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestApp(
          GroupDetailPage(controller: controller, groupId: 'group_family_care'),
        ),
      );
      await tester.pumpAndSettle();

      // Header
      expect(find.text('Family Care'), findsOneWidget);
      expect(find.text('Members'), findsOneWidget);

      // Tab 0: Events
      expect(find.text('Cardiology Checkup'), findsOneWidget);
      expect(find.text('Pharmacy Pickup'), findsOneWidget);

      // Switch to Places tab
      await tester.tap(find.text('Places'));
      await tester.pumpAndSettle();

      expect(find.text('Oak Clinic'), findsOneWidget);
      expect(find.text('100 Medical Center Way'), findsOneWidget);

      // Tap "Go" pill button
      await tester.tap(find.text('Go'));
      await tester.pump();

      expect(find.text('Starting directions to Oak Clinic...'), findsOneWidget);
      await tester.pumpAndSettle();

      // Switch to Day sheet tab
      await tester.tap(find.text('Day sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Save day sheet'), findsOneWidget);

      // Tap "Save day sheet"
      await tester.tap(find.text('Save day sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Day sheet saved'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'GroupInviteMembersSheet renders QR invite and Members roster',
      (tester) async {
        final sampleGroup = controller.groups.first;

        await tester.pumpWidget(
          createTestApp(
            Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => GroupInviteMembersSheet.show(
                    ctx,
                    controller: controller,
                    group: sampleGroup,
                  ),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        // Tab 0: Invite
        expect(find.text('navigatemyday://join/XK92P4'), findsOneWidget);
        expect(find.text('XK92P4'), findsOneWidget);
        expect(find.text('Copy link'), findsOneWidget);
        expect(find.text('Share'), findsOneWidget);
        expect(find.text('Rotate join code'), findsOneWidget);

        // Rotate code
        await tester.tap(find.text('Rotate join code'));
        await tester.pump();
        expect(find.text('Join code rotated'), findsOneWidget);
        await tester.pumpAndSettle();

        // Switch to Members tab
        await tester.tap(find.text('Members'));
        await tester.pumpAndSettle();

        expect(find.text('3 members'), findsOneWidget);
        expect(find.text('You (Owner)'), findsOneWidget);
        expect(find.text('Mom (Viewer)'), findsOneWidget);
        expect(find.text('Alex (Editor)'), findsOneWidget);
        expect(find.text('Delete group'), findsOneWidget);

        // Revoke Mom
        final revokeButtons = find.text('Revoke');
        expect(revokeButtons, findsWidgets);
        await tester.tap(revokeButtons.first);
        await tester.pumpAndSettle();

        expect(find.text('Revoke member'), findsOneWidget);
        await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Revoke'));
        await tester.pumpAndSettle();

        // Mom should now be removed
        expect(find.text('2 members'), findsOneWidget);
      },
    );
  });
}
