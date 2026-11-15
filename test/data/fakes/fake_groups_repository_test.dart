import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/result.dart';

void main() {
  final now = DateTime(2026, 11, 15, 9);
  late FakeGroupsRepository repo;

  setUp(() => repo = FakeGroupsRepository(clock: FixedClock(now)));

  T ok<T>(Result<T, AppFailure> r) {
    expect(r, isA<Ok<T, AppFailure>>(), reason: '$r');
    return (r as Ok<T, AppFailure>).value;
  }

  AppFailure err(Result<dynamic, AppFailure> r) {
    expect(r.isErr, isTrue, reason: '$r');
    return r.errorOrNull!;
  }

  group('seed (G-R36)', () {
    test(
      'Family Care, XK92P4, owner, 3 members, place, 2 events, day sheet',
      () async {
        final page = ok(await repo.sync());
        final g = page.groups.single;
        expect(
          (g.id, g.name, g.joinCode, g.role),
          (sampleGroupId, 'Family Care', 'XK92P4', GroupRole.owner),
        );
        expect(g.memberCount, isNull); // the server sends no count
        expect(page.places.single.name, 'Oak Clinic');
        expect(page.events.map((e) => e.title), [
          'Cardiology Checkup',
          'Pharmacy Pickup',
        ]);
        expect(page.daySheets.single.date, '2026-11-15');
        expect(page.daySheets.single.eventIds, [
          'event_cardiology',
          'event_pharmacy',
        ]);
        expect(ok(await repo.listMembers(sampleGroupId)), hasLength(3));
      },
    );

    test('event times are today at 10:00 local, as UTC instants', () async {
      final e = ok(await repo.sync()).events.first;
      expect(e.startsAt.isUtc, isTrue);
      expect(e.startsAt, DateTime(2026, 11, 15, 10).toUtc());
      expect(e.endsAt, DateTime(2026, 11, 15, 11, 30).toUtc());
    });

    test('empty() has no groups', () async {
      final empty = FakeGroupsRepository.empty();
      expect(ok(await empty.sync()).groups, isEmpty);
    });

    test('formatSheetDate pads to YYYY-MM-DD', () {
      expect(formatSheetDate(DateTime(2026, 1, 5)), '2026-01-05');
    });
  });

  group('groups', () {
    test(
      'createGroup appends an owned group with a 6-char code and one member',
      () async {
        final g = ok(await repo.createGroup(name: 'New'));
        expect((g.name, g.role, g.memberCount), ('New', GroupRole.owner, null));
        expect(g.joinCode, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
        expect(repo.groups.map((x) => x.id), [sampleGroupId, g.id]);
        expect(
          ok(await repo.listMembers(g.id)).single.displayName,
          'You (Owner)',
        );
      },
    );

    test(
      'joinGroup builds "Shared Group (CODE)" with the requested role',
      () async {
        final viewer = ok(await repo.joinGroup(code: 'abcd', asViewer: true));
        expect(
          (viewer.name, viewer.joinCode, viewer.role),
          (
            'Shared Group (abcd)',
            '',
            GroupRole.viewer,
          ), // no join code for non-owners
        );
        final editor = ok(await repo.joinGroup(code: 'WXYZ'));
        expect(editor.role, GroupRole.editor);
        expect(editor.id, isNot(viewer.id));
      },
    );

    test('updateGroup renames and rotates the code', () async {
      final renamed = ok(await repo.updateGroup(sampleGroupId, name: 'Fam'));
      expect((renamed.name, renamed.changeSeq), ('Fam', 2));
      final rotated = ok(
        await repo.updateGroup(sampleGroupId, rotateCode: true),
      );
      expect(rotated.joinCode, isNot('XK92P4'));
      expect(rotated.name, 'Fam');
    });

    test('deleteGroup and leaveGroup remove the group and its data', () async {
      ok(await repo.deleteGroup(sampleGroupId));
      expect(repo.groups, isEmpty);
      expect(ok(await repo.sync()).events, isEmpty);
      expect(
        err(await repo.listMembers(sampleGroupId)),
        isA<NotFoundFailure>(),
      );
      final g = ok(await repo.joinGroup(code: 'ABCD'));
      ok(await repo.leaveGroup(g.id));
      expect(repo.groups, isEmpty);
    });

    test('revokeMember removes the member', () async {
      ok(await repo.revokeMember(sampleGroupId, 'member_mom'));
      expect(
        ok(await repo.listMembers(sampleGroupId)).map((m) => m.id),
        isNot(contains('member_mom')),
      );
      expect(
        err(await repo.revokeMember(sampleGroupId, 'nobody')),
        isA<NotFoundFailure>(),
      );
      final joined = ok(await repo.joinGroup(code: 'ABCD'));
      // Like the server, only the owner may list members.
      expect(err(await repo.listMembers(joined.id)), isA<ForbiddenFailure>());
    });

    test('updateMyMember changes only my member', () async {
      final me = ok(
        await repo.updateMyMember(sampleGroupId, deviceName: 'Phone'),
      );
      expect((me.id, me.displayName), ('member_you', 'Phone'));
    });
  });

  group('places, events, day sheets', () {
    test('place create honors a given id', () async {
      final p = ok(
        await repo.createPlace(
          sampleGroupId,
          id: 'cid-1',
          name: 'H',
          address: 'A',
        ),
      );
      expect(p.id, 'cid-1');
    });

    test('place create, update, delete', () async {
      final p = ok(
        await repo.createPlace(sampleGroupId, name: 'Home', address: 'A'),
      );
      expect(ok(await repo.sync()).places.map((x) => x.id), contains(p.id));
      final u = ok(await repo.updatePlace(sampleGroupId, p.id, name: 'House'));
      expect((u.name, u.address), ('House', 'A'));
      ok(await repo.deletePlace(sampleGroupId, p.id));
      expect(
        err(await repo.deletePlace(sampleGroupId, p.id)),
        isA<NotFoundFailure>(),
      );
    });

    test('event create stores UTC, update and delete', () async {
      final e = ok(
        await repo.createEvent(
          sampleGroupId,
          title: 'Visit',
          address: 'A',
          startsAt: DateTime(2026, 11, 16, 9),
          endsAt: DateTime(2026, 11, 16, 10),
        ),
      );
      expect(e.startsAt.isUtc, isTrue);
      final u = ok(
        await repo.updateEvent(
          sampleGroupId,
          e.id,
          title: 'Visit 2',
          startsAt: DateTime(2026, 11, 16, 8),
        ),
      );
      expect(u.title, 'Visit 2');
      expect(u.address, 'A');
      expect(u.startsAt, DateTime(2026, 11, 16, 8).toUtc());
      ok(await repo.deleteEvent(sampleGroupId, e.id));
      expect(
        ok(await repo.sync()).events.map((x) => x.id),
        isNot(contains(e.id)),
      );
    });

    test(
      'putDaySheet replaces the sheet for that date; empty is allowed',
      () async {
        final sheet = ok(
          await repo.putDaySheet(sampleGroupId, '2026-11-15', []),
        );
        expect(sheet.eventIds, isEmpty);
        final page = ok(await repo.sync());
        expect(page.daySheets.single.eventIds, isEmpty);
        ok(
          await repo.putDaySheet(sampleGroupId, '2026-11-16', [
            'event_pharmacy',
          ]),
        );
        expect(ok(await repo.sync()).daySheets, hasLength(2));
      },
    );

    test('unknown groups fail with NotFound', () async {
      expect(
        err(await repo.createPlace('nope', name: 'x', address: 'y')),
        isA<NotFoundFailure>(),
      );
      expect(
        err(await repo.putDaySheet('nope', 'd', [])),
        isA<NotFoundFailure>(),
      );
    });
  });

  group('sync and failures', () {
    test(
      'syncAll returns the snapshot as one page with a new cursor each time',
      () async {
        final first = ok(await repo.syncAll());
        final second = ok(await repo.syncAll(cursor: first.cursor));
        expect(first.pages.single.groups.single.id, sampleGroupId);
        expect(first.failure, isNull);
        expect(second.cursor, isNot(first.cursor));
        expect(repo.syncCount, 2);
      },
    );

    test('failNextWith fails exactly one call', () async {
      repo.failNextWith(const AppFailure.offline());
      expect(err(await repo.syncAll()), isA<OfflineFailure>());
      expect(ok(await repo.syncAll()).pages, hasLength(1));
    });

    test(
      'restore and restoreIfEmpty need no network; checkHealth is true',
      () async {
        expect(ok(await repo.restore()), hasLength(1));
        expect(ok(await repo.restoreIfEmpty()), isEmpty);
        expect(await repo.checkHealth(), isTrue);
      },
    );
  });
}
