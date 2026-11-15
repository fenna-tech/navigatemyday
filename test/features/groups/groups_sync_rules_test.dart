// Pins current Groups sync, restore, token and client behavior (spec G-R9..G-R14,
// G-R20, G-R30..G-R34, G-R40..G-R55) before the M3 data-layer refactor.
// Tests go through the public surfaces (GroupsController, NmdApiClient) over a
// loopback HTTP server so they can be repointed at the new repository.
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/nmd_groups_repository.dart';
import 'package:navigatemyday/features/groups/controllers/groups_controller.dart';
import 'package:navigatemyday/features/groups/data/nmd_api_client.dart';
import 'package:navigatemyday/features/groups/models/group_models.dart';

import 'support/fake_nmd_server.dart';

void main() {
  late FakeNmdServer server;
  late NmdApiClient client;

  setUp(() async {
    server = await FakeNmdServer.start();
    client = server.newClient();
  });

  tearDown(() async {
    client.close(force: true);
    await server.close();
  });

  /// Controller with the sample seed removed locally (deleteGroup on the seed
  /// hits the server once; that request is discarded).
  Future<GroupsController> emptyController() async {
    final c = GroupsController(apiClient: client);
    addTearDown(c.dispose);
    server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 1});
    await c.deleteGroup('group_family_care');
    server.requests.clear();
    return c;
  }

  /// Repository whose secure store holds the sample group's token.
  NmdGroupsRepository seededRepository() => server.newRepository(
    store: FakeSecureStore({
      'nmd.token.group_family_care': 'token_family_care_sample',
    }),
  );

  Map<String, dynamic> page({
    String? cursor,
    bool hasMore = false,
    List<Map<String, dynamic>> groups = const [],
    Map<String, dynamic> extra = const {},
  }) => {'cursor': ?cursor, 'hasMore': hasMore, 'groups': groups, ...extra};

  group('create / join', () {
    test(
      'G-R9: createGroup sends only name, stores token, selects group',
      () async {
        final c = await emptyController();
        server.handler = (r, i) => FakeResponse(200, {
          'group': groupJson('g1', name: 'Fam'),
          'token': 'tok1',
        });
        await c.createGroup(name: 'Fam');
        expect(server.requests.single.body, {'name': 'Fam'});
        expect(c.getToken('g1'), 'tok1');
        expect(c.selectedGroupId, 'g1');
      },
    );

    test(
      'G-R9: createGroup failure stores nothing, sets error, rethrows',
      () async {
        final c = await emptyController();
        server.handler = (r, i) =>
            const FakeResponse(500, {'error': 'boom', 'code': 'server'});
        await expectLater(
          c.createGroup(name: 'Fam'),
          throwsA(isA<NmdApiException>()),
        );
        expect(c.groups, isEmpty);
        expect(c.tokens, isEmpty);
        expect(c.error, isNotNull);
        expect(c.isLoading, isFalse);
      },
    );

    test('G-R11: joinGroup sends only {code, asViewer}', () async {
      final c = await emptyController();
      server.handler = (r, i) => FakeResponse(200, {
        'group': groupJson('g2', role: 'viewer'),
        'token': 'tok2',
      });
      await c.joinGroup(code: 'ABCD', asViewer: true);
      expect(server.requests.single.path, '/groups/join');
      expect(server.requests.single.body, {'code': 'ABCD', 'asViewer': true});
    });

    test('G-R12: join of an existing group id replaces group, token and member list', () async {
      final c = await emptyController();
      server.handler = (r, i) => FakeResponse(200, {
        'group': groupJson('g1', name: 'Old'),
        'token': 'tokA',
      });
      await c.createGroup(name: 'x');
      server.handler = (r, i) => FakeResponse(200, {
        'group': groupJson('g1', name: 'New', role: 'editor'),
        'token': 'tokB',
      });
      await c.joinGroup(code: 'ABCD');
      expect(c.groups.map((g) => g.name), ['New']);
      expect(c.getToken('g1'), 'tokB');
      expect(c.getMembers('g1').single.displayName, 'You (Editor)');
    });

    test(
      'G-R13: create/join with a server fabricates a "member_you" stub member',
      () async {
        final c = await emptyController();
        server.handler = (r, i) =>
            FakeResponse(200, {'group': groupJson('g1'), 'token': 't'});
        await c.createGroup(name: 'x');
        final m = c.getMembers('g1').single;
        expect(m.id, 'member_you');
        expect(m.displayName, 'You (Owner)');
        expect(m.isMe, isTrue);
      },
    );

    test(
      'G-R13: create with a server leaves members empty until loadMembers',
      () async {
        final c = await emptyController();
        server.handler = (r, i) =>
            FakeResponse(200, {'group': groupJson('g1'), 'token': 't'});
        await c.createGroup(name: 'x');
        expect(c.getMembers('g1'), isEmpty);
      },
      skip: 'KNOWN BUG: G-R13 fabricated stub member (fixed in M3)',
    );

    test(
      'G-R14: server omitting token makes the client return an empty token',
      () async {
        server.handler = (r, i) =>
            FakeResponse(200, {'group': groupJson('g1')});
        final res = await client.createGroup(name: 'x');
        expect(res.token, '');
      },
    );

    test('G-R14: empty token stored makes later calls skip the server (offline-fake branch)', () async {
      final c = await emptyController();
      server.handler = (r, i) => FakeResponse(200, {'group': groupJson('g1')});
      await c.createGroup(name: 'x');
      expect(c.getToken('g1'), '');
      server.requests.clear();
      await c.rotateJoinCode('g1');
      await c.deleteGroup('g1');
      expect(server.requests, isEmpty);
      expect(c.groups, isEmpty);
    });

    test('G-R14: missing token in a create answer is invalidResponse and nothing is stored (repository)', () async {
      final store = FakeSecureStore();
      final repo = server.newRepository(store: store);
      server.handler = (r, i) => FakeResponse(200, {'group': groupJson('g1')});
      final result = await repo.createGroup(name: 'x');
      expect(result.errorOrNull, isA<InvalidResponseFailure>());
      expect(
        store.values.keys.where((k) => k.startsWith('nmd.token.')),
        isEmpty,
      );
    });
  });

  group('client parsing and requests', () {
    test(
      'G-R20: createEvent serialises a local DateTime without an offset',
      () async {
        server.handler = (r, i) => FakeResponse(200, {
          'event': {
            'id': 'e1',
            'groupId': 'g1',
            'title': 't',
            'address': 'a',
            'startsAt': '2026-11-15T10:00:00Z',
            'endsAt': '2026-11-15T11:00:00Z',
          },
        });
        await client.createEvent(
          'g1',
          'tok',
          title: 't',
          address: 'a',
          startsAt: DateTime(2026, 11, 15, 10),
          endsAt: DateTime(2026, 11, 15, 11),
        );
        expect(
          server.requests.single.body!['startsAt'],
          '2026-11-15T10:00:00.000',
        );
      },
    );

    test('G-R20: createEvent with a UTC DateTime sends a trailing Z', () async {
      server.handler = (r, i) => FakeResponse(200, {
        'event': {
          'id': 'e1',
          'startsAt': '2026-11-15T10:00:00Z',
          'endsAt': '2026-11-15T11:00:00Z',
        },
      });
      await client.createEvent(
        'g1',
        'tok',
        title: 't',
        address: 'a',
        startsAt: DateTime.utc(2026, 11, 15, 10),
        endsAt: DateTime.utc(2026, 11, 15, 11),
      );
      expect(server.requests.single.body!['startsAt'], endsWith('Z'));
    });

    test('G-R20: createEvent always sends UTC even for a local DateTime (repository)', () async {
      final repo = seededRepository();
      server.handler = (r, i) => FakeResponse(200, {
        'event': {
          'id': 'e1',
          'groupId': 'g1',
          'startsAt': '2026-11-15T10:00:00Z',
          'endsAt': '2026-11-15T11:00:00Z',
        },
      });
      await repo.createEvent(
        'group_family_care',
        title: 't',
        address: 'a',
        startsAt: DateTime(2026, 11, 15, 10),
        endsAt: DateTime(2026, 11, 15, 11),
      );
      final body = server.requests.single.body!;
      expect(body['startsAt'], endsWith('Z'));
      expect(
        body['startsAt'],
        DateTime(2026, 11, 15, 10).toUtc().toIso8601String(),
      );
    });

    test(
      'G-R19: a missing event time is never defaulted to 1970 (repository)',
      () async {
        final repo = seededRepository();
        server.handler = (r, i) => FakeResponse(200, {
          'event': {'id': 'e'},
        });
        final result = await repo.createEvent(
          'group_family_care',
          title: 't',
          address: 'a',
          startsAt: DateTime.utc(2026),
          endsAt: DateTime.utc(2026),
        );
        expect(result.errorOrNull, isA<InvalidResponseFailure>());
      },
    );

    test('G-R19: event time with Z parses to a UTC instant', () {
      final e = GroupEvent.fromJson({
        'startsAt': '2026-11-15T10:00:00Z',
        'endsAt': '2026-11-15T11:00:00Z',
      });
      expect(e.startsAt.isUtc, isTrue);
      expect(e.startsAt, DateTime.utc(2026, 11, 15, 10));
    });

    test('G-R19: offset-less event time is read as a UTC instant', () {
      final e = GroupEvent.fromJson({
        'startsAt': '2026-11-15T10:00:00',
        'endsAt': '2026-11-15T11:00:00',
      });
      expect(e.startsAt.isUtc, isTrue);
      expect(e.startsAt, DateTime.utc(2026, 11, 15, 10));
    });

    test('G-R19: an event time with an offset is converted to UTC', () {
      final e = GroupEvent.fromJson({
        'startsAt': '2026-11-15T10:00:00+02:00',
        'endsAt': '2026-11-15T11:00:00+02:00',
      });
      expect(e.startsAt, DateTime.utc(2026, 11, 15, 8));
    });

    test(
      'G-R19: missing startsAt/endsAt throw FormatException, never the epoch',
      () {
        expect(() => GroupEvent.fromJson({'id': 'e'}), throwsFormatException);
      },
    );

    test('G-R19: unparsable event time throws FormatException', () {
      expect(
        () => GroupEvent.fromJson({'startsAt': 'nope', 'endsAt': 'nope'}),
        throwsFormatException,
      );
    });

    test('G-R42: models accept snake_case keys', () {
      final g = SharedGroup.fromJson({
        'id': 'g',
        'join_code': 'ZZ',
        'member_count': 4,
        'change_seq': 9,
      });
      expect((g.joinCode, g.memberCount, g.changeSeq), ('ZZ', 4, 9));
      final s = SyncResponse.fromJson({
        'has_more': true,
        'deleted_event_ids': ['x'],
      });
      expect(s.hasMore, isTrue);
      expect(s.deletedEventIds, ['x']);
    });

    test(
      'G-R30: rotateJoinCode sends PATCH {rotateCode:true} with bearer token',
      () async {
        final c = GroupsController(apiClient: client);
        addTearDown(c.dispose);
        server.handler = (r, i) => FakeResponse(200, {
          'group': groupJson(
            'group_family_care',
            code: 'NEWCODE',
            changeSeq: 2,
          ),
        });
        final g = await c.rotateJoinCode('group_family_care');
        final r = server.requests.single;
        expect(r.method, 'PATCH');
        expect(r.path, '/groups/group_family_care');
        expect(r.body, {'rotateCode': true});
        expect(r.header('Authorization'), 'Bearer token_family_care_sample');
        expect(g.joinCode, 'NEWCODE');
        expect(c.groups.single.joinCode, 'NEWCODE');
      },
    );

    test(
      'G-R32: loadMembers replaces the local list from GET /members',
      () async {
        final c = GroupsController(apiClient: client);
        addTearDown(c.dispose);
        server.handler = (r, i) => FakeResponse(200, {
          'members': [
            {'id': 'm1', 'displayName': 'Zed', 'role': 'editor', 'isMe': false},
          ],
        });
        final list = await c.loadMembers('group_family_care');
        expect(server.requests.single.method, 'GET');
        expect(list.single.displayName, 'Zed');
        expect(c.getMembers('group_family_care').single.id, 'm1');
      },
    );

    test('G-R32: loadMembers failure stores error, rethrows, does not set isLoading', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => const FakeResponse(500, {'error': 'x'});
      await expectLater(
        c.loadMembers('group_family_care'),
        throwsA(isA<NmdApiException>()),
      );
      expect(c.error, isNotNull);
      expect(c.isLoading, isFalse);
    });

    test(
      'G-R32: loadMembers without a client returns the local list',
      () async {
        final c = GroupsController();
        addTearDown(c.dispose);
        expect((await c.loadMembers('group_family_care')).length, 3);
      },
    );

    test('G-R33: revokeMember removes the member locally and decrements memberCount (min 1)', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 3});
      await c.revokeMember('group_family_care', 'member_mom');
      expect(server.requests.single.method, 'DELETE');
      expect(
        server.requests.single.path,
        '/groups/group_family_care/members/member_mom',
      );
      expect(
        c.getMembers('group_family_care').map((m) => m.id),
        isNot(contains('member_mom')),
      );
      expect(c.groups.single.memberCount, 2);
      await c.revokeMember('group_family_care', 'a');
      await c.revokeMember('group_family_care', 'b');
      expect(c.groups.single.memberCount, 1);
    });

    test('G-R34: deleteGroup removes group, token, members, places, events and day sheets', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 4});
      final today = GroupsController.formatSheetDate(DateTime.now());
      await c.deleteGroup('group_family_care');
      expect(server.requests.single.method, 'DELETE');
      expect(server.requests.single.path, '/groups/group_family_care');
      expect(c.groups, isEmpty);
      expect(c.getToken('group_family_care'), isNull);
      expect(c.getMembers('group_family_care'), isEmpty);
      expect(c.getPlaces('group_family_care'), isEmpty);
      expect(c.getEvents('group_family_care'), isEmpty);
      expect(c.getDaySheet('group_family_care', today), isNull);
    });

    test(
      'G-R34: leaveGroup sends DELETE /members/me and removes the group',
      () async {
        final c = GroupsController(apiClient: client);
        addTearDown(c.dispose);
        server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 4});
        await c.leaveGroup('group_family_care');
        expect(
          server.requests.single.path,
          '/groups/group_family_care/members/me',
        );
        expect(c.groups, isEmpty);
      },
    );

    test('G-R34: failed delete keeps the group', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => const FakeResponse(403, {'error': 'no'});
      await expectLater(
        c.deleteGroup('group_family_care'),
        throwsA(isA<NmdApiException>()),
      );
      expect(c.groups, hasLength(1));
    });

    test(
      'G-R27: saveDaySheet PUTs the ids in order; an empty list is allowed',
      () async {
        final c = GroupsController(apiClient: client);
        addTearDown(c.dispose);
        server.handler = (r, i) => FakeResponse(200, {
          'daySheet': {
            'groupId': 'group_family_care',
            'date': '2026-11-15',
            'eventIds': <String>[],
          },
        });
        final sheet = await c.saveDaySheet(
          'group_family_care',
          '2026-11-15',
          [],
        );
        expect(server.requests.single.method, 'PUT');
        expect(server.requests.single.body, {'eventIds': <String>[]});
        expect(c.getDaySheet('group_family_care', '2026-11-15'), sheet);
      },
    );

    test('G-R38: failed mutation stores e.toString() in error, rethrows, clears isLoading', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) =>
          const FakeResponse(409, {'error': 'dup', 'code': 'conflict'});
      await expectLater(
        c.rotateJoinCode('group_family_care'),
        throwsA(isA<NmdApiException>()),
      );
      expect(c.error, contains('dup'));
      expect(c.isLoading, isFalse);
    });

    test('G-R40: error status codes map to NmdApiException codes', () async {
      final expected = {
        400: 'bad_request',
        401: 'unauthorized',
        403: 'forbidden',
        404: 'not_found',
        409: 'conflict',
        410: 'gone',
        500: 'server',
        503: 'server',
      };
      for (final entry in expected.entries) {
        server.handler = (r, i) => FakeResponse(entry.key);
        try {
          await client.sync(tokens: const {});
          fail('expected ${entry.key} to throw');
        } on NmdApiException catch (e) {
          expect(e.statusCode, entry.key);
          expect(e.code, entry.value);
        }
      }
    });

    test('G-R40: a JSON error body supplies the code and message', () async {
      server.handler = (r, i) => const FakeResponse(403, {
        'error': 'viewer cannot edit',
        'code': 'forbidden',
      });
      await expectLater(
        client.deleteGroup('g', 't'),
        throwsA(
          isA<NmdApiException>().having(
            (e) => e.message,
            'message',
            'viewer cannot edit',
          ),
        ),
      );
    });

    test('G-R40: a non-JSON 200 body is returned as a raw string, not classified as a failure', () async {
      server.handler = (r, i) => const FakeResponse(200, 'not json');
      final res = await client.sync(tokens: const {});
      expect(res.groups, isEmpty);
    });

    test('G-R52: client requires a deviceId of 8-128 chars and sends it as X-Device-Id', () async {
      expect(
        () => NmdApiClient(deviceId: 'short'),
        throwsA(isA<AssertionError>()),
      );
      server.handler = (r, i) => const FakeResponse(200, {'changeSeq': 1});
      await client.deleteGroup('g', 't');
      expect(
        server.requests.single.header('X-Device-Id'),
        FakeNmdServer.deviceId,
      );
    });

    test(
      'G-R55: checkHealth is true only on 200 and swallows connection errors',
      () async {
        server.handler = (r, i) => const FakeResponse(200, {'ok': true});
        expect(await client.checkHealth(), isTrue);
        server.handler = (r, i) => const FakeResponse(204);
        expect(await client.checkHealth(), isFalse);
        await server.close();
        expect(await client.checkHealth(), isFalse);
      },
    );
  });

  group('sync', () {
    test('G-R41: syncAll without a client is a no-op', () async {
      final c = GroupsController();
      addTearDown(c.dispose);
      await c.syncAll();
      expect(c.groups, hasLength(1));
      expect(c.cursor, isNull);
    });

    test('G-R42: sync POSTs the cursor (omitted when null) and every group token, looping while hasMore', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => switch (i) {
        0 => FakeResponse(200, page(cursor: 'c1', hasMore: true)),
        1 => FakeResponse(200, page(cursor: 'c2', hasMore: true)),
        _ => FakeResponse(200, page(cursor: 'c3')),
      };
      await c.syncAll();
      expect(server.requests, hasLength(3));
      expect(server.requests.every((r) => r.path == '/sync'), isTrue);
      expect(server.requests[0].body!.containsKey('cursor'), isFalse);
      expect(server.requests[0].body!['tokens'], {
        'group_family_care': 'token_family_care_sample',
      });
      expect(server.requests[1].body!['cursor'], 'c1');
      expect(server.requests[2].body!['cursor'], 'c2');
      expect(c.cursor, 'c3');
    });

    test('G-R43: a server that always answers hasMore stops after 50 pages with a failure (repository)', () async {
      final repo = seededRepository();
      server.handler = (r, i) =>
          FakeResponse(200, page(cursor: 'c$i', hasMore: true));
      final outcome = (await repo.syncAll()).valueOrNull!;
      expect(server.requests.length, lessThanOrEqualTo(50));
      expect(outcome.failure, isA<ServerFailure>());
    });

    test(
      'G-R44: 410 resets the cursor to null and the sync continues',
      () async {
        final c = GroupsController(apiClient: client);
        addTearDown(c.dispose);
        server.handler = (r, i) => switch (i) {
          0 => FakeResponse(200, page(cursor: 'old')),
          1 => const FakeResponse(410, {
            'error': 'cursor expired',
            'code': 'gone',
          }),
          _ => FakeResponse(200, page(cursor: 'fresh')),
        };
        await c.syncAll();
        await c.syncAll();
        expect(server.requests, hasLength(3));
        expect(server.requests[1].body!['cursor'], 'old');
        expect(server.requests[2].body!.containsKey('cursor'), isFalse);
        expect(c.cursor, 'fresh');
        expect(c.error, isNull);
      },
    );

    test('G-R44: a second 410 in the same syncAll stops with a gone failure and a null cursor (repository)', () async {
      final repo = seededRepository();
      server.handler = (r, i) =>
          const FakeResponse(410, {'error': 'cursor expired', 'code': 'gone'});
      final outcome = (await repo.syncAll(cursor: 'old')).valueOrNull!;
      expect(server.requests, hasLength(2));
      expect(outcome.failure, isA<GoneFailure>());
      expect(outcome.cursor, isNull);
    });

    test('G-R45: 401 on /sync restores tokens once, overwrites tokens, upserts groups, then retries', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => switch (i) {
        0 => const FakeResponse(401, {
          'error': 'bad token',
          'code': 'unauthorized',
        }),
        1 => FakeResponse(200, [
          {
            'group': groupJson('group_family_care', name: 'Restored'),
            'token': 'fresh_fam',
          },
          {'group': groupJson('g_new', name: 'New'), 'token': 'fresh_new'},
        ]),
        _ => FakeResponse(200, page(cursor: 'after')),
      };
      await c.syncAll();

      expect(server.requests.map((r) => r.path), [
        '/sync',
        '/groups/restore',
        '/sync',
      ]);
      final restore = server.requests[1];
      expect(restore.method, 'POST');
      expect(restore.body, <String, dynamic>{});
      expect(restore.header('X-Device-Id'), FakeNmdServer.deviceId);
      expect(restore.header('Authorization'), isNull);
      expect(server.requests[2].body!['tokens'], {
        'group_family_care': 'fresh_fam',
        'g_new': 'fresh_new',
      });
      expect(c.getToken('g_new'), 'fresh_new');
      expect(c.groups.map((g) => g.name), ['Restored', 'New']);
      expect(c.cursor, 'after');
      expect(c.error, isNull);
    });

    test('G-R45: a 401 whose code is "unauthorized" (non-401 status) also triggers restore', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => switch (i) {
        0 => const FakeResponse(400, {'error': 'x', 'code': 'unauthorized'}),
        1 => const FakeResponse(200, <dynamic>[]),
        _ => FakeResponse(200, page(cursor: 'ok')),
      };
      await c.syncAll();
      expect(server.requests.map((r) => r.path), [
        '/sync',
        '/groups/restore',
        '/sync',
      ]);
    });

    test(
      'G-R45: restore never removes tokens or groups absent from its answer',
      () async {
        final c = GroupsController(apiClient: client);
        addTearDown(c.dispose);
        server.handler = (r, i) => switch (i) {
          0 => const FakeResponse(401, {'code': 'unauthorized'}),
          1 => const FakeResponse(200, {'groups': <dynamic>[]}),
          _ => FakeResponse(200, page(cursor: 'ok')),
        };
        await c.syncAll();
        expect(c.groups.map((g) => g.id), ['group_family_care']);
        expect(c.getToken('group_family_care'), 'token_family_care_sample');
      },
    );

    test('G-R45: a second 401 in the same syncAll is not retried again and is swallowed into error', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => switch (i) {
        1 => const FakeResponse(200, <dynamic>[]),
        _ => const FakeResponse(401, {'code': 'unauthorized', 'error': 'nope'}),
      };
      await c.syncAll();
      expect(server.requests.map((r) => r.path), [
        '/sync',
        '/groups/restore',
        '/sync',
      ]);
      expect(c.error, isNotNull);
    });

    test('G-R45: restoreTokens parses a bare list, {groups}, and {items}; missing token becomes empty', () async {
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
        final list = await client.restoreTokens();
        expect(list.single.group.id, 'g1');
        expect(list.single.token, 't1');
      }
      server.handler = (r, i) => FakeResponse(200, [
        {'group': groupJson('g1')},
      ]);
      expect((await client.restoreTokens()).single.token, '');
    });

    test('G-R46: a non-restorable sync error is swallowed: no throw, error set, isLoading false', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => const FakeResponse(500, {'error': 'down'});
      await c.syncAll();
      expect(c.error, contains('down'));
      expect(c.isLoading, isFalse);
      expect(server.requests, hasLength(1));
    });

    test('G-R46: syncAll reports failure to the caller instead of swallowing it (repository)', () async {
      final repo = seededRepository();
      server.handler = (r, i) => const FakeResponse(500, {'error': 'down'});
      final result = await repo.syncAll();
      expect(result.errorOrNull, isA<ServerFailure>());
    });

    test('G-R47: a sync page upserts groups/places/events/day sheets and applies tombstones', () async {
      final c = await emptyController();
      server.handler = (r, i) => FakeResponse(
        200,
        page(
          cursor: 'c',
          groups: [groupJson('g1'), groupJson('g2')],
          extra: {
            'places': [
              {'id': 'p1', 'groupId': 'g1', 'name': 'P1', 'address': 'A'},
              {'id': 'p2', 'groupId': 'g1', 'name': 'P2', 'address': 'A'},
            ],
            'events': [
              {
                'id': 'e1',
                'groupId': 'g1',
                'title': 'E1',
                'address': 'A',
                'startsAt': '2026-11-15T10:00:00Z',
                'endsAt': '2026-11-15T11:00:00Z',
              },
              {
                'id': 'e2',
                'groupId': 'g1',
                'title': 'E2',
                'address': 'A',
                'startsAt': '2026-11-15T12:00:00Z',
                'endsAt': '2026-11-15T13:00:00Z',
              },
            ],
            'daySheets': [
              {
                'groupId': 'g1',
                'date': '2026-11-15',
                'eventIds': ['e1'],
              },
            ],
          },
        ),
      );
      await c.syncAll();
      expect(c.groups.map((g) => g.id), ['g1', 'g2']);
      expect(c.getPlaces('g1').map((p) => p.id), ['p1', 'p2']);
      expect(c.getEvents('g1').map((e) => e.id), ['e1', 'e2']);
      expect(c.getDaySheet('g1', '2026-11-15')!.eventIds, ['e1']);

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
      await c.syncAll();
      expect(c.groups.map((g) => g.name), ['Renamed']);
      expect(c.getPlaces('g1').map((p) => p.name), ['P2b']);
      expect(c.getEvents('g1').map((e) => e.id), ['e2']);
    });

    test('G-R47: deletedGroupIds and revokedGroupIds remove group, token and selection', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => FakeResponse(
        200,
        page(
          cursor: 'c',
          extra: {
            'deletedGroupIds': ['group_family_care'],
          },
        ),
      );
      await c.syncAll();
      expect(c.groups, isEmpty);
      expect(c.getToken('group_family_care'), isNull);
      expect(c.selectedGroupId, isNull);
      expect(c.getEvents('group_family_care'), isEmpty);
    });

    test('G-R47: an id both tombstoned and upserted in the same page is re-added; events for unknown groups are stored', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => FakeResponse(
        200,
        page(
          cursor: 'c',
          groups: [groupJson('group_family_care', name: 'Back')],
          extra: {
            'deletedGroupIds': ['group_family_care'],
            'events': [
              {
                'id': 'x',
                'groupId': 'ghost',
                'title': 'T',
                'address': 'A',
                'startsAt': '2026-11-15T10:00:00Z',
                'endsAt': '2026-11-15T11:00:00Z',
              },
            ],
          },
        ),
      );
      await c.syncAll();
      expect(c.groups.single.name, 'Back');
      expect(c.getEvents('ghost'), hasLength(1));
    });

    test('G-R1: sync upserts an existing group in place and appends new ones (no sort)', () async {
      final c = GroupsController(apiClient: client);
      addTearDown(c.dispose);
      server.handler = (r, i) => FakeResponse(
        200,
        page(
          cursor: 'c',
          groups: [
            groupJson('zzz', name: 'Z'),
            groupJson('group_family_care', name: 'FC2'),
          ],
        ),
      );
      await c.syncAll();
      expect(c.groups.map((g) => g.id), ['group_family_care', 'zzz']);
      expect(c.groups.first.name, 'FC2');
    });

    test(
      'G-R48: a response without cursor resets the stored cursor to null',
      () async {
        final c = GroupsController(apiClient: client);
        addTearDown(c.dispose);
        server.handler = (r, i) =>
            FakeResponse(200, page(cursor: i == 0 ? 'keep' : null));
        await c.syncAll();
        expect(c.cursor, 'keep');
        await c.syncAll();
        expect(c.cursor, isNull);
      },
    );

    test(
      'G-R48: a response without cursor keeps the previous cursor (repository)',
      () async {
        final repo = seededRepository();
        server.handler = (r, i) =>
            FakeResponse(200, page(cursor: i == 0 ? 'keep' : null));
        final first = (await repo.syncAll()).valueOrNull!;
        final second = (await repo.syncAll(cursor: first.cursor)).valueOrNull!;
        expect(first.cursor, 'keep');
        expect(second.cursor, 'keep');
      },
    );

    test('G-R49: sync does not populate member lists', () async {
      final c = await emptyController();
      server.handler = (r, i) => FakeResponse(
        200,
        page(cursor: 'c', groups: [groupJson('g1', memberCount: 3)]),
      );
      await c.syncAll();
      expect(c.getMembers('g1'), isEmpty);
      expect(c.groups.single.memberCount, 3);
    });

    test(
      'G-R51: concurrent syncAll calls share one in-flight sync (repository)',
      () async {
        final repo = seededRepository();
        server.handler = (r, i) => FakeResponse(200, page(cursor: 'c'));
        await Future.wait([repo.syncAll(), repo.syncAll()]);
        expect(server.requests, hasLength(1));
      },
    );

    test('G-R53: tokens live only in the controller memory (a new controller starts without them)', () async {
      final c = await emptyController();
      server.handler = (r, i) =>
          FakeResponse(200, {'group': groupJson('g1'), 'token': 'tok'});
      await c.createGroup(name: 'x');
      expect(c.getToken('g1'), 'tok');
      final c2 = GroupsController(apiClient: client);
      addTearDown(c2.dispose);
      expect(c2.getToken('g1'), isNull);
    });
  });
}
