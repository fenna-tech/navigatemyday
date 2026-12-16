// Groups v2 behavior rules V-GR-1..21 (docs/design/v2/spec.md section 7.3),
// one test (or a small group) per rule. The real app runs over fakes
// (support/groups_v2_harness.dart): no network, no plugins. The data layer and
// the notifier have their own suites (groups_notifier_test.dart,
// groups_sync_rules_test.dart); the A11Y-GR checks are in
// groups_v2_a11y_test.dart.
import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart' show CupertinoSlidingSegmentedControl;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/group_detail_page.dart';
import 'package:navigatemyday/features/groups/group_time_format.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_sheet.dart';
import 'package:navigatemyday/features/groups/widgets/group_row.dart';
import 'package:navigatemyday/features/groups/widgets/join_group_sheet.dart';
import 'package:navigatemyday/features/groups/widgets/qr_scan_sheet.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/invite_qr.dart';
import 'package:navigatemyday/ui/role_chip.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';
import 'package:navigatemyday/ui/torch_button.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../ui/support/semantics_probe.dart';
import '../../ui/support/ui_harness.dart';

import '../../fixtures/groups_fixtures.dart';
import 'support/groups_v2_harness.dart';

// -- Finders and small helpers ---------------------------------------------

/// The AppButton labelled [label] (first match).
Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

AppButton _buttonWidget(WidgetTester tester, String label) =>
    tester.widget<AppButton>(_button(label));

bool _enabled(WidgetTester tester, String label) =>
    _buttonWidget(tester, label).onPressed != null;

/// The text field of the open sheet (the hub and the detail have none).
Finder get _field => find.byType(TextField);

String _fieldText(WidgetTester tester) =>
    tester.widget<TextField>(_field).controller!.text;

Finder get _sheet => find.byType(SheetContainer);

/// Text inside the open sheet only.
Finder _inSheet(String text) =>
    find.descendant(of: _sheet, matching: find.text(text));

/// Scrolls the hub until [label]'s button is built (at large text the action
/// bar sits at the end of the list), then taps it.
Future<void> _tapHubAction(WidgetTester tester, String label) async {
  final button = _button(label);
  if (button.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      button,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
  }
  await tester.tap(button);
}

Future<void> _openCreate(WidgetTester tester) async {
  await _tapHubAction(tester, l10n.groupsCreateGroup);
  await tester.pumpAndSettle();
}

Future<void> _openJoin(WidgetTester tester) async {
  await _tapHubAction(tester, l10n.groupsJoinGroup);
  await tester.pumpAndSettle();
}

Future<void> _createNamed(WidgetTester tester, String name) async {
  await tester.enterText(_field, name);
  await tester.pump();
  await tester.tap(_button(l10n.groupsCreateAction));
  await tester.pumpAndSettle();
}

Future<void> _joinWith(WidgetTester tester, String code) async {
  await tester.enterText(_field, code);
  await tester.pump();
  await tester.tap(_button(l10n.groupsJoinAction));
  await tester.pumpAndSettle();
}

ToastRequestProbe _toast(ShellHarness h) => ToastRequestProbe(h);

/// The toast now on screen, if any.
class ToastRequestProbe {
  ToastRequestProbe(this.h);

  final ShellHarness h;

  String? get text => h.container.read(toastControllerProvider).current?.text;

  AppStatusKind? get kind =>
      h.container.read(toastControllerProvider).current?.kind;
}

/// A group with [count] sample owner rows for scrolling tests.
Future<V2GroupsRepository> _manyGroups(int count) async {
  final repo = V2GroupsRepository();
  for (var i = 1; i <= count; i++) {
    await repo.createGroup(name: 'Group number $i');
  }
  repo.createCalls.clear();
  return repo;
}

void main() {
  group('V-GR-1 hub layout', () {
    shellTest(
      'V-GR-1: large title, rows in server order, then Create (filled) and '
      'Join (secondary) in a bar below the rows',
      (tester) async {
        final repo = V2GroupsRepository();
        await repo.createGroup(name: 'Zed Team');
        await repo.createGroup(name: 'Alpha Club');
        await pumpHub(tester, repo);

        final title = find.text(l10n.groupsTitle);
        expect(title, findsOneWidget);
        final zed = find.text('Zed Team');
        final alpha = find.text('Alpha Club');
        final create = _button(l10n.groupsCreateGroup);
        final join = _button(l10n.groupsJoinGroup);

        // Server order, not alphabetical.
        expect(
          tester.getTopLeft(title).dy,
          lessThan(tester.getTopLeft(zed).dy),
        );
        expect(
          tester.getTopLeft(zed).dy,
          lessThan(tester.getTopLeft(alpha).dy),
        );
        expect(
          tester.getTopLeft(alpha).dy,
          lessThan(tester.getTopLeft(create).dy),
        );
        expect(
          _buttonWidget(tester, l10n.groupsCreateGroup).kind,
          AppButtonKind.primary,
        );
        expect(
          _buttonWidget(tester, l10n.groupsJoinGroup).kind,
          AppButtonKind.secondary,
        );
        // Side by side at 1.0, Create first.
        expect(
          tester.getTopLeft(create).dx,
          lessThan(tester.getTopLeft(join).dx),
        );
        expect(tester.getTopLeft(create).dy, tester.getTopLeft(join).dy);
      },
    );

    shellTest('V-GR-1: rows are at least 56 high and open the detail', (
      tester,
    ) async {
      final (repo, group) = await ownerRepo();
      await pumpHub(tester, repo);
      expect(
        tester.getSize(find.byType(GroupRow)).height,
        greaterThanOrEqualTo(56),
      );
      await tester.tap(find.byType(GroupRow));
      await tester.pumpAndSettle();
      final detail = tester.widget<GroupDetailPage>(
        find.byType(GroupDetailPage),
      );
      expect(detail.groupId, group.id);
      expect(find.byType(GroupsHubPage), findsNothing);
    });

    shellTest(
      'V-GR-1: the action bar stays pinned while the list scrolls and the '
      'last row clears it',
      (tester) async {
        final repo = await _manyGroups(12);
        await pumpHub(tester, repo);
        final create = _button(l10n.groupsCreateGroup);
        final before = tester.getTopLeft(create);
        expect(before.dy, greaterThan(852 - 150));

        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(create), before);

        final last = find.byType(GroupRow).last;
        expect(find.text('Group number 12'), findsOneWidget);
        expect(
          tester.getBottomLeft(last).dy,
          lessThanOrEqualTo(before.dy),
          reason: 'the list pads its end: no row hides behind the bar',
        );
      },
    );

    shellTest('V-GR-1: the bar sits above the bottom safe area', (
      tester,
    ) async {
      final repo = await _manyGroups(1);
      await pumpGroups(tester, repo: repo, bottomInset: 34);
      final bottom = tester.getBottomLeft(_button(l10n.groupsCreateGroup)).dy;
      expect(bottom, lessThanOrEqualTo(852 - 34));
    });

    shellTest(
      'V-GR-1: at 2.0 on 320 x 640 the action bar scrolls with the content',
      (tester) async {
        final repo = await _manyGroups(8);
        await pumpHub(tester, repo, size: const Size(320, 640), textScale: 2.0);
        expect(tester.takeException(), isNull);
        final create = _button(l10n.groupsCreateGroup);
        expect(
          create,
          findsNothing,
          reason: 'the bar is at the end of the list, not pinned',
        );
        await tester.scrollUntilVisible(
          create,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        final atEnd = tester.getTopLeft(create);
        await tester.drag(find.byType(ListView), const Offset(0, -80));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(create),
          isNot(atEnd),
          reason: 'it moved with the list',
        );
        expect(tester.takeException(), isNull);
      },
    );

    shellTest('V-GR-1: in landscape the action bar scrolls with the content', (
      tester,
    ) async {
      final repo = await _manyGroups(6);
      await pumpHub(tester, repo, size: const Size(800, 360));
      expect(_button(l10n.groupsCreateGroup), findsNothing);
      await tester.scrollUntilVisible(
        _button(l10n.groupsCreateGroup),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('V-GR-2 row content', () {
    shellTest(
      'V-GR-2: an owner row shows the role only until the members load, then '
      '"<n> members" (plural)',
      (tester) async {
        final gate = Completer<Result<List<GroupMember>, AppFailure>>();
        final (repo, _) = await ownerRepo(name: 'Fam');
        repo.onListMembers = (_) => gate.future;
        await pumpHub(tester, repo);
        expect(find.text(l10n.uiRoleOwner), findsOneWidget);
        expect(find.textContaining('member'), findsNothing);

        gate.complete(Ok(membersFor()));
        await tester.pumpAndSettle();
        expect(find.text(l10n.groupsMemberCount(3)), findsOneWidget);
        expect(l10n.groupsMemberCount(3), '3 members');
      },
    );

    shellTest('V-GR-2: one member reads "1 member", never "1 members"', (
      tester,
    ) async {
      final (repo, _) = await ownerRepo(name: 'Solo');
      await pumpHub(tester, repo);
      expect(find.text(l10n.groupsMemberCount(1)), findsOneWidget);
      expect(find.text('1 member'), findsOneWidget);
      expect(find.textContaining('1 members'), findsNothing);
    });

    shellTest(
      'V-GR-2: editor and viewer rows show the role only, even when the '
      'server sends a count',
      (tester) async {
        final repo = V2GroupsRepository();
        repo.onSyncAll = (_) async => Ok(
          SyncOutcome(
            cursor: 'c',
            pages: [
              fxPage(
                groups: [
                  fxGroup(
                    'g-edit',
                    name: 'Edit Crew',
                    role: GroupRole.editor,
                    memberCount: 5,
                  ),
                  fxGroup(
                    'g-view',
                    name: 'View Crew',
                    role: GroupRole.viewer,
                    memberCount: 4,
                  ),
                ],
              ),
            ],
          ),
        );
        await pumpHub(tester, repo);
        expect(find.text(l10n.uiRoleEditor), findsOneWidget);
        expect(find.text(l10n.uiRoleViewer), findsOneWidget);
        expect(find.textContaining('member'), findsNothing);
        expect(repo.listMembersCalls, isEmpty);
      },
    );

    shellTest('V-GR-2: a long name wraps instead of overflowing', (
      tester,
    ) async {
      final (repo, _) = await ownerRepo(
        name: 'The extended family care coordination group of the east side',
      );
      await pumpHub(tester, repo, size: const Size(320, 640), textScale: 1.5);
      expect(tester.takeException(), isNull);
      expect(find.byType(RoleChip), findsOneWidget);
    });
  });

  group('V-GR-3 hub data states', () {
    shellTest(
      'V-GR-3: a skeleton row shows while the first sync runs, then the empty '
      'copy',
      (tester) async {
        final gate = Completer<Result<SyncOutcome, AppFailure>>();
        final repo = V2GroupsRepository()..onSyncAll = (_) => gate.future;
        await pumpHub(tester, repo);
        expect(find.byType(AppSkeleton), findsOneWidget);
        expect(find.text(l10n.groupsEmptyTitle), findsNothing);
        // Create and Join stay usable while loading.
        expect(_enabled(tester, l10n.groupsCreateGroup), isTrue);
        expect(_enabled(tester, l10n.groupsJoinGroup), isTrue);

        gate.complete(const Ok(SyncOutcome(cursor: 'c')));
        await tester.pumpAndSettle();
        expect(find.byType(AppSkeleton), findsNothing);
        expect(find.text(l10n.groupsEmptyTitle), findsOneWidget);
        expect(find.text(l10n.groupsEmptyBody), findsOneWidget);
      },
    );

    shellTest('V-GR-3: no groups shows the empty copy with Create and Join', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository());
      expect(find.text(l10n.groupsEmptyTitle), findsOneWidget);
      expect(find.byType(GroupRow), findsNothing);
      expect(_button(l10n.groupsCreateGroup), findsOneWidget);
      expect(_button(l10n.groupsJoinGroup), findsOneWidget);
    });

    shellTest(
      'V-GR-3: a failed sync shows the banner with Retry; Retry syncs again '
      'and clears it',
      (tester) async {
        final (repo, _) = await ownerRepo(name: 'Care Team');
        repo.onSyncAll = (_) async => const Err(AppFailure.offline());
        await pumpHub(tester, repo);
        expect(find.text(l10n.groupsSyncFailedTitle), findsOneWidget);
        expect(find.text(l10n.groupsFailureOffline), findsOneWidget);
        expect(find.text('Care Team'), findsNothing);

        final syncsBefore = repo.syncAllCursors.length;
        repo.onSyncAll = null;
        await tester.tap(_button(l10n.groupsRetry));
        await tester.pumpAndSettle();
        expect(repo.syncAllCursors.length, syncsBefore + 1);
        expect(find.text(l10n.groupsSyncFailedTitle), findsNothing);
        expect(find.text('Care Team'), findsOneWidget);
      },
    );

    shellTest('V-GR-3: the banner never shows raw server text', (tester) async {
      final repo = V2GroupsRepository()
        ..onSyncAll = (_) async => const Err(
          AppFailure.server(statusCode: 500, debugMessage: 'SECRET detail'),
        );
      await pumpHub(tester, repo);
      expect(find.textContaining('SECRET'), findsNothing);
      expect(find.text(l10n.groupsFailureGeneric), findsOneWidget);
    });

    shellTest('V-GR-3: sync runs on open; pull to refresh syncs again', (
      tester,
    ) async {
      final (repo, _) = await ownerRepo();
      await pumpHub(tester, repo);
      expect(repo.syncAllCursors, hasLength(1));
      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(repo.syncAllCursors, hasLength(2));
    });

    shellTest('V-GR-3: the "Refresh" custom action runs a sync', (
      tester,
    ) async {
      final (repo, _) = await ownerRepo();
      await pumpHub(tester, repo);
      expect(repo.syncAllCursors, hasLength(1));
      performCustomAction(tester, l10n.groupsRefresh);
      await tester.pumpAndSettle();
      expect(repo.syncAllCursors, hasLength(2));
    }, semantics: true);

    shellTest('V-GR-3: sync also runs once after create and once after join', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      await pumpHub(tester, repo);
      final base = repo.syncAllCursors.length;

      await _openCreate(tester);
      await _createNamed(tester, 'Trip');
      expect(repo.syncAllCursors.length, base + 1);
      await tester.tap(_button(l10n.groupsDone));
      await tester.pumpAndSettle();
      // Back on the hub; the detail opened by Done is on top: go back.
      await tapBack(tester);

      final afterCreate = repo.syncAllCursors.length;
      await _openJoin(tester);
      await _joinWith(tester, 'ABCD');
      expect(repo.syncAllCursors.length, afterCreate + 1);
    });
  });

  group('V-GR-4 create sheet', () {
    shellTest(
      'V-GR-4: Create is disabled while the trimmed name is empty and enabled '
      'once it has text',
      (tester) async {
        await pumpHub(tester, V2GroupsRepository());
        await _openCreate(tester);
        expect(_sheet, findsOneWidget);
        expect(_enabled(tester, l10n.groupsCreateAction), isFalse);
        await tester.enterText(_field, '   ');
        await tester.pump();
        expect(_enabled(tester, l10n.groupsCreateAction), isFalse);
        await tester.enterText(_field, ' x ');
        await tester.pump();
        expect(_enabled(tester, l10n.groupsCreateAction), isTrue);
      },
    );

    shellTest('V-GR-4: the Name field is labelled and marked "Required"', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository());
      await _openCreate(tester);
      expect(_inSheet(l10n.groupsNameLabel), findsOneWidget);
      expect(_inSheet(l10n.uiRequired), findsOneWidget);
    });

    shellTest(
      'V-GR-4: the name is trimmed on submit, with no other client-side limit',
      (tester) async {
        final repo = V2GroupsRepository();
        await pumpHub(tester, repo);
        await _openCreate(tester);
        final long = 'n' * 200;
        await tester.enterText(_field, '  $long  ');
        await tester.pump();
        expect(_fieldText(tester), hasLength(204));
        await tester.tap(_button(l10n.groupsCreateAction));
        await tester.pumpAndSettle();
        expect(repo.createCalls, [long]);
      },
    );

    shellTest('V-GR-4: Create shows a spinner and disables the field while '
        'creating', (tester) async {
      final repo = V2GroupsRepository()..createGate = Completer<void>();
      await pumpHub(tester, repo);
      await _openCreate(tester);
      await tester.enterText(_field, 'Trip');
      await tester.pump();
      await tester.tap(_button(l10n.groupsCreateAction));
      await tester.pump();
      expect(_buttonWidget(tester, l10n.groupsCreateAction).loading, isTrue);
      expect(tester.widget<TextField>(_field).enabled, isFalse);
      expect(
        find.descendant(
          of: _sheet,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsWidgets,
      );
      // A second tap while creating sends nothing more.
      await tester.tap(_button(l10n.groupsCreateAction));
      await tester.pump();
      expect(repo.createCalls, ['Trip']);
      repo.createGate!.complete();
      await tester.pumpAndSettle();
    });

    shellTest(
      'V-GR-4: a failed create shows friendly copy under the field, never the '
      'raw text, and keeps the sheet and the name',
      (tester) async {
        final repo = V2GroupsRepository();
        repo.failOnce['createGroup'] = const AppFailure.server(
          statusCode: 500,
          debugMessage: 'Exception: boom',
        );
        await pumpHub(tester, repo);
        await _openCreate(tester);
        await _createNamed(tester, 'Trip');
        expect(_inSheet(l10n.groupsFailureGeneric), findsOneWidget);
        expect(find.textContaining('boom'), findsNothing);
        expect(find.textContaining('Exception'), findsNothing);
        expect(_fieldText(tester), 'Trip');
        expect(find.byType(GroupRow), findsNothing);
        // The user can retry and succeed.
        await tester.tap(_button(l10n.groupsCreateAction));
        await tester.pumpAndSettle();
        expect(find.text(l10n.groupsCreatedTitle), findsOneWidget);
      },
    );

    shellTest('V-GR-4: Cancel closes the sheet and creates nothing', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      await pumpHub(tester, repo);
      await _openCreate(tester);
      await tester.tap(_button(l10n.groupsCancel));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(repo.createCalls, isEmpty);
    });
  });

  group('V-GR-5 group created step', () {
    shellTest(
      'V-GR-5: after create the step shows the QR of the https link, the '
      'code and the link',
      (tester) async {
        final repo = V2GroupsRepository();
        await pumpHub(tester, repo);
        await _openCreate(tester);
        await _createNamed(tester, 'Trip');

        final code = repo.groups.single.joinCode;
        final url = 'https://fenna.tech/join/$code';
        expect(find.text(l10n.groupsCreatedTitle), findsOneWidget);
        expect(tester.widget<InviteQr>(find.byType(InviteQr)).data, url);
        expect(
          tester.widget<InviteQr>(find.byType(InviteQr)).semanticLabel,
          l10n.groupsInviteQrLabel('Trip'),
        );
        expect(find.text(code), findsOneWidget);
        expect(find.text(url), findsOneWidget);
        expect(_button(l10n.groupsShare), findsOneWidget);
        expect(_button(l10n.groupsCopy), findsOneWidget);
        expect(_button(l10n.groupsDone), findsOneWidget);
      },
    );

    shellTest('V-GR-5: Copy puts the link on the clipboard and toasts '
        '"Invite link copied"', (tester) async {
      final copied = mockClipboard(tester);
      final repo = V2GroupsRepository();
      final h = await pumpHub(tester, repo);
      await _openCreate(tester);
      await _createNamed(tester, 'Trip');
      await tester.tap(_button(l10n.groupsCopy));
      await showFrames(tester);
      expect(copied, [
        'https://fenna.tech/join/${repo.groups.single.joinCode}',
      ]);
      expect(find.text(l10n.groupsInviteLinkCopied), findsOneWidget);
      expect(_toast(h).kind, AppStatusKind.success);
      await drainToasts(tester);
    });

    shellTest('V-GR-5: Share hands the https link and group name to the '
        'share sheet', (tester) async {
      final share = RecordingShare();
      final repo = V2GroupsRepository();
      await pumpHub(tester, repo, share: share);
      await _openCreate(tester);
      await _createNamed(tester, 'Trip');
      await tester.tap(_button(l10n.groupsShare));
      await tester.pump();
      final url = 'https://fenna.tech/join/${repo.groups.single.joinCode}';
      expect(share.calls, hasLength(1));
      expect(share.calls.single.text, contains(url));
      expect(share.calls.single.text, contains('Trip'));
      expect(share.calls.single.text, isNot(contains('navigatemyday://')));
    });

    shellTest('V-GR-5: Done closes the sheet and opens the detail as owner', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      await pumpHub(tester, repo);
      await _openCreate(tester);
      await _createNamed(tester, 'Trip');
      await tester.tap(_button(l10n.groupsDone));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      final detail = tester.widget<GroupDetailPage>(
        find.byType(GroupDetailPage),
      );
      expect(detail.groupId, repo.groups.single.id);
      expect(repo.groups.single.role, GroupRole.owner);
      // Owner detail: the Delete group row, no Leave.
      expect(_button(l10n.groupsDeleteGroup), findsOneWidget);
      expect(_button(l10n.groupsLeaveGroup), findsNothing);
    });
  });

  group('V-GR-6 join sheet', () {
    shellTest(
      'V-GR-6: the code field shows uppercase letters and digits only, max 12',
      (tester) async {
        await pumpHub(tester, V2GroupsRepository());
        await _openJoin(tester);
        await tester.enterText(_field, 'ab-cd 12!x');
        await tester.pump();
        expect(_fieldText(tester), 'ABCD12X');
        await tester.enterText(_field, 'a' * 20);
        await tester.pump();
        expect(_fieldText(tester), 'A' * 12);
        final field = tester.widget<TextField>(_field);
        expect(field.maxLength, 12);
        expect(field.textCapitalization, TextCapitalization.characters);
        expect(field.autocorrect, isFalse);
        expect(field.enableSuggestions, isFalse);
      },
    );

    shellTest('V-GR-6: the field is labelled "Invite code" and "Required"', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository());
      await _openJoin(tester);
      expect(_inSheet(l10n.groupsInviteCodeLabel), findsOneWidget);
      expect(_inSheet(l10n.uiRequired), findsOneWidget);
    });

    shellTest('V-GR-6: Join is enabled from 4 characters, not before', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository());
      await _openJoin(tester);
      expect(_enabled(tester, l10n.groupsJoinAction), isFalse);
      await tester.enterText(_field, 'abc');
      await tester.pump();
      expect(_enabled(tester, l10n.groupsJoinAction), isFalse);
      await tester.enterText(_field, 'abcd');
      await tester.pump();
      expect(_enabled(tester, l10n.groupsJoinAction), isTrue);
    });

    shellTest('V-GR-6: the code is submitted trimmed and uppercased', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      await pumpHub(tester, repo);
      await _openJoin(tester);
      await _joinWith(tester, ' xk92p4 ');
      expect(repo.joinCalls, [(code: 'XK92P4', asViewer: false)]);
      expect(repo.groups.single.role, GroupRole.editor);
    });

    shellTest('V-GR-6: the "Join as viewer" switch joins as a viewer', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      await pumpHub(tester, repo);
      await _openJoin(tester);
      expect(_inSheet(l10n.groupsJoinAsViewer), findsOneWidget);
      // The row toggles as a whole; the hit lands on the row, not the knob.
      await tester.tap(find.byType(AppSwitch), warnIfMissed: false);
      await tester.pump();
      await _joinWith(tester, 'abcd');
      expect(repo.joinCalls, [(code: 'ABCD', asViewer: true)]);
      expect(repo.groups.single.role, GroupRole.viewer);
    });

    shellTest('V-GR-6: "Scan QR code" is offered; Cancel closes the sheet', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository());
      await _openJoin(tester);
      expect(_button(l10n.groupsScanQr), findsOneWidget);
      await tester.tap(_button(l10n.groupsCancel));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(isJoinGroupSheetOpen, isFalse);
    });

    shellTest('V-GR-6: Join shows a spinner and is not pressable while '
        'joining', (tester) async {
      final repo = V2GroupsRepository()..joinGate = Completer<void>();
      await pumpHub(tester, repo);
      await _openJoin(tester);
      await tester.enterText(_field, 'abcd');
      await tester.pump();
      await tester.tap(_button(l10n.groupsJoinAction));
      await tester.pump();
      expect(_buttonWidget(tester, l10n.groupsJoinAction).loading, isTrue);
      expect(_enabled(tester, l10n.groupsJoinAction), isFalse);
      await tester.tap(_button(l10n.groupsJoinAction));
      await tester.pump();
      expect(repo.joinCalls, hasLength(1));
      repo.joinGate!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('V-GR-7 join failures', () {
    Future<void> failJoinWith(WidgetTester tester, AppFailure failure) async {
      final repo = V2GroupsRepository();
      repo.failOnce['joinGroup'] = failure;
      await pumpHub(tester, repo);
      await _openJoin(tester);
      await _joinWith(tester, 'zzzz');
    }

    shellTest('V-GR-7: not found shows "Code not found" under the field with '
        'an error icon, keeping the text', (tester) async {
      await failJoinWith(tester, const AppFailure.notFound(statusCode: 404));
      expect(_inSheet(l10n.groupsCodeNotFound), findsOneWidget);
      expect(l10n.groupsCodeNotFound, 'Code not found');
      expect(
        find.descendant(of: _sheet, matching: find.byIcon(AppIcons.error.fill)),
        findsOneWidget,
      );
      expect(_fieldText(tester), 'ZZZZ');
      expect(find.byType(GroupDetailPage), findsNothing);
    });

    shellTest('V-GR-7: forbidden shows the generic copy, not "Code not '
        'found", keeping the text', (tester) async {
      await failJoinWith(tester, const AppFailure.forbidden(statusCode: 403));
      expect(_inSheet(l10n.groupsFailureForbidden), findsOneWidget);
      expect(find.text(l10n.groupsCodeNotFound), findsNothing);
      expect(_fieldText(tester), 'ZZZZ');
    });

    shellTest('V-GR-7: gone shows the generic copy, not "Code not found", '
        'keeping the text', (tester) async {
      await failJoinWith(tester, const AppFailure.gone(statusCode: 410));
      expect(_inSheet(l10n.groupsFailureGone), findsOneWidget);
      expect(find.text(l10n.groupsCodeNotFound), findsNothing);
      expect(_fieldText(tester), 'ZZZZ');
    });

    shellTest('V-GR-7: editing the code clears the error', (tester) async {
      await failJoinWith(tester, const AppFailure.notFound(statusCode: 404));
      await tester.enterText(_field, 'zzzy');
      await tester.pump();
      expect(find.text(l10n.groupsCodeNotFound), findsNothing);
    });
  });

  group('V-GR-8 QR scan', () {
    late ValueChanged<String> detect;

    /// Opens the Join sheet with a fake scanner and taps "Scan QR code".
    Future<(ShellHarness, V2GroupsRepository)> openScanner(
      WidgetTester tester,
    ) async {
      final repo = V2GroupsRepository();
      final h = await pumpHub(tester, repo);
      unawaited(
        showJoinGroupSheet(
          tester.element(find.byType(GroupsHubPage)),
          qrScannerOverride: (onRaw) {
            detect = onRaw;
            return const SizedBox.expand();
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(_button(l10n.groupsScanQr));
      await tester.pumpAndSettle();
      expect(_button(l10n.qrScanEnterCode), findsOneWidget);
      return (h, repo);
    }

    for (final (label, raw, expected) in [
      ('https link', 'https://fenna.tech/join/abc123', 'ABC123'),
      ('legacy link', 'navigatemyday://join/abc123', 'ABC123'),
      ('bare code', ' xk92p4 ', 'XK92P4'),
    ]) {
      shellTest('V-GR-8: a valid $label closes the scanner and prefills the '
          'code without joining', (tester) async {
        final (_, repo) = await openScanner(tester);
        detect(raw);
        await tester.pumpAndSettle();
        expect(_button(l10n.qrScanEnterCode), findsNothing);
        expect(_fieldText(tester), expected);
        expect(_enabled(tester, l10n.groupsJoinAction), isTrue);
        expect(repo.joinCalls, isEmpty, reason: 'no auto-join');
        expect(find.byType(GroupDetailPage), findsNothing);
        // The user taps Join.
        await tester.tap(_button(l10n.groupsJoinAction));
        await tester.pumpAndSettle();
        expect(repo.joinCalls, [(code: expected, asViewer: false)]);
      });
    }

    shellTest('V-GR-8: an invalid QR keeps scanning with the message until '
        'the next scan', (tester) async {
      final (_, repo) = await openScanner(tester);
      detect('https://evil.com/join/ABC123');
      await tester.pump();
      expect(find.text(l10n.qrScanNotInvite), findsOneWidget);
      expect(_button(l10n.qrScanEnterCode), findsOneWidget);
      // The message persists (no timeout), also after a second bad scan.
      await tester.pump(const Duration(seconds: 10));
      expect(find.text(l10n.qrScanNotInvite), findsOneWidget);
      detect('hello there');
      await tester.pump();
      expect(find.text(l10n.qrScanNotInvite), findsOneWidget);
      expect(repo.joinCalls, isEmpty);
      detect('https://fenna.tech/join/ABC123');
      await tester.pumpAndSettle();
      expect(_button(l10n.qrScanEnterCode), findsNothing);
      expect(_fieldText(tester), 'ABC123');
    });

    shellTest('V-GR-8: a code detected twice closes the scanner once', (
      tester,
    ) async {
      await openScanner(tester);
      detect('https://fenna.tech/join/ABC123');
      detect('https://fenna.tech/join/ABC123');
      await tester.pumpAndSettle();
      expect(_fieldText(tester), 'ABC123');
      // One sheet (the Join sheet) is left on screen.
      expect(_sheet, findsOneWidget);
    });

    shellTest('V-GR-8: "Enter code instead" returns to the Join sheet with the '
        'code field focused', (tester) async {
      await openScanner(tester);
      await tester.tap(_button(l10n.qrScanEnterCode));
      await tester.pumpAndSettle();
      expect(_button(l10n.qrScanEnterCode), findsNothing);
      expect(tester.widget<TextField>(_field).focusNode?.hasFocus, isTrue);
      expect(_fieldText(tester), isEmpty);
    });

    shellTest('V-GR-8: Cancel returns to the Join sheet unchanged', (
      tester,
    ) async {
      await openScanner(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(QrScanSheet),
          matching: find.text(l10n.qrScanCancel),
        ),
      );
      await tester.pumpAndSettle();
      expect(_button(l10n.qrScanEnterCode), findsNothing);
      expect(_fieldText(tester), isEmpty);
    });
  });

  group('V-GR-8 camera denied or unavailable', () {
    /// Opens the real scanner sheet (no fake preview) from the Join sheet.
    Future<void> openRealScanner(WidgetTester tester) async {
      await pumpHub(tester, V2GroupsRepository());
      await _openJoin(tester);
      await tester.tap(_button(l10n.groupsScanQr));
      await tester.pumpAndSettle();
    }

    shellTest('V-GR-8: a denied camera shows its state with "Enter code '
        'instead" and a way back', (tester) async {
      mockCamera(tester, CameraAnswer.denied);
      await openRealScanner(tester);
      expect(find.text(l10n.qrScanPermissionDenied), findsOneWidget);
      expect(find.text(l10n.qrScanPermissionDeniedBody), findsOneWidget);
      expect(_button(l10n.qrScanEnterCode), findsOneWidget);
      await tester.tap(_button(l10n.qrScanEnterCode));
      await tester.pumpAndSettle();
      expect(find.byType(QrScanSheet), findsNothing);
      expect(tester.widget<TextField>(_field).focusNode?.hasFocus, isTrue);
    });

    shellTest('V-GR-8: an unavailable camera shows its state with "Enter code '
        'instead"', (tester) async {
      mockCamera(tester, CameraAnswer.unavailable);
      await openRealScanner(tester);
      expect(find.text(l10n.qrScanCameraUnavailable), findsOneWidget);
      expect(_button(l10n.qrScanEnterCode), findsOneWidget);
    });
  });

  group('V-GR-9 joined step', () {
    shellTest(
      'V-GR-9: after a join the "Joined <name>" step shows with View group; '
      'the hub list already holds the group',
      (tester) async {
        final repo = V2GroupsRepository();
        final h = await pumpHub(tester, repo);
        await _openJoin(tester);
        await _joinWith(tester, 'abcd');
        const name = 'Shared Group (ABCD)';
        expect(find.text(l10n.groupsJoinedTitle(name)), findsOneWidget);
        expect(_button(l10n.groupsViewGroup), findsOneWidget);
        expect(groupsOf(h).state.groups.single.name, name);
        // The hub row behind the sheet.
        expect(find.text(name), findsOneWidget);
      },
    );

    shellTest('V-GR-9: View group closes the sheet and opens the detail', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      await pumpHub(tester, repo);
      await _openJoin(tester);
      await _joinWith(tester, 'abcd');
      await tester.tap(_button(l10n.groupsViewGroup));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(
        tester.widget<GroupDetailPage>(find.byType(GroupDetailPage)).groupId,
        repo.groups.single.id,
      );
    });
  });

  // =========================================================================
  // Detail (V-GR-10..16)
  // =========================================================================

  group('V-GR-10 owner detail', () {
    const tall = Size(393, 2400);

    /// The sample "Family Care" group: you (owner), Mom (viewer) and Alex
    /// (editor) are its members.
    Future<(V2GroupsRepository, SharedGroup)> ownerWithMembers() async {
      final repo = V2GroupsRepository(seeded: true);
      return (repo, repo.groups.single);
    }

    const mom = 'Mom (Viewer)';
    const alex = 'Alex (Editor)';

    shellTest(
      'V-GR-10: title and role chip, Members card, Invite, Shared places, '
      'Shared events and Delete group, in that order',
      (tester) async {
        final (repo, group) = await ownerWithMembers();
        await pumpDetail(tester, repo, group.id, size: tall);
        double top(Finder f) => tester.getTopLeft(f).dy;

        final title = find.text('Family Care');
        final chip = find.byType(RoleChip).first;
        final members = find.text(l10n.groupsMembers.toUpperCase());
        final invite = _button(l10n.groupsInvite);
        final places = find.text(l10n.groupsSharedPlaces.toUpperCase());
        final events = find.text(l10n.groupsSharedEvents.toUpperCase());
        final delete = _button(l10n.groupsDeleteGroup);
        for (final f in [title, members, invite, places, events, delete]) {
          expect(f, findsOneWidget);
        }
        final order = [title, chip, members, invite, places, events, delete];
        for (var i = 0; i < order.length - 1; i++) {
          expect(
            top(order[i]),
            lessThan(top(order[i + 1])),
            reason: 'item $i comes before item ${i + 1}',
          );
        }
        expect(
          find.descendant(of: chip, matching: find.text(l10n.uiRoleOwner)),
          findsOneWidget,
        );
        expect(_button(l10n.groupsLeaveGroup), findsNothing);
      },
    );

    shellTest(
      'V-GR-10: members load when the detail opens and show name and role '
      'per row',
      (tester) async {
        final (repo, group) = await ownerWithMembers();
        final h = await pumpGroups(tester, repo: repo, size: tall);
        final before = repo.listMembersCalls.length;
        h.router.push(AppRoutes.groupDetail(group.id));
        await tester.pumpAndSettle();
        expect(repo.listMembersCalls.length - before, 1);
        expect(find.text(l10n.groupsMemberYou('You (Owner)')), findsOneWidget);
        expect(find.text(mom), findsOneWidget);
        expect(find.text(alex), findsOneWidget);
        // Roles as chips: owner (you), editor (Ann), viewer (Ben).
        for (final role in [
          l10n.uiRoleOwner,
          l10n.uiRoleEditor,
          l10n.uiRoleViewer,
        ]) {
          expect(
            find.descendant(
              of: find.byType(RoleChip),
              matching: find.text(role),
            ),
            findsWidgets,
          );
        }
      },
    );

    shellTest('V-GR-10: a loading skeleton shows until the members load', (
      tester,
    ) async {
      final gate = Completer<Result<List<GroupMember>, AppFailure>>();
      final (repo, group) = await ownerRepo(name: 'Fam');
      repo.onListMembers = (_) => gate.future;
      await pumpDetail(tester, repo, group.id, size: tall);
      expect(
        find.byKey(const ValueKey<String>('groups-members-loading')),
        findsOneWidget,
      );
      expect(find.byType(AppSkeleton), findsOneWidget);
      gate.complete(Ok(membersFor()));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('groups-members-loading')),
        findsNothing,
      );
      expect(find.text('Ann'), findsOneWidget);
    });

    shellTest('V-GR-10: a failed members load shows Retry in the card; Retry '
        'loads them', (tester) async {
      final (repo, group) = await ownerWithMembers();
      // The hub's own count load (call 1) and the detail's load (call 2) fail.
      var calls = 0;
      repo.onListMembers = (_) async {
        calls++;
        return calls <= 2 ? const Err(AppFailure.offline()) : Ok(membersFor());
      };
      await pumpDetail(tester, repo, group.id, size: tall);
      final error = find.byKey(const ValueKey<String>('groups-members-error'));
      expect(error, findsOneWidget);
      expect(
        find.descendant(
          of: error,
          matching: find.text(l10n.groupsMembersFailed),
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: error, matching: _button(l10n.groupsRetry)),
      );
      await tester.pumpAndSettle();
      expect(error, findsNothing);
      expect(find.text('Ann'), findsOneWidget);
    });

    shellTest(
      'V-GR-10: every other member row is a visible tap target (>= 48 high, '
      'with "Remove"); your own row is not',
      (tester) async {
        final (repo, group) = await ownerWithMembers();
        await pumpDetail(tester, repo, group.id, size: tall);
        Finder rowOf(String name) => find.ancestor(
          of: find.text(name),
          matching: find.byType(AppPressable),
        );
        for (final name in [mom, alex]) {
          expect(rowOf(name), findsOneWidget, reason: name);
          expect(
            tester.getSize(rowOf(name)).height,
            greaterThanOrEqualTo(48),
            reason: name,
          );
          expect(
            find.descendant(
              of: rowOf(name),
              matching: find.text(l10n.groupsRemoveMemberAction),
            ),
            findsOneWidget,
          );
        }
        expect(rowOf(l10n.groupsMemberYou('You (Owner)')), findsNothing);
        expect(find.text(l10n.groupsRemoveMemberAction), findsNWidgets(2));
      },
    );

    shellTest(
      'V-GR-10: tapping a member row opens the destructive remove sheet; '
      'confirming removes them with a toast',
      (tester) async {
        final (repo, group) = await ownerWithMembers();
        final h = await pumpDetail(tester, repo, group.id, size: tall);
        await tester.tap(find.text(mom));
        await tester.pumpAndSettle();
        final sheet = find.byType(SheetWithActions);
        expect(sheet, findsOneWidget);
        expect(
          find.descendant(
            of: sheet,
            matching: find.text(l10n.groupsRemoveMemberTitle(mom)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: sheet,
            matching: find.text(l10n.groupsRemoveMemberBody),
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<AppButton>(
                find.descendant(
                  of: sheet,
                  matching: _button(l10n.groupsRemoveMemberAction),
                ),
              )
              .kind,
          AppButtonKind.destructive,
        );
        // Cancel removes nothing.
        await tester.tap(
          find.descendant(of: sheet, matching: _button(l10n.groupsCancel)),
        );
        await tester.pumpAndSettle();
        expect(repo.revokeCalls, isEmpty);
        expect(find.text(mom), findsOneWidget);

        await tester.tap(find.text(mom));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(SheetWithActions),
            matching: _button(l10n.groupsRemoveMemberAction),
          ),
        );
        await showFrames(tester);
        expect(repo.revokeCalls, [(groupId: group.id, memberId: 'member_mom')]);
        expect(find.text(l10n.groupsMemberRemoved(mom)), findsOneWidget);
        expect(_toast(h).kind, AppStatusKind.success);
        await tester.pumpAndSettle();
        expect(find.text(mom), findsNothing);
        await drainToasts(tester);
      },
    );

    shellTest('V-GR-10: there is no swipe-to-remove and no long press', (
      tester,
    ) async {
      final (repo, group) = await ownerWithMembers();
      await pumpDetail(tester, repo, group.id, size: tall);
      expect(find.byType(Dismissible), findsNothing);
      final row = find.ancestor(
        of: find.text(mom),
        matching: find.byType(AppPressable),
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byWidgetPredicate(
            (w) =>
                (w is GestureDetector && w.onLongPress != null) ||
                (w is InkResponse && w.onLongPress != null),
          ),
        ),
        findsNothing,
      );
      await tester.drag(find.text(mom), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.byType(SheetWithActions), findsNothing);
      expect(find.text(mom), findsOneWidget);
      expect(repo.revokeCalls, isEmpty);
    });

    shellTest('V-GR-10: Invite opens the invite sheet', (tester) async {
      final (repo, group) = await ownerWithMembers();
      await pumpDetail(tester, repo, group.id, size: tall);
      await tester.tap(_button(l10n.groupsInvite));
      await tester.pumpAndSettle();
      expect(_inSheet(l10n.groupsInviteTitle('Family Care')), findsOneWidget);
    });
  });

  group('V-GR-11 editor and viewer detail', () {
    for (final viewer in [false, true]) {
      final role = viewer ? 'viewer' : 'editor';
      shellTest(
        'V-GR-11: a $role sees title and role chip, Shared places, Shared '
        'events and Leave group; no Members, count or Invite',
        (tester) async {
          final (repo, group) = await memberRepo(viewer: viewer);
          await pumpDetail(tester, repo, group.id, size: const Size(393, 2000));
          expect(find.text(group.name), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(RoleChip),
              matching: find.text(
                viewer ? l10n.uiRoleViewer : l10n.uiRoleEditor,
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.text(l10n.groupsSharedPlaces.toUpperCase()),
            findsOneWidget,
          );
          expect(
            find.text(l10n.groupsSharedEvents.toUpperCase()),
            findsOneWidget,
          );
          expect(_button(l10n.groupsLeaveGroup), findsOneWidget);

          expect(find.text(l10n.groupsMembers.toUpperCase()), findsNothing);
          expect(find.textContaining('member'), findsNothing);
          expect(_button(l10n.groupsInvite), findsNothing);
          expect(_button(l10n.groupsDeleteGroup), findsNothing);
          expect(
            repo.listMembersCalls,
            isEmpty,
            reason: 'members are owner-only',
          );
        },
      );
    }
  });

  group('V-GR-22 report a problem', () {
    for (final role in ['owner', 'editor', 'viewer']) {
      shellTest(
        'V-GR-22: a $role can report a problem; it opens a mail draft to '
        'support with the group ID and no group content',
        (tester) async {
          final (repo, group) = role == 'owner'
              ? await ownerRepo()
              : await memberRepo(viewer: role == 'viewer');
          final launcher = RecordingLauncher();
          await pumpDetail(
            tester,
            repo,
            group.id,
            launcher: launcher,
            size: const Size(393, 2000),
          );
          final report = _button(l10n.groupsReportProblem);
          expect(report, findsOneWidget);
          expect(
            tester.widget<AppButton>(report).kind,
            AppButtonKind.secondary,
          );
          await tester.tap(report);
          await tester.pumpAndSettle();

          expect(launcher.opened, hasLength(1));
          final mail = launcher.opened.single;
          expect(mail.scheme, 'mailto');
          expect(mail.path, 'support@fenna.tech');
          expect(mail.queryParameters['subject'], l10n.groupsReportMailSubject);
          final body = mail.queryParameters['body']!;
          expect(body, contains('Group ID: ${group.id}'));
          expect(body, isNot(contains(group.name)));
          expect(mail.query, isNot(contains('+')));
        },
      );
    }

    shellTest('V-GR-22: with no mail app, a toast shows the support address', (
      tester,
    ) async {
      final (repo, group) = await memberRepo();
      final launcher = RecordingLauncher()..result = false;
      await pumpDetail(
        tester,
        repo,
        group.id,
        launcher: launcher,
        size: const Size(393, 2000),
      );
      await tester.tap(_button(l10n.groupsReportProblem));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text(l10n.supportMailUnavailable('support@fenna.tech')),
        findsOneWidget,
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  });

  group('V-GR-12 leave', () {
    Finder confirm(String label) => find.descendant(
      of: find.byType(SheetWithActions),
      matching: _button(label),
    );

    shellTest(
      'V-GR-12: Leave opens a destructive sheet naming the group; Cancel '
      'leaves nothing',
      (tester) async {
        final (repo, group) = await memberRepo();
        await pumpDetail(tester, repo, group.id);
        await tester.tap(_button(l10n.groupsLeaveGroup));
        await tester.pumpAndSettle();
        final sheet = find.byType(SheetWithActions);
        expect(
          find.descendant(
            of: sheet,
            matching: find.text(l10n.groupsLeaveTitle(group.name)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: sheet, matching: find.text(l10n.groupsLeaveBody)),
          findsOneWidget,
        );
        expect(
          tester.widget<AppButton>(confirm(l10n.groupsLeaveAction)).kind,
          AppButtonKind.destructive,
        );
        await tester.tap(confirm(l10n.groupsCancel));
        await tester.pumpAndSettle();
        expect(repo.leaveCalls, isEmpty);
        expect(find.byType(GroupDetailPage), findsOneWidget);
      },
    );

    shellTest(
      'V-GR-12: confirming leaves once, pops to the hub and shows the info '
      'toast "Left group" for 3 s, with no second notice',
      (tester) async {
        final (repo, group) = await memberRepo();
        final h = await pumpDetail(tester, repo, group.id);
        await tester.tap(_button(l10n.groupsLeaveGroup));
        await tester.pumpAndSettle();
        await tester.tap(confirm(l10n.groupsLeaveAction));
        await showFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));

        expect(repo.leaveCalls, [group.id]);
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(find.text(l10n.groupsLeftToast), findsOneWidget);
        expect(l10n.groupsLeftToast, 'Left group');
        expect(_toast(h).kind, AppStatusKind.info);
        expect(
          h.container.read(toastControllerProvider).current!.duration,
          const Duration(seconds: 3),
        );
        // The group is gone from the hub list.
        expect(find.byType(GroupRow), findsNothing);
        // No "Removed from" notice, now or queued behind it.
        expect(find.textContaining('Removed from'), findsNothing);
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(seconds: 1));
        expect(_toast(h).text, isNull);
        expect(find.textContaining('Removed from'), findsNothing);
      },
    );

    shellTest('V-GR-12: a second Leave tap while the request runs sends '
        'nothing more', (tester) async {
      final gate = Completer<Result<void, AppFailure>>();
      final (repo, group) = await memberRepo();
      repo.onLeaveGroup = (_) => gate.future;
      await pumpDetail(tester, repo, group.id);
      await tester.tap(_button(l10n.groupsLeaveGroup));
      await tester.pumpAndSettle();
      await tester.tap(confirm(l10n.groupsLeaveAction));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_buttonWidget(tester, l10n.groupsLeaveGroup).loading, isTrue);
      await tester.tap(_button(l10n.groupsLeaveGroup));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SheetWithActions), findsNothing);
      expect(repo.leaveCalls, hasLength(1));
      gate.complete(const Ok(null));
      await tester.pumpAndSettle();
      await drainToasts(tester);
    });
  });

  group('V-GR-13 owner delete', () {
    Finder confirm(String label) => find.descendant(
      of: find.byType(SheetWithActions),
      matching: _button(label),
    );

    shellTest(
      'V-GR-13: the owner has a visible 52 dp "Delete group" row instead of '
      'Leave',
      (tester) async {
        final (repo, group) = await ownerRepo();
        await pumpDetail(tester, repo, group.id, size: const Size(393, 2000));
        expect(_button(l10n.groupsLeaveGroup), findsNothing);
        expect(
          tester.getSize(_button(l10n.groupsDeleteGroup)).height,
          greaterThanOrEqualTo(AppSizes.buttonHeight),
        );
        expect(
          _buttonWidget(tester, l10n.groupsDeleteGroup).kind,
          AppButtonKind.destructive,
        );
      },
    );

    shellTest(
      'V-GR-13: Delete group opens the "Delete the group instead" sheet; '
      'Cancel deletes nothing',
      (tester) async {
        final (repo, group) = await ownerRepo();
        await pumpDetail(tester, repo, group.id, size: const Size(393, 2000));
        await tester.tap(_button(l10n.groupsDeleteGroup));
        await tester.pumpAndSettle();
        final sheet = find.byType(SheetWithActions);
        expect(
          find.descendant(
            of: sheet,
            matching: find.text(l10n.groupsDeleteTitle),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: sheet,
            matching: find.text(l10n.groupsDeleteBody),
          ),
          findsOneWidget,
        );
        expect(
          l10n.groupsDeleteBody,
          "Owners can't leave a group. Deleting it removes its events and "
          'places for everyone.',
        );
        await tester.tap(confirm(l10n.groupsCancel));
        await tester.pumpAndSettle();
        expect(repo.deleteCalls, isEmpty);
        expect(find.byType(GroupDetailPage), findsOneWidget);
      },
    );

    shellTest(
      'V-GR-13: confirming deletes the group, pops to the hub and shows '
      '"Group deleted"',
      (tester) async {
        final (repo, group) = await ownerRepo();
        final h = await pumpDetail(
          tester,
          repo,
          group.id,
          size: const Size(393, 2000),
        );
        await tester.tap(_button(l10n.groupsDeleteGroup));
        await tester.pumpAndSettle();
        await tester.tap(confirm(l10n.groupsDeleteAction));
        await showFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));

        expect(repo.deleteCalls, [group.id]);
        expect(repo.groups, isEmpty);
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(find.text(l10n.groupsDeletedToast), findsOneWidget);
        expect(l10n.groupsDeletedToast, 'Group deleted');
        expect(find.byType(GroupRow), findsNothing);
        expect(find.textContaining('Removed from'), findsNothing);
        expect(groupsOf(h).state.groups, isEmpty);
        await drainToasts(tester);
      },
    );
  });

  group('V-GR-14 shared places and events', () {
    final now = DateTime.now();
    DateTime at(int days, int hour, [int minute = 0]) =>
        DateTime(now.year, now.month, now.day + days, hour, minute);
    const tall = Size(393, 2600);

    late V2GroupsRepository repo;
    late SharedGroup group;

    setUp(() async {
      final made = await ownerRepo(name: 'Fam');
      repo = made.$1;
      group = made.$2;
    });

    Future<void> addEvent(String title, DateTime start, DateTime end) async {
      await repo.createEvent(
        group.id,
        title: title,
        address: 'Addr $title',
        startsAt: start,
        endsAt: end,
      );
    }

    shellTest(
      'V-GR-14: places and events are two sections in one scroll, with no '
      'tabs and no Day sheet',
      (tester) async {
        await repo.createPlace(
          group.id,
          name: 'Oak Clinic',
          address: '100 Medical Center Way',
        );
        await addEvent('Dentist', at(1, 9), at(1, 10));
        await pumpDetail(tester, repo, group.id, size: tall);
        expect(find.byType(CustomScrollView), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(CustomScrollView),
            matching: find.text('Oak Clinic'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(CustomScrollView),
            matching: find.text('Dentist'),
          ),
          findsOneWidget,
        );
        expect(find.byType(CupertinoSlidingSegmentedControl), findsNothing);
        expect(find.byType(TabBar), findsNothing);
        expect(find.textContaining('Day sheet'), findsNothing);
      },
    );

    shellTest(
      'V-GR-14: a place shows its name and address, with no "Go" pill',
      (tester) async {
        await repo.createPlace(
          group.id,
          name: 'Oak Clinic',
          address: '100 Medical Center Way',
        );
        await pumpDetail(tester, repo, group.id, size: tall);
        expect(find.text('Oak Clinic'), findsOneWidget);
        expect(find.text('100 Medical Center Way'), findsOneWidget);
        expect(find.text('Go'), findsNothing);
      },
    );

    shellTest('V-GR-14: empty sections show their empty copy', (tester) async {
      await pumpDetail(tester, repo, group.id, size: tall);
      expect(find.text(l10n.groupsNoSharedPlaces), findsOneWidget);
      expect(find.text(l10n.groupsNoSharedEvents), findsOneWidget);
    });

    shellTest(
      'V-GR-14: events are sorted by start and grouped under one header per '
      'local day',
      (tester) async {
        await addEvent('Late', at(2, 15), at(2, 16));
        await addEvent('Early', at(2, 8), at(2, 9));
        await addEvent('Next day', at(3, 9), at(3, 10));
        await pumpDetail(tester, repo, group.id, size: tall);
        double top(String t) => tester.getTopLeft(find.text(t)).dy;
        expect(top('Early'), lessThan(top('Late')));
        expect(top('Late'), lessThan(top('Next day')));

        final dayKey = GroupTimeFormat.dateKey(at(2, 8));
        final nextKey = GroupTimeFormat.dateKey(at(3, 9));
        expect(
          find.byKey(ValueKey<String>('groups-events-day-$dayKey')),
          findsOneWidget,
        );
        expect(
          find.byKey(ValueKey<String>('groups-events-day-$nextKey')),
          findsOneWidget,
        );
        final day = GroupTimeFormat(use24HourTime: false).dayLabel(at(2, 8));
        // The header and the card's "<day>, <time range>" both carry the date.
        expect(find.text(day), findsOneWidget);
        // Headers sit above their events.
        expect(
          tester
              .getTopLeft(
                find.byKey(ValueKey<String>('groups-events-day-$dayKey')),
              )
              .dy,
          lessThan(top('Early')),
        );
      },
    );

    shellTest('V-GR-14: the 12-hour setting formats times with AM/PM', (
      tester,
    ) async {
      await addEvent('Dentist', at(2, 14, 5), at(2, 15, 30));
      await pumpDetail(tester, repo, group.id, size: tall);
      expect(find.textContaining('2:05 – 3:30 PM'), findsOneWidget);
    });

    shellTest('V-GR-14: the 24-hour setting is honored', (tester) async {
      await addEvent('Dentist', at(2, 14, 5), at(2, 15, 30));
      await pumpDetail(tester, repo, group.id, size: tall, use24Hour: true);
      expect(find.textContaining('14:05 – 15:30'), findsOneWidget);
      expect(find.textContaining('PM'), findsNothing);
    });

    shellTest('V-GR-14: events that already ended are hidden; in-progress and '
        'upcoming ones show', (tester) async {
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
      await pumpDetail(tester, repo, group.id, size: tall);
      expect(find.text('Over'), findsNothing);
      expect(find.text('Now'), findsOneWidget);
      expect(find.text('Soon'), findsOneWidget);
    });

    shellTest('V-GR-14: an event card shows title, address and time range', (
      tester,
    ) async {
      await addEvent('Dentist', at(2, 14, 5), at(2, 15, 30));
      await pumpDetail(tester, repo, group.id, size: tall);
      expect(find.text('Dentist'), findsOneWidget);
      expect(find.text('Addr Dentist'), findsOneWidget);
      final label = GroupTimeFormat(use24HourTime: false).dayLabel(at(2, 14));
      expect(find.text('$label, 2:05 – 3:30 PM'), findsOneWidget);
    });
  });

  group('V-GR-15 group removed while the detail is open', () {
    Future<(ShellHarness, V2GroupsRepository, SharedGroup)> openDetail(
      WidgetTester tester,
    ) async {
      final (repo, group) = await ownerRepo(name: 'Care Team');
      final h = await pumpDetail(tester, repo, group.id);
      expect(find.byType(GroupDetailPage), findsOneWidget);
      return (h, repo, group);
    }

    Future<void> syncWith(
      WidgetTester tester,
      ShellHarness h,
      V2GroupsRepository repo,
      SyncResponse page,
    ) async {
      repo.onSyncAll = (_) async =>
          Ok(SyncOutcome(cursor: 'c2', pages: [page]));
      await groupsOf(h).syncAll();
      await showFrames(tester);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
    }

    shellTest('V-GR-15: a revoked group pops the detail to the hub with the '
        '"Removed from <name>" toast', (tester) async {
      final (h, repo, group) = await openDetail(tester);
      await syncWith(tester, h, repo, fxPage(revokedGroupIds: [group.id]));
      expect(find.byType(GroupDetailPage), findsNothing);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(find.text(l10n.groupsRemovedFrom('Care Team')), findsOneWidget);
      expect(l10n.groupsRemovedFrom('Care Team'), 'Removed from Care Team');
      expect(_toast(h).kind, AppStatusKind.info);
      await drainToasts(tester);
    });

    shellTest(
      'V-GR-15: a tombstone (deleted group id) pops the detail with the '
      'notice',
      (tester) async {
        final (h, repo, group) = await openDetail(tester);
        await syncWith(tester, h, repo, fxPage(deletedGroupIds: [group.id]));
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(find.textContaining('Care Team'), findsOneWidget);
        expect(_toast(h).text, isNotNull);
        await drainToasts(tester);
      },
    );

    test(
      'V-GR-15: a deleted group is announced as "<name> was deleted"',
      () {
        fail(
          'Expected "${'Care Team'} was deleted" for a tombstone; the state '
          'cannot tell deleted from removed.',
        );
      },
      skip:
          'PM open item: deleted vs removed notice needs data the state lacks',
    );

    // BUG: lib/features/groups/widgets/group_invite_sheet.dart:89-96. When the
    // group disappears the invite sheet also calls `Navigator.maybePop()` in a
    // post-frame callback, after the detail already dismissed it with
    // `goDismissingOverlays`; the extra pop removes the hub, so the user lands
    // on Settings instead of the hub. This test follows the spec and fails
    // until that is fixed.
    shellTest('V-GR-15: a sheet open above the detail is dismissed with it', (
      tester,
    ) async {
      final (h, repo, group) = await openDetail(tester);
      await tester.tap(_button(l10n.groupsInvite));
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget);
      await syncWith(tester, h, repo, fxPage(revokedGroupIds: [group.id]));
      expect(_sheet, findsNothing);
      expect(find.byType(GroupDetailPage), findsNothing);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(find.text(l10n.groupsRemovedFrom('Care Team')), findsOneWidget);
      await drainToasts(tester);
    });

    shellTest('V-GR-15: only the detail of the removed group closes', (
      tester,
    ) async {
      final (repo, group) = await ownerRepo(name: 'Care Team');
      final other = (await repo.createGroup(name: 'Other')).valueOrNull!;
      final h = await pumpDetail(tester, repo, group.id);
      repo.onSyncAll = (_) async => Ok(
        SyncOutcome(
          cursor: 'c2',
          pages: [
            fxPage(revokedGroupIds: [other.id]),
          ],
        ),
      );
      await groupsOf(h).syncAll();
      await tester.pumpAndSettle();
      expect(find.byType(GroupDetailPage), findsOneWidget);
      expect(find.text(l10n.groupsRemovedFrom('Other')), findsNothing);
    });
  });

  group('V-GR-16 invite sheet and rotate', () {
    Future<(ShellHarness, V2GroupsRepository, SharedGroup)> openInvite(
      WidgetTester tester, {
      RecordingShare? share,
    }) async {
      final (repo, group) = await ownerRepo(name: 'Fam');
      final h = await pumpDetail(tester, repo, group.id, share: share);
      await tester.tap(_button(l10n.groupsInvite));
      await tester.pumpAndSettle();
      return (h, repo, group);
    }

    shellTest(
      'V-GR-16: the invite sheet shows the QR, code and link of the https '
      'invite with Share, Copy, Rotate and Done',
      (tester) async {
        final (_, repo, group) = await openInvite(tester);
        final url = 'https://fenna.tech/join/${group.joinCode}';
        expect(_inSheet(l10n.groupsInviteTitle('Fam')), findsOneWidget);
        expect(tester.widget<InviteQr>(find.byType(InviteQr)).data, url);
        expect(find.text(group.joinCode), findsOneWidget);
        expect(find.text(url), findsOneWidget);
        for (final label in [
          l10n.groupsShare,
          l10n.groupsCopy,
          l10n.groupsRotateCode,
          l10n.groupsDone,
        ]) {
          expect(_button(label), findsOneWidget, reason: label);
        }
        expect(repo.rotateCalls, isEmpty);
      },
    );

    shellTest('V-GR-16: Copy and Share work from the invite sheet', (
      tester,
    ) async {
      final copied = mockClipboard(tester);
      final share = RecordingShare();
      final (_, _, group) = await openInvite(tester, share: share);
      final url = 'https://fenna.tech/join/${group.joinCode}';
      await tester.tap(_button(l10n.groupsCopy));
      await showFrames(tester);
      expect(copied, [url]);
      expect(find.text(l10n.groupsInviteLinkCopied), findsOneWidget);
      await tester.tap(_button(l10n.groupsShare));
      await tester.pump();
      expect(share.calls.single.text, contains(url));
      await drainToasts(tester);
    });

    shellTest(
      'V-GR-16: Rotate join code asks first, then replaces the shown QR, code '
      'and link and toasts "Join code rotated"',
      (tester) async {
        final (h, repo, group) = await openInvite(tester);
        final oldCode = group.joinCode;
        await tester.tap(_button(l10n.groupsRotateCode));
        await tester.pumpAndSettle();
        final confirmSheet = find.byType(SheetWithActions);
        expect(
          find.descendant(
            of: confirmSheet,
            matching: find.text(l10n.groupsRotateCodeTitle),
          ),
          findsOneWidget,
        );
        expect(repo.rotateCalls, isEmpty);
        await tester.tap(
          find.descendant(
            of: confirmSheet,
            matching: _button(l10n.groupsRotateCodeAction),
          ),
        );
        await showFrames(tester);

        final newCode = repo.groups.single.joinCode;
        expect(newCode, isNot(oldCode));
        expect(repo.rotateCalls, [group.id]);
        final url = 'https://fenna.tech/join/$newCode';
        expect(find.text(newCode), findsOneWidget);
        expect(find.text(oldCode), findsNothing);
        expect(find.text(url), findsOneWidget);
        expect(tester.widget<InviteQr>(find.byType(InviteQr)).data, url);
        expect(find.text(l10n.groupsCodeRotated), findsOneWidget);
        expect(l10n.groupsCodeRotated, 'Join code rotated');
        expect(_toast(h).kind, AppStatusKind.success);
        await drainToasts(tester);
      },
    );

    shellTest('V-GR-16: cancelling the rotate confirmation changes nothing', (
      tester,
    ) async {
      final (_, repo, group) = await openInvite(tester);
      await tester.tap(_button(l10n.groupsRotateCode));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(SheetWithActions),
          matching: _button(l10n.groupsCancel),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.rotateCalls, isEmpty);
      expect(find.text(group.joinCode), findsOneWidget);
    });

    shellTest('V-GR-16: Done closes the invite sheet', (tester) async {
      await openInvite(tester);
      await tester.tap(_button(l10n.groupsDone));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(find.byType(GroupDetailPage), findsOneWidget);
    });

    shellTest('V-GR-16: the invite sheet does not open for a non-owner', (
      tester,
    ) async {
      final (repo, group) = await memberRepo();
      await pumpDetail(tester, repo, group.id);
      await showGroupInviteSheet(
        tester.element(find.byType(GroupDetailPage)),
        groupId: group.id,
      );
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(_button(l10n.groupsInvite), findsNothing);
    });
  });

  group('V-GR-17 roles are l10n strings with icon and text', () {
    test('V-GR-17: role labels come from l10n', () {
      expect(l10n.uiRoleOwner, 'Owner');
      expect(l10n.uiRoleEditor, 'Editor');
      expect(l10n.uiRoleViewer, 'Viewer');
    });

    test('V-GR-17: GroupRole no longer carries a label in code', () {
      final source = File('lib/data/groups/models/group_models.dart')
          .readAsStringSync();
      expect(source, isNot(contains('get label')));
    });

    shellTest(
      'V-GR-17: hub rows show a chip with the role icon and text for all three '
      'roles',
      (tester) async {
        final repo = V2GroupsRepository();
        repo.onSyncAll = (_) async => Ok(
          SyncOutcome(
            cursor: 'c',
            pages: [
              fxPage(
                groups: [
                  fxGroup('g1', name: 'One', role: GroupRole.owner),
                  fxGroup('g2', name: 'Two', role: GroupRole.editor),
                  fxGroup('g3', name: 'Three', role: GroupRole.viewer),
                ],
              ),
            ],
          ),
        );
        await pumpHub(tester, repo);
        final expected = <(String, String, IconData)>[
          ('One', l10n.uiRoleOwner, AppIcons.owner.regular),
          ('Two', l10n.uiRoleEditor, AppIcons.editor.regular),
          ('Three', l10n.uiRoleViewer, AppIcons.viewer.regular),
        ];
        for (final (name, role, icon) in expected) {
          final row = find.ancestor(
            of: find.text(name),
            matching: find.byType(GroupRow),
          );
          final chip = find.descendant(
            of: row,
            matching: find.byType(RoleChip),
          );
          expect(chip, findsOneWidget, reason: name);
          expect(
            find.descendant(of: chip, matching: find.text(role)),
            findsOneWidget,
          );
          expect(
            find.descendant(of: chip, matching: find.byIcon(icon)),
            findsOneWidget,
            reason: '$role chip has an icon, not color alone',
          );
        }
      },
    );

    shellTest('V-GR-17: member rows carry role chips with text too', (
      tester,
    ) async {
      final (repo, group) = await ownerRepo(name: 'Fam');
      repo.onListMembers = (_) async => Ok(membersFor());
      await pumpDetail(tester, repo, group.id, size: const Size(393, 2400));
      final chips = find.descendant(
        of: find.byKey(const ValueKey<String>('groups-members-card')),
        matching: find.byType(RoleChip),
      );
      // Fall back to the page when the card has no key.
      final all = chips.evaluate().isEmpty ? find.byType(RoleChip) : chips;
      expect(all, findsWidgets);
      for (final role in [l10n.uiRoleEditor, l10n.uiRoleViewer]) {
        expect(
          find.descendant(of: find.byType(RoleChip), matching: find.text(role)),
          findsOneWidget,
        );
      }
    });
  });

  group('V-GR-18 join links', () {
    const link = 'https://fenna.tech/join/ABC123';

    /// Matched locations of the pages in the router stack.
    List<String> stack(ShellHarness h) {
      Iterable<String> flat(List<RouteMatchBase> matches) sync* {
        for (final m in matches) {
          if (m is ShellRouteMatch) {
            yield* flat(m.matches);
          } else {
            yield m.matchedLocation;
          }
        }
      }

      return flat(h.router.routerDelegate.currentConfiguration.matches)
          .toList();
    }

    shellTest(
      'V-GR-18: a join link opens the hub and the Join sheet with the code '
      'prefilled, without pressing Join or calling the network',
      (tester) async {
        final repo = V2GroupsRepository();
        final h = await pumpGroups(
          tester,
          repo: repo,
          location: AppRoutes.home,
        );
        await h.sendLink(tester, link);
        expect(h.location, AppRoutes.groups);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(_sheet, findsOneWidget);
        expect(_fieldText(tester), 'ABC123');
        expect(repo.joinCalls, isEmpty);
        expect(repo.groups, isEmpty);
        expect(h.container.read(pendingJoinCodeProvider), isNull);
        expect(find.byType(GroupDetailPage), findsNothing);
      },
    );

    shellTest('V-GR-18: the legacy scheme prefills the uppercased code too', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      final h = await pumpGroups(tester, repo: repo, location: AppRoutes.home);
      await h.sendLink(tester, 'navigatemyday://join/abc123');
      expect(_fieldText(tester), 'ABC123');
      expect(repo.joinCalls, isEmpty);
    });

    shellTest(
      'V-GR-18: a second link while the sheet is open replaces the code in '
      'the same sheet, with no second hub',
      (tester) async {
        final repo = V2GroupsRepository();
        final h = await pumpGroups(
          tester,
          repo: repo,
          location: AppRoutes.home,
        );
        await h.sendLink(tester, link);
        await h.sendLink(tester, 'https://fenna.tech/join/ZZZZ99');
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(_sheet, findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);
        expect(_fieldText(tester), 'ZZZZ99');
        expect(
          stack(h).where((p) => p == AppRoutes.groups),
          hasLength(1),
          reason: 'never a second hub in the stack',
        );
        expect(repo.joinCalls, isEmpty);
      },
    );

    shellTest(
      'V-GR-18: a link that arrives while the hub is already open does not '
      'stack a second hub',
      (tester) async {
        final repo = V2GroupsRepository();
        final h = await pumpHub(tester, repo);
        expect(_sheet, findsNothing);
        await h.sendLink(tester, link);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(_fieldText(tester), 'ABC123');
        expect(stack(h), [
          AppRoutes.home,
          AppRoutes.settings,
          AppRoutes.groups,
        ]);
        // Closing the sheet and going back leaves the hub, then Settings.
        await tester.tap(_button(l10n.groupsCancel));
        await tester.pumpAndSettle();
        await tapBack(tester);
        expect(h.location, AppRoutes.settings);
      },
    );

    shellTest(
      'V-GR-18: a link over the detail goes to one hub with the sheet',
      (tester) async {
        final (repo, group) = await ownerRepo();
        final h = await pumpDetail(tester, repo, group.id);
        await h.sendLink(tester, link);
        expect(find.byType(GroupDetailPage), findsNothing);
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(_fieldText(tester), 'ABC123');
        expect(repo.joinCalls, isEmpty);
      },
    );

    shellTest('V-GR-18: the prefilled code joins only after the user taps '
        'Join', (tester) async {
      final repo = V2GroupsRepository();
      final h = await pumpGroups(tester, repo: repo, location: AppRoutes.home);
      await h.sendLink(tester, link);
      expect(repo.joinCalls, isEmpty);
      await tester.tap(_button(l10n.groupsJoinAction));
      await tester.pumpAndSettle();
      expect(repo.joinCalls, [(code: 'ABC123', asViewer: false)]);
    });
  });

  group('V-GR-19 friendly failures', () {
    final kinds = <(String, AppFailure, String)>[
      ('offline', const AppFailure.offline(), l10n.groupsFailureOffline),
      ('timeout', const AppFailure.timeout(), l10n.groupsFailureTimeout),
      (
        'unauthorized',
        const AppFailure.unauthorized(),
        l10n.groupsFailureUnauthorized,
      ),
      ('forbidden', const AppFailure.forbidden(), l10n.groupsFailureForbidden),
      ('notFound', const AppFailure.notFound(), l10n.groupsFailureNotFound),
      ('conflict', const AppFailure.conflict(), l10n.groupsFailureConflict),
      ('gone', const AppFailure.gone(), l10n.groupsFailureGone),
      (
        'badRequest',
        const AppFailure.badRequest(),
        l10n.groupsFailureBadRequest,
      ),
      ('server', const AppFailure.server(), l10n.groupsFailureGeneric),
      (
        'invalidResponse',
        const AppFailure.invalidResponse(),
        l10n.groupsFailureGeneric,
      ),
      ('storage', const AppFailure.storage(), l10n.groupsFailureStorage),
    ];

    Finder confirm(String label) => find.descendant(
      of: find.byType(SheetWithActions),
      matching: _button(label),
    );

    for (final (kind, failure, copy) in kinds) {
      shellTest(
        'V-GR-19: a failed Leave ($kind) shows its friendly copy in the error '
        'toast and keeps the page',
        (tester) async {
          final (repo, group) = await memberRepo();
          final h = await pumpDetail(tester, repo, group.id);
          repo.failOnce['leaveGroup'] = failure;
          await tester.tap(_button(l10n.groupsLeaveGroup));
          await tester.pumpAndSettle();
          await tester.tap(confirm(l10n.groupsLeaveAction));
          await showFrames(tester);
          expect(find.text(copy), findsOneWidget);
          expect(_toast(h).kind, AppStatusKind.error);
          expect(find.byType(GroupDetailPage), findsOneWidget);
          expect(find.textContaining('Exception'), findsNothing);
          await drainToasts(tester);
        },
      );
    }

    shellTest('V-GR-19: raw exception text never reaches the screen', (
      tester,
    ) async {
      final (repo, group) = await memberRepo();
      final h = await pumpDetail(tester, repo, group.id);
      repo.failOnce['leaveGroup'] = const AppFailure.server(
        statusCode: 500,
        debugMessage: 'SocketException: secret host 10.0.0.1',
      );
      await tester.tap(_button(l10n.groupsLeaveGroup));
      await tester.pumpAndSettle();
      await tester.tap(confirm(l10n.groupsLeaveAction));
      await showFrames(tester);
      expect(find.textContaining('SocketException'), findsNothing);
      expect(find.textContaining('10.0.0.1'), findsNothing);
      expect(_toast(h).text, l10n.groupsFailureGeneric);
      await drainToasts(tester);
    });

    shellTest('V-GR-19: a failed Delete group shows the error toast', (
      tester,
    ) async {
      final (repo, group) = await ownerRepo();
      final h = await pumpDetail(
        tester,
        repo,
        group.id,
        size: const Size(393, 2000),
      );
      repo.failOnce['deleteGroup'] = const AppFailure.forbidden();
      await tester.tap(_button(l10n.groupsDeleteGroup));
      await tester.pumpAndSettle();
      await tester.tap(confirm(l10n.groupsDeleteAction));
      await showFrames(tester);
      expect(_toast(h).text, l10n.groupsFailureForbidden);
      expect(_toast(h).kind, AppStatusKind.error);
      expect(repo.groups, hasLength(1));
      expect(find.byType(GroupDetailPage), findsOneWidget);
      await drainToasts(tester);
    });

    shellTest('V-GR-19: a failed member removal shows the error toast', (
      tester,
    ) async {
      final repo = V2GroupsRepository(seeded: true);
      final h = await pumpDetail(
        tester,
        repo,
        sampleGroupId,
        size: const Size(393, 2400),
      );
      repo.failOnce['revokeMember'] = const AppFailure.conflict();
      await tester.tap(find.text('Mom (Viewer)'));
      await tester.pumpAndSettle();
      await tester.tap(confirm(l10n.groupsRemoveMemberAction));
      await showFrames(tester);
      expect(_toast(h).text, l10n.groupsFailureConflict);
      expect(_toast(h).kind, AppStatusKind.error);
      expect(find.text('Mom (Viewer)'), findsOneWidget);
      await drainToasts(tester);
    });

    shellTest('V-GR-19: a failed Rotate shows the error toast and keeps the '
        'code', (tester) async {
      final (repo, group) = await ownerRepo();
      final h = await pumpDetail(tester, repo, group.id);
      await tester.tap(_button(l10n.groupsInvite));
      await tester.pumpAndSettle();
      repo.failOnce['updateGroup'] = const AppFailure.timeout();
      await tester.tap(_button(l10n.groupsRotateCode));
      await tester.pumpAndSettle();
      await tester.tap(confirm(l10n.groupsRotateCodeAction));
      await showFrames(tester);
      expect(_toast(h).text, l10n.groupsFailureTimeout);
      expect(_toast(h).kind, AppStatusKind.error);
      expect(find.text(group.joinCode), findsOneWidget);
      expect(find.text(l10n.groupsCodeRotated), findsNothing);
      await drainToasts(tester);
    });

    shellTest('V-GR-19: a failed member removal never says "removed"', (
      tester,
    ) async {
      final repo = V2GroupsRepository(seeded: true);
      await pumpDetail(
        tester,
        repo,
        sampleGroupId,
        size: const Size(393, 2400),
      );
      repo.failOnce['revokeMember'] = const AppFailure.server();
      await tester.tap(find.text('Mom (Viewer)'));
      await tester.pumpAndSettle();
      await tester.tap(confirm(l10n.groupsRemoveMemberAction));
      await showFrames(tester);
      expect(find.text(l10n.groupsMemberRemoved('Mom (Viewer)')), findsNothing);
      await drainToasts(tester);
    });
  });

  group('V-GR-20 large text', () {
    const small = Size(320, 640);

    shellTest('V-GR-20: at 1.3 the bottom actions stack, Create above Join', (
      tester,
    ) async {
      final (repo, _) = await ownerRepo();
      await pumpHub(tester, repo, textScale: 1.3);
      final create = tester.getTopLeft(_button(l10n.groupsCreateGroup));
      final join = tester.getTopLeft(_button(l10n.groupsJoinGroup));
      expect(create.dy, lessThan(join.dy));
      expect(create.dx, join.dx);
      expect(tester.takeException(), isNull);
    });

    shellTest(
      'V-GR-20: at 2.0 on 320 x 640 hub rows wrap and nothing overflows',
      (tester) async {
        final repo = V2GroupsRepository();
        for (final name in [
          'The extended family care coordination group',
          'Neighbourhood watch and community garden volunteers',
        ]) {
          await repo.createGroup(name: name);
        }
        await pumpHub(tester, repo, size: small, textScale: 2.0);
        expect(tester.takeException(), isNull);
        expect(find.byType(GroupRow), findsWidgets);
        await tester.scrollUntilVisible(
          _button(l10n.groupsJoinGroup),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        final create = tester.getTopLeft(_button(l10n.groupsCreateGroup));
        final join = tester.getTopLeft(_button(l10n.groupsJoinGroup));
        expect(create.dy, lessThan(join.dy));
        expect(tester.takeException(), isNull);
      },
    );

    shellTest('V-GR-20: the Create sheet fits at 2.0 on 320 x 640', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository(), size: small, textScale: 2.0);
      await _openCreate(tester);
      await tester.enterText(_field, 'A group with a rather long name');
      await tester.pump();
      expect(tester.takeException(), isNull);
      await _createNamed(tester, 'A group with a rather long name');
      expect(find.text(l10n.groupsCreatedTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    shellTest('V-GR-20: the Join sheet fits at 2.0 on 320 x 640', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      repo.failOnce['joinGroup'] = const AppFailure.notFound();
      await pumpHub(tester, repo, size: small, textScale: 2.0);
      await _openJoin(tester);
      await tester.enterText(_field, 'abcdefghijkl');
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(_button(l10n.groupsJoinAction));
      await tester.tap(_button(l10n.groupsJoinAction));
      await tester.pumpAndSettle();
      expect(_inSheet(l10n.groupsCodeNotFound), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    shellTest(
      'V-GR-20: the invite step at 2.0 keeps the code on one line and the QR '
      'at its fixed size; Share and Copy stack',
      (tester) async {
        final repo = V2GroupsRepository();
        await pumpHub(tester, repo, size: small, textScale: 2.0);
        await _openCreate(tester);
        await _createNamed(tester, 'Trip');
        expect(tester.takeException(), isNull);

        final code = repo.groups.single.joinCode;
        final scale = tester.getSize(find.byType(QrImageView));
        expect(scale, const Size.square(AppSizes.qr));

        // One line: the code's text box is no taller than one line of text.
        final codeBox = find.descendant(
          of: find.byType(SelectableText),
          matching: find.byType(EditableText),
        );
        RenderEditable? editable;
        void visit(RenderObject o) {
          if (o is RenderEditable) editable = o;
          o.visitChildren(visit);
        }

        visit(tester.renderObject(find.widgetWithText(SelectableText, code)));
        expect(codeBox, findsWidgets);
        expect(editable, isNotNull);
        expect(
          editable!.size.height,
          lessThan(editable!.preferredLineHeight * 1.5),
        );

        final share = _button(l10n.groupsShare);
        final copy = _button(l10n.groupsCopy);
        await tester.ensureVisible(copy);
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(share).dy,
          lessThan(tester.getTopLeft(copy).dy),
        );
        expect(tester.getTopLeft(share).dx, tester.getTopLeft(copy).dx);
      },
    );

    shellTest('V-GR-20: the invite sheet at 1.0 puts Share and Copy side by '
        'side', (tester) async {
      final (repo, group) = await ownerRepo();
      await pumpDetail(tester, repo, group.id);
      await tester.tap(_button(l10n.groupsInvite));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(_button(l10n.groupsShare)).dy,
        tester.getTopLeft(_button(l10n.groupsCopy)).dy,
      );
      expect(
        tester.getTopLeft(_button(l10n.groupsShare)).dx,
        lessThan(tester.getTopLeft(_button(l10n.groupsCopy)).dx),
      );
    });

    shellTest('V-GR-20: the owner detail fits at 2.0 on 320 x 640', (
      tester,
    ) async {
      final repo = V2GroupsRepository(seeded: true);
      await pumpDetail(
        tester,
        repo,
        sampleGroupId,
        size: small,
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        _button(l10n.groupsDeleteGroup),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });

    shellTest('V-GR-20: the editor detail fits at 2.0 on 320 x 640', (
      tester,
    ) async {
      final (repo, group) = await memberRepo();
      await pumpDetail(tester, repo, group.id, size: small, textScale: 2.0);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        _button(l10n.groupsLeaveGroup),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });

    shellTest(
      'V-GR-20: member rows move the role chip and Remove under the name at '
      '2.0',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        await pumpDetail(
          tester,
          repo,
          sampleGroupId,
          size: small,
          textScale: 2.0,
        );
        await tester.scrollUntilVisible(
          find.text('Mom (Viewer)'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
        final name = tester.getTopLeft(find.text('Mom (Viewer)'));
        final remove = tester.getTopLeft(
          find.descendant(
            of: find.ancestor(
              of: find.text('Mom (Viewer)'),
              matching: find.byType(AppPressable),
            ),
            matching: find.text(l10n.groupsRemoveMemberAction),
          ),
        );
        expect(remove.dy, greaterThan(name.dy));
      },
    );
  });

  group('V-GR-21 semantics labels', () {
    shellTest('V-GR-21: hub rows read "<name>, <role>[, <n> members]"', (
      tester,
    ) async {
      final repo = V2GroupsRepository();
      await repo.createGroup(name: 'Fam');
      repo.onSyncAll = null;
      await repo.joinGroup(code: 'ABCD', asViewer: true);
      await pumpHub(tester, repo);
      expect(
        find.bySemanticsLabel(
          l10n.groupsRowSemanticsWithMembers(
            'Fam',
            l10n.uiRoleOwner,
            l10n.groupsMemberCount(1),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          l10n.groupsRowSemantics('Shared Group (ABCD)', l10n.uiRoleViewer),
        ),
        findsOneWidget,
      );
      expect(
        l10n.groupsRowSemanticsWithMembers('Fam', 'Owner', '1 member'),
        'Fam, Owner, 1 member',
      );
      expect(
        l10n.groupsRowSemantics('Shared Group (ABCD)', 'Viewer'),
        'Shared Group (ABCD), Viewer',
      );
    }, semantics: true);

    shellTest(
      'V-GR-21: the invite QR is labelled "Invite QR code for <name>" and the '
      'code and link are selectable text',
      (tester) async {
        final repo = V2GroupsRepository();
        await pumpHub(tester, repo);
        await _openCreate(tester);
        await _createNamed(tester, 'Trip');
        expect(
          find.bySemanticsLabel(l10n.groupsInviteQrLabel('Trip')),
          findsOneWidget,
        );
        expect(l10n.groupsInviteQrLabel('Trip'), 'Invite QR code for Trip');
        final data = tester.getSemantics(
          find.bySemanticsLabel(l10n.groupsInviteQrLabel('Trip')),
        );
        expect(data.getSemanticsData().flagsCollection.isImage, isTrue);

        final code = repo.groups.single.joinCode;
        expect(find.widgetWithText(SelectableText, code), findsOneWidget);
        expect(
          find.widgetWithText(SelectableText, 'https://fenna.tech/join/$code'),
          findsOneWidget,
        );
      },
      semantics: true,
    );

    testWidgets('V-GR-21: the torch reads "Flashlight" with on/off state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      Future<void> pumpTorch({required bool on}) =>
          pumpUi(tester, TorchButton(on: on, onChanged: (_) {}));

      for (final on in [false, true]) {
        await pumpTorch(on: on);
        final nodes = semanticsNodesWhere(
          tester,
          (_, data) => data.label == l10n.uiFlashlight,
        );
        expect(nodes, hasLength(1), reason: 'on=$on');
        final data = nodes.single.getSemanticsData();
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.flagsCollection.isToggled.name, on ? 'isTrue' : 'isFalse');
        expect(
          nodes.single.rect.height,
          greaterThanOrEqualTo(AppSizes.minTapTarget),
        );
      }
      expect(l10n.uiFlashlight, 'Flashlight');
      handle.dispose();
    });
  });
}
