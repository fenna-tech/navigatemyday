import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/features/groups/group_detail_page.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_members_sheet.dart';

import 'support/groups_test_support.dart';

void main() {
  setUp(GroupsHubPage.resetColdStartForTest);

  group('Groups UI (S8-S11) widget tests', () {
    testWidgets(
      'AppShell opens the hub from the Settings tab and the count follows the sync',
      (tester) async {
        final repo = FakeGroupsRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [groupsRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(theme: AppTheme.light, home: const AppShell()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();

        expect(find.text('Shared groups'), findsOneWidget);
        expect(find.text('0 active groups'), findsOneWidget);

        await tester.tap(find.text('Shared groups'));
        await tester.pumpAndSettle();
        expect(find.text('YOUR GROUPS'), findsOneWidget);
        expect(find.text('Family Care'), findsOneWidget);
        expect(find.text('JOIN A GROUP'), findsOneWidget);
        expect(find.text('Join group'), findsOneWidget);

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(find.text('1 active group'), findsOneWidget);
      },
    );

    testWidgets('hub creates a group and lands on its detail page', (
      tester,
    ) async {
      final repo = FakeGroupsRepository();
      await pumpGroupsApp(tester, const GroupsHubPage(), repo: repo);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(CupertinoIcons.add));
      await tester.pumpAndSettle();
      expect(find.text('Create group'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(
          CupertinoTextField,
          'e.g. Care Team, Vacation, Family',
        ),
        'New Roadtrip',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupDetailPage), findsOneWidget);
      expect(find.text('New Roadtrip'), findsOneWidget);
    });

    testWidgets(
      'hub joins by typed code as a viewer and lands on the detail page',
      (tester) async {
        final repo = FakeGroupsRepository();
        await pumpGroupsApp(tester, const GroupsHubPage(), repo: repo);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(CupertinoTextField).last, 'xk92p4');
        await tester.ensureVisible(find.byType(CupertinoSwitch));
        await tester.tap(find.byType(CupertinoSwitch));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Join group'));
        await tester.pumpAndSettle();
        expect(find.byType(GroupDetailPage), findsOneWidget);
        expect(find.text('Shared Group (XK92P4)'), findsOneWidget);
      },
    );

    testWidgets(
      'detail walks Events, Places and Day sheet and saves the sheet',
      (tester) async {
        final repo = FakeGroupsRepository();
        await pumpGroupsApp(
          tester,
          const GroupDetailPage(groupId: sampleGroupId),
          repo: repo,
          syncFirst: true,
        );
        await tester.pumpAndSettle();
        expect(find.text('Family Care'), findsOneWidget);
        await tester.tap(find.text('Places'));
        await tester.pumpAndSettle();
        expect(find.text('Oak Clinic'), findsOneWidget);
        expect(find.text('100 Medical Center Way'), findsOneWidget);
        await tester.tap(find.text('Day sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Cardiology Checkup'), findsOneWidget);
        await tester.tap(find.text('Save day sheet'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Day sheet saved'), findsOneWidget);
        await tester.pumpAndSettle();
      },
    );
  });

  group('accessibility', () {
    /// A screen to check: pumps it, optionally after [setup].
    final screens = <String, Future<void> Function(WidgetTester)>{
      'hub': (tester) async {
        await pumpGroupsApp(
          tester,
          const GroupsHubPage(),
          repo: FakeGroupsRepository(),
        );
        await tester.pumpAndSettle();
      },
      for (final tab in ['Events', 'Places', 'Day sheet'])
        'detail $tab tab': (tester) async {
          await pumpGroupsApp(
            tester,
            const GroupDetailPage(groupId: sampleGroupId),
            repo: FakeGroupsRepository(),
            syncFirst: true,
          );
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
        },
      'members sheet': (tester) async {
        late ProviderContainer container;
        container = await pumpGroupsApp(
          tester,
          Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => GroupInviteMembersSheet.show(
                  ctx,
                  group: container.groupsState.groups.single,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
          repo: FakeGroupsRepository(),
          syncFirst: true,
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Members'));
        await tester.pumpAndSettle();
      },
    };

    final guidelines = <String, AccessibilityGuideline>{
      'iOS tap target': iOSTapTargetGuideline,
      'labeled tap target': labeledTapTargetGuideline,
      'text contrast': textContrastGuideline,
      'Android tap target': androidTapTargetGuideline,
    };

    // Accessibility defects found in the existing Groups UI (not caused by
    // M3). Each is a lib bug to fix; the test is the repro. Remove the entry
    // when it is fixed.
    const androidReason =
        'BUG: tap targets are 44 pt (app-wide convention); Android guideline needs 48 dp';
    const bugs = <String, String>{
      'hub|iOS tap target':
          'BUG: the "Join as viewer" CupertinoSwitch is 59x39 pt (needs 44)',
      'hub|labeled tap target': 'BUG: the "Join as viewer" switch and the app-bar "+" button have no semantic label',
      'hub|text contrast': 'BUG: the disabled "Join group" label is 1.80:1 (white on primary at 40% alpha)',
      'hub|Android tap target': androidReason,
      'hub|overflow': 'BUG: hub overflows by 61 px at a 2x text scale',
      'detail Events tab|iOS tap target': 'BUG: the Events / Places / Day sheet segments are 120x36 pt (needs 44)',
      'detail Events tab|Android tap target': androidReason,
      'detail Events tab|overflow':
          'BUG: the detail app bar overflows by 78 px at a 2x text scale',
      'detail Places tab|iOS tap target': 'BUG: the Events / Places / Day sheet segments are 120x36 pt (needs 44)',
      'detail Places tab|Android tap target': androidReason,
      'detail Places tab|overflow':
          'BUG: the detail app bar overflows by 78 px at a 2x text scale',
      'detail Day sheet tab|iOS tap target': 'BUG: the Events / Places / Day sheet segments are 120x36 pt (needs 44)',
      'detail Day sheet tab|Android tap target': androidReason,
      'detail Day sheet tab|overflow': 'BUG: the app bar overflows by 78 px and the "Today" header row by 275 px at a 2x text scale',
      'members sheet|iOS tap target':
          'BUG: the Invite / Members segments are 36 pt high (needs 44)',
      'members sheet|labeled tap target':
          'BUG: the close (x) button has no semantic label',
      'members sheet|text contrast':
          'BUG: the "Delete group" label is 4.12:1 (needs 4.5)',
      'members sheet|Android tap target': androidReason,
      'members sheet|overflow':
          'BUG: the sheet rows overflow by up to 174 px at a 2x text scale',
    };

    for (final screen in screens.entries) {
      for (final guideline in guidelines.entries) {
        testWidgets(
          _name(
            '${screen.key} meets the ${guideline.key} guideline',
            bugs['${screen.key}|${guideline.key}'],
          ),
          (tester) async {
            final handle = tester.ensureSemantics();
            await tester.binding.setSurfaceSize(const Size(400, 900));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            await screen.value(tester);
            await expectLater(tester, meetsGuideline(guideline.value));
            handle.dispose();
          },
          skip: bugs['${screen.key}|${guideline.key}'] != null,
        );
      }

      testWidgets(
        _name(
          '${screen.key} does not overflow at a 2x text scale',
          bugs['${screen.key}|overflow'],
        ),
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(400, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          tester.platformDispatcher.textScaleFactorTestValue = 2.0;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await screen.value(tester);
          expect(tester.takeException(), isNull);
        },
        skip: bugs['${screen.key}|overflow'] != null,
      );
    }
  });
}

/// The test name; a known bug is appended to it (`testWidgets` skips take no
/// reason).
String _name(String name, String? bug) => bug == null ? name : '$name ($bug)';
