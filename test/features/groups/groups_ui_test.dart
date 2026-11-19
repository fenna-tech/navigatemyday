// Groups v2 screens end to end (S8-S11 in the app): the route from Settings,
// the create and join flows, and an accessibility pass over every screen and
// sheet: tap targets (Android 48 dp and iOS 44 pt), labelled tap targets and
// text contrast at 1.0 and in dark, and no overflow at a 2.0 text scale on a
// 320 x 640 screen. The rule-level checks are in groups_v2_rules_test.dart and
// groups_v2_a11y_test.dart.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/group_detail_page.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_switch.dart';

import '../../fixtures/groups_fixtures.dart';
import 'support/groups_v2_harness.dart';

/// One screen or sheet to check.
typedef _Open = Future<void> Function(
  WidgetTester tester,
  Size size,
  double textScale,
  bool dark,
);

class _Screen {
  const _Screen(this.name, this.open, {this.dark = false});

  final String name;
  final _Open open;

  /// Also checked in dark mode.
  final bool dark;
}

Future<void> _openHub(
  WidgetTester tester,
  V2GroupsRepository repo,
  Size size,
  double textScale, {
  bool dark = false,
}) async {
  await pumpGroups(
    tester,
    repo: repo,
    size: size,
    textScale: textScale,
    dark: dark,
  );
}

Future<void> _tapAction(WidgetTester tester, String label) async {
  final button = appButton(label);
  if (button.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      button,
      300,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Rows for all three roles on the hub.
V2GroupsRepository _threeRoles() {
  final repo = V2GroupsRepository();
  repo.onSyncAll = (_) async => Ok(
    SyncOutcome(
      cursor: 'c',
      pages: [
        fxPage(
          groups: [
            fxGroup(
              'g1',
              name: 'Family Care',
              role: GroupRole.owner,
              memberCount: 3,
            ),
            fxGroup('g2', name: 'Book Club', role: GroupRole.editor),
            fxGroup('g3', name: 'Neighbours', role: GroupRole.viewer),
          ],
        ),
      ],
    ),
  );
  return repo;
}

final List<_Screen> _screens = [
  _Screen(
    'hub',
    (tester, size, scale, dark) =>
        _openHub(tester, _threeRoles(), size, scale, dark: dark),
    dark: true,
  ),
  _Screen(
    'hub empty',
    (tester, size, scale, dark) =>
        _openHub(tester, V2GroupsRepository(), size, scale, dark: dark),
  ),
  _Screen('hub with sync error', (tester, size, scale, dark) async {
    final repo = V2GroupsRepository()
      ..onSyncAll = (_) async => const Err(AppFailure.offline());
    await _openHub(tester, repo, size, scale, dark: dark);
  }),
  _Screen('create sheet', (tester, size, scale, dark) async {
    await _openHub(tester, V2GroupsRepository(), size, scale, dark: dark);
    await _tapAction(tester, l10n.groupsCreateGroup);
  }, dark: true),
  _Screen('create sheet with a failure', (tester, size, scale, dark) async {
    final repo = V2GroupsRepository();
    repo.failOnce['createGroup'] = const AppFailure.server();
    await _openHub(tester, repo, size, scale, dark: dark);
    await _tapAction(tester, l10n.groupsCreateGroup);
    await tester.enterText(find.byType(TextField), 'Trip');
    await tester.pump();
    await tester.tap(appButton(l10n.groupsCreateAction));
    await tester.pumpAndSettle();
  }),
  _Screen('group created step', (tester, size, scale, dark) async {
    await _openHub(tester, V2GroupsRepository(), size, scale, dark: dark);
    await _tapAction(tester, l10n.groupsCreateGroup);
    await tester.enterText(find.byType(TextField), 'Trip');
    await tester.pump();
    await tester.tap(appButton(l10n.groupsCreateAction));
    await tester.pumpAndSettle();
  }, dark: true),
  _Screen('join sheet', (tester, size, scale, dark) async {
    await _openHub(tester, V2GroupsRepository(), size, scale, dark: dark);
    await _tapAction(tester, l10n.groupsJoinGroup);
  }),
  _Screen('join sheet with an error', (tester, size, scale, dark) async {
    final repo = V2GroupsRepository();
    repo.failOnce['joinGroup'] = const AppFailure.notFound();
    await _openHub(tester, repo, size, scale, dark: dark);
    await _tapAction(tester, l10n.groupsJoinGroup);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    await _tapAction(tester, l10n.groupsJoinAction);
  }),
  _Screen('joined step', (tester, size, scale, dark) async {
    await _openHub(tester, V2GroupsRepository(), size, scale, dark: dark);
    await _tapAction(tester, l10n.groupsJoinGroup);
    await tester.enterText(find.byType(TextField), 'abcd');
    await tester.pump();
    await _tapAction(tester, l10n.groupsJoinAction);
  }),
  _Screen('scan sheet', (tester, size, scale, dark) async {
    await _openHub(tester, V2GroupsRepository(), size, scale, dark: dark);
    unawaited(showJoinGroupSheetWithScanner(tester, (_) {}));
    await tester.pumpAndSettle();
    await _tapAction(tester, l10n.groupsScanQr);
  }),
  _Screen('scan sheet with the camera denied', (
    tester,
    size,
    scale,
    dark,
  ) async {
    mockCamera(tester, CameraAnswer.denied);
    await _openHub(tester, V2GroupsRepository(), size, scale, dark: dark);
    await _tapAction(tester, l10n.groupsJoinGroup);
    await _tapAction(tester, l10n.groupsScanQr);
  }),
  _Screen('owner detail', (tester, size, scale, dark) async {
    await pumpDetail(
      tester,
      V2GroupsRepository(seeded: true),
      sampleGroupId,
      size: size,
      textScale: scale,
      dark: dark,
    );
  }, dark: true),
  _Screen('editor detail', (tester, size, scale, dark) async {
    final (repo, group) = await memberRepo();
    await pumpDetail(
      tester,
      repo,
      group.id,
      size: size,
      textScale: scale,
      dark: dark,
    );
  }),
  _Screen('invite sheet', (tester, size, scale, dark) async {
    await pumpDetail(
      tester,
      V2GroupsRepository(seeded: true),
      sampleGroupId,
      size: size,
      textScale: scale,
      dark: dark,
    );
    await _tapAction(tester, l10n.groupsInvite);
  }),
  _Screen('remove member sheet', (tester, size, scale, dark) async {
    await pumpDetail(
      tester,
      V2GroupsRepository(seeded: true),
      sampleGroupId,
      size: size,
      textScale: scale,
      dark: dark,
    );
    await tester.scrollUntilVisible(
      find.text('Mom (Viewer)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Mom (Viewer)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mom (Viewer)'));
    await tester.pumpAndSettle();
  }),
  _Screen('leave sheet', (tester, size, scale, dark) async {
    final (repo, group) = await memberRepo();
    await pumpDetail(
      tester,
      repo,
      group.id,
      size: size,
      textScale: scale,
      dark: dark,
    );
    await _tapAction(tester, l10n.groupsLeaveGroup);
  }),
  _Screen('delete sheet', (tester, size, scale, dark) async {
    await pumpDetail(
      tester,
      V2GroupsRepository(seeded: true),
      sampleGroupId,
      size: size,
      textScale: scale,
      dark: dark,
    );
    await _tapAction(tester, l10n.groupsDeleteGroup);
  }),
];

void main() {
  group('Groups v2 flows', () {
    shellTest('the app opens Settings from the Home gear, then the Groups hub '
        'at /home/settings/groups', (tester) async {
      final h = await pumpGroups(
        tester,
        repo: V2GroupsRepository(seeded: true),
        location: AppRoutes.home,
      );
      await tester.tap(
        find.ancestor(
          of: find.byIcon(AppIcons.settings.regular),
          matching: find.byType(AppPressable),
        ),
      );
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.settings);

      // V-SET-1, V-SET-2: the root row is "Groups". Root previews are gone
      // (R11 option C), so the row shows no value.
      expect(find.text(l10n.settingsRowGroups), findsOneWidget);
      expect(find.text('No groups'), findsNothing);

      await tester.tap(find.text(l10n.settingsRowGroups));
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.groups);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(find.text('Family Care'), findsOneWidget);
      expect(appButton(l10n.groupsCreateGroup), findsOneWidget);
      expect(appButton(l10n.groupsJoinGroup), findsOneWidget);

      await tapBack(tester);
      expect(find.text(l10n.settingsRowGroups), findsOneWidget);
      expect(find.text('No groups'), findsNothing);
    });

    shellTest('hub creates a group and lands on its detail page', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      await pumpGroups(tester, repo: repo);
      await tester.tap(appButton(l10n.groupsCreateGroup));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'New Roadtrip');
      await tester.pump();
      await tester.tap(appButton(l10n.groupsCreateAction));
      await tester.pumpAndSettle();
      await tester.tap(appButton(l10n.groupsDone));
      await tester.pumpAndSettle();
      expect(find.byType(GroupDetailPage), findsOneWidget);
      expect(find.text('New Roadtrip'), findsOneWidget);
    });

    shellTest(
      'hub joins by typed code as a viewer and lands on the detail page',
      (tester) async {
        final repo = V2GroupsRepository();
        await pumpGroups(tester, repo: repo);
        await tester.tap(appButton(l10n.groupsJoinGroup));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'xk92p4');
        await tester.pump();
        await tester.tap(find.byType(AppSwitch), warnIfMissed: false);
        await tester.pump();
        await tester.tap(appButton(l10n.groupsJoinAction));
        await tester.pumpAndSettle();
        await tester.tap(appButton(l10n.groupsViewGroup));
        await tester.pumpAndSettle();
        expect(find.byType(GroupDetailPage), findsOneWidget);
        expect(find.text('Shared Group (XK92P4)'), findsOneWidget);
        expect(repo.groups.single.role, GroupRole.viewer);
      },
    );

    shellTest(
      'detail lists shared places and events in one scroll, with no tabs and '
      'no Day sheet',
      (tester) async {
        await pumpDetail(
          tester,
          V2GroupsRepository(seeded: true),
          sampleGroupId,
          size: const Size(393, 2400),
        );
        expect(find.text('Family Care'), findsOneWidget);
        expect(find.text('Oak Clinic'), findsOneWidget);
        expect(find.text('100 Medical Center Way'), findsOneWidget);
        expect(find.text('Day sheet'), findsNothing);
        expect(find.text('Places'), findsNothing);
      },
    );
  });

  group('accessibility', () {
    const phone = Size(400, 900);
    const small = Size(320, 640);

    final guidelines = <String, AccessibilityGuideline>{
      '48 dp tap targets': androidTapTargetGuideline,
      '44 pt tap targets': iOSTapTargetGuideline,
      'labeled tap targets': labeledTapTargetGuideline,
      'text contrast': textContrastGuideline,
    };

    // BUG: lib/features/groups/widgets/group_invite_sheet.dart:254-263. The invite link
    // is a SelectableText whose semantics node (a read-only text field with a
    // long-press action) is 360 x 40, under the 48 dp tap target minimum
    // (A11Y-GR-4, A11Y-GLB tap targets). These two screens fail the Android
    // and iOS tap target guidelines until the link is given a 48 dp height.
    //
    // BUG: lib/features/groups/widgets/qr_scan_sheet.dart:224-391. The scan
    // sheet is a fixed 0.9-height column (header, expanded middle, footer) with
    // no scrolling, so at a 2.0 text scale on 320 x 640 it overflows by 321 px
    // (spec 1.5: no overflow, vertical scrolling available everywhere). The
    // two scan sheet overflow tests fail until it scrolls.
    for (final screen in _screens) {
      for (final dark in [false, if (screen.dark) true]) {
        final suffix = dark ? ' (dark)' : '';
        for (final guideline in guidelines.entries) {
          semanticsTest(
            '${screen.name}$suffix meets the ${guideline.key} guideline',
            (tester) async {
              await screen.open(tester, phone, 1.0, dark);
              await expectLater(tester, meetsGuideline(guideline.value));
            },
          );
        }
      }

      shellTest(
        '${screen.name} does not overflow at a 2.0 text scale on 320 x 640',
        (tester) async {
          await screen.open(tester, small, 2.0, false);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
