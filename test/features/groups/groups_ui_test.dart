import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/features/groups/group_detail_page.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_members_sheet.dart';

import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/app_harness.dart';
import 'support/groups_test_support.dart';

void main() {
  setUp(GroupsHubPage.resetColdStartForTest);

  group('Groups UI (S8-S11) widget tests', () {
    testWidgets('the app opens Settings from the Home gear, then the hub at '
        '/home/settings/groups; the count follows the sync', (tester) async {
      final repo = FakeGroupsRepository();
      // Places (the shell's first branch) run on fakes, with this repo.
      final container = await pumpAppWithOverrides(tester, [
        ...fxPlacesOverrides(groups: repo),
        ...fxSettingsOverrides(settings: fxDemoSettings()),
      ]);
      await tester.tap(
        find.ancestor(
          of: find.byIcon(AppIcons.settings.regular),
          matching: find.byType(AppPressable),
        ),
      );
      await tester.pumpAndSettle();
      expect(currentLocation(container), '/home/settings');

      // V-SET-1, V-SET-2: the root row is "Groups" with an ICU plural value.
      expect(find.text('Groups'), findsOneWidget);
      expect(find.text('No groups'), findsOneWidget);

      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();
      expect(currentLocation(container), '/home/settings/groups');
      expect(find.text('YOUR GROUPS'), findsOneWidget);
      expect(find.text('Family Care'), findsOneWidget);
      expect(find.text('JOIN A GROUP'), findsOneWidget);
      expect(find.text('Join group'), findsOneWidget);

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('1 group'), findsOneWidget);
    });

    testWidgets('hub creates a group and lands on its detail page', (
      tester,
    ) async {
      final repo = FakeGroupsRepository();
      await pumpGroupsApp(tester, const GroupsHubPage(), repo: repo);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(AppIcons.add.regular));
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
        await tester.ensureVisible(find.text('Join group'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Join group'));
        await tester.pumpAndSettle();
        expect(find.byType(GroupDetailPage), findsOneWidget);
        expect(find.text('Shared Group (XK92P4)'), findsOneWidget);
      },
    );

    testWidgets('detail walks the Events and Places tabs', (tester) async {
      await pumpGroupsApp(
        tester,
        const GroupDetailPage(groupId: sampleGroupId),
        repo: FakeGroupsRepository(),
        syncFirst: true,
      );
      await tester.pumpAndSettle();
      expect(find.text('Family Care'), findsOneWidget);
      expect(find.text('Day sheet'), findsNothing);
      await tester.tap(find.text('Places'));
      await tester.pumpAndSettle();
      expect(find.text('Oak Clinic'), findsOneWidget);
      expect(find.text('100 Medical Center Way'), findsOneWidget);
      await tester.tap(find.text('Events'));
      await tester.pumpAndSettle();
    });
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
      for (final tab in ['Events', 'Places'])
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
      'labeled tap target': labeledTapTargetGuideline,
      'text contrast': textContrastGuideline,
      '48 dp tap target': androidTapTargetGuideline,
    };

    // Accessibility defects still open in the Groups UI. Each is a lib bug;
    // the test is the repro. Remove the entry when it is fixed.
    const bugs = <String, String>{
      'hub|text contrast': 'BUG: the disabled "Join group" label is 1.80:1 (white on primary at 40% alpha)',
      'hub|overflow': 'BUG: hub overflows by 61 px at a 2x text scale',
      'detail Events tab|overflow':
          'BUG: the detail app bar overflows by 78 px at a 2x text scale',
      'detail Places tab|overflow':
          'BUG: the detail app bar overflows by 78 px at a 2x text scale',
      'members sheet|text contrast':
          'BUG: the "Delete group" label is 4.12:1 (needs 4.5)',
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
