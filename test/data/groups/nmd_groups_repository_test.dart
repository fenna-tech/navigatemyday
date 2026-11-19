// Repository tests for NmdGroupsRepository against the loopback FakeNmdServer
// (no real network): success, empty, auth failure, throttling and malformed
// answers for every endpoint, plus the cross-cutting rules (G-R13, G-R14,
// G-R19, G-R20, G-R40, G-R45, G-R52, G-R53, G-R54, G-R55).
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/groups/nmd_groups_repository.dart';
import 'package:navigatemyday/data/result.dart';

import '../../features/groups/support/fake_nmd_server.dart';

typedef Call = Future<Result<dynamic, AppFailure>> Function(
  NmdGroupsRepository repo,
);

/// One endpoint of the contract, for the table-driven scenarios.
class Endpoint {
  const Endpoint(
    this.name,
    this.method,
    this.path,
    this.call,
    this.successBody, {
    this.group = true,
    this.emptyBodyIsOk = false,
    this.ignoresBody = false,
    this.restoresOn401 = true,
  });

  final String name;
  final String method;
  final String path;
  final Call call;
  final Object? successBody;

  /// Needs a stored group token.
  final bool group;

  /// A 200 with no body is a success (void calls, lists).
  final bool emptyBodyIsOk;

  /// Only the status matters, so an unparsable body is fine.
  final bool ignoresBody;

  /// A 401 triggers restore-and-retry (group calls only).
  final bool restoresOn401;

  bool get idempotent => const {'GET', 'PUT', 'DELETE'}.contains(method);
}

final _event = {
  'id': 'e1',
  'groupId': 'g1',
  'title': 'T',
  'address': 'A',
  'startsAt': '2026-11-15T10:00:00Z',
  'endsAt': '2026-11-15T11:00:00Z',
};

const _cid = '11111111-2222-4333-8444-555555555555';

final _place = {'id': 'p1', 'groupId': 'g1', 'name': 'P', 'address': 'A'};

final endpoints = <Endpoint>[
  Endpoint(
    'createGroup',
    'POST',
    '/groups',
    (r) => r.createGroup(name: 'Fam'),
    {'group': groupJson('g1'), 'token': 'tok-new'},
    group: false,
    restoresOn401: false,
  ),
  Endpoint(
    'joinGroup',
    'POST',
    '/groups/join',
    (r) => r.joinGroup(code: 'ABCD'),
    {'group': groupJson('g1'), 'token': 'tok-new'},
    group: false,
    restoresOn401: false,
  ),
  Endpoint(
    'restore',
    'POST',
    '/groups/restore',
    (r) => r.restore(),
    [
      {'group': groupJson('g1'), 'token': 'tok-new'},
    ],
    group: false,
    emptyBodyIsOk: true,
    restoresOn401: false,
  ),
  Endpoint('sync', 'POST', '/sync', (r) => r.sync(), {
    'cursor': 'c',
  }, group: false),
  Endpoint(
    'updateGroup',
    'PATCH',
    '/groups/g1',
    (r) => r.updateGroup('g1', name: 'New'),
    {'group': groupJson('g1', name: 'New')},
  ),
  Endpoint(
    'deleteGroup',
    'DELETE',
    '/groups/g1',
    (r) => r.deleteGroup('g1'),
    {'changeSeq': 2},
    emptyBodyIsOk: true,
    ignoresBody: true,
  ),
  Endpoint(
    'leaveGroup',
    'DELETE',
    '/groups/g1/members/me',
    (r) => r.leaveGroup('g1'),
    {'changeSeq': 2},
    emptyBodyIsOk: true,
    ignoresBody: true,
  ),
  Endpoint(
    'listMembers',
    'GET',
    '/groups/g1/members',
    (r) => r.listMembers('g1'),
    {
      'members': [
        {'id': 'm1', 'displayName': 'Zed', 'role': 'editor', 'isMe': false},
      ],
    },
    emptyBodyIsOk: true,
  ),
  Endpoint(
    'updateMyMember',
    'PATCH',
    '/groups/g1/members/me',
    (r) => r.updateMyMember('g1', deviceName: 'Phone'),
    {
      'member': {'id': 'm1', 'displayName': 'Me', 'role': 'owner'},
    },
  ),
  Endpoint(
    'revokeMember',
    'DELETE',
    '/groups/g1/members/m1',
    (r) => r.revokeMember('g1', 'm1'),
    {'changeSeq': 2},
    emptyBodyIsOk: true,
    ignoresBody: true,
  ),
  Endpoint(
    'createPlace',
    'POST',
    '/groups/g1/places',
    (r) => r.createPlace('g1', name: 'P', address: 'A'),
    {'place': _place},
  ),
  Endpoint(
    'updatePlace',
    'PATCH',
    '/groups/g1/places/p1',
    (r) => r.updatePlace('g1', 'p1', name: 'P2'),
    {'place': _place},
  ),
  Endpoint(
    'deletePlace',
    'DELETE',
    '/groups/g1/places/p1',
    (r) => r.deletePlace('g1', 'p1'),
    {'changeSeq': 2},
    emptyBodyIsOk: true,
    ignoresBody: true,
  ),
  Endpoint(
    'createEvent',
    'POST',
    '/groups/g1/events',
    (r) => r.createEvent(
      'g1',
      title: 'T',
      address: 'A',
      startsAt: DateTime.utc(2026, 11, 15, 10),
      endsAt: DateTime.utc(2026, 11, 15, 11),
    ),
    {'event': _event},
  ),
  Endpoint(
    'updateEvent',
    'PATCH',
    '/groups/g1/events/e1',
    (r) => r.updateEvent('g1', 'e1', title: 'T2'),
    {'event': _event},
  ),
  Endpoint(
    'deleteEvent',
    'DELETE',
    '/groups/g1/events/e1',
    (r) => r.deleteEvent('g1', 'e1'),
    {'changeSeq': 2},
    emptyBodyIsOk: true,
    ignoresBody: true,
  ),
  Endpoint(
    'putDaySheet',
    'PUT',
    '/groups/g1/daysheet/2026-11-15',
    (r) => r.putDaySheet('g1', '2026-11-15', ['e1']),
    {
      'daySheet': {
        'groupId': 'g1',
        'date': '2026-11-15',
        'eventIds': ['e1'],
      },
    },
  ),
];

void main() {
  late FakeNmdServer server;
  late FakeSecureStore store;
  late List<Duration> sleeps;
  late NmdGroupsRepository repo;

  setUp(() async {
    server = await FakeNmdServer.start();
    store = FakeSecureStore({'nmd.token.g1': 'tok1'});
    sleeps = [];
    repo = server.newRepository(store: store, sleeps: sleeps);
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

  AppFailure failureOf(Result<dynamic, AppFailure> r) {
    expect(r, isA<Err<dynamic, AppFailure>>(), reason: '$r');
    return (r as Err<dynamic, AppFailure>).error;
  }

  group('every endpoint', () {
    for (final e in endpoints) {
      group(e.name, () {
        test('success: ${e.method} ${e.path}, auth, device id', () async {
          server.handler = (r, i) => FakeResponse(200, e.successBody);
          final result = await e.call(repo);
          expect(result.isOk, isTrue, reason: '$result');
          final req = server.requests.first;
          expect(req.method, e.method);
          expect(req.path, e.path);
          expect(req.header('X-Device-Id'), isNotEmpty);
          expect(req.header('Authorization'), e.group ? 'Bearer tok1' : isNull);
          // Mutating calls carry an Idempotency-Key; /sync and restore do not.
          final keyed =
              e.method != 'GET' && e.name != 'sync' && e.name != 'restore';
          expect(req.header('Idempotency-Key'), keyed ? isNotEmpty : isNull);
        });

        test('empty body', () async {
          server.handler = (r, i) => const FakeResponse(200);
          final result = await e.call(repo);
          if (e.emptyBodyIsOk) {
            expect(result.isOk, isTrue, reason: '$result');
          } else {
            expect(failureOf(result), isA<InvalidResponseFailure>());
          }
        });

        test(
          '401 is Unauthorized (restore tried once for group calls)',
          () async {
            server.handler = (r, i) => const FakeResponse(401, {
              'error': 'no',
              'code': 'unauthorized',
            });
            final failure = failureOf(await e.call(repo));
            expect(failure, isA<UnauthorizedFailure>());
            expect(failure.statusCode, 401);
            expect(
              server.requests.map((r) => r.path),
              e.restoresOn401 ? [e.path, '/groups/restore'] : [e.path],
            );
          },
        );

        test('429 with Retry-After is a server failure; only idempotent calls retry', () async {
          server.handler = (r, i) =>
              const FakeResponse(429, {'error': 'slow'}, {'retry-after': '2'});
          final failure = failureOf(await e.call(repo));
          expect(failure, isA<ServerFailure>());
          expect(failure.statusCode, 429);
          if (e.idempotent) {
            expect(server.requests, hasLength(3));
            expect(sleeps, [
              const Duration(seconds: 2),
              const Duration(seconds: 2),
            ]);
          } else {
            expect(server.requests, hasLength(1));
            expect(sleeps, isEmpty);
          }
        });

        test('malformed body', () async {
          server.handler = (r, i) => const FakeResponse(200, 'not json');
          final result = await e.call(repo);
          if (e.ignoresBody) {
            expect(result.isOk, isTrue, reason: '$result');
          } else {
            expect(failureOf(result), isA<InvalidResponseFailure>());
          }
        });

        if (!e.emptyBodyIsOk || e.name == 'restore') {
          test('wrong JSON shape', () async {
            server.handler = (r, i) =>
                FakeResponse(200, e.name == 'restore' ? 'text' : <dynamic>[]);
            expect(
              failureOf(await e.call(repo)),
              isA<InvalidResponseFailure>(),
            );
          });
        }

        if (e.group) {
          test(
            'no stored token fails with Unauthorized and sends nothing',
            () async {
              await store.delete('nmd.token.g1');
              server.handler = (r, i) => FakeResponse(200, e.successBody);
              expect(failureOf(await e.call(repo)), isA<UnauthorizedFailure>());
              expect(server.requests, isEmpty);
            },
          );
        }
      });
    }
  });

  group('error mapping to AppFailure (G-R40)', () {
    final cases = <int, Type>{
      400: BadRequestFailure,
      401: UnauthorizedFailure,
      403: ForbiddenFailure,
      404: NotFoundFailure,
      409: ConflictFailure,
      410: GoneFailure,
      500: ServerFailure,
      502: ServerFailure,
      422: ServerFailure,
    };
    for (final entry in cases.entries) {
      test('${entry.key} -> ${entry.value}', () async {
        server.handler = (r, i) =>
            FakeResponse(entry.key, {'error': 'secret name'});
        final failure = failureOf(await repo.createGroup(name: 'x'));
        expect(failure.runtimeType, entry.value);
        expect(failure.statusCode, entry.key);
        // The raw server text stays out of toString (UI and logs).
        expect(failure.toString(), isNot(contains('secret')));
      });
    }

    test('server code "gone" or "unauthorized" wins over the status', () async {
      server.handler = (r, i) =>
          const FakeResponse(400, {'error': 'x', 'code': 'gone'});
      expect(failureOf(await repo.createGroup(name: 'x')), isA<GoneFailure>());
      server.handler = (r, i) =>
          const FakeResponse(400, {'error': 'x', 'code': 'unauthorized'});
      expect(
        failureOf(await repo.createGroup(name: 'x')),
        isA<UnauthorizedFailure>(),
      );
    });

    test('a non-JSON error body is still classified by status', () async {
      server.handler = (r, i) => const FakeResponse(404, 'nope');
      expect(failureOf(await repo.deleteGroup('g1')), isA<NotFoundFailure>());
    });

    test(
      'a refused connection is Offline (and idempotent calls retried)',
      () async {
        await server.close();
        final failure = failureOf(await repo.listMembers('g1'));
        expect(failure, isA<OfflineFailure>());
        expect(sleeps, hasLength(2));
      },
    );

    test('an unreadable keychain is a Storage failure', () async {
      store.failAll = true;
      expect(
        failureOf(await repo.createGroup(name: 'x')),
        isA<StorageFailure>(),
      );
      expect(failureOf(await repo.syncAll()), isA<StorageFailure>());
      expect(failureOf(await repo.restoreIfEmpty()), isA<StorageFailure>());
    });
  });

  group('retry policy and idempotency key', () {
    test('DELETE retries 503 twice then succeeds, key reused', () async {
      server.handler = (r, i) =>
          i < 2 ? const FakeResponse(503) : const FakeResponse(200, {});
      expect((await repo.deleteGroup('g1')).isOk, isTrue);
      expect(server.requests, hasLength(3));
      final keys = server.requests.map((r) => r.header('Idempotency-Key'));
      expect(keys.toSet(), hasLength(1));
      expect(keys.first, isNotEmpty);
      expect(sleeps, hasLength(2));
      expect(sleeps[1], greaterThan(sleeps[0] * 0.9));
    });

    test('503 three times gives up after 2 retries', () async {
      server.handler = (r, i) => const FakeResponse(503);
      expect(
        failureOf(await repo.putDaySheet('g1', '2026-11-15', [])),
        isA<ServerFailure>(),
      );
      expect(server.requests, hasLength(3));
    });

    test('POST and PATCH are not retried on 503', () async {
      server.handler = (r, i) => const FakeResponse(503);
      await repo.createPlace('g1', name: 'P', address: 'A');
      await repo.updateGroup('g1', name: 'N');
      expect(server.requests, hasLength(2));
    });

    test('4xx other than 401 and 429 are not retried', () async {
      for (final status in [400, 403, 404, 409]) {
        server.requests.clear();
        server.handler = (r, i) => FakeResponse(status);
        await repo.deleteGroup('g1');
        expect(server.requests, hasLength(1), reason: '$status');
      }
    });

    test('a 401 retry after restore uses a fresh Idempotency-Key', () async {
      server.handler = (r, i) {
        if (r.path == '/groups/restore') {
          return FakeResponse(200, [
            {'group': groupJson('g1'), 'token': 'fresh'},
          ]);
        }
        return r.header('Authorization') == 'Bearer fresh'
            ? FakeResponse(200, {'place': _place})
            : const FakeResponse(401);
      };
      final result = await repo.createPlace('g1', name: 'P', address: 'A');
      expect(result.isOk, isTrue);
      final posts = server.requests.where((r) => r.path.endsWith('/places'));
      expect(posts, hasLength(2));
      expect(posts.last.header('Authorization'), 'Bearer fresh');
      expect(
        posts.last.header('Idempotency-Key'),
        isNot(posts.first.header('Idempotency-Key')),
      );
    });
  });

  group('401 restore (G-R45)', () {
    test(
      'restore once, overwrite the token, retry with the new header',
      () async {
        server.handler = (r, i) {
          if (r.path == '/groups/restore') {
            expect(r.body, <String, dynamic>{});
            expect(r.header('Authorization'), isNull);
            return FakeResponse(200, [
              {'group': groupJson('g1'), 'token': 'fresh'},
            ]);
          }
          return r.header('Authorization') == 'Bearer fresh'
              ? FakeResponse(200, {
                  'members': [
                    {'id': 'm1', 'displayName': 'Z', 'role': 'viewer'},
                  ],
                })
              : const FakeResponse(401);
        };
        final result = await repo.listMembers('g1');
        expect(result.valueOrNull!.single.id, 'm1');
        expect(server.requests.map((r) => r.path), [
          '/groups/g1/members',
          '/groups/restore',
          '/groups/g1/members',
        ]);
        expect(store.values['nmd.token.g1'], 'fresh');
      },
    );

    test('concurrent 401s share one restore', () async {
      store = FakeSecureStore({
        'nmd.token.g1': 'old1',
        'nmd.token.g2': 'old2',
        'nmd.token.g3': 'old3',
      });
      repo = server.newRepository(store: store, sleeps: sleeps);
      server.handler = (r, i) {
        if (r.path == '/groups/restore') {
          return FakeResponse(200, [
            for (final id in ['g1', 'g2', 'g3'])
              {'group': groupJson(id), 'token': 'fresh-$id'},
          ]);
        }
        return r.header('Authorization')!.contains('fresh')
            ? const FakeResponse(200, {'members': <dynamic>[]})
            : const FakeResponse(401);
      };
      final results = await Future.wait([
        repo.listMembers('g1'),
        repo.listMembers('g2'),
        repo.listMembers('g3'),
        repo.listMembers('g1'),
      ]);
      expect(results.every((r) => r.isOk), isTrue);
      expect(
        server.requests.where((r) => r.path == '/groups/restore'),
        hasLength(1),
      );
      expect(store.values['nmd.token.g2'], 'fresh-g2');
    });

    test('a group missing from the restore answer fails Unauthorized and keeps its token', () async {
      server.handler = (r, i) => r.path == '/groups/restore'
          ? const FakeResponse(200, <dynamic>[])
          : const FakeResponse(401);
      expect(
        failureOf(await repo.listMembers('g1')),
        isA<UnauthorizedFailure>(),
      );
      expect(store.values['nmd.token.g1'], 'tok1');
      expect(server.requests, hasLength(2));
    });

    test('a second 401 after the restore is not retried again', () async {
      server.handler = (r, i) => r.path == '/groups/restore'
          ? FakeResponse(200, [
              {'group': groupJson('g1'), 'token': 'fresh'},
            ])
          : const FakeResponse(401);
      expect(
        failureOf(await repo.listMembers('g1')),
        isA<UnauthorizedFailure>(),
      );
      expect(server.requests.map((r) => r.path), [
        '/groups/g1/members',
        '/groups/restore',
        '/groups/g1/members',
      ]);
    });

    test('restore never triggers a restore itself', () async {
      server.handler = (r, i) => const FakeResponse(401);
      expect(failureOf(await repo.restore()), isA<UnauthorizedFailure>());
      expect(server.requests, hasLength(1));
    });
  });

  group('create / join / tokens (G-R13, G-R14, G-R53)', () {
    test('createGroup sends only name and stores the token', () async {
      store = FakeSecureStore();
      repo = server.newRepository(store: store);
      server.handler = (r, i) => FakeResponse(200, {
        'group': groupJson('g9', name: 'Fam'),
        'token': 'tok9',
      });
      final result = await repo.createGroup(name: 'Fam');
      expect(server.requests.single.body!['name'], 'Fam');
      expect(server.requests.single.body!.keys, ['name', 'deviceName']);
      expect(result.valueOrNull!.id, 'g9');
      expect(store.values['nmd.token.g9'], 'tok9');
    });

    test('joinGroup sends only {code, asViewer}', () async {
      server.handler = (r, i) => FakeResponse(200, {
        'group': groupJson('g2', role: 'viewer'),
        'token': 'tok2',
      });
      final result = await repo.joinGroup(code: 'ABCD', asViewer: true);
      expect(server.requests.single.body!['code'], 'ABCD');
      expect(server.requests.single.body!['asViewer'], isTrue);
      expect(server.requests.single.body!['deviceName'], isNotEmpty);
      expect(result.valueOrNull!.role, GroupRole.viewer);
      expect(store.values['nmd.token.g2'], 'tok2');
    });

    test('joinGroup defaults asViewer to false', () async {
      server.handler = (r, i) =>
          FakeResponse(200, {'group': groupJson('g2'), 'token': 't'});
      await repo.joinGroup(code: 'ABCD');
      expect(server.requests.single.body!['asViewer'], isFalse);
    });

    test(
      'create and join do not fabricate members; the group is returned as sent',
      () async {
        server.handler = (r, i) => FakeResponse(200, {
          'group': groupJson('g2', memberCount: 4, changeSeq: 3),
          'token': 't',
        });
        final g = (await repo.joinGroup(code: 'ABCD')).valueOrNull!;
        expect((g.memberCount, g.changeSeq), (4, 3));
      },
    );

    test('a flat answer (group fields at top level) works; top-level changeSeq wins', () async {
      server.handler = (r, i) => FakeResponse(200, {
        ...groupJson('g2', changeSeq: 1),
        'token': 't',
        'changeSeq': 8,
      });
      final g = (await repo.createGroup(name: 'x')).valueOrNull!;
      expect((g.id, g.changeSeq), ('g2', 8));
    });

    test('G-R14: a missing or empty token is invalidResponse and nothing is stored', () async {
      store = FakeSecureStore();
      repo = server.newRepository(store: store);
      for (final body in [
        {'group': groupJson('g1')},
        {'group': groupJson('g1'), 'token': ''},
        {'group': groupJson('g1'), 'token': 5},
      ]) {
        server.handler = (r, i) => FakeResponse(200, body);
        expect(
          failureOf(await repo.createGroup(name: 'x')),
          isA<InvalidResponseFailure>(),
        );
        expect(
          failureOf(await repo.joinGroup(code: 'ABCD')),
          isA<InvalidResponseFailure>(),
        );
      }
      expect(
        store.values.keys.where((k) => k.startsWith('nmd.token.')),
        isEmpty,
      );
    });

    test('a group without an id is invalidResponse', () async {
      server.handler = (r, i) =>
          const FakeResponse(200, {'group': <String, dynamic>{}, 'token': 't'});
      expect(
        failureOf(await repo.createGroup(name: 'x')),
        isA<InvalidResponseFailure>(),
      );
    });

    test('joining a known group id replaces its token (G-R12)', () async {
      server.handler = (r, i) => FakeResponse(200, {
        'group': groupJson('g1', name: 'New'),
        'token': 'tokB',
      });
      await repo.joinGroup(code: 'ABCD');
      expect(store.values['nmd.token.g1'], 'tokB');
    });

    test(
      'deleteGroup and leaveGroup remove the token; failures keep it',
      () async {
        server.handler = (r, i) => const FakeResponse(403, {'error': 'no'});
        await repo.deleteGroup('g1');
        await repo.leaveGroup('g1');
        expect(store.values['nmd.token.g1'], 'tok1');
        server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 2});
        await repo.leaveGroup('g1');
        expect(store.values.containsKey('nmd.token.g1'), isFalse);
        store = FakeSecureStore({'nmd.token.g1': 't'});
        repo = server.newRepository(store: store);
        await repo.deleteGroup('g1');
        expect(store.values.containsKey('nmd.token.g1'), isFalse);
      },
    );
  });

  group('restore (G-R45, G-R54)', () {
    test('parses a bare list, {groups} and {items}', () async {
      final item = {'group': groupJson('g1'), 'token': 't1'};
      for (final body in [
        [item],
        {
          'groups': [item],
        },
        {
          'items': [item],
        },
      ]) {
        server.handler = (r, i) => FakeResponse(200, body);
        final groups = (await repo.restore()).valueOrNull!;
        expect(groups.single.id, 'g1');
        expect(store.values['nmd.token.g1'], 't1');
      }
    });

    test('a flat item (group fields plus token) works', () async {
      server.handler = (r, i) => FakeResponse(200, [
        {...groupJson('g5'), 'token': 't5'},
      ]);
      expect((await repo.restore()).valueOrNull!.single.id, 'g5');
      expect(store.values['nmd.token.g5'], 't5');
    });

    test('an empty answer keeps existing tokens', () async {
      server.handler = (r, i) => const FakeResponse(200, <dynamic>[]);
      expect((await repo.restore()).valueOrNull, isEmpty);
      expect(store.values['nmd.token.g1'], 'tok1');
    });

    test(
      'a group without a token is invalidResponse and nothing is stored',
      () async {
        store = FakeSecureStore();
        repo = server.newRepository(store: store);
        server.handler = (r, i) => FakeResponse(200, [
          {'group': groupJson('g1'), 'token': 'ok'},
          {'group': groupJson('g2')},
        ]);
        expect(failureOf(await repo.restore()), isA<InvalidResponseFailure>());
        expect(
          store.values.keys.where((k) => k.startsWith('nmd.token.')),
          isEmpty,
        );
      },
    );

    test('restoreIfEmpty calls restore once when no token is stored', () async {
      store = FakeSecureStore();
      repo = server.newRepository(store: store);
      server.handler = (r, i) => FakeResponse(200, [
        {'group': groupJson('g1'), 'token': 't1'},
      ]);
      expect((await repo.restoreIfEmpty()).valueOrNull!.single.id, 'g1');
      expect(server.requests.single.path, '/groups/restore');
      // Once per run: not again even if the store is empty again.
      await store.delete('nmd.token.g1');
      expect((await repo.restoreIfEmpty()).valueOrNull, isEmpty);
      expect(server.requests, hasLength(1));
    });

    test('restoreIfEmpty does nothing when a token is stored', () async {
      expect((await repo.restoreIfEmpty()).valueOrNull, isEmpty);
      expect(server.requests, isEmpty);
    });

    test('restoreIfEmpty retries after a failure', () async {
      store = FakeSecureStore();
      repo = server.newRepository(store: store);
      server.handler = (r, i) =>
          i == 0 ? const FakeResponse(503) : FakeResponse(200, <dynamic>[]);
      expect((await repo.restoreIfEmpty()).isErr, isTrue);
      expect((await repo.restoreIfEmpty()).isOk, isTrue);
    });

    test('B6-T2: restoreIfEmpty with a 308 redirect maps to ServerFailure, is not followed, and a retry succeeds empty', () async {
      store = FakeSecureStore();
      repo = server.newRepository(store: store);
      server.handler = (r, i) => i == 0
          ? const FakeResponse(308)
          : const FakeResponse(200, {'memberships': []});
      final first = await repo.restoreIfEmpty();
      final failure = failureOf(first);
      expect(failure, isA<ServerFailure>());
      expect(failure.statusCode, 308);
      final second = await repo.restoreIfEmpty();
      expect(second.isOk, isTrue, reason: '$second');
      expect((second as Ok<List<SharedGroup>, AppFailure>).value, isEmpty);
      expect(server.requests, hasLength(2));
    });
  });

  group('device id (G-R52)', () {
    test(
      'is a generated UUID, stored as nmd.deviceID, reused on every request',
      () async {
        server.handler = (r, i) =>
            const FakeResponse(200, {'members': <dynamic>[]});
        await repo.listMembers('g1');
        await repo.listMembers('g1');
        final id = store.values['nmd.deviceID']!;
        expect(id, hasLength(36));
        expect(server.requests.map((r) => r.header('X-Device-Id')).toSet(), {
          id,
        });
        expect(
          server.requests.any((r) => r.body?.containsKey('deviceId') ?? false),
          isFalse,
        );
      },
    );

    test('an existing stored id is used and never replaced', () async {
      await store.write('nmd.deviceID', 'stored-device-id');
      server.handler = (r, i) =>
          const FakeResponse(200, {'members': <dynamic>[]});
      await repo.listMembers('g1');
      expect(server.requests.single.header('X-Device-Id'), 'stored-device-id');
      expect(store.values['nmd.deviceID'], 'stored-device-id');
    });

    test(
      'storage that cannot write the id fails every call with StorageFailure',
      () async {
        final broken = FakeSecureStore({'nmd.token.g1': 't'})
          ..failWrites = true;
        repo = server.newRepository(store: broken);
        expect(failureOf(await repo.listMembers('g1')), isA<StorageFailure>());
        expect(server.requests, isEmpty);
      },
    );
  });

  group('requests', () {
    test('a request with a body is sent as application/json and carries no device id in the body', () async {
      server.handler = (r, i) =>
          FakeResponse(200, {'group': groupJson('g9'), 'token': 'tok9'});
      await repo.createGroup(name: 'Fam');
      final req = server.requests.single;
      expect(req.header('content-type'), contains('application/json'));
      expect(req.body!.containsKey('deviceId'), isFalse);
      expect(req.header('X-Device-Id'), isNotEmpty);
    });

    test('path segments are encoded', () async {
      store = FakeSecureStore({'nmd.token.a/b c': 'tok'});
      repo = server.newRepository(store: store);
      server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 1});
      await repo.revokeMember('a/b c', 'm/1');
      await repo.putDaySheet('a/b c', '2026-11-15', []);
      expect(server.requests[0].path, '/groups/a%2Fb%20c/members/m%2F1');
      expect(server.requests[1].path, '/groups/a%2Fb%20c/daysheet/2026-11-15');
    });

    test(
      'updateGroup rename sends name; rotate sends rotateCode true',
      () async {
        server.handler = (r, i) => FakeResponse(200, {
          'group': groupJson('g1', code: 'NEW', changeSeq: 2),
        });
        await repo.updateGroup('g1', name: 'N');
        await repo.updateGroup('g1', rotateCode: true);
        expect(server.requests[0].body, {'name': 'N'});
        expect(server.requests[1].body, {'rotateCode': true});
        expect(server.requests[1].method, 'PATCH');
      },
    );

    test('place and member bodies include only provided fields', () async {
      server.handler = (r, i) => FakeResponse(200, {
        'place': _place,
        'member': {'id': 'm'},
      });
      await repo.createPlace('g1', id: _cid, name: 'P', address: 'A');
      await repo.updatePlace('g1', 'p1', address: 'B');
      await repo.updateMyMember('g1', provider: 'google', idToken: 'x');
      expect(server.requests[0].body, {
        'name': 'P',
        'address': 'A',
        'id': _cid,
      });
      expect(server.requests[1].body, {'address': 'B'});
      expect(server.requests[2].body, {'provider': 'google', 'idToken': 'x'});
    });

    test('putDaySheet sends the ids in order and fills missing group/date from the request', () async {
      server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 2});
      final sheet = (await repo.putDaySheet('g1', '2026-11-15', [
        'b',
        'a',
      ])).valueOrNull!;
      expect(server.requests.single.method, 'PUT');
      expect(server.requests.single.body, {
        'eventIds': ['b', 'a'],
      });
      expect((sheet.groupId, sheet.date), ('g1', '2026-11-15'));
    });

    test('putDaySheet accepts the lowercase daysheet wrapper', () async {
      server.handler = (r, i) => const FakeResponse(200, {
        'daysheet': {
          'groupId': 'g1',
          'date': '2026-11-15',
          'eventIds': ['x'],
        },
      });
      final sheet = (await repo.putDaySheet('g1', '2026-11-15', [
        'x',
      ])).valueOrNull!;
      expect(sheet.eventIds, ['x']);
    });

    test(
      'listMembers accepts a bare list, {members} and {items}; empty is empty',
      () async {
        final m = {
          'id': 'm1',
          'displayName': 'Z',
          'role': 'owner',
          'isMe': true,
        };
        for (final body in [
          [m],
          {
            'members': [m],
          },
          {
            'items': [m],
          },
        ]) {
          server.handler = (r, i) => FakeResponse(200, body);
          final list = (await repo.listMembers('g1')).valueOrNull!;
          expect(list.single.isMe, isTrue);
        }
        server.handler = (r, i) =>
            const FakeResponse(200, {'members': <dynamic>[]});
        expect((await repo.listMembers('g1')).valueOrNull, isEmpty);
      },
    );

    test(
      'a malformed member row is invalidResponse for the whole call',
      () async {
        server.handler = (r, i) => const FakeResponse(200, {
          'members': [
            {'id': 5},
          ],
        });
        expect(
          failureOf(await repo.listMembers('g1')),
          isA<InvalidResponseFailure>(),
        );
      },
    );
  });

  group('event times (G-R19, G-R20)', () {
    test('createEvent sends UTC with Z even for a local DateTime', () async {
      server.handler = (r, i) => FakeResponse(200, {'event': _event});
      final local = DateTime(2026, 11, 15, 10);
      await repo.createEvent(
        'g1',
        id: _cid,
        title: 'T',
        address: 'A',
        startsAt: local,
        endsAt: local.add(const Duration(hours: 1)),
      );
      final body = server.requests.single.body!;
      expect(body['startsAt'], endsWith('Z'));
      expect(body['endsAt'], endsWith('Z'));
      expect(body['startsAt'], local.toUtc().toIso8601String());
      expect(body['id'], _cid);
    });

    test('updateEvent sends only the given fields, times as UTC', () async {
      server.handler = (r, i) => FakeResponse(200, {'event': _event});
      await repo.updateEvent('g1', 'e1', startsAt: DateTime(2026, 11, 15, 9));
      expect(server.requests.single.body!.keys, ['startsAt']);
      expect(server.requests.single.body!['startsAt'], endsWith('Z'));
    });

    test('event answers parse to UTC instants', () async {
      server.handler = (r, i) => FakeResponse(200, {
        'event': {..._event, 'startsAt': '2026-11-15T10:00:00+02:00'},
      });
      final e = (await repo.updateEvent('g1', 'e1', title: 'x')).valueOrNull!;
      expect(e.startsAt, DateTime.utc(2026, 11, 15, 8));
      expect(e.startsAt.isUtc, isTrue);
    });

    test(
      'an event answer without times is invalidResponse, never 1970',
      () async {
        server.handler = (r, i) => const FakeResponse(200, {
          'event': {'id': 'e'},
        });
        expect(
          failureOf(
            await repo.createEvent(
              'g1',
              title: 'T',
              address: 'A',
              startsAt: DateTime.utc(2026),
              endsAt: DateTime.utc(2026),
            ),
          ),
          isA<InvalidResponseFailure>(),
        );
      },
    );
  });

  group('syncAll', () {
    test('G-R42: pages with cursor (omitted when null) and all tokens while hasMore', () async {
      server.handler = (r, i) => switch (i) {
        0 => FakeResponse(200, page(cursor: 'c1', hasMore: true)),
        1 => FakeResponse(200, page(cursor: 'c2', hasMore: true)),
        _ => FakeResponse(200, page(cursor: 'c3')),
      };
      final outcome = (await repo.syncAll()).valueOrNull!;
      expect(server.requests, hasLength(3));
      expect(server.requests.every((r) => r.path == '/sync'), isTrue);
      expect(server.requests[0].body!.containsKey('cursor'), isFalse);
      expect(server.requests[0].body!['tokens'], {'g1': 'tok1'});
      expect(server.requests[1].body!['cursor'], 'c1');
      expect(server.requests[2].body!['cursor'], 'c2');
      expect(outcome.cursor, 'c3');
      expect(outcome.pages, hasLength(3));
      expect(outcome.failure, isNull);
      expect(outcome.cursorWasReset, isFalse);
    });

    test('a start cursor is sent on the first page', () async {
      server.handler = (r, i) => FakeResponse(200, page(cursor: 'next'));
      await repo.syncAll(cursor: 'start');
      expect(server.requests.single.body!['cursor'], 'start');
    });

    test('G-R43: a server that always says hasMore stops after 50 pages with a server failure', () async {
      server.handler = (r, i) =>
          FakeResponse(200, page(cursor: 'c$i', hasMore: true));
      final outcome = (await repo.syncAll()).valueOrNull!;
      expect(server.requests, hasLength(50));
      expect(outcome.pages, hasLength(50));
      expect(outcome.failure, isA<ServerFailure>());
      expect(outcome.cursor, 'c49'); // partial progress kept
    });

    test('G-R44: 410 resets the cursor once and the sync continues', () async {
      server.handler = (r, i) => switch (i) {
        0 => const FakeResponse(410, {'error': 'expired', 'code': 'gone'}),
        _ => FakeResponse(200, page(cursor: 'fresh')),
      };
      final outcome = (await repo.syncAll(cursor: 'old')).valueOrNull!;
      expect(server.requests, hasLength(2));
      expect(server.requests[0].body!['cursor'], 'old');
      expect(server.requests[1].body!.containsKey('cursor'), isFalse);
      expect(outcome.cursor, 'fresh');
      expect(outcome.cursorWasReset, isTrue);
      expect(outcome.failure, isNull);
    });

    test(
      'G-R44: a second 410 in the same call stops with Gone and a null cursor',
      () async {
        server.handler = (r, i) =>
            const FakeResponse(410, {'error': 'expired', 'code': 'gone'});
        final outcome = (await repo.syncAll(cursor: 'old')).valueOrNull!;
        expect(server.requests, hasLength(2));
        expect(outcome.failure, isA<GoneFailure>());
        expect(outcome.cursor, isNull);
        expect(outcome.cursorWasReset, isTrue);
      },
    );

    test(
      'G-R44: a 410 after some pages keeps them and stops after one reset',
      () async {
        server.handler = (r, i) => switch (i) {
          0 => FakeResponse(200, page(cursor: 'c1', hasMore: true)),
          1 => const FakeResponse(410, {'code': 'gone'}),
          2 => FakeResponse(200, page(cursor: 'f1', hasMore: true)),
          _ => const FakeResponse(410, {'code': 'gone'}),
        };
        final outcome = (await repo.syncAll()).valueOrNull!;
        expect(server.requests, hasLength(4));
        expect(outcome.pages, hasLength(2));
        expect(outcome.failure, isA<GoneFailure>());
        expect(outcome.cursor, 'f1');
      },
    );

    test('a 410 with a null cursor is Gone without a reset', () async {
      server.handler = (r, i) => const FakeResponse(410, {'code': 'gone'});
      final failure = failureOf(await repo.syncAll());
      expect(failure, isA<GoneFailure>());
      expect(server.requests, hasLength(1));
    });

    test(
      'later pages do not send tokens of groups removed earlier in the run',
      () async {
        store = FakeSecureStore({'nmd.token.g1': 'a', 'nmd.token.g2': 'b'});
        repo = server.newRepository(store: store);
        server.handler = (r, i) => i == 0
            ? FakeResponse(
                200,
                page(
                  cursor: 'c1',
                  hasMore: true,
                  extra: {
                    'revokedGroupIds': ['g1'],
                  },
                ),
              )
            : FakeResponse(200, page(cursor: 'c2'));
        await repo.syncAll();
        expect(server.requests[0].body!['tokens'], {'g1': 'a', 'g2': 'b'});
        expect(server.requests[1].body!['tokens'], {'g2': 'b'});
      },
    );

    test('G-R45: 401 restores once, re-reads tokens, retries and returns restored groups', () async {
      server.handler = (r, i) => switch (i) {
        0 => const FakeResponse(401, {'error': 'bad', 'code': 'unauthorized'}),
        1 => FakeResponse(200, [
          {'group': groupJson('g1', name: 'Restored'), 'token': 'fresh1'},
          {'group': groupJson('g_new', name: 'New'), 'token': 'fresh_new'},
        ]),
        _ => FakeResponse(200, page(cursor: 'after')),
      };
      final outcome = (await repo.syncAll()).valueOrNull!;
      expect(server.requests.map((r) => r.path), [
        '/sync',
        '/groups/restore',
        '/sync',
      ]);
      final restore = server.requests[1];
      expect(restore.method, 'POST');
      expect(restore.body, <String, dynamic>{});
      expect(restore.header('Authorization'), isNull);
      expect(server.requests[2].body!['tokens'], {
        'g1': 'fresh1',
        'g_new': 'fresh_new',
      });
      expect(outcome.restoredGroups.map((g) => g.name), ['Restored', 'New']);
      expect(outcome.cursor, 'after');
      expect(store.values['nmd.token.g_new'], 'fresh_new');
    });

    test('G-R45: a second 401 in the same call is not retried again', () async {
      server.handler = (r, i) => r.path == '/groups/restore'
          ? const FakeResponse(200, <dynamic>[])
          : const FakeResponse(401, {'code': 'unauthorized'});
      final result = await repo.syncAll();
      expect(failureOf(result), isA<UnauthorizedFailure>());
      expect(server.requests.map((r) => r.path), [
        '/sync',
        '/groups/restore',
        '/sync',
      ]);
    });

    test(
      'G-R45: a code "unauthorized" on a non-401 status also restores',
      () async {
        server.handler = (r, i) => switch (i) {
          0 => const FakeResponse(400, {'code': 'unauthorized'}),
          1 => const FakeResponse(200, <dynamic>[]),
          _ => FakeResponse(200, page(cursor: 'ok')),
        };
        expect((await repo.syncAll()).isOk, isTrue);
        expect(server.requests, hasLength(3));
      },
    );

    test(
      'G-R45: restore never removes tokens absent from its answer',
      () async {
        server.handler = (r, i) => switch (i) {
          0 => const FakeResponse(401, {'code': 'unauthorized'}),
          1 => const FakeResponse(200, {'groups': <dynamic>[]}),
          _ => FakeResponse(200, page(cursor: 'ok')),
        };
        await repo.syncAll();
        expect(store.values['nmd.token.g1'], 'tok1');
      },
    );

    test('G-R46: failures are reported, not swallowed', () async {
      server.handler = (r, i) => const FakeResponse(500, {'error': 'down'});
      final failure = failureOf(await repo.syncAll());
      expect(failure, isA<ServerFailure>());
      expect(failure.statusCode, 500);
      expect(server.requests, hasLength(1));
    });

    test(
      'an error after the first page keeps the pages and reports the failure',
      () async {
        server.handler = (r, i) => i == 0
            ? FakeResponse(200, page(cursor: 'c1', hasMore: true))
            : const FakeResponse(500);
        final outcome = (await repo.syncAll()).valueOrNull!;
        expect(outcome.pages, hasLength(1));
        expect(outcome.cursor, 'c1');
        expect(outcome.failure, isA<ServerFailure>());
      },
    );

    test('G-R48: a page without cursor keeps the previous one', () async {
      server.handler = (r, i) => FakeResponse(200, page());
      expect((await repo.syncAll(cursor: 'keep')).valueOrNull!.cursor, 'keep');
      server.requests.clear();
      server.handler = (r, i) => i == 0
          ? FakeResponse(200, page(cursor: 'a', hasMore: true))
          : FakeResponse(200, page());
      // The second page has no cursor: the one from page 1 stays.
      expect((await repo.syncAll()).valueOrNull!.cursor, 'a');
    });

    test(
      'G-R48: hasMore without a cursor is invalidResponse (page kept)',
      () async {
        server.handler = (r, i) => FakeResponse(200, page(hasMore: true));
        final outcome = (await repo.syncAll(cursor: 'keep')).valueOrNull!;
        expect(server.requests, hasLength(1));
        expect(outcome.failure, isA<InvalidResponseFailure>());
        expect(outcome.cursor, 'keep');
        expect(outcome.pages, hasLength(1));
      },
    );

    test(
      'Q5: malformed rows in a page are dropped, the rest applied',
      () async {
        server.handler = (r, i) => FakeResponse(
          200,
          page(
            cursor: 'c',
            groups: [
              groupJson('g1'),
              {'id': 9},
            ],
            extra: {
              'events': [
                _event,
                {'id': 'no-times'},
              ],
            },
          ),
        );
        final p = (await repo.syncAll()).valueOrNull!.pages.single;
        expect(p.groups.map((g) => g.id), ['g1']);
        expect(p.events.map((e) => e.id), ['e1']);
      },
    );

    test('a page that is not a JSON object is invalidResponse', () async {
      server.handler = (r, i) => const FakeResponse(200, 'oops');
      expect(failureOf(await repo.syncAll()), isA<InvalidResponseFailure>());
    });

    test('G-R51: concurrent syncAll calls share one in-flight sync', () async {
      server.handler = (r, i) => FakeResponse(200, page(cursor: 'c'));
      final results = await Future.wait([repo.syncAll(), repo.syncAll()]);
      expect(server.requests, hasLength(1));
      expect(identical(results[0], results[1]), isTrue);
      // The next call after the first finished syncs again.
      await repo.syncAll();
      expect(server.requests, hasLength(2));
    });

    test(
      'with no stored token it sends nothing and keeps the cursor',
      () async {
        store = FakeSecureStore();
        repo = server.newRepository(store: store);
        final outcome = (await repo.syncAll(cursor: 'c')).valueOrNull!;
        expect(server.requests, isEmpty);
        expect(outcome.cursor, 'c');
        expect(outcome.pages, isEmpty);
      },
    );

    test('G-R53: tokens of deleted and revoked groups are removed, a re-upserted one is kept', () async {
      store = FakeSecureStore({
        'nmd.token.g1': 'a',
        'nmd.token.g2': 'b',
        'nmd.token.g3': 'c',
        'nmd.token.g4': 'd',
      });
      repo = server.newRepository(store: store);
      server.handler = (r, i) => FakeResponse(
        200,
        page(
          cursor: 'c',
          groups: [groupJson('g3')],
          extra: {
            'deletedGroupIds': ['g1', 'g3'],
            'revokedGroupIds': ['g2'],
          },
        ),
      );
      await repo.syncAll();
      expect(
        store.values.keys.where((k) => k.startsWith('nmd.token.')).toSet(),
        {'nmd.token.g3', 'nmd.token.g4'},
      );
    });

    test(
      'sync (single page) returns the page and restores once on 401',
      () async {
        server.handler = (r, i) => switch (i) {
          0 => const FakeResponse(401),
          1 => FakeResponse(200, [
            {'group': groupJson('g1'), 'token': 'fresh'},
          ]),
          _ => FakeResponse(200, page(cursor: 'c')),
        };
        final p = (await repo.sync(cursor: 'x')).valueOrNull!;
        expect(p.cursor, 'c');
        expect(server.requests[2].body!['tokens'], {'g1': 'fresh'});
        expect(server.requests[2].body!['cursor'], 'x');
      },
    );
  });

  group('checkHealth (G-R55)', () {
    test('GET <origin>/api/health: true only on 200', () async {
      server.handler = (r, i) => const FakeResponse(200, {'ok': true});
      expect(await repo.checkHealth(), isTrue);
      expect(server.requests.single.method, 'GET');
      expect(server.requests.single.path, '/api/health');
      server.handler = (r, i) => const FakeResponse(204);
      expect(await repo.checkHealth(), isFalse);
      server.handler = (r, i) => const FakeResponse(503);
      expect(await repo.checkHealth(), isFalse);
      expect(sleeps, isEmpty); // health is not retried
    });

    test('never throws on connection errors', () async {
      await server.close();
      expect(await repo.checkHealth(), isFalse);
    });

    test('healthUrlFor derives the origin', () {
      expect(
        healthUrlFor('https://fenna.tech/api/nmd'),
        'https://fenna.tech/api/health',
      );
      expect(
        healthUrlFor('http://127.0.0.1:8080/api/nmd'),
        'http://127.0.0.1:8080/api/health',
      );
    });
  });
}
