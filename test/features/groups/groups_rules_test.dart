// Groups hub, detail and sheet rules that v2 kept or changed (spec G-R1..G-R39,
// G-R50, G-R54; the v2 rows are V-GR-1..21 in groups_v2_rules_test.dart). The
// real app runs over a FakeGroupsRepository; the notifier is covered in
// groups_notifier_test.dart and the wire in the data-layer tests.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/groups/nmd_groups_repository.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/groups/group_detail_page.dart';
import 'package:navigatemyday/features/groups/group_time_format.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/group_row.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

import '../../fixtures/groups_fixtures.dart';
import 'support/fake_nmd_server.dart';
import 'support/groups_test_support.dart';
import 'support/groups_v2_harness.dart';

/// The detail page's own `GroupDetailPage` widget.
String _detailGroupId(WidgetTester tester) =>
    tester.widget<GroupDetailPage>(find.byType(GroupDetailPage)).groupId;

Future<void> _openCreate(WidgetTester tester) async {
  await tester.tap(appButton(l10n.groupsCreateGroup));
  await tester.pumpAndSettle();
}

Future<void> _openJoin(WidgetTester tester) async {
  await tester.tap(appButton(l10n.groupsJoinGroup));
  await tester.pumpAndSettle();
}

Future<void> _joinWith(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(TextField), code);
  await tester.pump();
  await tester.tap(appButton(l10n.groupsJoinAction));
  await tester.pumpAndSettle();
}

String? _toastText(ShellHarness h) =>
    h.container.read(toastControllerProvider).current?.text;

void main() {
  group('hub page', () {
    shellTest(
      'G-R4: a row shows the name, the role chip and "<n> members" for an '
      'owner (V-GR-2)',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        final h = await pumpHub(tester, repo);
        expect(find.text('Family Care'), findsOneWidget);
        expect(find.text(l10n.uiRoleOwner), findsOneWidget);
        expect(find.text(l10n.groupsMemberCount(3)), findsOneWidget);
        await groupsOf(h).createGroup('Solo');
        await tester.pumpAndSettle();
        expect(find.text(l10n.groupsMemberCount(1)), findsOneWidget);
      },
    );

    shellTest('G-R4: tapping a row opens the group detail page', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository(seeded: true));
      await tester.tap(find.byType(GroupRow));
      await tester.pumpAndSettle();
      expect(find.byType(GroupDetailPage), findsOneWidget);
      expect(_detailGroupId(tester), sampleGroupId);
    });

    shellTest(
      'Q24: an owner row shows the role only until the members load, then '
      '"<n> members"',
      (tester) async {
        final gate = Completer<Result<List<GroupMember>, AppFailure>>();
        final (repo, _) = await ownerRepo(name: 'Fam');
        repo.onListMembers = (_) => gate.future;
        await pumpHub(tester, repo);
        expect(find.text(l10n.uiRoleOwner), findsOneWidget);
        expect(find.textContaining('member'), findsNothing);
        gate.complete(
          Ok([
            fxMember('a', role: GroupRole.owner, isMe: true),
            fxMember('b'),
            fxMember('c'),
          ]),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.groupsMemberCount(3)), findsOneWidget);
      },
    );

    shellTest('Q24: editor and viewer rows show the role label only', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      await repo.joinGroup(code: 'AAAA');
      await repo.joinGroup(code: 'BBBB', asViewer: true);
      await pumpHub(tester, repo);
      expect(find.text(l10n.uiRoleEditor), findsOneWidget);
      expect(find.text(l10n.uiRoleViewer), findsOneWidget);
      expect(find.textContaining('member'), findsNothing);
    });

    shellTest('G-R5: no groups shows the empty message', (tester) async {
      await pumpHub(tester, V2GroupsRepository());
      expect(find.text(l10n.groupsEmptyTitle), findsOneWidget);
      expect(find.text(l10n.groupsEmptyBody), findsOneWidget);
    });

    shellTest(
      'G-R7: the first sync shows a skeleton row labelled "Loading groups"',
      (tester) async {
        final gate = Completer<Result<SyncOutcome, AppFailure>>();
        final repo = V2GroupsRepository()..onSyncAll = (_) => gate.future;
        await pumpHub(tester, repo);
        expect(find.byType(AppSkeleton), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.groupsLoading), findsOneWidget);
        expect(find.text(l10n.groupsEmptyTitle), findsNothing);
        gate.complete(const Ok(SyncOutcome(cursor: 'c')));
        await tester.pumpAndSettle();
        expect(find.byType(AppSkeleton), findsNothing);
        expect(find.text(l10n.groupsEmptyTitle), findsOneWidget);
      },
      semantics: true,
    );

    shellTest(
      'G-R7: a failed sync shows the failure text with Retry; Retry syncs '
      'again and clears it',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        repo.failNextWith(const AppFailure.offline());
        await pumpHub(tester, repo);
        expect(find.text(l10n.groupsSyncFailedTitle), findsOneWidget);
        expect(find.text(l10n.groupsFailureOffline), findsOneWidget);
        expect(find.text('Family Care'), findsNothing);
        await tester.tap(appButton(l10n.groupsRetry));
        await tester.pumpAndSettle();
        expect(find.text(l10n.groupsSyncFailedTitle), findsNothing);
        expect(find.text('Family Care'), findsOneWidget);
      },
    );

    shellTest('G-R7: the banner never shows raw server text', (tester) async {
      final repo = V2GroupsRepository(seeded: true);
      repo.failNextWith(
        const AppFailure.server(
          statusCode: 500,
          debugMessage: 'SECRET internal detail',
        ),
      );
      await pumpHub(tester, repo);
      expect(find.textContaining('SECRET'), findsNothing);
      expect(find.text(l10n.groupsFailureGeneric), findsOneWidget);
    });

    shellTest('G-R41: opening the hub syncs and pull-to-refresh syncs again', (
      tester,
    ) async {
      final repo = V2GroupsRepository(seeded: true);
      await pumpHub(tester, repo);
      expect(repo.syncCount, 1);
      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(repo.syncCount, 2);
    });

    shellTest(
      'G-R50: a group removed while the hub is open shows the notice toast '
      'on the hub and clears it',
      (tester) async {
        final (repo, g) = await ownerRepo(name: 'Care Team');
        final h = await pumpHub(tester, repo);
        expect(find.text('Care Team'), findsOneWidget);
        repo.onSyncAll = (_) async => Ok(
          SyncOutcome(
            cursor: 'c2',
            pages: [
              fxPage(revokedGroupIds: [g.id]),
            ],
          ),
        );
        await groupsOf(h).syncAll();
        await showFrames(tester);
        expect(find.text(l10n.groupsRemovedFrom('Care Team')), findsOneWidget);
        expect(groupsOf(h).state.removedGroupNotices, isEmpty);
        expect(find.text('Care Team'), findsNothing);
        await drainToasts(tester);
      },
    );

    shellTest(
      'G-R54: cold start restores once per app run; later opens only sync',
      (tester) async {
        final repo = V2GroupsRepository();
        final h = await pumpHub(tester, repo);
        expect(repo.restoreIfEmptyCalls, 1);
        expect(repo.syncAllCursors, hasLength(1));
        // Leave the hub and open it again.
        await tapBack(tester);
        h.router.go(AppRoutes.groups);
        await tester.pumpAndSettle();
        expect(repo.restoreIfEmptyCalls, 1);
        expect(repo.syncAllCursors, hasLength(2));
      },
    );

    shellTest('G-R54: a failed restore is retried on the next open', (
      tester,
    ) async {
      final repo = V2GroupsRepository()
        ..onRestoreIfEmpty = () async => const Err(AppFailure.offline());
      final h = await pumpHub(tester, repo);
      expect(repo.restoreIfEmptyCalls, 1);
      expect(repo.syncAllCursors, isEmpty);
      repo.onRestoreIfEmpty = null;
      await tapBack(tester);
      h.router.go(AppRoutes.groups);
      await tester.pumpAndSettle();
      expect(repo.restoreIfEmptyCalls, 2);
      expect(repo.syncAllCursors, hasLength(1));
    });

    shellTest(
      'G-R9: a failed create shows friendly copy, never the raw text, and '
      'opens nothing',
      (tester) async {
        final repo = V2GroupsRepository();
        repo.failOnce['createGroup'] = const AppFailure.server(
          statusCode: 500,
          debugMessage: 'Exception: boom',
        );
        await pumpHub(tester, repo);
        await _openCreate(tester);
        await tester.enterText(find.byType(TextField), 'X');
        await tester.pump();
        await tester.tap(appButton(l10n.groupsCreateAction));
        await tester.pumpAndSettle();
        expect(inSheet(l10n.groupsFailureGeneric), findsOneWidget);
        expect(find.textContaining('Exception'), findsNothing);
        expect(find.textContaining('boom'), findsNothing);
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(repo.groups, isEmpty);
      },
    );

    shellTest(
      'G-R9: create trims the name and goes to the created step, then Done '
      'opens the detail page',
      (tester) async {
        final repo = V2GroupsRepository();
        await pumpHub(tester, repo);
        await _openCreate(tester);
        await tester.enterText(find.byType(TextField), '  Trip  ');
        await tester.pump();
        await tester.tap(appButton(l10n.groupsCreateAction));
        await tester.pumpAndSettle();
        expect(repo.groups.single.name, 'Trip');
        expect(find.text(l10n.groupsCreatedTitle), findsOneWidget);
        await tester.tap(appButton(l10n.groupsDone));
        await tester.pumpAndSettle();
        expect(_detailGroupId(tester), repo.groups.single.id);
      },
    );

    shellTest('G-R10: Join is disabled below 4 chars; input is restricted to '
        'alphanumerics (max 12)', (tester) async {
      await pumpHub(tester, V2GroupsRepository());
      await _openJoin(tester);
      await tester.enterText(find.byType(TextField), 'ab-');
      await tester.pump();
      expect(buttonEnabled(tester, l10n.groupsJoinAction), isFalse);
      await tester.enterText(find.byType(TextField), 'ab cd!1234567890xyz');
      await tester.pump();
      expect(sheetFieldText(tester), 'ABCD1234567890XYZ'.substring(0, 12));
      expect(buttonEnabled(tester, l10n.groupsJoinAction), isTrue);
    });

    shellTest(
      'G-R11: join submits the uppercased code and shows "Joined <name>"',
      (tester) async {
        final repo = V2GroupsRepository();
        await pumpHub(tester, repo);
        await _openJoin(tester);
        await _joinWith(tester, 'abcd');
        expect(repo.groups.last.name, 'Shared Group (ABCD)');
        expect(repo.groups.last.role, GroupRole.editor);
        expect(repo.joinCalls, [(code: 'ABCD', asViewer: false)]);
        expect(
          find.text(l10n.groupsJoinedTitle('Shared Group (ABCD)')),
          findsOneWidget,
        );
        await tester.tap(appButton(l10n.groupsViewGroup));
        await tester.pumpAndSettle();
        expect(find.byType(GroupDetailPage), findsOneWidget);
      },
    );

    shellTest('G-R11: the viewer switch joins as a viewer', (tester) async {
      final repo = V2GroupsRepository();
      await pumpHub(tester, repo);
      await _openJoin(tester);
      await tester.tap(find.byType(AppSwitch), warnIfMissed: false);
      await tester.pump();
      await _joinWith(tester, 'abcd');
      expect(repo.groups.last.role, GroupRole.viewer);
    });

    shellTest(
      'G-R11, G-R39: a failed join shows friendly copy and keeps the code',
      (tester) async {
        final repo = V2GroupsRepository();
        await pumpHub(tester, repo);
        await _openJoin(tester);
        repo.failOnce['joinGroup'] = const AppFailure.server(statusCode: 500);
        await _joinWith(tester, 'zzzz');
        expect(inSheet(l10n.groupsFailureGeneric), findsOneWidget);
        expect(sheetFieldText(tester), 'ZZZZ');
        expect(find.byType(GroupDetailPage), findsNothing);
        // A missing code has its own wording.
        repo.failOnce['joinGroup'] = const AppFailure.notFound(statusCode: 404);
        await tester.tap(appButton(l10n.groupsJoinAction));
        await tester.pumpAndSettle();
        expect(inSheet(l10n.groupsCodeNotFound), findsOneWidget);
        expect(sheetFieldText(tester), 'ZZZZ');
      },
    );

    shellTest('Q22: the join code field stops at 12 characters', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository());
      await _openJoin(tester);
      await tester.enterText(find.byType(TextField), 'a' * 20);
      await tester.pump();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, hasLength(12));
      expect(field.maxLength, 12);
    });

    shellTest(
      'G-R37: a scanned invite URL closes the scanner and fills the code '
      'field without joining',
      (tester) async {
        late ValueChanged<String> detect;
        final repo = V2GroupsRepository();
        final h = await pumpHub(tester, repo);
        final before = groupsOf(h).state.groups.length;
        unawaited(
          showJoinGroupSheetWithScanner(tester, (onRaw) => detect = onRaw),
        );
        await tester.pumpAndSettle();
        await tester.tap(appButton(l10n.groupsScanQr));
        await tester.pumpAndSettle();
        expect(appButton(l10n.qrScanEnterCode), findsOneWidget);
        detect('https://fenna.tech/join/abc123');
        await tester.pumpAndSettle();
        expect(appButton(l10n.qrScanEnterCode), findsNothing);
        expect(sheetFieldText(tester), 'ABC123');
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.textContaining('Joined'), findsNothing);
        expect(groupsOf(h).state.groups, hasLength(before));
        expect(repo.joinCalls, isEmpty);
      },
    );
  });

  group('sample data only in demo and tests (G-R36)', () {
    test('G-R36: the production notifier starts empty and a sync with no tokens sends nothing', () async {
      final server = await FakeNmdServer.start();
      addTearDown(server.close);
      final repo = server.newRepository(store: FakeSecureStore());
      addTearDown(repo.close);
      final c = groupsContainer(repo);
      expect(c.groupsState.groups, isEmpty);
      await c.groups.syncAll();
      expect(c.groupsState.groups, isEmpty);
      expect(server.requests, isEmpty);
    });

    test('G-R36: only the demo flavor gets the sample repository; other flavors use the NMD backend', () {
      for (final flavor in AppFlavor.values) {
        final repo = groupsRepositoryForFlavor(
          flavor,
          clock: const SystemClock(),
          secureStore: FakeSecureStore(),
        );
        expect(
          repo is FakeGroupsRepository,
          flavor == AppFlavor.demo,
          reason: '$flavor',
        );
        if (repo is NmdGroupsRepository) repo.close();
      }
    });

    test('G-R36: the demo seed is the Family Care group', () async {
      final c = groupsContainer(FakeGroupsRepository());
      await c.groups.syncAll();
      final s = c.groupsState;
      expect(s.groups.single.name, 'Family Care');
      expect(s.groups.single.joinCode, sampleGroupJoinCode);
      expect(s.places[sampleGroupId]!.single.name, 'Oak Clinic');
      expect(s.events[sampleGroupId]!.map((e) => e.title), [
        'Cardiology Checkup',
        'Pharmacy Pickup',
      ]);
      await c.groups.loadMembers(sampleGroupId);
      expect(c.groupsState.members[sampleGroupId], hasLength(3));
    });
  });

  group('detail page', () {
    shellTest(
      'G-R15: the detail shows the title, the Members card and the shared '
      'sections in one scroll (no Events and Places tabs)',
      (tester) async {
        await pumpDetail(
          tester,
          V2GroupsRepository(seeded: true),
          sampleGroupId,
          size: const Size(393, 2400),
        );
        expect(find.text('Family Care'), findsOneWidget);
        expect(find.text(l10n.groupsMembers.toUpperCase()), findsOneWidget);
        expect(
          find.text(l10n.groupsSharedPlaces.toUpperCase()),
          findsOneWidget,
        );
        expect(
          find.text(l10n.groupsSharedEvents.toUpperCase()),
          findsOneWidget,
        );
        expect(find.text('Events'), findsNothing);
        expect(find.text('Places'), findsNothing);
      },
    );

    shellTest(
      'Q23: only the owner gets the Members card, Invite and Delete group; '
      'no Leave',
      (tester) async {
        await pumpDetail(
          tester,
          V2GroupsRepository(seeded: true),
          sampleGroupId,
          size: const Size(393, 2400),
        );
        expect(find.text(l10n.groupsMembers.toUpperCase()), findsOneWidget);
        expect(appButton(l10n.groupsInvite), findsOneWidget);
        expect(appButton(l10n.groupsDeleteGroup), findsOneWidget);
        expect(appButton(l10n.groupsLeaveGroup), findsNothing);
      },
    );

    for (final viewer in [false, true]) {
      shellTest(
        'Q23: a ${viewer ? 'viewer' : 'editor'} sees Leave group and no '
        'Members card',
        (tester) async {
          final (repo, g) = await memberRepo(viewer: viewer);
          await pumpDetail(tester, repo, g.id, size: const Size(393, 2000));
          expect(appButton(l10n.groupsLeaveGroup), findsOneWidget);
          expect(find.text(l10n.groupsMembers.toUpperCase()), findsNothing);
          expect(appButton(l10n.groupsInvite), findsNothing);
        },
      );
    }

    group('non-owner leave flow (Q23)', () {
      late V2GroupsRepository repo;
      late String id;

      setUp(() async {
        final made = await memberRepo();
        repo = made.$1;
        id = made.$2.id;
      });

      shellTest(
        'Leave opens a confirmation naming the group; Cancel leaves nothing',
        (tester) async {
          await pumpDetail(tester, repo, id);
          await tester.tap(appButton(l10n.groupsLeaveGroup));
          await tester.pumpAndSettle();
          expect(
            find.text(l10n.groupsLeaveTitle('Shared Group (ABCD)')),
            findsOneWidget,
          );
          await tester.tap(confirmButton(l10n.groupsCancel));
          await tester.pumpAndSettle();
          expect(repo.leaveCalls, isEmpty);
          expect(find.byType(GroupDetailPage), findsOneWidget);
        },
      );

      shellTest(
        'confirming leaves once, pops the page and shows exactly one toast: '
        '"Left group", not a removal notice',
        (tester) async {
          final h = await pumpDetail(tester, repo, id);
          await tester.tap(appButton(l10n.groupsLeaveGroup));
          await tester.pumpAndSettle();
          await tester.tap(confirmButton(l10n.groupsLeaveAction));
          await showFrames(tester);
          await tester.pumpAndSettle(const Duration(milliseconds: 100));
          expect(repo.leaveCalls, [id]);
          expect(find.byType(GroupDetailPage), findsNothing);
          expect(find.text(l10n.groupsLeftToast), findsOneWidget);
          expect(find.textContaining('Removed from'), findsNothing);
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle(const Duration(milliseconds: 100));
          expect(
            _toastText(h),
            isNull,
            reason: 'the notice is shown once, not queued again',
          );
        },
      );

      shellTest('a second Leave tap while the request runs sends nothing '
          'more', (tester) async {
        final gate = Completer<Result<void, AppFailure>>();
        repo.onLeaveGroup = (_) => gate.future;
        await pumpDetail(tester, repo, id);
        await tester.tap(appButton(l10n.groupsLeaveGroup));
        await tester.pumpAndSettle();
        await tester.tap(confirmButton(l10n.groupsLeaveAction));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SheetContainer), findsNothing);
        await tester.tap(appButton(l10n.groupsLeaveGroup));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SheetContainer), findsNothing);
        expect(repo.leaveCalls, hasLength(1));
        gate.complete(const Ok(null));
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        await drainToasts(tester);
      });

      shellTest('a fast double tap on Leave opens one sheet', (tester) async {
        await pumpDetail(tester, repo, id);
        final leave = appButton(l10n.groupsLeaveGroup);
        await tester.tap(leave);
        await tester.tap(leave, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(SheetContainer), findsOneWidget);
        await tester.tap(confirmButton(l10n.groupsCancel));
        await tester.pumpAndSettle();
        // Cancelling re-arms the button.
        await tester.tap(leave);
        await tester.pumpAndSettle();
        expect(find.byType(SheetContainer), findsOneWidget);
        await tester.tap(confirmButton(l10n.groupsCancel));
        await tester.pumpAndSettle();
      });

      shellTest('a failed leave keeps the page and shows friendly copy', (
        tester,
      ) async {
        await pumpDetail(tester, repo, id);
        repo.failOnce['leaveGroup'] = const AppFailure.server(statusCode: 500);
        await tester.tap(appButton(l10n.groupsLeaveGroup));
        await tester.pumpAndSettle();
        await tester.tap(confirmButton(l10n.groupsLeaveAction));
        await showFrames(tester);
        expect(find.byType(GroupDetailPage), findsOneWidget);
        expect(find.text(l10n.groupsFailureGeneric), findsOneWidget);
        expect(repo.groups, hasLength(1));
        expect(find.textContaining('Removed from'), findsNothing);
        await drainToasts(tester);
      });
    });

    shellTest(
      'G-R16: a group that is not in the state sends the user back to the '
      'hub, with no toast',
      (tester) async {
        final h = await pumpDetail(tester, V2GroupsRepository(), 'nope');
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(_toastText(h), isNull);
      },
    );

    shellTest(
      'G-R16, G-R50: when the group is left elsewhere the page pops itself '
      'and shows the removal notice',
      (tester) async {
        final h = await pumpDetail(
          tester,
          V2GroupsRepository(seeded: true),
          sampleGroupId,
        );
        await groupsOf(h).leaveGroup(sampleGroupId);
        await showFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(
          find.text(l10n.groupsRemovedFrom('Family Care')),
          findsOneWidget,
        );
        await drainToasts(tester);
      },
    );

    shellTest(
      'G-R50: a group removed by sync pops the page with the notice naming '
      'the group',
      (tester) async {
        final (repo, g) = await ownerRepo(name: 'Care Team');
        final h = await pumpDetail(tester, repo, g.id);
        expect(find.text('Care Team'), findsOneWidget);
        repo.onSyncAll = (_) async => Ok(
          SyncOutcome(
            cursor: 'c2',
            pages: [
              fxPage(revokedGroupIds: [g.id]),
            ],
          ),
        );
        await groupsOf(h).syncAll();
        await showFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.text(l10n.groupsRemovedFrom('Care Team')), findsOneWidget);
        await drainToasts(tester);
      },
    );

    shellTest(
      'G-R50: two groups removed in one sync each show a notice with their '
      'own name',
      (tester) async {
        final repo = V2GroupsRepository();
        final a = (await repo.createGroup(name: 'Alpha')).valueOrNull!;
        final b = (await repo.createGroup(name: 'Beta')).valueOrNull!;
        final h = await pumpDetail(tester, repo, a.id);
        h.router.push(AppRoutes.groupDetail(b.id));
        await tester.pumpAndSettle();
        expect(
          find.byType(GroupDetailPage, skipOffstage: false),
          findsNWidgets(2),
        );
        repo.onSyncAll = (_) async => Ok(
          SyncOutcome(
            cursor: 'c2',
            pages: [
              fxPage(revokedGroupIds: [a.id, b.id]),
            ],
          ),
        );
        await groupsOf(h).syncAll();
        await showFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(find.byType(GroupDetailPage, skipOffstage: false), findsNothing);
        expect(groupsOf(h).state.removedGroupNotices, isEmpty);

        final seen = <String>{};
        void collect() {
          for (final name in ['Alpha', 'Beta']) {
            if (find.text(l10n.groupsRemovedFrom(name)).evaluate().isNotEmpty) {
              seen.add(name);
            }
          }
        }

        collect();
        // Toasts queue: the second one shows after the first expires.
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(milliseconds: 500));
        collect();
        expect(seen, {'Alpha', 'Beta'});
        await drainToasts(tester);
      },
    );

    shellTest('G-R16: only the page of the removed group closes', (
      tester,
    ) async {
      final repo = V2GroupsRepository(seeded: true);
      final other = (await repo.createGroup(name: 'Other')).valueOrNull!;
      final h = await pumpDetail(tester, repo, sampleGroupId);
      await groupsOf(h).leaveGroup(other.id);
      await showFrames(tester);
      expect(find.byType(GroupDetailPage), findsOneWidget);
    });

    group('shared events section', () {
      late V2GroupsRepository repo;
      late String id;
      final now = DateTime.now();
      DateTime at(int days, int hour, [int minute = 0]) =>
          DateTime(now.year, now.month, now.day + days, hour, minute);
      const tall = Size(393, 2600);

      setUp(() async {
        final made = await ownerRepo(name: 'Fam');
        repo = made.$1;
        id = made.$2.id;
      });

      Future<void> addEvent(String title, DateTime start, DateTime end) async {
        await repo.createEvent(
          id,
          title: title,
          address: 'Addr $title',
          startsAt: start,
          endsAt: end,
        );
      }

      shellTest('G-R17: events are sorted by start and grouped under local-day '
          'headers', (tester) async {
        await addEvent('Late', at(2, 15), at(2, 16));
        await addEvent('Early', at(2, 8), at(2, 9));
        await addEvent('Next day', at(3, 9), at(3, 10));
        await pumpDetail(tester, repo, id, size: tall);
        double top(String t) => tester.getTopLeft(find.text(t)).dy;
        expect(top('Early'), lessThan(top('Late')));
        expect(top('Late'), lessThan(top('Next day')));
        final dayKey = GroupTimeFormat.dateKey(at(2, 8));
        final nextKey = GroupTimeFormat.dateKey(at(3, 9));
        expect(
          find.byKey(ValueKey('groups-events-day-$dayKey')),
          findsOneWidget,
        );
        expect(
          find.byKey(ValueKey('groups-events-day-$nextKey')),
          findsOneWidget,
        );
        final label = GroupTimeFormat(use24HourTime: false).dayLabel(at(2, 8));
        expect(find.text(label), findsOneWidget);
      });

      shellTest('G-R17: events that already ended are hidden; in-progress and '
          'upcoming are shown', (tester) async {
        final n = DateTime.now();
        await addEvent(
          'Over',
          n.subtract(const Duration(hours: 3)),
          n.subtract(const Duration(hours: 2)),
        );
        await addEvent(
          'Now',
          n.subtract(const Duration(hours: 1)),
          n.add(const Duration(hours: 1)),
        );
        await addEvent('Soon', at(1, 9), at(1, 10));
        await pumpDetail(tester, repo, id, size: tall);
        expect(find.text('Over'), findsNothing);
        expect(find.text('Now'), findsOneWidget);
        expect(find.text('Soon'), findsOneWidget);
      });

      shellTest('G-R17: a card shows title, time range and the address', (
        tester,
      ) async {
        await addEvent('Dentist', at(1, 14, 5), at(1, 15, 30));
        await pumpDetail(tester, repo, id, size: tall);
        expect(find.text('Dentist'), findsOneWidget);
        expect(find.text('Addr Dentist'), findsOneWidget);
        expect(find.textContaining('2:05 – 3:30 PM'), findsOneWidget);
      });

      shellTest('G-R17: no upcoming events shows the empty copy', (
        tester,
      ) async {
        await pumpDetail(tester, repo, id, size: tall);
        expect(find.text(l10n.groupsNoSharedEvents), findsOneWidget);
      });

      shellTest('G-R17: only ended events also show the empty copy', (
        tester,
      ) async {
        final n = DateTime.now();
        await addEvent(
          'Over',
          n.subtract(const Duration(hours: 3)),
          n.subtract(const Duration(hours: 2)),
        );
        await pumpDetail(tester, repo, id, size: tall);
        expect(find.text(l10n.groupsNoSharedEvents), findsOneWidget);
        expect(find.text('Over'), findsNothing);
      });

      shellTest(
        'G-R18: an event on another day shows its date before the time range',
        (tester) async {
          await addEvent('Odd', at(2, 14, 5), at(2, 15, 5));
          await pumpDetail(tester, repo, id, size: tall);
          final label = GroupTimeFormat(use24HourTime: false)
              .dayLabel(at(2, 14));
          expect(find.text('$label, 2:05 – 3:05 PM'), findsOneWidget);
        },
      );

      shellTest('G-R18: a multi-day event shows both dates', (tester) async {
        await addEvent('Trip', at(2, 10), at(3, 11));
        await pumpDetail(tester, repo, id, size: tall);
        expect(find.textContaining(' – '), findsWidgets);
        final f = EventTimeFormat(use24HourTime: false);
        expect(
          find.text(
            '${f.editorDateTime(at(2, 10))} – ${f.editorDateTime(at(3, 11))}',
          ),
          findsOneWidget,
        );
      });
    });

    shellTest(
      'G-R21: the shared places list shows name and address and has no "Go" '
      'pill',
      (tester) async {
        await pumpDetail(
          tester,
          V2GroupsRepository(seeded: true),
          sampleGroupId,
          size: const Size(393, 2400),
        );
        expect(find.text('Oak Clinic'), findsOneWidget);
        expect(find.text('100 Medical Center Way'), findsOneWidget);
        expect(find.text('Go'), findsNothing);
      },
    );

    shellTest('G-R21: no places shows the empty copy', (tester) async {
      final (repo, g) = await ownerRepo(name: 'Empty');
      await pumpDetail(tester, repo, g.id, size: const Size(393, 2400));
      expect(find.text(l10n.groupsNoSharedPlaces), findsOneWidget);
    });
  });

  group('invite sheet', () {
    Future<(ShellHarness, V2GroupsRepository)> openInvite(
      WidgetTester tester,
      V2GroupsRepository repo,
      String groupId,
    ) async {
      final h = await pumpDetail(tester, repo, groupId);
      await tester.tap(appButton(l10n.groupsInvite));
      await tester.pumpAndSettle();
      return (h, repo);
    }

    shellTest(
      'G-R29: the invite sheet shows the https invite link; Copy copies it '
      '(Share is in invite_share_test.dart)',
      (tester) async {
        final copied = mockClipboard(tester);
        await openInvite(
          tester,
          V2GroupsRepository(seeded: true),
          sampleGroupId,
        );
        final link = 'https://fenna.tech/join/$sampleGroupJoinCode';
        expect(find.text(link), findsOneWidget);
        await tester.tap(appButton(l10n.groupsCopy));
        await showFrames(tester);
        expect(find.text(l10n.groupsInviteLinkCopied), findsOneWidget);
        expect(copied, [link]);
        await drainToasts(tester);
      },
    );

    shellTest(
      'G-R30: the owner rotates the code, sees "Join code rotated" and the '
      'new link',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        await openInvite(tester, repo, sampleGroupId);
        await tester.tap(appButton(l10n.groupsRotateCode));
        await tester.pumpAndSettle();
        await tester.tap(confirmButton(l10n.groupsRotateCodeAction));
        await showFrames(tester);
        expect(find.text(l10n.groupsCodeRotated), findsOneWidget);
        final code = repo.groups.single.joinCode;
        expect(code, isNot(sampleGroupJoinCode));
        expect(code, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
        expect(find.text('https://fenna.tech/join/$code'), findsOneWidget);
        await drainToasts(tester);
      },
    );

    shellTest('G-R30, G-R39: a failed rotate shows friendly copy', (
      tester,
    ) async {
      final repo = V2GroupsRepository(seeded: true);
      await openInvite(tester, repo, sampleGroupId);
      repo.failOnce['updateGroup'] = const AppFailure.conflict(statusCode: 409);
      await tester.tap(appButton(l10n.groupsRotateCode));
      await tester.pumpAndSettle();
      await tester.tap(confirmButton(l10n.groupsRotateCodeAction));
      await showFrames(tester);
      expect(find.text(l10n.groupsFailureConflict), findsOneWidget);
      expect(find.text(l10n.groupsCodeRotated), findsNothing);
      await drainToasts(tester);
    });

    shellTest('G-R30: Rotate join code is offered to the owner only', (
      tester,
    ) async {
      final (repo, g) = await memberRepo(viewer: true);
      await pumpDetail(tester, repo, g.id);
      expect(appButton(l10n.groupsInvite), findsNothing);
      expect(appButton(l10n.groupsRotateCode), findsNothing);
    });
  });

  group('members card', () {
    const tall = Size(393, 2400);

    shellTest(
      'G-R31: opening the detail loads the members; owners can remove every '
      'row but their own',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        final h = await pumpDetail(tester, repo, sampleGroupId, size: tall);
        expect(groupsOf(h).state.members[sampleGroupId], hasLength(3));
        expect(find.text(l10n.groupsMemberYou('You (Owner)')), findsOneWidget);
        expect(find.text('Mom (Viewer)'), findsOneWidget);
        expect(find.text('Alex (Editor)'), findsOneWidget);
        expect(find.text(l10n.groupsRemoveMemberAction), findsNWidgets(2));
        expect(appButton(l10n.groupsDeleteGroup), findsOneWidget);
      },
    );

    shellTest('G-R31: loadMembers is called when the detail opens', (
      tester,
    ) async {
      final (repo, g) = await ownerRepo(name: 'Fam');
      final h = await pumpGroups(tester, repo: repo, size: tall);
      final before = repo.listMembersCalls.length;
      h.router.push(AppRoutes.groupDetail(g.id));
      await tester.pumpAndSettle();
      expect(repo.listMembersCalls.skip(before), [g.id]);
    });

    shellTest(
      'G-R31: while members load a skeleton shows; then the rows appear',
      (tester) async {
        final gate = Completer<Result<List<GroupMember>, AppFailure>>();
        final (repo, g) = await ownerRepo(name: 'Fam');
        repo.onListMembers = (_) => gate.future;
        await pumpDetail(tester, repo, g.id, size: tall);
        expect(
          find.byKey(const ValueKey('groups-members-loading')),
          findsOneWidget,
        );
        gate.complete(
          Ok([
            fxMember('a', role: GroupRole.owner, isMe: true),
            fxMember('b', name: 'Bea'),
          ]),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('groups-members-loading')),
          findsNothing,
        );
        expect(find.text('Bea'), findsOneWidget);
      },
    );

    shellTest(
      'G-R31: a failed load shows the failure with Retry; Retry loads the '
      'members',
      (tester) async {
        final (repo, g) = await ownerRepo(name: 'Fam');
        // The hub's count load and the detail's load both fail.
        var calls = 0;
        repo.onListMembers = (_) async {
          calls++;
          return calls <= 2
              ? const Err(AppFailure.offline())
              : Ok([
                  fxMember('a', role: GroupRole.owner, isMe: true),
                  fxMember('b', name: 'Bea'),
                ]);
        };
        await pumpDetail(tester, repo, g.id, size: tall);
        final error = find.byKey(const ValueKey('groups-members-error'));
        expect(error, findsOneWidget);
        expect(
          find.descendant(
            of: error,
            matching: find.text(l10n.groupsMembersFailed),
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.descendant(of: error, matching: appButton(l10n.groupsRetry)),
        );
        await tester.pumpAndSettle();
        expect(error, findsNothing);
        expect(find.text('Bea'), findsOneWidget);
      },
    );

    shellTest(
      'G-R33: removing asks for confirmation, removes the member and shows '
      '"Removed <name>"',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        await pumpDetail(tester, repo, sampleGroupId, size: tall);
        await tester.tap(find.text('Mom (Viewer)'));
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.groupsRemoveMemberTitle('Mom (Viewer)')),
          findsOneWidget,
        );
        await tester.tap(confirmButton(l10n.groupsRemoveMemberAction));
        await showFrames(tester);
        expect(
          find.text(l10n.groupsMemberRemoved('Mom (Viewer)')),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
        expect(find.text('Mom (Viewer)'), findsNothing);
        expect(find.text('Alex (Editor)'), findsOneWidget);
        await drainToasts(tester);
      },
    );

    shellTest('G-R33: cancelling the confirmation removes nothing', (
      tester,
    ) async {
      final repo = V2GroupsRepository(seeded: true);
      await pumpDetail(tester, repo, sampleGroupId, size: tall);
      await tester.tap(find.text('Mom (Viewer)'));
      await tester.pumpAndSettle();
      await tester.tap(confirmButton(l10n.groupsCancel));
      await tester.pumpAndSettle();
      expect(repo.revokeCalls, isEmpty);
      expect(find.text('Mom (Viewer)'), findsOneWidget);
    });

    shellTest(
      'G-R33, G-R39: a failed removal shows friendly copy and keeps the '
      'member',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        await pumpDetail(tester, repo, sampleGroupId, size: tall);
        await tester.tap(find.text('Mom (Viewer)'));
        await tester.pumpAndSettle();
        repo.failOnce['revokeMember'] = const AppFailure.forbidden(
          statusCode: 403,
        );
        await tester.tap(confirmButton(l10n.groupsRemoveMemberAction));
        await showFrames(tester);
        expect(find.text(l10n.groupsFailureForbidden), findsOneWidget);
        expect(find.text('Mom (Viewer)'), findsOneWidget);
        await drainToasts(tester);
      },
    );

    shellTest(
      'G-R34: the owner detail offers Delete group and no Leave group',
      (tester) async {
        await pumpDetail(
          tester,
          V2GroupsRepository(seeded: true),
          sampleGroupId,
          size: tall,
        );
        expect(appButton(l10n.groupsDeleteGroup), findsOneWidget);
        expect(appButton(l10n.groupsLeaveGroup), findsNothing);
      },
    );

    shellTest(
      'G-R34: the owner deletes after confirming; the group is gone and the '
      'user is back on the hub',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        final h = await pumpDetail(tester, repo, sampleGroupId, size: tall);
        await tester.tap(appButton(l10n.groupsDeleteGroup));
        await tester.pumpAndSettle();
        expect(find.text(l10n.groupsDeleteBody), findsOneWidget);
        await tester.tap(confirmButton(l10n.groupsDeleteAction));
        await showFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(repo.groups, isEmpty);
        expect(groupsOf(h).state.groups, isEmpty);
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        await drainToasts(tester);
      },
    );

    shellTest(
      'G-R34, G-R39: a failed delete keeps the group and shows friendly copy',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        await pumpDetail(tester, repo, sampleGroupId, size: tall);
        await tester.tap(appButton(l10n.groupsDeleteGroup));
        await tester.pumpAndSettle();
        repo.failOnce['deleteGroup'] = const AppFailure.forbidden(
          statusCode: 403,
        );
        await tester.tap(confirmButton(l10n.groupsDeleteAction));
        await showFrames(tester);
        expect(repo.groups, hasLength(1));
        expect(find.text(l10n.groupsFailureForbidden), findsOneWidget);
        expect(find.byType(GroupDetailPage), findsOneWidget);
        await drainToasts(tester);
      },
    );
  });
}
