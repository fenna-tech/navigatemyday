// Groups hub, detail and sheet rules (spec G-R1..G-R39, G-R50, G-R54) against
// the Riverpod UI. Data comes from FakeGroupsRepository; the notifier is
// covered in groups_notifier_test.dart and the wire in the data-layer tests.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:navigatemyday/features/groups/group_strings.dart';
import 'package:navigatemyday/features/groups/group_time_format.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_members_sheet.dart';

import '../../fixtures/groups_fixtures.dart';
import 'support/fake_nmd_server.dart';
import 'support/groups_test_support.dart';

/// Lets async repository calls finish and shows the first frames of any
/// snackbar or route that follows.
Future<void> pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// A page with an "open" button that pushes [builder], so the pushed page can
/// pop itself.
class _Launcher extends StatelessWidget {
  const _Launcher(this.builder);

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Builder(
      builder: (ctx) => ElevatedButton(
        onPressed: () =>
            Navigator.of(ctx).push(MaterialPageRoute<void>(builder: builder)),
        child: const Text('open'),
      ),
    ),
  );
}

Future<ProviderContainer> pumpDetail(
  WidgetTester tester,
  FakeGroupsRepository repo,
  String groupId,
) async {
  final container = await pumpGroupsApp(
    tester,
    _Launcher((_) => GroupDetailPage(groupId: groupId)),
    repo: repo,
    syncFirst: true,
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return container;
}

Future<ProviderContainer> pumpHub(
  WidgetTester tester,
  FakeGroupsRepository repo,
) async {
  final container = await pumpGroupsApp(
    tester,
    const GroupsHubPage(),
    repo: repo,
  );
  await tester.pumpAndSettle();
  return container;
}

Finder get _createField => find.descendant(
  of: find.byType(CupertinoAlertDialog),
  matching: find.byType(CupertinoTextField),
);

void main() {
  setUp(GroupsHubPage.resetColdStartForTest);

  group('hub page', () {
    testWidgets(
      'G-R4: row shows name and "<Role> · <n> members" (never singular)',
      (tester) async {
        final repo = FakeGroupsRepository();
        final container = await pumpHub(tester, repo);
        expect(find.text('Family Care'), findsOneWidget);
        expect(find.text('Owner · 3 members'), findsOneWidget);
        await container.groups.createGroup('Solo');
        await tester.pump();
        expect(find.text('Owner · 1 members'), findsOneWidget);
      },
    );

    testWidgets('G-R4: tapping a row opens the group detail page', (
      tester,
    ) async {
      await pumpHub(tester, FakeGroupsRepository());
      await tester.tap(find.text('Family Care'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupDetailPage), findsOneWidget);
    });

    testWidgets('G-R4: the row count follows the loaded member list (Q9)', (
      tester,
    ) async {
      final repo = ScriptedGroupsRepository()
        ..onListMembers = (_) async => Ok([
          fxMember('a', role: GroupRole.owner, isMe: true),
          fxMember('b'),
          fxMember('c'),
        ]);
      final group = (await repo.createGroup(name: 'Fam')).valueOrNull!;
      final container = await pumpHub(tester, repo);
      expect(find.text('Owner · 1 members'), findsOneWidget);
      await container.groups.loadMembers(group.id);
      await tester.pump();
      expect(find.text('Owner · 3 members'), findsOneWidget);
    });

    testWidgets('G-R5: no groups shows the empty message', (tester) async {
      await pumpHub(tester, FakeGroupsRepository.empty());
      expect(
        find.text('No shared groups yet. Create one or join below.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'G-R7: the first sync shows a skeleton row labelled "Loading groups"',
      (tester) async {
        final gate = Completer<Result<SyncOutcome, AppFailure>>();
        final repo = ScriptedGroupsRepository()..onSyncAll = (_) => gate.future;
        await pumpGroupsApp(tester, const GroupsHubPage(), repo: repo);
        await tester.pump();
        expect(
          find.byKey(const ValueKey('groups-hub-skeleton')),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Loading groups'), findsOneWidget);
        expect(find.textContaining('No shared groups yet'), findsNothing);
        gate.complete(Ok(const SyncOutcome(cursor: 'c')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('groups-hub-skeleton')), findsNothing);
        expect(find.textContaining('No shared groups yet'), findsOneWidget);
      },
    );

    testWidgets(
      'G-R7: a failed sync shows the failure text with Retry; Retry syncs again and clears it',
      (tester) async {
        final repo = FakeGroupsRepository();
        repo.failNextWith(const AppFailure.offline());
        await pumpGroupsApp(tester, const GroupsHubPage(), repo: repo);
        await tester.pumpAndSettle();
        final banner = find.byKey(const ValueKey('groups-hub-sync-banner'));
        expect(banner, findsOneWidget);
        expect(
          find.descendant(
            of: banner,
            matching: find.text(
              GroupStrings.failure(const AppFailure.offline()),
            ),
          ),
          findsOneWidget,
        );
        expect(find.text('Family Care'), findsNothing);
        await tester.tap(
          find.descendant(of: banner, matching: find.text('Retry')),
        );
        await tester.pumpAndSettle();
        expect(banner, findsNothing);
        expect(find.text('Family Care'), findsOneWidget);
      },
    );

    testWidgets('G-R7: the banner never shows raw server text', (tester) async {
      final repo = FakeGroupsRepository();
      repo.failNextWith(
        const AppFailure.server(
          statusCode: 500,
          debugMessage: 'SECRET internal detail',
        ),
      );
      await pumpGroupsApp(tester, const GroupsHubPage(), repo: repo);
      await tester.pumpAndSettle();
      expect(find.textContaining('SECRET'), findsNothing);
      expect(
        find.text(GroupStrings.failure(const AppFailure.server())),
        findsOneWidget,
      );
    });

    testWidgets(
      'G-R41: opening the hub syncs and pull-to-refresh syncs again',
      (tester) async {
        final repo = FakeGroupsRepository();
        await pumpHub(tester, repo);
        expect(repo.syncCount, 1);
        await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
        await tester.pumpAndSettle();
        expect(repo.syncCount, 2);
      },
    );

    testWidgets(
      'G-R50: a group removed while the hub is open shows the notice on the hub and clears it',
      (tester) async {
        final repo = ScriptedGroupsRepository();
        final g = (await repo.createGroup(name: 'Care Team')).valueOrNull!;
        final container = await pumpHub(tester, repo);
        expect(find.text('Care Team'), findsOneWidget);
        repo.onSyncAll = (_) async => Ok(
          SyncOutcome(
            cursor: 'c2',
            pages: [
              fxPage(revokedGroupIds: [g.id]),
            ],
          ),
        );
        await container.groups.syncAll();
        await pumpFrames(tester);
        expect(
          find.text(GroupStrings.removedNotice('Care Team')),
          findsOneWidget,
        );
        expect(container.groupsState.removedGroupNotices, isEmpty);
        expect(find.text('Care Team'), findsNothing);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'G-R54: cold start restores once per app run; later opens only sync',
      (tester) async {
        final repo = ScriptedGroupsRepository();
        await pumpHub(tester, repo);
        expect(repo.restoreIfEmptyCalls, 1);
        expect(repo.syncAllCursors, hasLength(1));
        // Reopen the hub in a fresh tree.
        await tester.pumpWidget(const SizedBox());
        await pumpHub(tester, repo);
        expect(repo.restoreIfEmptyCalls, 1);
        expect(repo.syncAllCursors, hasLength(2));
      },
    );

    testWidgets('G-R54: a failed restore is retried on the next open', (
      tester,
    ) async {
      final repo = ScriptedGroupsRepository()
        ..onRestoreIfEmpty = () async => const Err(AppFailure.offline());
      await pumpHub(tester, repo);
      expect(repo.restoreIfEmptyCalls, 1);
      expect(repo.syncAllCursors, isEmpty);
      repo.onRestoreIfEmpty = null;
      await tester.pumpWidget(const SizedBox());
      await pumpHub(tester, repo);
      expect(repo.restoreIfEmptyCalls, 2);
      expect(repo.syncAllCursors, hasLength(1));
    });

    testWidgets(
      'G-R8: create with a whitespace name keeps the dialog open and adds nothing',
      (tester) async {
        final repo = FakeGroupsRepository();
        await pumpHub(tester, repo);
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(_createField, '   ');
        await tester.tap(find.text('Create'));
        await tester.pumpAndSettle();
        expect(find.text('Create group'), findsOneWidget);
        expect(repo.groups, hasLength(1));
      },
    );

    testWidgets('G-R8: Cancel closes the dialog and adds nothing', (
      tester,
    ) async {
      final repo = FakeGroupsRepository();
      await pumpHub(tester, repo);
      await tester.tap(find.byIcon(CupertinoIcons.add));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Create group'), findsNothing);
      expect(repo.groups, hasLength(1));
    });

    testWidgets(
      'G-R9: create trims the name, shows "Created <name>" and opens the detail page',
      (tester) async {
        final repo = FakeGroupsRepository();
        await pumpHub(tester, repo);
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(_createField, '  Trip  ');
        await tester.tap(find.text('Create'));
        await pumpFrames(tester);
        expect(repo.groups.last.name, 'Trip');
        expect(find.text('Created Trip'), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byType(GroupDetailPage), findsOneWidget);
      },
    );

    testWidgets(
      'G-R9, G-R39: a failed create shows friendly copy, never the raw text, and opens nothing',
      (tester) async {
        final repo = FakeGroupsRepository();
        await pumpHub(tester, repo);
        repo.failNextWith(
          const AppFailure.server(
            statusCode: 500,
            debugMessage: 'Exception: boom',
          ),
        );
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(_createField, 'X');
        await tester.tap(find.text('Create'));
        await pumpFrames(tester);
        expect(
          find.text(GroupStrings.failure(const AppFailure.server())),
          findsOneWidget,
        );
        expect(find.textContaining('Exception'), findsNothing);
        expect(find.textContaining('boom'), findsNothing);
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(repo.groups, hasLength(1));
      },
    );

    testWidgets(
      'G-R10: Join is disabled below 4 chars; input is restricted to alphanumerics (max 12)',
      (tester) async {
        await pumpHub(tester, FakeGroupsRepository());
        Finder joinButton() => find.ancestor(
          of: find.text('Join group'),
          matching: find.byType(CupertinoButton),
        );
        await tester.enterText(find.byType(CupertinoTextField).last, 'ab-');
        await tester.pump();
        expect(tester.widget<CupertinoButton>(joinButton()).onPressed, isNull);
        await tester.enterText(
          find.byType(CupertinoTextField).last,
          'ab cd!1234567890xyz',
        );
        await tester.pump();
        final text = tester
            .widget<CupertinoTextField>(find.byType(CupertinoTextField).last)
            .controller!
            .text;
        expect(text, 'abcd1234567890xyz'.substring(0, 12));
        expect(
          tester.widget<CupertinoButton>(joinButton()).onPressed,
          isNotNull,
        );
      },
    );

    testWidgets(
      'G-R11: join submits the uppercased code, clears the field and shows "Joined <name>"',
      (tester) async {
        final repo = FakeGroupsRepository();
        await pumpHub(tester, repo);
        await tester.enterText(find.byType(CupertinoTextField).last, 'abcd');
        await tester.pump();
        await tester.tap(find.text('Join group'));
        await pumpFrames(tester);
        expect(repo.groups.last.joinCode, 'ABCD');
        expect(repo.groups.last.role, GroupRole.editor);
        expect(find.text('Joined Shared Group (ABCD)'), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byType(GroupDetailPage), findsOneWidget);
      },
    );

    testWidgets('G-R11: the viewer switch joins as a viewer', (tester) async {
      final repo = FakeGroupsRepository();
      await pumpHub(tester, repo);
      await tester.enterText(find.byType(CupertinoTextField).last, 'abcd');
      await tester.ensureVisible(find.byType(CupertinoSwitch));
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pump();
      await tester.tap(find.text('Join group'));
      await pumpFrames(tester);
      expect(repo.groups.last.role, GroupRole.viewer);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'G-R11, G-R39: a failed join shows friendly copy and keeps the code',
      (tester) async {
        final repo = FakeGroupsRepository();
        await pumpHub(tester, repo);
        repo.failNextWith(const AppFailure.notFound(statusCode: 404));
        await tester.enterText(find.byType(CupertinoTextField).last, 'zzzz');
        await tester.pump();
        await tester.tap(find.text('Join group'));
        await pumpFrames(tester);
        expect(
          find.text(GroupStrings.failure(const AppFailure.notFound())),
          findsOneWidget,
        );
        expect(
          tester
              .widget<CupertinoTextField>(find.byType(CupertinoTextField).last)
              .controller!
              .text,
          'zzzz',
        );
        expect(find.byType(GroupDetailPage), findsNothing);
      },
    );

    testWidgets(
      'G-R37: the QR dialog has only Cancel and the instruction; no code is autofilled',
      (tester) async {
        await pumpHub(tester, FakeGroupsRepository());
        await tester.tap(find.text('Scan QR code'));
        await tester.pumpAndSettle();
        expect(
          find.text('Point camera at the group invite QR code.'),
          findsOneWidget,
        );
        expect(find.textContaining('Use code'), findsNothing);
        expect(
          find.descendant(
            of: find.byType(CupertinoAlertDialog),
            matching: find.byType(CupertinoDialogAction),
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoAlertDialog), findsNothing);
        expect(
          tester
              .widget<CupertinoTextField>(find.byType(CupertinoTextField).last)
              .controller!
              .text,
          isEmpty,
        );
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
      expect(
        c.groups.daySheetFor(sampleGroupId, DateTime.now())!.eventIds,
        hasLength(2),
      );
      await c.groups.loadMembers(sampleGroupId);
      expect(c.groupsState.members[sampleGroupId], hasLength(3));
    });
  });

  group('detail page', () {
    testWidgets(
      'G-R15: shows title, Members button and Events / Places / Day sheet tabs',
      (tester) async {
        await pumpDetail(tester, FakeGroupsRepository(), sampleGroupId);
        expect(find.text('Family Care'), findsOneWidget);
        expect(find.text('Members'), findsOneWidget);
        for (final t in ['Events', 'Places', 'Day sheet']) {
          expect(find.text(t), findsOneWidget);
        }
      },
    );

    testWidgets('G-R15: the Members button is shown to a viewer too', (
      tester,
    ) async {
      final repo = FakeGroupsRepository.empty();
      final g = (await repo.joinGroup(
        code: 'ABCD',
        asViewer: true,
      )).valueOrNull!;
      await pumpDetail(tester, repo, g.id);
      expect(find.text('Members'), findsOneWidget);
    });

    testWidgets(
      'G-R16: a group that is not in the state shows "Group no longer exists"',
      (tester) async {
        await pumpDetail(tester, FakeGroupsRepository.empty(), 'nope');
        expect(find.text('Group no longer exists'), findsOneWidget);
        expect(find.byType(GroupDetailPage), findsOneWidget);
      },
    );

    testWidgets(
      'G-R16, G-R50: when the group is left the page pops itself and shows the removal notice',
      (tester) async {
        final container = await pumpDetail(
          tester,
          FakeGroupsRepository(),
          sampleGroupId,
        );
        await container.groups.leaveGroup(sampleGroupId);
        await pumpFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.text('open'), findsOneWidget);
        expect(
          find.text(GroupStrings.removedNotice('Family Care')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'G-R50: a group removed by sync pops the page with the notice naming the group',
      (tester) async {
        final repo = ScriptedGroupsRepository();
        final g = (await repo.createGroup(name: 'Care Team')).valueOrNull!;
        final container = await pumpDetail(tester, repo, g.id);
        expect(find.text('Care Team'), findsOneWidget);
        repo.onSyncAll = (_) async => Ok(
          SyncOutcome(
            cursor: 'c2',
            pages: [
              fxPage(revokedGroupIds: [g.id]),
            ],
          ),
        );
        await container.groups.syncAll();
        await pumpFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(
          find.text(GroupStrings.removedNotice('Care Team')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'G-R50: two groups removed in one sync each pop their own page with their own name',
      (tester) async {
        final repo = ScriptedGroupsRepository();
        final a = (await repo.createGroup(name: 'Alpha')).valueOrNull!;
        final b = (await repo.createGroup(name: 'Beta')).valueOrNull!;
        final container = await pumpGroupsApp(
          tester,
          Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  final nav = Navigator.of(ctx);
                  nav.push(
                    MaterialPageRoute<void>(
                      builder: (_) => GroupDetailPage(groupId: a.id),
                    ),
                  );
                  nav.push(
                    MaterialPageRoute<void>(
                      builder: (_) => GroupDetailPage(groupId: b.id),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
          repo: repo,
          syncFirst: true,
        );
        await tester.tap(find.text('open'));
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
        await container.groups.syncAll();
        await pumpFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(find.byType(GroupDetailPage, skipOffstage: false), findsNothing);
        expect(container.groupsState.removedGroupNotices, isEmpty);
        final seen = <String>{};
        void collect() {
          for (final name in ['Alpha', 'Beta']) {
            if (find
                .text(GroupStrings.removedNotice(name))
                .evaluate()
                .isNotEmpty) {
              seen.add(name);
            }
          }
        }

        collect();
        // Snackbars queue: the second one shows after the first expires.
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 500));
        collect();
        expect(seen, {'Alpha', 'Beta'});
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );

    testWidgets('G-R16: only the page of the removed group closes', (
      tester,
    ) async {
      final repo = FakeGroupsRepository();
      final other = (await repo.createGroup(name: 'Other')).valueOrNull!;
      final container = await pumpDetail(tester, repo, sampleGroupId);
      await container.groups.leaveGroup(other.id);
      await pumpFrames(tester);
      expect(find.byType(GroupDetailPage), findsOneWidget);
    });

    group('Events tab', () {
      late FakeGroupsRepository repo;
      late String id;
      final now = DateTime.now();
      DateTime at(int days, int hour, [int minute = 0]) =>
          DateTime(now.year, now.month, now.day + days, hour, minute);

      setUp(() async {
        repo = FakeGroupsRepository.empty();
        id = (await repo.createGroup(name: 'Fam')).valueOrNull!.id;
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

      testWidgets(
        'G-R17: events are sorted by start and grouped under local-day headers',
        (tester) async {
          await addEvent('Late', at(2, 15), at(2, 16));
          await addEvent('Early', at(2, 8), at(2, 9));
          await addEvent('Next day', at(3, 9), at(3, 10));
          await pumpDetail(tester, repo, id);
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
          // One header per day, not per event.
          expect(
            find.byKey(ValueKey('groups-events-day-$dayKey')),
            findsOneWidget,
          );
          final label = GroupTimeFormat(use24HourTime: false)
              .dayLabel(at(2, 8));
          expect(find.text(label), findsOneWidget);
        },
      );

      testWidgets(
        'G-R17: events that already ended are hidden; in-progress and upcoming are shown',
        (tester) async {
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
          await pumpDetail(tester, repo, id);
          expect(find.text('Over'), findsNothing);
          expect(find.text('Now'), findsOneWidget);
          expect(find.text('Soon'), findsOneWidget);
        },
      );

      testWidgets('G-R17: a card shows title, time range and the address', (
        tester,
      ) async {
        await addEvent('Dentist', at(1, 14, 5), at(1, 15, 30));
        await pumpDetail(tester, repo, id);
        expect(find.text('Dentist'), findsOneWidget);
        expect(find.text('Addr Dentist'), findsOneWidget);
        expect(find.textContaining('2:05 – 3:30 PM'), findsOneWidget);
      });

      testWidgets('G-R17: no upcoming events shows "No upcoming events."', (
        tester,
      ) async {
        await pumpDetail(tester, repo, id);
        expect(find.text('No upcoming events.'), findsOneWidget);
      });

      testWidgets('G-R17: only ended events also show the empty text', (
        tester,
      ) async {
        final n = DateTime.now();
        await addEvent(
          'Over',
          n.subtract(const Duration(hours: 3)),
          n.subtract(const Duration(hours: 2)),
        );
        await pumpDetail(tester, repo, id);
        expect(find.text('No upcoming events.'), findsOneWidget);
        expect(find.text('Over'), findsNothing);
      });

      testWidgets(
        'G-R18: an event on another day shows its date before the time range',
        (tester) async {
          await addEvent('Odd', at(2, 14, 5), at(2, 15, 5));
          await pumpDetail(tester, repo, id);
          final label = GroupTimeFormat(use24HourTime: false)
              .dayLabel(at(2, 14));
          expect(find.text('$label, 2:05 – 3:05 PM'), findsOneWidget);
        },
      );

      testWidgets('G-R18: a multi-day event shows both dates', (tester) async {
        await addEvent('Trip', at(2, 10), at(3, 11));
        await pumpDetail(tester, repo, id);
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

    testWidgets(
      'G-R21: Places tab lists name and address and has no "Go" pill',
      (tester) async {
        await pumpDetail(tester, FakeGroupsRepository(), sampleGroupId);
        await tester.tap(find.text('Places'));
        await tester.pumpAndSettle();
        expect(find.text('Oak Clinic'), findsOneWidget);
        expect(find.text('100 Medical Center Way'), findsOneWidget);
        expect(find.text('Go'), findsNothing);
      },
    );

    testWidgets('G-R21: no places shows the empty state', (tester) async {
      final repo = FakeGroupsRepository.empty();
      final g = (await repo.createGroup(name: 'Empty')).valueOrNull!;
      await pumpDetail(tester, repo, g.id);
      await tester.tap(find.text('Places'));
      await tester.pumpAndSettle();
      expect(find.text('No places saved'), findsOneWidget);
      expect(
        find.text('Shared clinic, home, or frequent places will show up here.'),
        findsOneWidget,
      );
    });

    testWidgets('G-R15: switching tabs hides the current snackbar', (
      tester,
    ) async {
      final repo = FakeGroupsRepository();
      await pumpDetail(tester, repo, sampleGroupId);
      await tester.tap(find.text('Day sheet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save day sheet'));
      await pumpFrames(tester);
      expect(find.text('Day sheet saved'), findsOneWidget);
      await tester.tap(find.text('Places'));
      await tester.pumpAndSettle();
      expect(find.text('Day sheet saved'), findsNothing);
    });
  });

  group('Day sheet tab', () {
    final now = DateTime.now();

    Future<(FakeGroupsRepository, String)> repoWith(
      GroupRole role, {
      List<(String, DateTime)> events = const [],
    }) async {
      final repo = FakeGroupsRepository.empty();
      final g = role == GroupRole.owner
          ? (await repo.createGroup(name: 'Fam')).valueOrNull!
          : (await repo.joinGroup(
              code: 'ABCD',
              asViewer: role == GroupRole.viewer,
            )).valueOrNull!;
      for (final (id, start) in events) {
        await repo.createEvent(
          g.id,
          id: id,
          title: 'T $id',
          address: 'A',
          startsAt: start,
          endsAt: start.add(const Duration(hours: 1)),
        );
      }
      return (repo, g.id);
    }

    Future<void> openDaySheet(WidgetTester tester) async {
      await tester.tap(find.text('Day sheet'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'G-R23: header is "Today · yyyy-MM-dd" with the device-local date',
      (tester) async {
        final (repo, id) = await repoWith(GroupRole.owner);
        await pumpDetail(tester, repo, id);
        await openDaySheet(tester);
        expect(
          find.text('Today · ${GroupTimeFormat.dateKey(DateTime.now())}'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'G-R24: with no saved sheet only events on today are preselected',
      (tester) async {
        final (repo, id) = await repoWith(
          GroupRole.owner,
          events: [('today', now), ('far', now.add(const Duration(days: 40)))],
        );
        final c = await pumpDetail(tester, repo, id);
        await openDaySheet(tester);
        expect(
          find.byIcon(CupertinoIcons.checkmark_circle_fill),
          findsOneWidget,
        );
        await tester.tap(find.text('Save day sheet'));
        await pumpFrames(tester);
        expect(c.groups.daySheetFor(id, now)!.eventIds, ['today']);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('G-R24: a saved sheet wins over today\'s events', (
      tester,
    ) async {
      final (repo, id) = await repoWith(
        GroupRole.owner,
        events: [('today', now), ('far', now.add(const Duration(days: 40)))],
      );
      await repo.putDaySheet(id, GroupTimeFormat.dateKey(now), ['far']);
      final c = await pumpDetail(tester, repo, id);
      await openDaySheet(tester);
      await tester.tap(find.text('Save day sheet'));
      await pumpFrames(tester);
      expect(c.groups.daySheetFor(id, now)!.eventIds, ['far']);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'G-R24: ids of events that no longer exist are dropped on save',
      (tester) async {
        final (repo, id) = await repoWith(
          GroupRole.owner,
          events: [('today', now)],
        );
        await repo.putDaySheet(id, GroupTimeFormat.dateKey(now), [
          'today',
          'ghost',
        ]);
        final c = await pumpDetail(tester, repo, id);
        await openDaySheet(tester);
        await tester.tap(find.text('Save day sheet'));
        await pumpFrames(tester);
        expect(c.groups.daySheetFor(id, now)!.eventIds, ['today']);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('G-R26: with no events the empty text is shown', (
      tester,
    ) async {
      final (repo, id) = await repoWith(GroupRole.owner);
      await pumpDetail(tester, repo, id);
      await openDaySheet(tester);
      expect(find.text("No events to add to today's sheet."), findsOneWidget);
    });

    testWidgets(
      'G-R27: rows toggle, saving shows "Day sheet saved", an empty selection is saved as an empty sheet',
      (tester) async {
        final repo = FakeGroupsRepository();
        final c = await pumpDetail(tester, repo, sampleGroupId);
        await openDaySheet(tester);
        expect(
          find.byIcon(CupertinoIcons.checkmark_circle_fill),
          findsNWidgets(2),
        );
        await tester.tap(find.text('Cardiology Checkup'));
        await tester.tap(find.text('Pharmacy Pickup'));
        await tester.pump();
        expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsNothing);
        await tester.tap(find.text('Save day sheet'));
        await pumpFrames(tester);
        expect(find.text('Day sheet saved'), findsOneWidget);
        expect(
          c.groups.daySheetFor(sampleGroupId, DateTime.now())!.eventIds,
          isEmpty,
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'G-R27, G-R39: a failed save shows friendly copy and not "Day sheet saved"',
      (tester) async {
        final repo = FakeGroupsRepository();
        await pumpDetail(tester, repo, sampleGroupId);
        await openDaySheet(tester);
        repo.failNextWith(const AppFailure.forbidden(statusCode: 403));
        await tester.tap(find.text('Save day sheet'));
        await pumpFrames(tester);
        expect(
          find.text(GroupStrings.failure(const AppFailure.forbidden())),
          findsOneWidget,
        );
        expect(find.text('Day sheet saved'), findsNothing);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('G-R28: an editor can toggle and save', (tester) async {
      final (repo, id) = await repoWith(
        GroupRole.editor,
        events: [('today', now)],
      );
      await pumpDetail(tester, repo, id);
      await openDaySheet(tester);
      expect(find.text('Save day sheet'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsOneWidget);
    });

    testWidgets(
      'G-R28: a viewer has no Save button and no toggles, and sees only the saved sheet',
      (tester) async {
        final (repo, id) = await repoWith(
          GroupRole.viewer,
          events: [('on', now), ('off', now)],
        );
        await repo.putDaySheet(id, GroupTimeFormat.dateKey(now), ['on']);
        await pumpDetail(tester, repo, id);
        await openDaySheet(tester);
        expect(find.text('Save day sheet'), findsNothing);
        expect(find.byIcon(CupertinoIcons.circle), findsNothing);
        expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsNothing);
        expect(find.text('T on'), findsOneWidget);
        expect(find.text('T off'), findsNothing);
        await tester.tap(find.text('T on'));
        await tester.pump();
        expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsNothing);
      },
    );

    testWidgets(
      'G-R28: a viewer with no saved sheet sees "No events on today\'s sheet."',
      (tester) async {
        final (repo, id) = await repoWith(
          GroupRole.viewer,
          events: [('today', now)],
        );
        await pumpDetail(tester, repo, id);
        await openDaySheet(tester);
        expect(find.text("No events on today's sheet."), findsOneWidget);
        expect(find.text('T today'), findsNothing);
      },
    );
  });

  group('invite / members sheet', () {
    Future<ProviderContainer> openSheet(
      WidgetTester tester,
      FakeGroupsRepository repo,
      String groupId, {
      void Function()? beforeOpen,
    }) async {
      late SharedGroup group;
      final container = await pumpGroupsApp(
        tester,
        Scaffold(
          body: Consumer(
            builder: (ctx, ref, _) => ElevatedButton(
              onPressed: () => GroupInviteMembersSheet.show(ctx, group: group),
              child: const Text('Open'),
            ),
          ),
        ),
        repo: repo,
        syncFirst: true,
      );
      group = container.groupsState.groups.firstWhere((g) => g.id == groupId);
      beforeOpen?.call();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      return container;
    }

    Future<void> openMembers(WidgetTester tester) async {
      await tester.tap(find.text('Members'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'G-R29: Invite tab shows the deep link, Copy link and Share (both only copy)',
      (tester) async {
        final copied = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copied.add((call.arguments as Map)['text'] as String);
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        await openSheet(tester, FakeGroupsRepository(), sampleGroupId);
        final link = 'navigatemyday://join/$sampleGroupJoinCode';
        expect(find.text(link), findsOneWidget);
        await tester.tap(find.text('Copy link'));
        await pumpFrames(tester);
        expect(find.text('Invite link copied to clipboard'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
        await tester.tap(find.text('Share'));
        await pumpFrames(tester);
        expect(find.text('Invite link ready to share'), findsOneWidget);
        expect(copied, [link, link]);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'G-R30: the owner rotates the code, sees "Join code rotated" and the new link',
      (tester) async {
        final repo = FakeGroupsRepository();
        await openSheet(tester, repo, sampleGroupId);
        await tester.tap(find.text('Rotate join code'));
        await pumpFrames(tester);
        expect(find.text('Join code rotated'), findsOneWidget);
        final code = repo.groups.single.joinCode;
        expect(code, isNot(sampleGroupJoinCode));
        expect(code, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
        expect(find.text('navigatemyday://join/$code'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );

    testWidgets('G-R30, G-R39: a failed rotate shows friendly copy', (
      tester,
    ) async {
      final repo = FakeGroupsRepository();
      await openSheet(tester, repo, sampleGroupId);
      repo.failNextWith(const AppFailure.conflict(statusCode: 409));
      await tester.tap(find.text('Rotate join code'));
      await pumpFrames(tester);
      expect(
        find.text(GroupStrings.failure(const AppFailure.conflict())),
        findsOneWidget,
      );
      expect(find.text('Join code rotated'), findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('G-R30: Rotate join code is shown only to the owner', (
      tester,
    ) async {
      final repo = FakeGroupsRepository.empty();
      final g = (await repo.joinGroup(
        code: 'ABCD',
        asViewer: true,
      )).valueOrNull!;
      await openSheet(tester, repo, g.id);
      expect(find.text('Rotate join code'), findsNothing);
    });

    testWidgets(
      'G-R31: opening the sheet loads the members; the header counts them and owners can revoke every row but their own',
      (tester) async {
        final repo = FakeGroupsRepository();
        final c = await openSheet(tester, repo, sampleGroupId);
        expect(c.groupsState.members[sampleGroupId], hasLength(3));
        await openMembers(tester);
        expect(find.text('3 members'), findsOneWidget);
        expect(find.text('You (Owner)'), findsOneWidget);
        expect(find.text('Mom (Viewer)'), findsOneWidget);
        expect(find.text('Alex (Editor)'), findsOneWidget);
        expect(find.text('Revoke'), findsNWidgets(2));
        expect(find.text('Delete group'), findsOneWidget);
      },
    );

    testWidgets('G-R31: loadMembers is called once when the sheet opens', (
      tester,
    ) async {
      final repo = ScriptedGroupsRepository();
      final g = (await repo.createGroup(name: 'Fam')).valueOrNull!;
      await openSheet(tester, repo, g.id);
      expect(repo.listMembersCalls, [g.id]);
    });

    testWidgets(
      'G-R31: while members load a loading row shows and the header uses the server count',
      (tester) async {
        final gate = Completer<Result<List<GroupMember>, AppFailure>>();
        final repo = ScriptedGroupsRepository()
          ..onListMembers = (_) => gate.future;
        final g = (await repo.createGroup(name: 'Fam')).valueOrNull!;
        await openSheet(tester, repo, g.id);
        await tester.tap(find.text('Members'));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('groups-members-loading')),
          findsOneWidget,
        );
        expect(find.text('1 members'), findsOneWidget);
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
        expect(find.text('2 members'), findsOneWidget);
        expect(find.text('Bea'), findsOneWidget);
      },
    );

    testWidgets(
      'G-R31: a failed load shows friendly copy with Retry; Retry loads the members',
      (tester) async {
        final repo = FakeGroupsRepository();
        await openSheet(
          tester,
          repo,
          sampleGroupId,
          beforeOpen: () => repo.failNextWith(const AppFailure.offline()),
        );
        await openMembers(tester);
        final error = find.byKey(const ValueKey('groups-members-error'));
        expect(error, findsOneWidget);
        expect(
          find.descendant(
            of: error,
            matching: find.text(
              GroupStrings.failure(const AppFailure.offline()),
            ),
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.descendant(of: error, matching: find.text('Retry')),
        );
        await tester.pumpAndSettle();
        expect(error, findsNothing);
        expect(find.text('Mom (Viewer)'), findsOneWidget);
      },
    );

    testWidgets(
      'G-R33: revoke asks for confirmation, removes the member and shows "<name> removed"',
      (tester) async {
        final repo = FakeGroupsRepository();
        await openSheet(tester, repo, sampleGroupId);
        await openMembers(tester);
        await tester.tap(find.text('Revoke').first);
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'Are you sure you want to remove Mom (Viewer) from Family Care',
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Revoke'));
        await pumpFrames(tester);
        expect(find.text('Mom (Viewer) removed'), findsOneWidget);
        expect(find.text('2 members'), findsOneWidget);
        expect(find.text('Mom (Viewer)'), findsNothing); // the row is gone
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );

    testWidgets('G-R33: cancelling the confirmation revokes nothing', (
      tester,
    ) async {
      final repo = FakeGroupsRepository();
      await openSheet(tester, repo, sampleGroupId);
      await openMembers(tester);
      await tester.tap(find.text('Revoke').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('3 members'), findsOneWidget);
    });

    testWidgets(
      'G-R33, G-R39: a failed revoke shows friendly copy and keeps the member',
      (tester) async {
        final repo = FakeGroupsRepository();
        await openSheet(tester, repo, sampleGroupId);
        await openMembers(tester);
        await tester.tap(find.text('Revoke').first);
        await tester.pumpAndSettle();
        repo.failNextWith(const AppFailure.forbidden(statusCode: 403));
        await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Revoke'));
        await pumpFrames(tester);
        expect(
          find.text(GroupStrings.failure(const AppFailure.forbidden())),
          findsOneWidget,
        );
        expect(find.text('3 members'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );

    testWidgets('G-R34: a non-owner sees Leave group and not Delete group', (
      tester,
    ) async {
      final repo = FakeGroupsRepository.empty();
      final g = (await repo.joinGroup(code: 'ABCD')).valueOrNull!;
      await openSheet(tester, repo, g.id);
      await openMembers(tester);
      expect(find.text('Leave group'), findsOneWidget);
      expect(find.text('Delete group'), findsNothing);
      expect(find.text('Revoke'), findsNothing);
    });

    testWidgets(
      'G-R34: leaving confirms, removes the group and closes the sheet',
      (tester) async {
        final repo = FakeGroupsRepository.empty();
        final g = (await repo.joinGroup(code: 'ABCD')).valueOrNull!;
        final c = await openSheet(tester, repo, g.id);
        await openMembers(tester);
        await tester.tap(find.text('Leave group'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Are you sure you want to leave'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Leave'));
        await tester.pumpAndSettle();
        expect(repo.groups, isEmpty);
        expect(c.groupsState.groups, isEmpty);
        expect(find.byType(GroupInviteMembersSheet), findsNothing);
      },
    );

    testWidgets(
      'G-R34: the owner deletes after confirming; the group and the sheet are gone',
      (tester) async {
        final repo = FakeGroupsRepository();
        final c = await openSheet(tester, repo, sampleGroupId);
        await openMembers(tester);
        await tester.tap(find.text('Delete group'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'This will remove all group events and places for everyone.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Delete'));
        await tester.pumpAndSettle();
        expect(repo.groups, isEmpty);
        expect(c.groupsState.groups, isEmpty);
        expect(find.byType(GroupInviteMembersSheet), findsNothing);
      },
    );

    testWidgets(
      'G-R34, G-R39: a failed delete keeps the group and shows friendly copy',
      (tester) async {
        final repo = FakeGroupsRepository();
        await openSheet(tester, repo, sampleGroupId);
        await openMembers(tester);
        await tester.tap(find.text('Delete group'));
        await tester.pumpAndSettle();
        repo.failNextWith(const AppFailure.forbidden(statusCode: 403));
        await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Delete'));
        await pumpFrames(tester);
        expect(repo.groups, hasLength(1));
        expect(
          find.text(GroupStrings.failure(const AppFailure.forbidden())),
          findsOneWidget,
        );
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );
  });
}
