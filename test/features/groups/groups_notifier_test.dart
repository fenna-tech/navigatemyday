import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/result.dart';

import '../../fixtures/groups_fixtures.dart';
import 'support/groups_test_support.dart';

Result<SyncOutcome, AppFailure> outcome(
  List<SyncResponse> pages, {
  String? cursor = 'c',
  bool reset = false,
  AppFailure? failure,
  List<SharedGroup> restored = const [],
}) => Ok(
  SyncOutcome(
    cursor: cursor,
    pages: pages,
    cursorWasReset: reset,
    restoredGroups: restored,
    failure: failure,
  ),
);

void main() {
  late ScriptedGroupsRepository repo;
  late ProviderContainer c;

  setUp(() {
    repo = ScriptedGroupsRepository();
    c = groupsContainer(repo);
  });

  test('state starts empty with no cursor and no failure', () {
    final s = c.groupsState;
    expect(s.groups, isEmpty);
    expect(s.cursor, isNull);
    expect(s.isSyncing, isFalse);
    expect(s.hasSyncedOnce, isFalse);
    expect(s.syncFailure, isNull);
    expect(s.removedGroupNotices, isEmpty);
  });

  group('syncAll', () {
    test(
      'G-R51: concurrent calls share one repository sync and one result',
      () async {
        final gate = Completer<Result<SyncOutcome, AppFailure>>();
        repo.onSyncAll = (_) => gate.future;
        final a = c.groups.syncAll();
        final b = c.groups.syncAll();
        expect(c.groupsState.isSyncing, isTrue);
        gate.complete(
          outcome([
            fxPage(groups: [fxGroup('g1')]),
          ]),
        );
        expect(await a, isNull);
        expect(await b, isNull);
        expect(repo.syncAllCursors, hasLength(1));
        expect(c.groupsState.isSyncing, isFalse);
      },
    );

    test('G-R51: a call after the first finished starts a new sync', () async {
      repo.onSyncAll = (_) async => outcome([]);
      await c.groups.syncAll();
      await c.groups.syncAll();
      expect(repo.syncAllCursors, hasLength(2));
    });

    test('a clean sync stores the cursor, sets hasSyncedOnce and sends the stored cursor next time', () async {
      repo.onSyncAll = (_) async => outcome([fxPage()], cursor: 'c1');
      await c.groups.syncAll();
      expect(c.groupsState.cursor, 'c1');
      expect(c.groupsState.hasSyncedOnce, isTrue);
      repo.onSyncAll = (_) async => outcome([], cursor: 'c2');
      await c.groups.syncAll();
      expect(repo.syncAllCursors, [null, 'c1']);
      expect(c.groupsState.cursor, 'c2');
    });

    test(
      'G-R46: a repository error is returned, stored and keeps the data',
      () async {
        repo.onSyncAll = (_) async => outcome([
          fxPage(groups: [fxGroup('g1')]),
        ]);
        await c.groups.syncAll();
        repo.onSyncAll = (_) async => const Err(AppFailure.offline());
        final failure = await c.groups.syncAll();
        expect(failure, isA<OfflineFailure>());
        expect(c.groupsState.syncFailure, isA<OfflineFailure>());
        expect(c.groupsState.isSyncing, isFalse);
        expect(c.groupsState.groups.map((g) => g.id), ['g1']);
        expect(c.groupsState.cursor, 'c');
      },
    );

    test('a partial outcome applies its pages and cursor but reports the failure and is not "synced"', () async {
      repo.onSyncAll = (_) async => outcome(
        [
          fxPage(groups: [fxGroup('g1')]),
        ],
        cursor: 'partial',
        failure: const AppFailure.server(statusCode: 500),
      );
      final failure = await c.groups.syncAll();
      expect(failure, isA<ServerFailure>());
      expect(c.groupsState.groups.map((g) => g.id), ['g1']);
      expect(c.groupsState.cursor, 'partial');
      expect(c.groupsState.syncFailure, isA<ServerFailure>());
      expect(c.groupsState.hasSyncedOnce, isFalse);
    });

    test('a later clean sync clears the failure', () async {
      repo.onSyncAll = (_) async => const Err(AppFailure.timeout());
      await c.groups.syncAll();
      repo.onSyncAll = (_) async => outcome([]);
      await c.groups.syncAll();
      expect(c.groupsState.syncFailure, isNull);
      expect(c.groupsState.hasSyncedOnce, isTrue);
    });

    test('G-R47: a page upserts groups, places and events', () async {
      final start = DateTime.utc(2026, 11, 15, 10);
      repo.onSyncAll = (_) async => outcome([
        fxPage(
          groups: [fxGroup('g1'), fxGroup('g2')],
          places: [fxPlace('p1', 'g1')],
          events: [fxEvent('e1', 'g1', startsAt: start)],
        ),
      ]);
      await c.groups.syncAll();
      final s = c.groupsState;
      expect(s.groups.map((g) => g.id), ['g1', 'g2']);
      expect(s.places['g1']!.single.id, 'p1');
      expect(s.events['g1']!.single.id, 'e1');
    });

    test('G-R47: tombstones remove places, events and groups, and deleted then revoked groups leave a notice', () async {
      final start = DateTime.utc(2026, 11, 15, 10);
      repo.onSyncAll = (_) async => outcome([
        fxPage(
          groups: [
            fxGroup('g1', name: 'One'),
            fxGroup('g2', name: 'Two'),
            fxGroup('g3', name: 'Three'),
          ],
          places: [fxPlace('p1', 'g1'), fxPlace('p2', 'g1')],
          events: [
            fxEvent('e1', 'g1', startsAt: start),
            fxEvent('e2', 'g1', startsAt: start),
            fxEvent('e3', 'g2', startsAt: start),
          ],
        ),
      ]);
      await c.groups.syncAll();
      repo.onSyncAll = (_) async => outcome([
        fxPage(
          deletedPlaceIds: ['p1'],
          deletedEventIds: ['e1'],
          revokedGroupIds: ['g2'],
          deletedGroupIds: ['g3'],
        ),
      ]);
      await c.groups.syncAll();
      final s = c.groupsState;
      expect(s.groups.map((g) => g.id), ['g1']);
      expect(s.places['g1']!.map((p) => p.id), ['p2']);
      expect(s.events['g1']!.map((e) => e.id), ['e2']);
      expect(s.events.containsKey('g2'), isFalse);
      expect(s.removedGroupNotices.values, ['Three', 'Two']);
    });

    test('G-R47: within a page tombstones apply before upserts, so an id in both survives', () async {
      repo.onSyncAll = (_) async => outcome([
        fxPage(groups: [fxGroup('g1', name: 'Old')]),
      ]);
      await c.groups.syncAll();
      repo.onSyncAll = (_) async => outcome([
        fxPage(
          deletedGroupIds: ['g1'],
          groups: [fxGroup('g1', name: 'Back')],
        ),
      ]);
      await c.groups.syncAll();
      expect(c.groupsState.groups.single.name, 'Back');
      expect(c.groupsState.removedGroupNotices, isEmpty);
    });

    test(
      'G-R1: an upsert keeps the position, new groups append (no sort)',
      () async {
        repo.onSyncAll = (_) async => outcome([
          fxPage(groups: [fxGroup('b'), fxGroup('a')]),
        ]);
        await c.groups.syncAll();
        repo.onSyncAll = (_) async => outcome([
          fxPage(
            groups: [
              fxGroup('c'),
              fxGroup('b', name: 'B2'),
            ],
          ),
        ]);
        await c.groups.syncAll();
        expect(c.groupsState.groups.map((g) => g.id), ['b', 'a', 'c']);
        expect(c.groupsState.groups.first.name, 'B2');
      },
    );

    test('G-R49: sync does not populate member lists', () async {
      repo.onSyncAll = (_) async => outcome([
        fxPage(groups: [fxGroup('g1', memberCount: 3)]),
      ]);
      await c.groups.syncAll();
      expect(c.groupsState.members, isEmpty);
      expect(c.groupsState.groups.single.memberCount, 3);
    });

    test('restored groups are upserted', () async {
      repo.onSyncAll = (_) async =>
          outcome([fxPage()], restored: [fxGroup('r1', name: 'Restored')]);
      await c.groups.syncAll();
      expect(c.groupsState.groups.single.name, 'Restored');
    });

    group('cursor reset (410)', () {
      Future<void> seed() async {
        repo.onSyncAll = (_) async => outcome([
          fxPage(
            groups: [
              fxGroup('g1', name: 'One'),
              fxGroup('g2', name: 'Two'),
            ],
          ),
        ]);
        await c.groups.syncAll();
      }

      test('a completed full resync replaces the data; groups the server no longer lists are removed with a notice', () async {
        await seed();
        await c.groups.loadMembers('g2');
        repo.onSyncAll = (_) async => outcome(
          [
            fxPage(groups: [fxGroup('g1', name: 'One v2')]),
          ],
          reset: true,
          cursor: 'fresh',
        );
        await c.groups.syncAll();
        final s = c.groupsState;
        expect(s.groups.map((g) => g.name), ['One v2']);
        expect(s.removedGroupNotices.values, ['Two']);
        expect(s.members.containsKey('g2'), isFalse);
        expect(s.cursor, 'fresh');
      });

      test('a reset that returns nothing removes everything', () async {
        await seed();
        repo.onSyncAll = (_) async => outcome([], reset: true, cursor: 'fresh');
        await c.groups.syncAll();
        expect(c.groupsState.groups, isEmpty);
        expect(c.groupsState.removedGroupNotices.values, ['One', 'Two']);
      });

      test(
        'a reset that stopped with a failure does not remove anything',
        () async {
          await seed();
          repo.onSyncAll = (_) async => outcome(
            [],
            reset: true,
            cursor: null,
            failure: const AppFailure.gone(statusCode: 410),
          );
          final failure = await c.groups.syncAll();
          expect(failure, isA<GoneFailure>());
          expect(c.groupsState.groups, hasLength(2));
          expect(c.groupsState.removedGroupNotices, isEmpty);
          expect(c.groupsState.cursor, isNull);
        },
      );

      test('a group created while the resync ran is kept', () async {
        await seed();
        final gate = Completer<Result<SyncOutcome, AppFailure>>();
        repo.onSyncAll = (_) => gate.future;
        final sync = c.groups.syncAll();
        repo.onSyncAll = null;
        // Not awaited: create waits for the running sync.
        final created = c.groups.createGroup('Local');
        await Future<void>.delayed(Duration.zero);
        gate.complete(
          outcome([
            fxPage(groups: [fxGroup('g1', name: 'One')]),
          ], reset: true),
        );
        await sync;
        final result = await created;
        expect(result.failure, isNull);
        final names = c.groupsState.groups.map((g) => g.name).toList();
        expect(names, containsAll(['One', 'Local']));
        expect(names, isNot(contains('Two')));
        expect(c.groupsState.removedGroupNotices.values, ['Two']);
      });
    });

    test(
      'a first sync (no cursor) that returns data is authoritative',
      () async {
        repo.onSyncAll = (_) async => outcome([
          fxPage(groups: [fxGroup('g1')]),
        ], cursor: null);
        await c.groups.syncAll();
        repo.onSyncAll = (_) async => outcome([
          fxPage(groups: [fxGroup('g2', name: 'Two')]),
        ], cursor: null);
        await c.groups.syncAll();
        expect(c.groupsState.groups.map((g) => g.id), ['g2']);
        expect(c.groupsState.removedGroupNotices, hasLength(1));
      },
    );

    test(
      'a first sync that returns an empty page keeps what is held',
      () async {
        repo.onSyncAll = (_) async => outcome([
          fxPage(groups: [fxGroup('g1')]),
        ], cursor: null);
        await c.groups.syncAll();
        repo.onSyncAll = (_) async => outcome([], cursor: null);
        await c.groups.syncAll();
        expect(c.groupsState.groups.map((g) => g.id), ['g1']);
      },
    );
  });

  group('restoreIfEmptyThenSync (G-R54)', () {
    test('upserts the restored groups, then syncs', () async {
      repo.onRestoreIfEmpty = () async => Ok([fxGroup('r1', name: 'Restored')]);
      repo.onSyncAll = (_) async => outcome([]);
      final failure = await c.groups.restoreIfEmptyThenSync();
      expect(failure, isNull);
      expect(repo.restoreIfEmptyCalls, 1);
      expect(repo.syncAllCursors, hasLength(1));
      expect(c.groupsState.groups.single.name, 'Restored');
    });

    test('nothing to restore still syncs', () async {
      repo.onSyncAll = (_) async => outcome([
        fxPage(groups: [fxGroup('g1')]),
      ]);
      await c.groups.restoreIfEmptyThenSync();
      expect(repo.syncAllCursors, hasLength(1));
      expect(c.groupsState.groups.single.id, 'g1');
    });

    test(
      'concurrent calls restore and sync once and share the result',
      () async {
        final gate = Completer<Result<List<SharedGroup>, AppFailure>>();
        repo.onRestoreIfEmpty = () => gate.future;
        repo.onSyncAll = (_) async => outcome([]);
        final a = c.groups.restoreIfEmptyThenSync();
        final b = c.groups.restoreIfEmptyThenSync();
        gate.complete(Ok([fxGroup('r1')]));
        expect(await a, isNull);
        expect(await b, isNull);
        expect(repo.restoreIfEmptyCalls, 1);
        expect(repo.syncAllCursors, hasLength(1));
        await c.groups.restoreIfEmptyThenSync();
        expect(repo.restoreIfEmptyCalls, 2);
      },
    );

    test(
      'a failed restore is returned, stored in syncFailure and skips the sync',
      () async {
        repo.onRestoreIfEmpty = () async => const Err(AppFailure.storage());
        final failure = await c.groups.restoreIfEmptyThenSync();
        expect(failure, isA<StorageFailure>());
        expect(c.groupsState.syncFailure, isA<StorageFailure>());
        expect(repo.syncAllCursors, isEmpty);
      },
    );
  });

  group('createGroup / joinGroup', () {
    test(
      'G-R8: a blank name is badRequest and never reaches the repository',
      () async {
        final r = await c.groups.createGroup('   ');
        expect(r.group, isNull);
        expect(r.failure, isA<BadRequestFailure>());
        expect(repo.groups, isEmpty);
        expect(repo.syncCount, 0);
      },
    );

    test(
      'G-R10: a blank code is badRequest and never reaches the repository',
      () async {
        final r = await c.groups.joinGroup(' ');
        expect(r.group, isNull);
        expect(r.failure, isA<BadRequestFailure>());
        expect(repo.syncCount, 0);
      },
    );

    test('G-R9: create trims the name, adds the group, syncs once and fabricates no member', () async {
      final r = await c.groups.createGroup('  Trip  ');
      expect(r.failure, isNull);
      expect(r.group!.name, 'Trip');
      expect(c.groupsState.groups.map((g) => g.name), ['Trip']);
      expect(c.groupsState.members, isEmpty);
      expect(repo.syncCount, 1);
    });

    test('G-R11: join trims the code and passes asViewer', () async {
      final r = await c.groups.joinGroup(' abcd ', asViewer: true);
      expect(r.failure, isNull);
      expect(r.group!.role, GroupRole.viewer);
      expect(r.group!.joinCode, isEmpty, reason: 'only owners get the code');
      expect(c.groupsState.members, isEmpty);
    });

    test('G-R12: a failed second create keeps the first group and adds no duplicate', () async {
      repo.onSyncAll = (_) async => outcome([]);
      final first = (await c.groups.createGroup('A')).group!;
      expect(c.groupsState.groups.where((g) => g.id == first.id), hasLength(1));
      repo.failNextWith(const AppFailure.offline());
      final failed = await c.groups.createGroup('B');
      expect(failed.group, isNull);
      expect(failed.failure, isA<OfflineFailure>());
      expect(c.groupsState.groups, hasLength(1));
    });

    test('a failure returns no group and leaves the state unchanged', () async {
      repo.failNextWith(const AppFailure.forbidden(statusCode: 403));
      final r = await c.groups.joinGroup('ABCD');
      expect(r.group, isNull);
      expect(r.failure, isA<ForbiddenFailure>());
      expect(c.groupsState.groups, isEmpty);
    });
  });

  group('group management', () {
    late String id;
    setUp(() async {
      id = (await c.groups.createGroup('Fam')).group!.id;
    });

    test('rotateCode replaces the group with the new code', () async {
      final before = c.groupsState.groups.single.joinCode;
      expect(await c.groups.rotateCode(id), isNull);
      expect(c.groupsState.groups.single.joinCode, isNot(before));
    });

    test('renameGroup trims; a blank name is badRequest', () async {
      expect(await c.groups.renameGroup(id, ' New '), isNull);
      expect(c.groupsState.groups.single.name, 'New');
      expect(await c.groups.renameGroup(id, ' '), isA<BadRequestFailure>());
      expect(c.groupsState.groups.single.name, 'New');
    });

    test('G-R34: deleteGroup removes the group and all its data and leaves a notice', () async {
      await c.groups.createPlace(id, name: 'P', address: 'A');
      await c.groups.loadMembers(id);
      expect(await c.groups.deleteGroup(id), isNull);
      final s = c.groupsState;
      expect(s.groups, isEmpty);
      expect(s.places.containsKey(id), isFalse);
      expect(s.members.containsKey(id), isFalse);
      expect(s.removedGroupNotices.values, ['Fam']);
    });

    test('G-R34: leaveGroup removes the group with a notice', () async {
      expect(await c.groups.leaveGroup(id), isNull);
      expect(c.groupsState.groups, isEmpty);
      expect(c.groupsState.removedGroupNotices.values, ['Fam']);
    });

    test('G-R34: a failed delete keeps the group and adds no notice', () async {
      repo.failNextWith(const AppFailure.forbidden(statusCode: 403));
      expect(await c.groups.deleteGroup(id), isA<ForbiddenFailure>());
      expect(c.groupsState.groups, hasLength(1));
      expect(c.groupsState.removedGroupNotices, isEmpty);
    });

    test(
      'consumeRemovedNotice pops the notice of that group only, then null',
      () async {
        await c.groups.leaveGroup(id);
        final second = (await c.groups.createGroup('Second')).group!;
        await c.groups.deleteGroup(second.id);
        expect(c.groups.consumeRemovedNotice(second.id), 'Second');
        expect(c.groups.consumeRemovedNotice(second.id), isNull);
        expect(c.groupsState.removedGroupNotices.values, ['Fam']);
        expect(c.groups.consumeRemovedNotice(id), 'Fam');
        expect(c.groupsState.removedGroupNotices, isEmpty);
      },
    );

    test('consumeAllRemovedNotices returns every name oldest first and clears them', () async {
      await c.groups.leaveGroup(id);
      final second = (await c.groups.createGroup('Second')).group!;
      await c.groups.deleteGroup(second.id);
      expect(c.groups.consumeAllRemovedNotices(), ['Fam', 'Second']);
      expect(c.groupsState.removedGroupNotices, isEmpty);
      expect(c.groups.consumeAllRemovedNotices(), isEmpty);
    });

    test('upserting a group drops its pending removal notice', () async {
      await c.groups.leaveGroup(id);
      expect(c.groupsState.removedGroupNotices, hasLength(1));
      repo.onSyncAll = (_) async => outcome([
        fxPage(groups: [fxGroup(id, name: 'Fam')]),
      ]);
      await c.groups.syncAll();
      expect(c.groupsState.removedGroupNotices, isEmpty);
    });
  });

  group('members', () {
    late String id;
    setUp(() async {
      id = (await c.groups.createGroup('Fam')).group!.id;
    });

    test('G-R32: loadMembers stores the list', () async {
      expect(await c.groups.loadMembers(id), isNull);
      expect(c.groupsState.members[id]!.single.isMe, isTrue);
    });

    test(
      'G-R32: a failed loadMembers returns the failure and keeps the old list',
      () async {
        await c.groups.loadMembers(id);
        repo.failNextWith(const AppFailure.server(statusCode: 500));
        expect(await c.groups.loadMembers(id), isA<ServerFailure>());
        expect(c.groupsState.members[id], hasLength(1));
      },
    );

    test(
      'Q24: loadMembers is Forbidden for a non-owner and stores nothing',
      () async {
        final joined = (await c.groups.joinGroup('ABCD')).group!;
        expect(await c.groups.loadMembers(joined.id), isA<ForbiddenFailure>());
        expect(c.groupsState.members.containsKey(joined.id), isFalse);
      },
    );

    test(
      'Q24: memberCount is null until the members load, then the list length',
      () async {
        final group = c.groupsState.groups.single;
        expect(group.memberCount, isNull);
        expect(c.groups.memberCount(group), isNull);
        repo.onListMembers = (_) async => Ok([
          fxMember('a', role: GroupRole.owner, isMe: true),
          fxMember('b'),
        ]);
        await c.groups.loadMembers(id);
        expect(c.groups.memberCount(group), 2);
      },
    );

    test('Q24: the server count is used until the list is loaded', () async {
      expect(c.groups.memberCount(fxGroup('x', memberCount: 4)), 4);
    });

    group('revoke on the demo group', () {
      late ProviderContainer demo;
      late ScriptedGroupsRepository demoRepo;
      setUp(() {
        demoRepo = ScriptedGroupsRepository(seeded: true);
        demo = groupsContainer(demoRepo);
      });

      test(
        'G-R33: revokeMember removes the member and lowers a known count',
        () async {
          demoRepo.onSyncAll = (_) async => outcome([
            fxPage(groups: [fxGroup('group_family_care', memberCount: 3)]),
          ]);
          await demo.groups.syncAll();
          await demo.groups.loadMembers('group_family_care');
          expect(
            await demo.groups.revokeMember('group_family_care', 'member_mom'),
            isNull,
          );
          expect(
            demo.groupsState.members['group_family_care']!.map((m) => m.id),
            ['member_you', 'member_alex'],
          );
          expect(demo.groupsState.groups.single.memberCount, 2);
        },
      );

      test('G-R33: a known count never drops below 1', () async {
        demoRepo.onSyncAll = (_) async => outcome([
          fxPage(groups: [fxGroup('group_family_care', memberCount: 1)]),
        ]);
        await demo.groups.syncAll();
        await demo.groups.revokeMember('group_family_care', 'member_mom');
        expect(demo.groupsState.groups.single.memberCount, 1);
      });

      test('G-R33: an unknown count stays unknown after a revoke', () async {
        await demo.groups.syncAll();
        await demo.groups.revokeMember('group_family_care', 'member_mom');
        expect(demo.groupsState.groups.single.memberCount, isNull);
      });
    });

    test(
      'revoking on a group created through the fake does not throw',
      () async {
        expect(await c.groups.revokeMember(id, 'member_you'), isNull);
      },
    );

    test('G-R33: a failed revoke changes nothing', () async {
      await c.groups.loadMembers(id);
      repo.failNextWith(const AppFailure.forbidden(statusCode: 403));
      expect(
        await c.groups.revokeMember(id, 'member_you'),
        isA<ForbiddenFailure>(),
      );
      expect(c.groupsState.members[id], hasLength(1));
    });
  });

  group('owned members load after sync (Q24)', () {
    test('a clean sync loads the members of owned groups only', () async {
      final owned = (await c.groups.createGroup('Mine')).group!;
      final other = (await c.groups.joinGroup('ABCD')).group!;
      await Future<void>.delayed(Duration.zero);
      expect(repo.listMembersCalls, [owned.id]);
      expect(c.groupsState.members.containsKey(owned.id), isTrue);
      expect(c.groupsState.members.containsKey(other.id), isFalse);
    });

    test(
      'a later sync does not re-request owned groups whose members are loaded',
      () async {
        await c.groups.createGroup('Mine');
        await Future<void>.delayed(Duration.zero);
        expect(repo.listMembersCalls, hasLength(1));
        await c.groups.syncAll();
        await c.groups.syncAll();
        await Future<void>.delayed(Duration.zero);
        expect(repo.listMembersCalls, hasLength(1));
      },
    );

    test(
      'a load that answers after the group was left leaves no members entry',
      () async {
        final gate = Completer<Result<List<GroupMember>, AppFailure>>();
        final id = (await c.groups.createGroup('Mine')).group!.id;
        await Future<void>.delayed(Duration.zero);
        repo.onListMembers = (_) => gate.future;
        final load = c.groups.loadMembers(id);
        await c.groups.leaveGroup(id);
        gate.complete(Ok([fxMember('a', role: GroupRole.owner, isMe: true)]));
        expect(await load, isNull);
        expect(c.groupsState.members.containsKey(id), isFalse);
        expect(c.groupsState.groups, isEmpty);
      },
    );

    test(
      'a slow load started before a revoke does not bring the member back',
      () async {
        final demoRepo = ScriptedGroupsRepository(seeded: true);
        final demo = groupsContainer(demoRepo);
        await demo.groups.syncAll();
        await Future<void>.delayed(Duration.zero);
        const id = 'group_family_care';
        expect(demo.groupsState.members[id], hasLength(3));
        final gate = Completer<Result<List<GroupMember>, AppFailure>>();
        demoRepo.onListMembers = (_) => gate.future;
        final slow = demo.groups.loadMembers(id);
        expect(await demo.groups.revokeMember(id, 'member_mom'), isNull);
        gate.complete(
          Ok([
            fxMember('member_you', role: GroupRole.owner, isMe: true),
            fxMember('member_mom'),
            fxMember('member_alex'),
          ]),
        );
        await slow;
        expect(
          demo.groupsState.members[id]!.map((m) => m.id),
          isNot(contains('member_mom')),
        );
      },
    );

    test('of two overlapping loads the newer answer wins', () async {
      final id = (await c.groups.createGroup('Mine')).group!.id;
      await Future<void>.delayed(Duration.zero);
      final first = Completer<Result<List<GroupMember>, AppFailure>>();
      final second = Completer<Result<List<GroupMember>, AppFailure>>();
      final gates = [first, second];
      repo.onListMembers = (_) => gates.removeAt(0).future;
      final a = c.groups.loadMembers(id);
      final b = c.groups.loadMembers(id);
      second.complete(Ok([fxMember('new1'), fxMember('new2')]));
      await b;
      first.complete(Ok([fxMember('old')]));
      await a;
      expect(c.groupsState.members[id]!.map((m) => m.id), ['new1', 'new2']);
    });

    test('a failed sync loads no members', () async {
      await c.groups.createGroup('Mine');
      repo.listMembersCalls.clear();
      repo.onSyncAll = (_) async => const Err(AppFailure.offline());
      await c.groups.syncAll();
      await Future<void>.delayed(Duration.zero);
      expect(repo.listMembersCalls, isEmpty);
    });

    test(
      'a failing member load is ignored and does not fail the sync',
      () async {
        await c.groups.createGroup('Mine');
        repo.onListMembers = (_) async => const Err(AppFailure.offline());
        expect(await c.groups.syncAll(), isNull);
        await Future<void>.delayed(Duration.zero);
        expect(c.groupsState.syncFailure, isNull);
      },
    );
  });

  group('places and events (G-R22)', () {
    late String id;
    setUp(() async {
      id = (await c.groups.createGroup('Fam')).group!.id;
    });

    test('createPlace passes a caller-supplied id through', () async {
      const cid = '11111111-2222-4333-8444-555555555555';
      expect(
        await c.groups.createPlace(id, id: cid, name: 'P', address: 'A'),
        isNull,
      );
      expect(c.groupsState.places[id]!.single.id, cid);
    });

    test('place create, update and delete update the lists', () async {
      expect(await c.groups.createPlace(id, name: 'P', address: 'A'), isNull);
      final placeId = c.groupsState.places[id]!.single.id;
      expect(await c.groups.updatePlace(id, placeId, name: 'P2'), isNull);
      expect(c.groupsState.places[id]!.single.name, 'P2');
      expect(c.groupsState.places[id]!.single.address, 'A');
      expect(await c.groups.deletePlace(id, placeId), isNull);
      expect(c.groupsState.places[id], isEmpty);
    });

    test('event create, update and delete update the lists', () async {
      final s = DateTime.utc(2026, 11, 15, 9);
      expect(
        await c.groups.createEvent(
          id,
          title: 'E',
          address: 'A',
          startsAt: s,
          endsAt: s.add(const Duration(hours: 1)),
        ),
        isNull,
      );
      final eventId = c.groupsState.events[id]!.single.id;
      expect(await c.groups.updateEvent(id, eventId, title: 'E2'), isNull);
      expect(c.groupsState.events[id]!.single.title, 'E2');
      expect(await c.groups.deleteEvent(id, eventId), isNull);
      expect(c.groupsState.events[id], isEmpty);
    });

    test('failures are returned and change nothing', () async {
      repo.failNextWith(const AppFailure.conflict(statusCode: 409));
      expect(
        await c.groups.createPlace(id, name: 'P', address: 'A'),
        isA<ConflictFailure>(),
      );
      expect(c.groupsState.places, isEmpty);
    });

    test('G-R17: eventsFor sorts by start, ties by id', () async {
      final base = DateTime.utc(2026, 11, 15, 9);
      repo.onSyncAll = (_) async => outcome([
        fxPage(
          groups: [fxGroup(id)],
          events: [
            fxEvent('b', id, startsAt: base),
            fxEvent('c', id, startsAt: base.subtract(const Duration(days: 2))),
            fxEvent('a', id, startsAt: base),
          ],
        ),
      ]);
      await c.groups.syncAll();
      expect(c.groups.eventsFor(id).map((e) => e.id), ['c', 'a', 'b']);
      expect(c.groups.eventsFor('unknown'), isEmpty);
    });
  });
}
