// Groups server-backed rules (spec G-R9..G-R14, G-R27, G-R30..G-R34,
// G-R40..G-R54) through GroupsNotifier and the real NmdGroupsRepository over
// a loopback HTTP server. Wire-level details (headers, retries, parsing) are
// pinned in test/data/groups/nmd_groups_repository_test.dart.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/groups/nmd_groups_repository.dart';

import 'support/fake_nmd_server.dart' hide groupJson;
import 'support/groups_test_support.dart';

/// A group row; editor by default so a sync does not also load members (only
/// owners do, Q24).
Map<String, dynamic> groupJson(
  String id, {
  String name = 'Group',
  String role = 'editor',
  int changeSeq = 1,
  String code = 'ABC123',
  int? memberCount,
}) => {
  'id': id,
  'name': name,
  'joinCode': code,
  'role': role,
  'memberCount': ?memberCount,
  'changeSeq': changeSeq,
};

void main() {
  late FakeNmdServer server;
  late FakeSecureStore store;
  late NmdGroupsRepository repo;
  late ProviderContainer c;

  /// Starts a repository and container with [tokens] already in secure storage.
  void start([Map<String, String> tokens = const {}]) {
    store = FakeSecureStore(tokens);
    repo = server.newRepository(store: store);
    c = groupsContainer(repo);
  }

  setUp(() async {
    server = await FakeNmdServer.start();
    start();
  });

  tearDown(() async {
    repo.close();
    await server.close();
  });

  Map<String, dynamic> page({
    String? cursor,
    bool hasMore = false,
    List<Map<String, dynamic>> groups = const [],
    Map<String, dynamic> extra = const {},
  }) => {'cursor': ?cursor, 'hasMore': hasMore, 'groups': groups, ...extra};

  Map<String, dynamic> eventJson(String id, String groupId, String start) => {
    'id': id,
    'groupId': groupId,
    'title': 'E $id',
    'address': 'A',
    'startsAt': start,
    'endsAt': '2026-11-15T23:00:00Z',
  };

  group('create / join', () {
    test('G-R9: create sends the name and the device name, stores the token and adds the group', () async {
      server.handler = (r, i) => i == 0
          ? FakeResponse(200, {
              'group': groupJson('g1', name: 'Fam'),
              'token': 'tok1',
            })
          : FakeResponse(
              200,
              page(
                cursor: 'c',
                groups: [groupJson('g1', name: 'Fam')],
              ),
            );
      final result = await c.groups.createGroup('Fam');
      expect(result.failure, isNull);
      expect(result.group!.id, 'g1');
      expect(server.requests.first.body, {
        'name': 'Fam',
        'deviceName': isNotEmpty,
      });
      expect(store.values['nmd.token.g1'], 'tok1');
      expect(c.groupsState.groups.single.name, 'Fam');
    });

    test(
      'G-R9: a failed create stores nothing and returns the failure',
      () async {
        server.handler = (r, i) =>
            const FakeResponse(500, {'error': 'boom', 'code': 'server'});
        final result = await c.groups.createGroup('Fam');
        expect(result.group, isNull);
        expect(result.failure, isA<ServerFailure>());
        expect(c.groupsState.groups, isEmpty);
        expect(
          store.values.keys.where((k) => k.startsWith('nmd.token.')),
          isEmpty,
        );
      },
    );

    test('G-R11: join sends {code, asViewer, deviceName}', () async {
      server.handler = (r, i) => i == 0
          ? FakeResponse(200, {
              'group': groupJson('g2', role: 'viewer'),
              'token': 'tok2',
            })
          : FakeResponse(200, page(cursor: 'c'));
      final result = await c.groups.joinGroup('ABCD', asViewer: true);
      expect(server.requests.first.path, '/groups/join');
      expect(server.requests.first.body, {
        'code': 'ABCD',
        'asViewer': true,
        'deviceName': isNotEmpty,
      });
      expect(result.group!.role, GroupRole.viewer);
    });

    test(
      'G-R12: a join of a known group id replaces the group and its token',
      () async {
        start({'nmd.token.g1': 'tokA'});
        server.handler = (r, i) => FakeResponse(
          200,
          page(
            cursor: 'c0',
            groups: [groupJson('g1', name: 'Old')],
          ),
        );
        await c.groups.syncAll();
        server.handler = (r, i) => switch (r.path) {
          '/groups/join' => FakeResponse(200, {
            'group': groupJson('g1', name: 'New', role: 'editor'),
            'token': 'tokB',
          }),
          _ => FakeResponse(
            200,
            page(
              cursor: 'c',
              groups: [groupJson('g1', name: 'New', role: 'editor')],
            ),
          ),
        };
        await c.groups.joinGroup('ABCD');
        expect(c.groupsState.groups.map((g) => g.name), ['New']);
        expect(store.values['nmd.token.g1'], 'tokB');
      },
    );

    test(
      'G-R13: create and join leave the member list empty until loadMembers',
      () async {
        server.handler = (r, i) => i == 0
            ? FakeResponse(200, {'group': groupJson('g1'), 'token': 't'})
            : FakeResponse(200, page(cursor: 'c', groups: [groupJson('g1')]));
        await c.groups.createGroup('x');
        expect(c.groupsState.members, isEmpty);
        expect(c.groups.memberCount(c.groupsState.groups.single), isNull);
      },
    );

    test('G-R14: a create answer without a token is an invalidResponse failure and nothing is stored', () async {
      server.handler = (r, i) => FakeResponse(200, {'group': groupJson('g1')});
      final result = await c.groups.createGroup('x');
      expect(result.failure, isA<InvalidResponseFailure>());
      expect(c.groupsState.groups, isEmpty);
      expect(
        store.values.keys.where((k) => k.startsWith('nmd.token.')),
        isEmpty,
      );
    });
  });

  group('group actions', () {
    setUp(() async {
      start({'nmd.token.g1': 'tok1'});
      server.handler = (r, i) => FakeResponse(
        200,
        page(cursor: 'c0', groups: [groupJson('g1', memberCount: 3)]),
      );
      await c.groups.syncAll();
      server.requests.clear();
    });

    test(
      'G-R30: rotateCode sends PATCH {rotateCode:true} with the bearer token',
      () async {
        server.handler = (r, i) => FakeResponse(200, {
          'group': groupJson('g1', code: 'NEWCODE', changeSeq: 2),
        });
        expect(await c.groups.rotateCode('g1'), isNull);
        final r = server.requests.single;
        expect(r.method, 'PATCH');
        expect(r.path, '/groups/g1');
        expect(r.body, {'rotateCode': true});
        expect(r.header('Authorization'), 'Bearer tok1');
        expect(c.groupsState.groups.single.joinCode, 'NEWCODE');
      },
    );

    test(
      'G-R32: loadMembers replaces the local list from GET /members',
      () async {
        server.handler = (r, i) => FakeResponse(200, {
          'members': [
            {'id': 'm1', 'displayName': 'Zed', 'role': 'editor', 'isMe': false},
          ],
        });
        expect(await c.groups.loadMembers('g1'), isNull);
        expect(server.requests.single.method, 'GET');
        expect(server.requests.single.path, '/groups/g1/members');
        expect(c.groupsState.members['g1']!.single.displayName, 'Zed');
        expect(c.groups.memberCount(c.groupsState.groups.single), 1);
      },
    );

    test(
      'G-R32: a failed loadMembers is returned and the list stays unchanged',
      () async {
        server.handler = (r, i) => const FakeResponse(500, {'error': 'x'});
        expect(await c.groups.loadMembers('g1'), isA<ServerFailure>());
        expect(c.groupsState.members, isEmpty);
      },
    );

    test('G-R33: revokeMember sends DELETE and lowers memberCount', () async {
      server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 3});
      expect(await c.groups.revokeMember('g1', 'm9'), isNull);
      expect(server.requests.single.method, 'DELETE');
      expect(server.requests.single.path, '/groups/g1/members/m9');
      expect(c.groupsState.groups.single.memberCount, 2);
    });

    test('G-R34: deleteGroup removes the group and its token', () async {
      server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 4});
      expect(await c.groups.deleteGroup('g1'), isNull);
      expect(server.requests.single.method, 'DELETE');
      expect(server.requests.single.path, '/groups/g1');
      expect(c.groupsState.groups, isEmpty);
      expect(store.values.containsKey('nmd.token.g1'), isFalse);
    });

    test(
      'G-R34: leaveGroup sends DELETE /members/me and removes the group',
      () async {
        server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 4});
        expect(await c.groups.leaveGroup('g1'), isNull);
        expect(server.requests.single.path, '/groups/g1/members/me');
        expect(c.groupsState.groups, isEmpty);
      },
    );

    test('G-R34: a failed delete keeps the group and its token', () async {
      server.handler = (r, i) => const FakeResponse(403, {'error': 'no'});
      expect(await c.groups.deleteGroup('g1'), isA<ForbiddenFailure>());
      expect(c.groupsState.groups, hasLength(1));
      expect(store.values['nmd.token.g1'], 'tok1');
    });

    test('G-R38: a failed mutation returns a failure and the notifier is not left busy', () async {
      server.handler = (r, i) =>
          const FakeResponse(409, {'error': 'dup', 'code': 'conflict'});
      expect(await c.groups.rotateCode('g1'), isA<ConflictFailure>());
      expect(c.groupsState.isSyncing, isFalse);
    });

    test('G-R40: server statuses reach the caller as typed failures', () async {
      final expected = <int, Type>{
        400: BadRequestFailure,
        403: ForbiddenFailure,
        404: NotFoundFailure,
        409: ConflictFailure,
        500: ServerFailure,
      };
      for (final entry in expected.entries) {
        server.handler = (r, i) => FakeResponse(entry.key);
        final failure = await c.groups.rotateCode('g1');
        expect(failure.runtimeType, entry.value, reason: '${entry.key}');
      }
    });
  });

  group('sync without tokens', () {
    test(
      'G-R41: sync with no stored token makes no request and is not a failure',
      () async {
        server.handler = (r, i) => FakeResponse(200, page(cursor: 'c'));
        expect(await c.groups.syncAll(), isNull);
        expect(server.requests, isEmpty);
        expect(c.groupsState.hasSyncedOnce, isTrue);
      },
    );
  });

  group('sync', () {
    setUp(() => start({'nmd.token.g1': 't1'}));

    test('G-R42: pages with the cursor (omitted when null) and every token while hasMore', () async {
      start({'nmd.token.a': 'ta', 'nmd.token.b': 'tb'});
      server.handler = (r, i) => switch (i) {
        0 => FakeResponse(200, page(cursor: 'c1', hasMore: true)),
        1 => FakeResponse(200, page(cursor: 'c2', hasMore: true)),
        _ => FakeResponse(200, page(cursor: 'c3')),
      };
      await c.groups.syncAll();
      expect(server.requests, hasLength(3));
      expect(server.requests[0].body!.containsKey('cursor'), isFalse);
      expect(server.requests[0].body!['tokens'], {'a': 'ta', 'b': 'tb'});
      expect(server.requests[1].body!['cursor'], 'c1');
      expect(server.requests[2].body!['cursor'], 'c2');
      expect(c.groupsState.cursor, 'c3');
    });

    test('G-R43: a server that always says hasMore stops with a failure and keeps the groups it sent', () async {
      server.handler = (r, i) => FakeResponse(
        200,
        page(
          cursor: 'c$i',
          hasMore: true,
          groups: i == 0 ? [groupJson('g1')] : [],
        ),
      );
      final failure = await c.groups.syncAll();
      expect(failure, isA<ServerFailure>());
      expect(c.groupsState.groups.map((g) => g.id), ['g1']);
      expect(c.groupsState.syncFailure, isA<ServerFailure>());
    });

    test(
      'G-R44: 410 resets the cursor and the sync continues; data is replaced',
      () async {
        server.handler = (r, i) => FakeResponse(
          200,
          page(
            cursor: 'old',
            groups: [
              groupJson('g1', name: 'One'),
              groupJson('g2', name: 'Two'),
            ],
          ),
        );
        await c.groups.syncAll();
        server.requests.clear();
        server.handler = (r, i) => switch (i) {
          0 => const FakeResponse(410, {
            'error': 'cursor expired',
            'code': 'gone',
          }),
          _ => FakeResponse(
            200,
            page(
              cursor: 'fresh',
              groups: [groupJson('g1', name: 'One')],
            ),
          ),
        };
        expect(await c.groups.syncAll(), isNull);
        expect(server.requests[0].body!['cursor'], 'old');
        expect(server.requests[1].body!.containsKey('cursor'), isFalse);
        expect(c.groupsState.cursor, 'fresh');
        expect(c.groupsState.groups.map((g) => g.id), ['g1']);
        expect(c.groupsState.removedGroupNotices.values, ['Two']);
      },
    );

    test('G-R44: a second 410 in one sync ends with a gone failure and a null cursor', () async {
      server.handler = (r, i) => FakeResponse(200, page(cursor: 'old'));
      await c.groups.syncAll();
      server.handler = (r, i) =>
          const FakeResponse(410, {'error': 'cursor expired', 'code': 'gone'});
      expect(await c.groups.syncAll(), isA<GoneFailure>());
      expect(c.groupsState.cursor, isNull);
    });

    test('G-R45: a 401 restores tokens once, upserts the restored groups and retries', () async {
      start({'nmd.token.g1': 'stale'});
      server.handler = (r, i) => switch (i) {
        0 => const FakeResponse(401, {
          'error': 'bad token',
          'code': 'unauthorized',
        }),
        1 => FakeResponse(200, [
          {'group': groupJson('g1', name: 'Restored'), 'token': 'fresh1'},
          {'group': groupJson('g2', name: 'New'), 'token': 'fresh2'},
        ]),
        _ => FakeResponse(200, page(cursor: 'after')),
      };
      expect(await c.groups.syncAll(), isNull);
      expect(server.requests.map((r) => r.path), [
        '/sync',
        '/groups/restore',
        '/sync',
      ]);
      expect(server.requests[2].body!['tokens'], {
        'g1': 'fresh1',
        'g2': 'fresh2',
      });
      expect(c.groupsState.groups.map((g) => g.name), ['Restored', 'New']);
      expect(c.groupsState.cursor, 'after');
    });

    test('G-R45: a second 401 is not retried again and is reported', () async {
      server.handler = (r, i) => switch (i) {
        1 => const FakeResponse(200, <dynamic>[]),
        _ => const FakeResponse(401, {'code': 'unauthorized', 'error': 'nope'}),
      };
      expect(await c.groups.syncAll(), isA<UnauthorizedFailure>());
      expect(server.requests.map((r) => r.path), [
        '/sync',
        '/groups/restore',
        '/sync',
      ]);
      expect(c.groupsState.syncFailure, isA<UnauthorizedFailure>());
    });

    test('G-R46: a non-restorable sync error is returned, kept in the state and the data stays', () async {
      server.handler = (r, i) =>
          FakeResponse(200, page(cursor: 'c', groups: [groupJson('g1')]));
      await c.groups.syncAll();
      server.handler = (r, i) => const FakeResponse(500, {'error': 'down'});
      final failure = await c.groups.syncAll();
      expect(failure, isA<ServerFailure>());
      expect(c.groupsState.isSyncing, isFalse);
      expect(c.groupsState.groups, hasLength(1));
    });

    test('G-R47: JSON pages upsert groups, places and events, then apply tombstones', () async {
      server.handler = (r, i) => FakeResponse(
        200,
        page(
          cursor: 'c',
          groups: [
            groupJson('g1'),
            groupJson('g2', name: 'Two'),
          ],
          extra: {
            'places': [
              {'id': 'p1', 'groupId': 'g1', 'name': 'P1', 'address': 'A'},
              {'id': 'p2', 'groupId': 'g1', 'name': 'P2', 'address': 'A'},
            ],
            'events': [
              eventJson('e1', 'g1', '2026-11-15T10:00:00Z'),
              eventJson('e2', 'g1', '2026-11-15T12:00:00Z'),
            ],
          },
        ),
      );
      await c.groups.syncAll();
      var s = c.groupsState;
      expect(s.groups.map((g) => g.id), ['g1', 'g2']);
      expect(s.places['g1']!.map((p) => p.id), ['p1', 'p2']);
      expect(s.events['g1']!.map((e) => e.id), ['e1', 'e2']);

      server.handler = (r, i) => FakeResponse(
        200,
        page(
          cursor: 'c2',
          groups: [groupJson('g1', name: 'Renamed')],
          extra: {
            'deletedPlaceIds': ['p1'],
            'deletedEventIds': ['e1'],
            'revokedGroupIds': ['g2'],
            'places': [
              {'id': 'p2', 'groupId': 'g1', 'name': 'P2b', 'address': 'A'},
            ],
          },
        ),
      );
      await c.groups.syncAll();
      s = c.groupsState;
      expect(s.groups.map((g) => g.name), ['Renamed']);
      expect(s.places['g1']!.map((p) => p.name), ['P2b']);
      expect(s.events['g1']!.map((e) => e.id), ['e2']);
      expect(s.removedGroupNotices.values, ['Two']);
    });

    test('G-R48: a page without a cursor keeps the previous one', () async {
      server.handler = (r, i) =>
          FakeResponse(200, page(cursor: i == 0 ? 'keep' : null));
      await c.groups.syncAll();
      await c.groups.syncAll();
      expect(server.requests[1].body!['cursor'], 'keep');
      expect(c.groupsState.cursor, 'keep');
    });

    test('G-R50: a group removed by sync leaves a one-time notice', () async {
      server.handler = (r, i) => i == 0
          ? FakeResponse(
              200,
              page(
                cursor: 'c',
                groups: [groupJson('g1', name: 'Fam')],
              ),
            )
          : FakeResponse(
              200,
              page(
                cursor: 'c2',
                extra: {
                  'revokedGroupIds': ['g1'],
                },
              ),
            );
      await c.groups.syncAll();
      await c.groups.syncAll();
      expect(c.groupsState.groups, isEmpty);
      expect(c.groups.consumeRemovedNotice('g1'), 'Fam');
      expect(c.groups.consumeRemovedNotice('g1'), isNull);
    });

    test('Q24: after a clean sync the members of owned groups are loaded and give the count', () async {
      start({'nmd.token.own': 't1', 'nmd.token.other': 't2'});
      server.handler = (r, i) => switch (r.path) {
        '/sync' => FakeResponse(
          200,
          page(
            cursor: 'c',
            groups: [
              groupJson('own', role: 'owner'),
              groupJson('other', role: 'viewer'),
            ],
          ),
        ),
        '/groups/own/members' => FakeResponse(200, {
          'members': [
            {'memberId': 'm1', 'name': 'Me', 'role': 'owner', 'isYou': true},
            {'memberId': 'm2', 'name': 'Zed', 'role': 'editor'},
          ],
        }),
        _ => const FakeResponse(500),
      };
      await c.groups.syncAll();
      for (var i = 0; i < 50 && c.groupsState.members.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      final own = c.groupsState.groups.firstWhere((g) => g.id == 'own');
      expect(c.groups.memberCount(own), 2);
      expect(c.groupsState.members.keys, ['own']);
      expect(
        server.requests.map((r) => r.path),
        isNot(contains('/groups/other/members')),
      );
    });

    test('G-R51: concurrent syncAll calls send one request', () async {
      server.handler = (r, i) => FakeResponse(200, page(cursor: 'c'));
      await Future.wait([c.groups.syncAll(), c.groups.syncAll()]);
      expect(server.requests, hasLength(1));
    });
  });

  group('persistence', () {
    test(
      'G-R53: tokens survive a new container on the same secure store',
      () async {
        server.handler = (r, i) => i == 0
            ? FakeResponse(200, {'group': groupJson('g1'), 'token': 'tok'})
            : FakeResponse(200, page(cursor: 'c'));
        await c.groups.createGroup('x');
        server.requests.clear();

        final repo2 = server.newRepository(store: store);
        addTearDown(repo2.close);
        final c2 = groupsContainer(repo2);
        server.handler = (r, i) => FakeResponse(200, page(cursor: 'c'));
        await c2.groups.syncAll();
        expect(server.requests.single.body!['tokens'], {'g1': 'tok'});
        expect(
          c2.groupsState.groups,
          isEmpty,
          reason: 'group data is memory only',
        );
      },
    );

    test('G-R54: a cold start with no stored token restores, then syncs from a null cursor', () async {
      server.handler = (r, i) => switch (r.path) {
        '/groups/restore' => FakeResponse(200, [
          {'group': groupJson('g1', name: 'Back'), 'token': 'tk'},
        ]),
        _ => FakeResponse(
          200,
          page(
            cursor: 'c',
            groups: [groupJson('g1', name: 'Back')],
          ),
        ),
      };
      expect(await c.groups.restoreIfEmptyThenSync(), isNull);
      expect(server.requests.map((r) => r.path), ['/groups/restore', '/sync']);
      expect(server.requests[1].body!.containsKey('cursor'), isFalse);
      expect(server.requests[1].body!['tokens'], {'g1': 'tk'});
      expect(c.groupsState.groups.single.name, 'Back');
    });

    test('B6-T1: restoreIfEmptyThenSync with an empty restore on a cold start reports no failure and does not sync', () async {
      server.handler = (r, i) => switch (r.path) {
        '/groups/restore' => const FakeResponse(200, {'memberships': []}),
        _ => const FakeResponse(500),
      };
      expect(await c.groups.restoreIfEmptyThenSync(), isNull);
      expect(c.groupsState.syncFailure, isNull);
      expect(c.groupsState.groups, isEmpty);
      expect(c.groupsState.hasSyncedOnce, isTrue);
      expect(server.requests.map((r) => r.path), ['/groups/restore']);
    });

    test('G-R54: a cold start with a stored token does not restore', () async {
      start({'nmd.token.g1': 'tk'});
      server.handler = (r, i) => FakeResponse(200, page(cursor: 'c'));
      await c.groups.restoreIfEmptyThenSync();
      expect(server.requests.map((r) => r.path), ['/sync']);
    });
  });
}
