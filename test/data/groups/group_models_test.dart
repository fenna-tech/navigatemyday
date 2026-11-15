import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';

void main() {
  group('SharedGroup', () {
    test('reads camelCase keys', () {
      final g = SharedGroup.fromJson({
        'id': 'g',
        'name': 'N',
        'joinCode': 'ABC',
        'role': 'editor',
        'memberCount': 3,
        'changeSeq': 7,
      });
      expect(g.joinCode, 'ABC');
      expect(g.role, GroupRole.editor);
      expect((g.memberCount, g.changeSeq), (3, 7));
    });

    test('reads snake_case keys', () {
      final g = SharedGroup.fromJson({
        'id': 'g',
        'join_code': 'ZZ',
        'member_count': 4,
        'change_seq': 9,
      });
      expect((g.joinCode, g.memberCount, g.changeSeq), ('ZZ', 4, 9));
    });

    test('missing fields default; unknown role is viewer', () {
      final g = SharedGroup.fromJson({'role': 'admin'});
      expect(
        (g.id, g.name, g.joinCode, g.role, g.memberCount, g.changeSeq),
        ('', '', '', GroupRole.viewer, 1, 0),
      );
      expect(SharedGroup.fromJson({}).role, GroupRole.viewer);
    });

    test('a wrongly typed field throws TypeError', () {
      expect(() => SharedGroup.fromJson({'id': 5}), throwsA(isA<TypeError>()));
    });

    test('toJson uses camelCase and the role name', () {
      const g = SharedGroup(
        id: 'g',
        name: 'N',
        joinCode: 'C',
        role: GroupRole.owner,
        memberCount: 2,
        changeSeq: 1,
      );
      expect(g.toJson(), {
        'id': 'g',
        'name': 'N',
        'joinCode': 'C',
        'role': 'owner',
        'memberCount': 2,
        'changeSeq': 1,
      });
      expect(SharedGroup.fromJson(g.toJson()), g);
    });
  });

  group('GroupMember', () {
    test('accepts displayName, display_name and name; isMe and is_me', () {
      expect(GroupMember.fromJson({'displayName': 'A'}).displayName, 'A');
      expect(GroupMember.fromJson({'display_name': 'B'}).displayName, 'B');
      expect(GroupMember.fromJson({'name': 'C'}).displayName, 'C');
      expect(GroupMember.fromJson({'is_me': true}).isMe, isTrue);
      expect(GroupMember.fromJson({}).isMe, isFalse);
      expect(GroupMember.fromJson({'provider': 'google'}).provider, 'google');
    });
  });

  group('GroupEvent (G-R19, G-R20)', () {
    test('Z and offset times become UTC instants', () {
      final z = GroupEvent.fromJson({
        'startsAt': '2026-11-15T10:00:00Z',
        'endsAt': '2026-11-15T11:00:00Z',
      });
      expect(z.startsAt, DateTime.utc(2026, 11, 15, 10));
      expect(z.startsAt.isUtc, isTrue);
      final offset = GroupEvent.fromJson({
        'starts_at': '2026-11-15T10:00:00-05:00',
        'ends_at': '2026-11-15T11:00:00-05:00',
      });
      expect(offset.startsAt, DateTime.utc(2026, 11, 15, 15));
      expect(offset.startsAt.isUtc, isTrue);
    });

    test('an offset-less time is read as UTC, not device-local', () {
      final e = GroupEvent.fromJson({
        'startsAt': '2026-11-15T10:00:00',
        'endsAt': '2026-11-15T11:00:00',
      });
      expect(e.startsAt, DateTime.utc(2026, 11, 15, 10));
    });

    test('a missing, empty, non-string or unparsable time throws', () {
      for (final bad in [null, '', 'nope']) {
        expect(
          () => GroupEvent.fromJson({'startsAt': bad, 'endsAt': bad}),
          throwsFormatException,
        );
      }
      expect(
        () => GroupEvent.fromJson({'startsAt': 5, 'endsAt': 5}),
        throwsFormatException,
      );
    });

    test('toJson always writes UTC with a trailing Z', () {
      final e = GroupEvent(
        id: 'e',
        groupId: 'g',
        title: 't',
        address: 'a',
        startsAt: DateTime(2026, 11, 15, 10),
        endsAt: DateTime.utc(2026, 11, 15, 12),
      );
      final json = e.toJson();
      expect(json['startsAt'], endsWith('Z'));
      expect(
        json['startsAt'],
        DateTime(2026, 11, 15, 10).toUtc().toIso8601String(),
      );
      expect(json['endsAt'], '2026-11-15T12:00:00.000Z');
    });

    test('copyWith keeps the unchanged fields', () {
      final e = GroupEvent(
        id: 'e',
        groupId: 'g',
        title: 't',
        address: 'a',
        startsAt: DateTime.utc(2026),
        endsAt: DateTime.utc(2026, 1, 2),
      );
      final c = e.copyWith(title: 'new', address: null);
      expect((c.title, c.address, c.id), ('new', 'a', 'e'));
    });
  });

  group('GroupDaySheet', () {
    test('accepts eventIds and event_ids; non-lists are empty', () {
      expect(
        GroupDaySheet.fromJson({
          'eventIds': ['a', 'b'],
        }).eventIds,
        ['a', 'b'],
      );
      expect(
        GroupDaySheet.fromJson({
          'event_ids': ['c'],
          'group_id': 'g',
        }).groupId,
        'g',
      );
      expect(GroupDaySheet.fromJson({'eventIds': 'x'}).eventIds, isEmpty);
    });
  });

  group('SyncResponse', () {
    test('reads snake_case keys', () {
      final s = SyncResponse.fromJson({
        'has_more': true,
        'deleted_event_ids': ['x'],
        'deleted_group_ids': ['g'],
        'revoked_group_ids': ['r'],
        'deleted_place_ids': ['p'],
        'day_sheets': [
          {
            'group_id': 'g',
            'date': '2026-11-15',
            'event_ids': ['e'],
          },
        ],
      });
      expect(s.hasMore, isTrue);
      expect(s.deletedEventIds, ['x']);
      expect(s.deletedGroupIds, ['g']);
      expect(s.revokedGroupIds, ['r']);
      expect(s.deletedPlaceIds, ['p']);
      expect(s.daySheets.single.eventIds, ['e']);
    });

    test('an empty page has empty lists, no cursor and hasMore false', () {
      final s = SyncResponse.fromJson({});
      expect(s.cursor, isNull);
      expect(s.hasMore, isFalse);
      expect(s.groups, isEmpty);
      expect(s.events, isEmpty);
    });

    test('malformed rows are dropped and the rest kept (Q5)', () {
      final s = SyncResponse.fromJson({
        'groups': [
          {'id': 'g1'},
          'not a map',
          {'id': 7},
        ],
        'events': [
          {
            'id': 'good',
            'startsAt': '2026-11-15T10:00:00Z',
            'endsAt': '2026-11-15T11:00:00Z',
          },
          {'id': 'no-times'},
          {'id': 'bad', 'startsAt': 'x', 'endsAt': 'y'},
        ],
        'places': [
          {'id': 'p', 'name': 3},
          {'id': 'p2', 'name': 'ok'},
        ],
      });
      expect(s.groups.map((g) => g.id), ['g1']);
      expect(s.events.map((e) => e.id), ['good']);
      expect(s.places.map((p) => p.id), ['p2']);
    });

    test('non-list collections are treated as empty', () {
      final s = SyncResponse.fromJson({'groups': 'x', 'deletedGroupIds': 3});
      expect(s.groups, isEmpty);
      expect(s.deletedGroupIds, isEmpty);
    });

    test('toJson round-trips', () {
      final s = SyncResponse(
        cursor: 'c',
        groups: [
          const SharedGroup(
            id: 'g',
            name: 'n',
            joinCode: 'j',
            role: GroupRole.owner,
            memberCount: 1,
            changeSeq: 1,
          ),
        ],
        hasMore: true,
      );
      expect(SyncResponse.fromJson(s.toJson()), s);
    });
  });
}
