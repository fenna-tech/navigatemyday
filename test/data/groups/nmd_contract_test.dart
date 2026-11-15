// The repository against the server's own sample answers
// (test/fixtures/nmd_contract, copied from docs/integrations/fenna-api-
// structure.md) and the request shapes the contract requires.
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/groups/nmd_groups_repository.dart';

import '../../features/groups/support/fake_nmd_server.dart';
import '../../fixtures/nmd_contract/nmd_contract_fixtures.dart';

const g = 'a1b2c3d4-e5f6-4789-abcd-0123456789ef';
const uuid = r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';

void main() {
  late FakeNmdServer server;
  late FakeSecureStore store;
  late NmdGroupsRepository repo;

  setUp(() async {
    server = await FakeNmdServer.start();
    store = FakeSecureStore({'nmd.token.$g': 'tok1'});
    repo = server.newRepository(store: store);
  });

  tearDown(() async {
    repo.close();
    await server.close();
  });

  void answer(String fixture, [int status = 200]) =>
      server.handler = (r, i) => FakeResponse(status, contractFixture(fixture));

  AppFailure failureOf(dynamic r) => (r.errorOrNull as AppFailure?)!;

  group('answers', () {
    test('sync.json: rows, tombstones, revoked, coordinates', () async {
      answer('sync.json');
      final outcome = (await repo.syncAll()).valueOrNull!;
      final page = outcome.pages.single;
      expect(page.cursor, 'MTU4');
      expect(page.groups.single.joinCode, 'K7M4P9');
      expect(page.groups.single.role, GroupRole.owner);
      expect(page.groups.single.memberCount, isNull);
      expect(page.places.single.lat, 38.897096);
      expect(page.places.single.lng, -77.006332);
      expect(page.events.single.startsAt, DateTime.utc(2026, 11, 16, 13, 30));
      expect(page.events.single.lat, 38.897096);
      expect(page.daySheets.single.eventIds, [
        '66666666-7777-4888-8999-aaaaaaaaaaaa',
      ]);
      expect(page.deletedPlaceIds, ['bbbbbbbb-cccc-4ddd-8eee-ffffffffffff']);
      expect(page.deletedGroupIds, isEmpty);
      expect(page.revokedGroupIds, ['f9e8d7c6-b5a4-4321-9876-fedcba987654']);
    });

    test('revoked group: token deleted and dropped from later pages', () async {
      store = FakeSecureStore({
        'nmd.token.f9e8d7c6-b5a4-4321-9876-fedcba987654': 'x',
        'nmd.token.$g': 'tok1',
      });
      repo = server.newRepository(store: store);
      server.handler = (r, i) => i == 0
          ? FakeResponse(200, {
              ...(contractFixture('sync.json') as Map<String, dynamic>),
              'hasMore': true,
            })
          : FakeResponse(200, {'cursor': 'z'});
      await repo.syncAll();
      expect(
        store.values.containsKey(
          'nmd.token.f9e8d7c6-b5a4-4321-9876-fedcba987654',
        ),
        isFalse,
      );
      expect(server.requests[1].body!['tokens'], {g: 'tok1'});
    });

    test('create_group.json: group, token stored, string changeSeq, no memberCount', () async {
      store = FakeSecureStore();
      repo = server.newRepository(store: store);
      answer('create_group.json', 201);
      final group = (await repo.createGroup(name: 'Family Trip')).valueOrNull!;
      expect((group.id, group.joinCode, group.changeSeq), (g, 'K7M4P9', 101));
      expect(group.memberCount, isNull);
      expect(store.values['nmd.token.$g'], startsWith('r9Kp2v'));
    });

    test('join_group.json: an editor gets no join code', () async {
      answer('join_group.json');
      final group = (await repo.joinGroup(code: 'K7M4P9')).valueOrNull!;
      expect(
        (group.role, group.joinCode, group.changeSeq),
        (GroupRole.editor, '', 105),
      );
    });

    test(
      'restore.json: memberships are parsed and every token stored',
      () async {
        store = FakeSecureStore();
        repo = server.newRepository(store: store);
        answer('restore.json');
        final groups = (await repo.restore()).valueOrNull!;
        expect(groups.single.id, g);
        expect(store.values['nmd.token.$g'], startsWith('z8Xc5v'));
      },
    );

    test('restore.json recovers a 401 on a group call', () async {
      server.handler = (r, i) {
        if (r.path == '/groups/restore') {
          return FakeResponse(200, contractFixture('restore.json'));
        }
        return r.header('Authorization')!.startsWith('Bearer z8Xc')
            ? FakeResponse(200, contractFixture('members.json'))
            : const FakeResponse(401);
      };
      expect((await repo.listMembers(g)).isOk, isTrue);
    });

    test('members.json: memberId, name, account, joinedAt, isYou', () async {
      answer('members.json');
      final members = (await repo.listMembers(g)).valueOrNull!;
      expect(members[0].id, '44444444-5555-4666-8777-888888888888');
      expect(members[0].displayName, "Alex's iPhone");
      expect(members[0].isMe, isTrue);
      expect(members[0].provider, isNull);
      expect(members[0].email, isNull);
      expect(members[0].joinedAt, DateTime.utc(2026, 11, 15, 9));
      expect(members[1].role, GroupRole.editor);
      expect(members[1].isMe, isFalse);
      expect(members[1].provider, 'google');
      expect(members[1].email, 'sam@example.com');
    });

    test('revoke uses the memberId from the list', () async {
      answer('members.json');
      final members = (await repo.listMembers(g)).valueOrNull!;
      answer('ok.json');
      await repo.revokeMember(g, members[1].id);
      expect(
        server.requests.last.path,
        '/groups/$g/members/99999999-aaaa-4bbb-8ccc-dddddddddddd',
      );
    });

    test('member_me.json', () async {
      answer('member_me.json');
      final me = (await repo.updateMyMember(g, deviceName: 'x')).valueOrNull!;
      expect(
        (me.displayName, me.provider, me.isMe),
        ("Sam's iPhone 16", 'microsoft', true),
      );
    });

    test('place.json, event.json, day_sheet.json, group_patch.json', () async {
      answer('place.json', 201);
      expect(
        (await repo.createPlace(
          g,
          name: 'Union Station',
          address: 'a',
        )).valueOrNull!.lat,
        38.897096,
      );
      answer('event.json', 201);
      final e = (await repo.updateEvent(
        g,
        '66666666-7777-4888-8999-aaaaaaaaaaaa',
        title: 'x',
      )).valueOrNull!;
      expect(e.endsAt, DateTime.utc(2026, 11, 16, 15));
      answer('day_sheet.json');
      expect(
        (await repo.putDaySheet(g, '2026-11-16', ['x'])).valueOrNull!.date,
        '2026-11-16',
      );
      answer('group_patch.json');
      final patched = (await repo.updateGroup(
        g,
        rotateCode: true,
      )).valueOrNull!;
      expect((patched.joinCode, patched.changeSeq), ('W3Q8R2', 112));
    });

    test('a place without coordinates has null lat/lng', () {
      final p = GroupPlace.fromJson({'id': 'p', 'lat': null, 'lng': null});
      expect((p.lat, p.lng), (null, null));
    });
  });

  group('requests', () {
    test(
      'create and join send deviceName (trimmed to 60) per the contract',
      () async {
        repo = server.newRepository(
          store: store,
          deviceName: () => '  ${'A' * 80}  ',
        );
        answer('create_group.json', 201);
        await repo.createGroup(name: ' Family Trip ');
        expect(server.requests.last.body, {
          'name': 'Family Trip',
          'deviceName': 'A' * 60,
        });
        answer('join_group.json');
        await repo.joinGroup(code: 'K7M4P9', asViewer: true);
        expect(server.requests.last.body, {
          'code': 'K7M4P9',
          'asViewer': true,
          'deviceName': 'A' * 60,
        });
      },
    );

    test('the default device name is non-empty and at most 60 characters', () {
      expect(defaultDeviceName(), isNotEmpty);
      expect(defaultDeviceName().length, lessThanOrEqualTo(60));
    });

    test('place and event creates always send a client UUID id', () async {
      answer('place.json', 201);
      await repo.createPlace(g, name: 'P', address: 'A');
      expect(server.requests.last.body!['id'], matches(uuid));
      answer('event.json', 201);
      await repo.createEvent(
        g,
        title: 'T',
        address: 'A',
        startsAt: DateTime.utc(2026),
        endsAt: DateTime.utc(2026),
      );
      expect(server.requests.last.body!['id'], matches(uuid));
      expect(server.requests.last.body!['startsAt'], endsWith('Z'));
    });

    test('a supplied id is used when it is a UUID', () async {
      answer('place.json', 201);
      await repo.createPlace(
        g,
        id: '11111111-2222-4333-8444-555555555555',
        name: 'P',
        address: 'A',
      );
      expect(
        server.requests.last.body!['id'],
        '11111111-2222-4333-8444-555555555555',
      );
    });

    test('a 401 retry after restore uses a fresh Idempotency-Key', () async {
      server.handler = (r, i) {
        if (r.path == '/groups/restore') {
          return FakeResponse(200, contractFixture('restore.json'));
        }
        return r.header('Authorization')!.startsWith('Bearer z8Xc')
            ? FakeResponse(201, contractFixture('place.json'))
            : const FakeResponse(401);
      };
      await repo.createPlace(g, name: 'P', address: 'A');
      final posts = server.requests
          .where((r) => r.path.endsWith('/places'))
          .toList();
      expect(posts, hasLength(2));
      expect(
        posts[1].header('Idempotency-Key'),
        isNot(posts[0].header('Idempotency-Key')),
      );
      expect(posts[1].body!['id'], posts[0].body!['id']); // same client id
    });
  });

  group('validation before any request (BadRequestFailure)', () {
    final long = 'x' * 121;
    final longAddress = 'x' * 401;
    final cases = <String, Future<dynamic> Function()>{
      'blank group name': () => repo.createGroup(name: '   '),
      'long group name': () => repo.createGroup(name: long),
      'short join code': () => repo.joinGroup(code: 'ABC'),
      'long join code': () => repo.joinGroup(code: 'A' * 21),
      'long rename': () => repo.updateGroup(g, name: long),
      'blank place name': () => repo.createPlace(g, name: '', address: 'a'),
      'long place address': () =>
          repo.createPlace(g, name: 'n', address: longAddress),
      'non-UUID place id': () =>
          repo.createPlace(g, id: 'cid', name: 'n', address: 'a'),
      'long place update': () => repo.updatePlace(g, 'p', address: longAddress),
      'long event title': () => repo.createEvent(
        g,
        title: long,
        address: 'a',
        startsAt: DateTime.utc(2026),
        endsAt: DateTime.utc(2026),
      ),
      'non-UUID event id': () => repo.createEvent(
        g,
        id: 'cid',
        title: 't',
        address: 'a',
        startsAt: DateTime.utc(2026),
        endsAt: DateTime.utc(2026),
      ),
      'endsAt before startsAt': () => repo.createEvent(
        g,
        title: 't',
        address: 'a',
        startsAt: DateTime.utc(2026, 1, 2),
        endsAt: DateTime.utc(2026, 1, 1),
      ),
      'update with reversed times': () => repo.updateEvent(
        g,
        'e',
        startsAt: DateTime.utc(2026, 1, 2),
        endsAt: DateTime.utc(2026, 1, 1),
      ),
    };
    for (final entry in cases.entries) {
      test(entry.key, () async {
        expect(failureOf(await entry.value()), isA<BadRequestFailure>());
        expect(server.requests, isEmpty);
      });
    }

    test('limits are inclusive: 120, 400, 4 and 20 characters pass', () async {
      server.handler = (r, i) =>
          FakeResponse(200, contractFixture('place.json'));
      expect(
        (await repo.createPlace(g, name: 'x' * 120, address: 'x' * 400)).isOk,
        isTrue,
      );
      answer('join_group.json');
      expect((await repo.joinGroup(code: 'ABCD')).isOk, isTrue);
      expect((await repo.joinGroup(code: 'A' * 20)).isOk, isTrue);
      answer('event.json');
      expect(
        (await repo.createEvent(
          g,
          title: 't',
          address: 'a',
          startsAt: DateTime.utc(2026),
          endsAt: DateTime.utc(2026),
        )).isOk,
        isTrue,
      );
    });
  });
}
