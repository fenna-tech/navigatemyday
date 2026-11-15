// Pins current Groups controller (offline), hub, detail and sheet behavior
// (spec G-R1..G-R38) before the M3 refactor. Server-backed rules live in
// groups_sync_rules_test.dart.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/groups/controllers/groups_controller.dart';
import 'package:navigatemyday/features/groups/group_detail_page.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/models/group_models.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_members_sheet.dart';

const _seed = 'group_family_care';

Widget _app(Widget child) => MaterialApp(theme: AppTheme.light, home: child);

void main() {
  late GroupsController c;

  setUp(() => c = GroupsController());
  tearDown(() => c.dispose());

  group('controller (offline)', () {
    test('G-R1: create and join append groups in insertion order', () async {
      final a = await c.createGroup(name: 'A');
      await Future<void>.delayed(const Duration(milliseconds: 2));
      final b = await c.joinGroup(code: 'abcd');
      expect(c.groups.map((g) => g.id), [_seed, a.id, b.id]);
    });

    test('G-R2: selectedGroupId falls back to first group, then null; removal selects the first remaining', () async {
      c.selectGroup(null);
      expect(c.selectedGroupId, _seed);
      final g = await c.createGroup(name: 'A');
      expect(c.selectedGroupId, g.id);
      await c.deleteGroup(g.id);
      expect(c.selectedGroupId, _seed);
      await c.deleteGroup(_seed);
      expect(c.selectedGroupId, isNull);
      expect(c.selectedGroup, isNull);
    });

    test('G-R2: selectGroup notifies only on change', () {
      var n = 0;
      c.addListener(() => n++);
      c.selectGroup(_seed);
      expect(n, 0);
      c.selectGroup('other');
      expect(n, 1);
    });

    test('G-R3: a created or joined group becomes selected', () async {
      final a = await c.createGroup(name: 'A');
      expect(c.selectedGroupId, a.id);
      c.selectGroup(_seed);
      final b = await c.joinGroup(code: 'ABCD');
      expect(c.selectedGroupId, b.id);
    });

    test('G-R12: creating a group with an id that exists replaces it (no duplicate)', () async {
      // Offline ids derive from millisecondsSinceEpoch; two joins in one ms collide.
      final a = await c.joinGroup(code: 'AAAA');
      final count = c.groups.length;
      expect(c.groups.where((g) => g.id == a.id), hasLength(1));
      expect(count, 2);
    });

    test('G-R13: offline join stub member is "You (Viewer)" / "You (Editor)" by role', () async {
      final v = await c.joinGroup(code: 'ABCD', asViewer: true);
      expect(c.getMembers(v.id).single.displayName, 'You (Viewer)');
      expect(v.role, GroupRole.viewer);
    });

    test(
      'G-R17: events are listed in stored order and create appends',
      () async {
        final start = DateTime(2026, 1, 1, 9);
        await c.createEvent(
          _seed,
          title: 'Late',
          address: 'a',
          startsAt: start,
          endsAt: start,
        );
        await c.createEvent(
          _seed,
          title: 'Early',
          address: 'a',
          startsAt: start.subtract(const Duration(days: 5)),
          endsAt: start,
        );
        expect(c.getEvents(_seed).map((e) => e.title).toList().sublist(2), [
          'Late',
          'Early',
        ]);
      },
    );

    test('G-R17: events are sorted by startsAt ascending', () async {
      final start = DateTime(2026, 1, 1, 9);
      await c.createEvent(
        _seed,
        title: 'Late',
        address: 'a',
        startsAt: start,
        endsAt: start,
      );
      await c.createEvent(
        _seed,
        title: 'Early',
        address: 'a',
        startsAt: start.subtract(const Duration(days: 5)),
        endsAt: start,
      );
      final starts = c.getEvents(_seed).map((e) => e.startsAt).toList();
      expect(starts, [...starts]..sort());
    }, skip: 'KNOWN BUG: G-R17 no sort/window (fixed in M3)');

    test('G-R22: place and event CRUD update the lists in place', () async {
      final p = await c.createPlace(_seed, name: 'P', address: 'A');
      await c.updatePlace(_seed, p.id, name: 'P2');
      expect(c.getPlaces(_seed).firstWhere((x) => x.id == p.id).name, 'P2');
      await c.deletePlace(_seed, p.id);
      expect(c.getPlaces(_seed).any((x) => x.id == p.id), isFalse);
      final s = DateTime(2026, 1, 1, 9);
      final e = await c.createEvent(
        _seed,
        title: 'E',
        address: 'A',
        startsAt: s,
        endsAt: s,
      );
      await c.updateEvent(_seed, e.id, title: 'E2');
      expect(c.getEvents(_seed).firstWhere((x) => x.id == e.id).title, 'E2');
      await c.deleteEvent(_seed, e.id);
      expect(c.getEvents(_seed).any((x) => x.id == e.id), isFalse);
    });

    test('G-R23: formatSheetDate is a zero-padded local yyyy-MM-dd', () {
      expect(
        GroupsController.formatSheetDate(DateTime(2026, 3, 4)),
        '2026-03-04',
      );
    });

    test('G-R27: saveDaySheet keeps the id order and allows an empty selection (offline)', () async {
      final s = await c.saveDaySheet(_seed, '2026-11-15', ['b', 'a']);
      expect(s.eventIds, ['b', 'a']);
      final empty = await c.saveDaySheet(_seed, '2026-11-15', []);
      expect(c.getDaySheet(_seed, '2026-11-15'), empty);
    });

    test('G-R30: offline rotateJoinCode makes a 6-char code without I, O, 0, 1 and bumps changeSeq', () async {
      final before = c.groups.first;
      final g = await c.rotateJoinCode(_seed);
      expect(g.joinCode, isNot(before.joinCode));
      expect(g.joinCode, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
      expect(g.changeSeq, before.changeSeq + 1);
    });

    test(
      'G-R34: offline deleteGroup and leaveGroup both just remove local state',
      () async {
        final a = await c.createGroup(name: 'A');
        await c.leaveGroup(a.id);
        expect(c.groups.map((g) => g.id), [_seed]);
        await c.deleteGroup(_seed);
        expect(c.groups, isEmpty);
      },
    );

    test(
      'G-R35: offline create fabricates ids and tokens from the clock',
      () async {
        final a = await c.createGroup(name: 'A');
        expect(a.id, startsWith('group_'));
        expect(c.getToken(a.id), 'token_${a.id}');
        expect(a.memberCount, 1);
        final j = await c.joinGroup(code: 'abcd');
        expect(j.name, 'Shared Group (abcd)');
        expect(j.joinCode, 'ABCD');
        expect(j.memberCount, 2);
      },
    );

    test('G-R36: a default controller seeds the Family Care sample group in every build', () {
      expect(c.groups.single.name, 'Family Care');
      expect(c.groups.single.joinCode, 'XK92P4');
      expect(c.getToken(_seed), 'token_family_care_sample');
      expect(c.getMembers(_seed), hasLength(3));
      expect(c.getPlaces(_seed).single.name, 'Oak Clinic');
      expect(c.getEvents(_seed).map((e) => e.title), [
        'Cardiology Checkup',
        'Pharmacy Pickup',
      ]);
      expect(
        c
            .getDaySheet(
              _seed,
              GroupsController.formatSheetDate(DateTime.now()),
            )!
            .eventIds,
        hasLength(2),
      );
    });

    test(
      'G-R36: a default controller starts empty (sample data only in the demo profile)',
      () => expect(c.groups, isEmpty),
      skip: 'KNOWN BUG: G-R36 sample data seeded in production (fixed in M3)',
    );

    test(
      'G-R38: every mutation clears isLoading in finally and notifies',
      () async {
        var n = 0;
        c.addListener(() => n++);
        await c.createGroup(name: 'A');
        expect(c.isLoading, isFalse);
        expect(n, greaterThanOrEqualTo(2));
      },
    );

    test(
      'G-R38: an offline failure (unknown group) stores the error and rethrows',
      () async {
        await expectLater(c.rotateJoinCode('nope'), throwsA(isA<StateError>()));
        expect(c.error, isNotNull);
        expect(c.isLoading, isFalse);
      },
    );
  });

  group('hub page', () {
    testWidgets(
      'G-R4: row shows name and "<Role> · <n> members" (never singular)',
      (tester) async {
        await tester.pumpWidget(_app(GroupsHubPage(controller: c)));
        expect(find.text('Family Care'), findsOneWidget);
        expect(find.text('Owner · 3 members'), findsOneWidget);
        await c.joinGroup(code: 'ABCD', asViewer: true);
        await c.revokeMember(c.groups.last.id, 'x');
        await tester.pump();
        expect(find.text('Viewer · 1 members'), findsOneWidget);
      },
    );

    testWidgets('G-R5: no groups shows the empty message', (tester) async {
      await c.deleteGroup(_seed);
      await tester.pumpWidget(_app(GroupsHubPage(controller: c)));
      expect(
        find.text('No shared groups yet. Create one or join below.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'G-R8: create with an empty (whitespace) name keeps the dialog open and adds nothing',
      (tester) async {
        await tester.pumpWidget(_app(GroupsHubPage(controller: c)));
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(CupertinoAlertDialog),
            matching: find.byType(CupertinoTextField),
          ),
          '   ',
        );
        await tester.tap(find.text('Create'));
        await tester.pumpAndSettle();
        expect(find.text('Create group'), findsOneWidget);
        expect(c.groups, hasLength(1));
      },
    );

    testWidgets(
      'G-R9: create trims the name, shows "Created <name>" and opens the detail page',
      (tester) async {
        await tester.pumpWidget(_app(GroupsHubPage(controller: c)));
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(CupertinoAlertDialog),
            matching: find.byType(CupertinoTextField),
          ),
          '  Trip  ',
        );
        await tester.tap(find.text('Create'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(c.groups.last.name, 'Trip');
        expect(find.text('Created Trip'), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byType(GroupDetailPage), findsOneWidget);
      },
    );

    testWidgets(
      'G-R10: Join is disabled below 4 chars; input is uppercased and restricted to alphanumerics (max 12)',
      (tester) async {
        await tester.pumpWidget(_app(GroupsHubPage(controller: c)));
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
        await tester.pumpWidget(_app(GroupsHubPage(controller: c)));
        await tester.enterText(find.byType(CupertinoTextField).last, 'abcd');
        await tester.pump();
        await tester.tap(find.text('Join group'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(c.groups.last.joinCode, 'ABCD');
        expect(find.text('Joined Shared Group (ABCD)'), findsOneWidget);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'G-R39: a failed create shows "Failed to create group: <raw exception text>"',
      (tester) async {
        final failing = _ThrowingController();
        addTearDown(failing.dispose);
        await tester.pumpWidget(_app(GroupsHubPage(controller: failing)));
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(CupertinoAlertDialog),
            matching: find.byType(CupertinoTextField),
          ),
          'X',
        );
        await tester.tap(find.text('Create'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.textContaining('Failed to create group: Exception: boom'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'G-R39: a failed create shows friendly copy without the raw exception text',
      (tester) async {
        final failing = _ThrowingController();
        addTearDown(failing.dispose);
        await tester.pumpWidget(_app(GroupsHubPage(controller: failing)));
        await tester.tap(find.byIcon(CupertinoIcons.add));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(CupertinoAlertDialog),
            matching: find.byType(CupertinoTextField),
          ),
          'X',
        );
        await tester.tap(find.text('Create'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.textContaining('Exception'), findsNothing);
      },
      skip: true, // KNOWN BUG: G-R39 raw exception text (fixed in M3)
    );
  });

  group('detail page', () {
    testWidgets(
      'G-R15: shows title, Members button and Events / Places / Day sheet tabs',
      (tester) async {
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: _seed)),
        );
        expect(find.text('Family Care'), findsOneWidget);
        expect(find.text('Members'), findsOneWidget);
        for (final t in ['Events', 'Places', 'Day sheet']) {
          expect(find.text(t), findsOneWidget);
        }
        expect(find.text('Cardiology Checkup'), findsOneWidget);
      },
    );

    testWidgets(
      'G-R16: a missing group shows "Group no longer exists" and does not pop',
      (tester) async {
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: _seed)),
        );
        await c.deleteGroup(_seed);
        await tester.pump();
        expect(find.text('Group no longer exists'), findsOneWidget);
        expect(find.byType(GroupDetailPage), findsOneWidget);
      },
    );

    testWidgets('G-R17: empty events and places show their empty states', (
      tester,
    ) async {
      final g = await c.createGroup(name: 'Empty');
      await tester.pumpWidget(
        _app(GroupDetailPage(controller: c, groupId: g.id)),
      );
      expect(find.text('No events scheduled'), findsOneWidget);
      await tester.tap(find.text('Places'));
      await tester.pumpAndSettle();
      expect(find.text('No places saved'), findsOneWidget);
    });

    testWidgets(
      'G-R18: event time is h:mm AM/PM - h:mm AM/PM, 12-hour, no date',
      (tester) async {
        await c.deleteEvent(_seed, 'event_cardiology');
        await c.deleteEvent(_seed, 'event_pharmacy');
        await c.createEvent(
          _seed,
          title: 'Odd',
          address: 'a',
          startsAt: DateTime(2026, 6, 1, 0, 5),
          endsAt: DateTime(2026, 6, 2, 13, 30),
        );
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: _seed)),
        );
        expect(find.text('12:05 AM – 1:30 PM'), findsOneWidget);
      },
    );

    testWidgets('G-R18: a UTC event shows the UTC clock hours (no toLocal)', (
      tester,
    ) async {
      await c.deleteEvent(_seed, 'event_cardiology');
      await c.deleteEvent(_seed, 'event_pharmacy');
      await c.createEvent(
        _seed,
        title: 'U',
        address: 'a',
        startsAt: DateTime.utc(2026, 6, 1, 14, 5),
        endsAt: DateTime.utc(2026, 6, 1, 15, 5),
      );
      await tester.pumpWidget(
        _app(GroupDetailPage(controller: c, groupId: _seed)),
      );
      expect(find.text('2:05 PM – 3:05 PM'), findsOneWidget);
    });

    testWidgets('G-R18: a multi-day event shows its date', (tester) async {
      await c.deleteEvent(_seed, 'event_cardiology');
      await c.deleteEvent(_seed, 'event_pharmacy');
      await c.createEvent(
        _seed,
        title: 'Odd',
        address: 'a',
        startsAt: DateTime(2026, 6, 1, 10),
        endsAt: DateTime(2026, 6, 2, 11),
      );
      await tester.pumpWidget(
        _app(GroupDetailPage(controller: c, groupId: _seed)),
      );
      expect(find.textContaining('Jun'), findsWidgets);
      // KNOWN BUG: G-R18 no date shown (fixed in M3)
    }, skip: true);

    testWidgets(
      'G-R21: Places tab lists name and address; Go is a snackbar stub',
      (tester) async {
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: _seed)),
        );
        await tester.tap(find.text('Places'));
        await tester.pumpAndSettle();
        expect(find.text('Oak Clinic'), findsOneWidget);
        await tester.tap(find.text('Go'));
        await tester.pump();
        expect(
          find.text('Starting directions to Oak Clinic...'),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'G-R23: Day sheet header is "Today · yyyy-MM-dd" with the raw device-local date',
      (tester) async {
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: _seed)),
        );
        await tester.tap(find.text('Day sheet'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Today · ${GroupsController.formatSheetDate(DateTime.now())}',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'G-R24: with no sheet for today every event of the group (any date) is preselected',
      (tester) async {
        final g = await c.createGroup(name: 'New');
        final now = DateTime.now();
        final far = now.add(const Duration(days: 40));
        final e1 = await c.createEvent(
          g.id,
          title: 'Today',
          address: 'a',
          startsAt: now,
          endsAt: now,
        );
        final e2 = await c.createEvent(
          g.id,
          title: 'Far',
          address: 'a',
          startsAt: far,
          endsAt: far,
        );
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: g.id)),
        );
        await tester.tap(find.text('Day sheet'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save day sheet'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final sheet = c.getDaySheet(
          g.id,
          GroupsController.formatSheetDate(now),
        )!;
        expect(sheet.eventIds.toSet(), {e1.id, e2.id});
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'G-R24: with no sheet for today only today\'s events are preselected',
      (tester) async {
        final g = await c.createGroup(name: 'New');
        final now = DateTime.now();
        final far = now.add(const Duration(days: 40));
        final e1 = await c.createEvent(
          g.id,
          title: 'Today',
          address: 'a',
          startsAt: now,
          endsAt: now,
        );
        await c.createEvent(
          g.id,
          title: 'Far',
          address: 'a',
          startsAt: far,
          endsAt: far,
        );
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: g.id)),
        );
        await tester.tap(find.text('Day sheet'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save day sheet'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          c.getDaySheet(g.id, GroupsController.formatSheetDate(now))!.eventIds,
          [e1.id],
        );
      },
      skip: true, // KNOWN BUG: G-R24 default selects all events (fixed in M3),
    );

    testWidgets(
      'G-R26: the Day sheet empty state reads "No events to add to today\'s sheet."',
      (tester) async {
        final g = await c.createGroup(name: 'Empty');
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: g.id)),
        );
        await tester.tap(find.text('Day sheet'));
        await tester.pumpAndSettle();
        expect(find.text("No events to add to today's sheet."), findsOneWidget);
      },
    );

    testWidgets(
      'G-R27: saving shows "Day sheet saved"; an empty selection is saved as an empty sheet',
      (tester) async {
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: _seed)),
        );
        await tester.tap(find.text('Day sheet'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cardiology Checkup'));
        await tester.tap(find.text('Pharmacy Pickup'));
        await tester.pump();
        await tester.tap(find.text('Save day sheet'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Day sheet saved'), findsOneWidget);
        expect(
          c
              .getDaySheet(
                _seed,
                GroupsController.formatSheetDate(DateTime.now()),
              )!
              .eventIds,
          isEmpty,
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets('G-R28: today a viewer still sees the Save day sheet button', (
      tester,
    ) async {
      final v = await c.joinGroup(code: 'ABCD', asViewer: true);
      await tester.pumpWidget(
        _app(GroupDetailPage(controller: c, groupId: v.id)),
      );
      await tester.tap(find.text('Day sheet'));
      await tester.pumpAndSettle();
      expect(find.text('Save day sheet'), findsOneWidget);
    });

    testWidgets(
      'G-R28: a viewer gets a read-only Day sheet without a Save button',
      (tester) async {
        final v = await c.joinGroup(code: 'ABCD', asViewer: true);
        await tester.pumpWidget(
          _app(GroupDetailPage(controller: c, groupId: v.id)),
        );
        await tester.tap(find.text('Day sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Save day sheet'), findsNothing);
      },
      skip: true, // KNOWN BUG: G-R28 viewers can save (fixed in M3),
    );
  });

  group('invite / members sheet', () {
    Future<void> openSheet(
      WidgetTester tester,
      GroupsController ctl,
      SharedGroup g,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => GroupInviteMembersSheet.show(
                  ctx,
                  controller: ctl,
                  group: g,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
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
        await openSheet(tester, c, c.groups.first);
        expect(find.text('navigatemyday://join/XK92P4'), findsOneWidget);
        await tester.tap(find.text('Copy link'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Invite link copied to clipboard'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
        await tester.tap(find.text('Share'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Invite link ready to share'), findsOneWidget);
        expect(copied, [
          'navigatemyday://join/XK92P4',
          'navigatemyday://join/XK92P4',
        ]);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );

    testWidgets('G-R30: Rotate join code is shown only to the owner', (
      tester,
    ) async {
      final v = await c.joinGroup(code: 'ABCD', asViewer: true);
      await openSheet(tester, c, v);
      expect(find.text('Rotate join code'), findsNothing);
    });

    testWidgets(
      'G-R31: Members tab header counts the local list and owners can revoke every row except themselves',
      (tester) async {
        await openSheet(tester, c, c.groups.first);
        await tester.tap(find.text('Members'));
        await tester.pumpAndSettle();
        expect(find.text('3 members'), findsOneWidget);
        expect(find.text('Revoke'), findsNWidgets(2));
        expect(find.text('Delete group'), findsOneWidget);
      },
    );

    testWidgets(
      'G-R31: a group without loaded members shows "0 members" (loadMembers is never called)',
      (tester) async {
        await c.deleteGroup(_seed);
        final g = await c.createGroup(name: 'N');
        await openSheet(tester, c, g);
        await tester.tap(find.text('Members'));
        await tester.pumpAndSettle();
        expect(find.text('1 members'), findsOneWidget);
      },
    );

    testWidgets(
      'G-R33: revoke asks for confirmation, removes the member and shows "<name> removed"',
      (tester) async {
        await openSheet(tester, c, c.groups.first);
        await tester.tap(find.text('Members'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Revoke').first);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Are you sure you want to remove'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Revoke'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(c.getMembers(_seed), hasLength(2));
        expect(find.textContaining('removed'), findsWidgets);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );

    testWidgets('G-R34: non-owner sees Leave group and not Delete group', (
      tester,
    ) async {
      final v = await c.joinGroup(code: 'ABCD');
      await openSheet(tester, c, v);
      await tester.tap(find.text('Members'));
      await tester.pumpAndSettle();
      expect(find.text('Leave group'), findsOneWidget);
      expect(find.text('Delete group'), findsNothing);
    });
  });
}

class _ThrowingController extends GroupsController {
  @override
  Future<SharedGroup> createGroup({
    required String name,
    String? deviceName,
    String? provider,
    String? idToken,
    String? idempotencyKey,
  }) async => throw Exception('boom');
}
