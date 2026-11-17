// Groups v2 accessibility rules A11Y-GR-1..10 (docs/design/v2/a11y.md section
// 4.6), checked through semantics nodes, announcements and focus. The app runs
// over fakes (support/groups_v2_harness.dart). Layout and large-text rules are
// in groups_v2_rules_test.dart (V-GR-1, V-GR-20).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/join_group_sheet.dart';
import 'package:navigatemyday/features/groups/widgets/qr_scan_sheet.dart';
import 'package:navigatemyday/theme/app_palette.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

import '../../fixtures/groups_fixtures.dart';
import '../../ui/support/semantics_probe.dart';
import 'support/groups_v2_harness.dart';

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

Finder get _sheet => find.byType(SheetContainer);

Finder get _field => find.byType(TextField);

/// Semantics data of every node whose label is exactly [label].
List<SemanticsData> _nodes(WidgetTester tester, String label) =>
    semanticsNodesWhere(
      tester,
      (_, data) => data.label == label,
    ).map((n) => n.getSemanticsData()).toList();

/// The single node labelled [label].
SemanticsData _node(WidgetTester tester, String label) {
  final nodes = _nodes(tester, label);
  expect(nodes, hasLength(1), reason: 'one node labelled "$label"');
  return nodes.single;
}

/// Labels in simulated screen reader order.
List<String> _readingOrder(WidgetTester tester) => [
  for (final node in tester.semantics.simulatedAccessibilityTraversal())
    node.getSemanticsData().label,
];

int _indexOf(List<String> order, bool Function(String label) test) =>
    order.indexWhere(test);

Future<void> _openJoin(WidgetTester tester) async {
  await tester.tap(_button(l10n.groupsJoinGroup));
  await tester.pumpAndSettle();
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// What the focused node is, by its debug label.
String? _focusLabel() => FocusManager.instance.primaryFocus?.debugLabel;

void main() {
  group('A11Y-GR-1 hub', () {
    semanticsTest(
      'A11Y-GR-1: reading order is the title heading, the rows, then Create '
      'and Join',
      (tester) async {
        final repo = V2GroupsRepository();
        await repo.createGroup(name: 'Zed Team');
        await repo.createGroup(name: 'Alpha Club');
        await pumpHub(tester, repo);
        final order = _readingOrder(tester);
        final title = _indexOf(order, (l) => l == l10n.groupsTitle);
        final zed = _indexOf(order, (l) => l.startsWith('Zed Team'));
        final alpha = _indexOf(order, (l) => l.startsWith('Alpha Club'));
        final create = _indexOf(order, (l) => l == l10n.groupsCreateGroup);
        final join = _indexOf(order, (l) => l == l10n.groupsJoinGroup);
        for (final i in [title, zed, alpha, create, join]) {
          expect(i, isNonNegative, reason: '$order');
        }
        expect(title, lessThan(zed));
        expect(zed, lessThan(alpha));
        expect(alpha, lessThan(create));
        expect(create, lessThan(join));

        final heading = semanticsNodesWhere(
          tester,
          (_, d) => d.label == l10n.groupsTitle && d.flagsCollection.isHeader,
        );
        expect(heading, isNotEmpty);
      },
    );

    semanticsTest(
      'A11Y-GR-1: a row is one button "<name>, <role>[, <n> members]", at '
      'least 56 high, with no separate avatar or chevron node',
      (tester) async {
        final repo = V2GroupsRepository();
        await repo.createGroup(name: 'Zed Team');
        await pumpHub(tester, repo);
        final label = l10n.groupsRowSemanticsWithMembers(
          'Zed Team',
          l10n.uiRoleOwner,
          l10n.groupsMemberCount(1),
        );
        final nodes = semanticsNodesWhere(tester, (_, d) => d.label == label);
        expect(nodes, hasLength(1));
        final data = nodes.single.getSemanticsData();
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        expect(nodes.single.rect.height, greaterThanOrEqualTo(56));
        // The role chip text and the name are inside this node, not beside it.
        expect(
          semanticsNodesLabelled(tester, 'Zed Team'),
          hasLength(1),
          reason: 'the name appears in the row node only',
        );
        expect(_nodes(tester, l10n.uiRoleOwner), isEmpty);
      },
    );

    semanticsTest('A11Y-GR-1: Create and Join are 52 dp buttons', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository());
      for (final label in [l10n.groupsCreateGroup, l10n.groupsJoinGroup]) {
        final data = _node(tester, label);
        expect(data.flagsCollection.isButton, isTrue, reason: label);
        expect(
          tester.getSize(_button(label)).height,
          greaterThanOrEqualTo(AppSizes.buttonHeight),
          reason: label,
        );
      }
    });
  });

  group('A11Y-GR-2 hub states', () {
    semanticsTest('A11Y-GR-2: the skeleton row is one "Loading groups" node', (
      tester,
    ) async {
      final gate = Completer<Result<SyncOutcome, AppFailure>>();
      final repo = V2GroupsRepository()..onSyncAll = (_) => gate.future;
      await pumpHub(tester, repo);
      expect(_nodes(tester, l10n.groupsLoading), hasLength(1));
      gate.complete(const Ok(SyncOutcome(cursor: 'c')));
      await tester.pumpAndSettle();
      expect(_nodes(tester, l10n.groupsLoading), isEmpty);
    });

    semanticsTest(
      'A11Y-GR-2: the error banner is announced assertively and has a '
      'Retry button',
      (tester) async {
        final log = AnnouncementLog(tester);
        final repo = V2GroupsRepository()
          ..onSyncAll = (_) async => const Err(AppFailure.offline());
        await pumpHub(tester, repo);
        expect(
          log.entries.where(
            (e) =>
                e.assertive &&
                e.message.contains(l10n.groupsSyncFailedTitle) &&
                e.message.contains(l10n.groupsFailureOffline),
          ),
          isNotEmpty,
          reason: '${log.entries}',
        );
        final retry = _node(tester, l10n.groupsRetry);
        expect(retry.flagsCollection.isButton, isTrue);
      },
    );

    semanticsTest(
      'A11Y-GR-2: pull to refresh has the custom action "Refresh"',
      (tester) async {
        final (repo, _) = await ownerRepo();
        await pumpHub(tester, repo);
        final before = repo.syncAllCursors.length;
        performCustomAction(tester, l10n.groupsRefresh);
        await tester.pumpAndSettle();
        expect(repo.syncAllCursors.length, before + 1);
      },
    );
  });

  group('A11Y-GR-3 create sheet', () {
    Future<void> openCreate(
      WidgetTester tester,
      V2GroupsRepository repo,
    ) async {
      await pumpHub(tester, repo);
      await tester.tap(_button(l10n.groupsCreateGroup));
      await tester.pumpAndSettle();
    }

    semanticsTest('A11Y-GR-3: Name reads "Name, required"', (tester) async {
      await openCreate(tester, V2GroupsRepository());
      final nodes = semanticsNodesWhere(
        tester,
        (_, d) =>
            d.flagsCollection.isTextField &&
            d.label.contains(l10n.uiRequiredLabel(l10n.groupsNameLabel)),
      );
      expect(nodes, hasLength(1));
      expect(l10n.uiRequiredLabel('Name'), 'Name, required');
    });

    semanticsTest(
      'A11Y-GR-3: Create is disabled with a hint until the field has a name',
      (tester) async {
        await openCreate(tester, V2GroupsRepository());
        final disabled = _node(tester, l10n.groupsCreateAction);
        expect(disabled.flagsCollection.isEnabled.name, 'isFalse');
        expect(disabled.hint, l10n.groupsCreateDisabledHint);
        await tester.enterText(_field, 'Trip');
        await tester.pump();
        final enabled = _node(tester, l10n.groupsCreateAction);
        expect(enabled.flagsCollection.isEnabled.name, 'isTrue');
        expect(enabled.hint, isEmpty);
      },
    );

    semanticsTest(
      'A11Y-GR-3: while creating the button reads as loading, stays enabled '
      'and ignores taps',
      (tester) async {
        final repo = V2GroupsRepository()..createGate = Completer<void>();
        await openCreate(tester, repo);
        await tester.enterText(_field, 'Trip');
        await tester.pump();
        await tester.tap(_button(l10n.groupsCreateAction));
        await tester.pump();
        final data = _node(tester, l10n.groupsCreateAction);
        expect(data.value, l10n.uiLoading);
        expect(data.flagsCollection.isEnabled.name, 'isTrue');
        await tester.tap(_button(l10n.groupsCreateAction));
        await tester.pump();
        expect(repo.createCalls, hasLength(1));
        repo.createGate!.complete();
        await tester.pumpAndSettle();
      },
    );

    semanticsTest(
      'A11Y-GR-3: a failed create is announced assertively inline and focus '
      'returns to the Name field',
      (tester) async {
        final log = AnnouncementLog(tester);
        final repo = V2GroupsRepository();
        repo.failOnce['createGroup'] = const AppFailure.server();
        await openCreate(tester, repo);
        await tester.enterText(_field, 'Trip');
        await tester.pump();
        await tester.tap(_button(l10n.groupsCreateAction));
        await tester.pumpAndSettle();
        expect(
          log.entries.where(
            (e) => e.assertive && e.message == l10n.groupsFailureGeneric,
          ),
          isNotEmpty,
          reason: '${log.entries}',
        );
        expect(tester.widget<TextField>(_field).focusNode?.hasFocus, isTrue);
      },
    );
  });

  group('A11Y-GR-4 invite step', () {
    semanticsTest(
      'A11Y-GR-4: the QR is an image labelled "Invite QR code for <name>"; '
      'the code is selectable text read by character; Share, Copy and Done '
      'are 52 dp',
      (tester) async {
        final repo = V2GroupsRepository();
        await pumpHub(tester, repo);
        await tester.tap(_button(l10n.groupsCreateGroup));
        await tester.pumpAndSettle();
        await tester.enterText(_field, 'Trip');
        await tester.pump();
        await tester.tap(_button(l10n.groupsCreateAction));
        await tester.pumpAndSettle();

        final qr = _node(tester, l10n.groupsInviteQrLabel('Trip'));
        expect(qr.flagsCollection.isImage, isTrue);

        final code = repo.groups.single.joinCode;
        final codeNodes = semanticsNodesWhere(
          tester,
          (_, d) => d.attributedLabel.string.endsWith(code),
        );
        expect(codeNodes, isNotEmpty);
        final spoken = codeNodes.first.getSemanticsData().attributedLabel;
        expect(spoken.string, '${l10n.groupsInviteCodeLabel}, $code');
        expect(
          spoken.attributes.whereType<SpellOutStringAttribute>(),
          hasLength(1),
          reason: 'the code is spelled out',
        );
        expect(find.widgetWithText(SelectableText, code), findsOneWidget);

        for (final label in [
          l10n.groupsShare,
          l10n.groupsCopy,
          l10n.groupsDone,
        ]) {
          expect(
            tester.getSize(_button(label)).height,
            greaterThanOrEqualTo(AppSizes.buttonHeight),
            reason: label,
          );
        }
      },
    );

    semanticsTest('A11Y-GR-4: Copy announces "Invite link copied"', (
      tester,
    ) async {
      mockClipboard(tester);
      final log = AnnouncementLog(tester);
      final (repo, group) = await ownerRepo(name: 'Fam');
      await pumpDetail(tester, repo, group.id);
      await tester.tap(_button(l10n.groupsInvite));
      await tester.pumpAndSettle();
      await tester.tap(_button(l10n.groupsCopy));
      await showFrames(tester);
      expect(
        log.entries.map((e) => e.message),
        contains(l10n.groupsInviteLinkCopied),
      );
      await drainToasts(tester);
    });

    for (final scheme in AppColorScheme.values) {
      test('A11Y-GR-4: the QR modules on their tile reach 7:1 in dark '
          '(${scheme.name})', () {
        final p = AppPalette.of(scheme, Brightness.dark);
        // Dark mode: light tile (`foreground`), dark modules (`background`).
        expect(
          _contrast(p.background, p.foreground),
          greaterThanOrEqualTo(7.0),
        );
        final light = AppPalette.of(scheme, Brightness.light);
        expect(
          _contrast(light.foreground, light.surface),
          greaterThanOrEqualTo(7.0),
        );
      });
    }
  });

  group('A11Y-GR-5 join sheet', () {
    semanticsTest(
      'A11Y-GR-5: "Join as viewer" is one node with the hint text; Join is '
      'disabled with a hint under 4 characters',
      (tester) async {
        await pumpHub(tester, V2GroupsRepository());
        await _openJoin(tester);
        final viewer = semanticsNodesWhere(
          tester,
          (_, d) => d.label.contains(l10n.groupsJoinAsViewer),
        );
        expect(viewer, hasLength(1));
        expect(
          viewer.single.getSemanticsData().label,
          contains(l10n.groupsJoinAsViewerHint),
        );

        final join = _node(tester, l10n.groupsJoinAction);
        expect(join.flagsCollection.isEnabled.name, 'isFalse');
        expect(join.hint, l10n.groupsJoinDisabledHint);
        expect(
          l10n.groupsJoinDisabledHint,
          'Enter the invite code, at least 4 characters',
        );
        await tester.enterText(_field, 'abcd');
        await tester.pump();
        expect(
          _node(tester, l10n.groupsJoinAction).flagsCollection.isEnabled.name,
          'isTrue',
        );
      },
    );

    semanticsTest('A11Y-GR-5: the code field reads "Invite code, required"', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository());
      await _openJoin(tester);
      final nodes = semanticsNodesWhere(
        tester,
        (_, d) =>
            d.flagsCollection.isTextField &&
            d.label.contains(l10n.uiRequiredLabel(l10n.groupsInviteCodeLabel)),
      );
      expect(nodes, hasLength(1));
    });

    semanticsTest(
      'A11Y-GR-5: initial focus is the title, never Join; a prefilled code '
      'from a link is announced when the sheet opens',
      (tester) async {
        final log = AnnouncementLog(tester);
        final h = await pumpGroups(
          tester,
          repo: V2GroupsRepository(),
          location: '/home',
        );
        await h.sendLink(tester, 'https://fenna.tech/join/xk92p9');
        expect(_focusLabel(), 'JoinTitle');
        expect(
          log.entries.map((e) => e.message),
          contains(l10n.groupsCodePrefilled('XK92P9')),
        );
        expect(
          l10n.groupsCodePrefilled('XK92P9'),
          'Invite code XK92P9 filled in. Choose Join to continue.',
        );
      },
    );

    semanticsTest('A11Y-GR-5: opening the empty sheet focuses the title', (
      tester,
    ) async {
      await pumpHub(tester, V2GroupsRepository());
      await _openJoin(tester);
      expect(_focusLabel(), 'JoinTitle');
    });
  });

  group('A11Y-GR-6 join error', () {
    semanticsTest(
      'A11Y-GR-6: "Code not found" is announced assertively, focus moves to '
      'the code field and the text is kept',
      (tester) async {
        final log = AnnouncementLog(tester);
        final repo = V2GroupsRepository();
        repo.failOnce['joinGroup'] = const AppFailure.notFound();
        await pumpHub(tester, repo);
        await _openJoin(tester);
        await tester.enterText(_field, 'zzzz');
        await tester.pump();
        await tester.tap(_button(l10n.groupsJoinAction));
        await tester.pumpAndSettle();
        expect(
          log.entries.where(
            (e) => e.assertive && e.message == l10n.groupsCodeNotFound,
          ),
          isNotEmpty,
          reason: '${log.entries}',
        );
        expect(_focusLabel(), 'JoinCode');
        expect(tester.widget<TextField>(_field).controller!.text, 'ZZZZ');
      },
    );

    semanticsTest('A11Y-GR-6: the generic failure copy is announced the same '
        'way', (tester) async {
      final log = AnnouncementLog(tester);
      final repo = V2GroupsRepository();
      repo.failOnce['joinGroup'] = const AppFailure.forbidden();
      await pumpHub(tester, repo);
      await _openJoin(tester);
      await tester.enterText(_field, 'zzzz');
      await tester.pump();
      await tester.tap(_button(l10n.groupsJoinAction));
      await tester.pumpAndSettle();
      expect(
        log.entries.where(
          (e) => e.assertive && e.message == l10n.groupsFailureForbidden,
        ),
        isNotEmpty,
      );
      expect(_focusLabel(), 'JoinCode');
    });

    semanticsTest('A11Y-GR-6: Join reads as loading while joining and ignores '
        'taps', (tester) async {
      final repo = V2GroupsRepository()..joinGate = Completer<void>();
      await pumpHub(tester, repo);
      await _openJoin(tester);
      await tester.enterText(_field, 'abcd');
      await tester.pump();
      await tester.tap(_button(l10n.groupsJoinAction));
      await tester.pump();
      final data = _node(tester, l10n.groupsJoinAction);
      expect(data.value, l10n.uiLoading);
      expect(data.flagsCollection.isEnabled.name, 'isTrue');
      await tester.tap(_button(l10n.groupsJoinAction));
      await tester.pump();
      expect(repo.joinCalls, hasLength(1));
      repo.joinGate!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('A11Y-GR-7 scan screen', () {
    late ValueChanged<String> detect;

    Future<ShellHarness> openScanner(
      WidgetTester tester, {
      Size size = const Size(393, 852),
    }) async {
      final h = await pumpHub(tester, V2GroupsRepository(), size: size);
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
      return h;
    }

    semanticsTest(
      'A11Y-GR-7: "Enter code instead" comes before the camera preview in the '
      'reading order, and the preview is labelled',
      (tester) async {
        await openScanner(tester);
        final order = _readingOrder(tester);
        final enter = order.indexOf(l10n.qrScanEnterCode);
        final preview = order.indexOf(l10n.groupsScanViewfinder);
        expect(enter, isNonNegative, reason: '$order');
        expect(preview, isNonNegative, reason: '$order');
        expect(enter, lessThan(preview));
        expect(
          l10n.groupsScanViewfinder,
          'Camera viewfinder. Point at the invite QR code.',
        );
      },
    );

    semanticsTest('A11Y-GR-7: Cancel is at least 74 x 48 and "Enter code '
        'instead" is a button', (tester) async {
      await openScanner(tester);
      final cancel = semanticsNodesWhere(
        tester,
        (_, d) =>
            d.label == l10n.qrScanCancel &&
            tester.getSize(find.byType(QrScanSheet)).width > 0,
      );
      // Two "Cancel" nodes exist (the scanner's and the Join sheet's, which is
      // covered); the scanner's is the one inside the scanner.
      final scannerCancel = find.descendant(
        of: find.byType(QrScanSheet),
        matching: find.widgetWithText(TextButton, l10n.qrScanCancel),
      );
      expect(cancel, isNotEmpty);
      final size = tester.getSize(scannerCancel);
      expect(size.width, greaterThanOrEqualTo(74));
      expect(size.height, greaterThanOrEqualTo(48));
      final enter = semanticsNodesWhere(
        tester,
        (_, d) => d.label == l10n.qrScanEnterCode,
      );
      expect(enter.single.getSemanticsData().flagsCollection.isButton, isTrue);
    });

    semanticsTest(
      'A11Y-GR-7: a found code announces "Invite code found" and returns to '
      'the Join sheet',
      (tester) async {
        final log = AnnouncementLog(tester);
        await openScanner(tester);
        detect('https://fenna.tech/join/abc123');
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        expect(
          log.entries.map((e) => e.message),
          contains(l10n.groupsCodeFound),
        );
        expect(find.byType(QrScanSheet), findsNothing);
        expect(_sheet, findsOneWidget);
      },
    );

    semanticsTest(
      'A11Y-GR-7: the invalid-QR message is announced politely and persists',
      (tester) async {
        final log = AnnouncementLog(tester);
        await openScanner(tester);
        detect('https://evil.com/join/ABC123');
        await tester.pump();
        expect(
          log.entries.where(
            (e) => !e.assertive && e.message == l10n.qrScanNotInvite,
          ),
          isNotEmpty,
          reason: '${log.entries}',
        );
        await tester.pump(const Duration(seconds: 10));
        expect(find.text(l10n.qrScanNotInvite), findsOneWidget);
        final live = semanticsNodesWhere(
          tester,
          (_, d) =>
              d.label == l10n.qrScanNotInvite && d.flagsCollection.isLiveRegion,
        );
        expect(live, isNotEmpty);
      },
    );

    semanticsTest(
      'A11Y-GR-7: with the camera denied the preview is out of the reading '
      'order and "Enter code instead" is still there',
      (tester) async {
        mockCamera(tester, CameraAnswer.denied);
        await pumpHub(tester, V2GroupsRepository());
        await _openJoin(tester);
        await tester.tap(_button(l10n.groupsScanQr));
        await tester.pumpAndSettle();
        final order = _readingOrder(tester);
        expect(order, isNot(contains(l10n.groupsScanViewfinder)));
        expect(order, contains(l10n.qrScanEnterCode));
        expect(order, contains(l10n.qrScanPermissionDenied));
      },
    );

    for (final scheme in AppColorScheme.values) {
      for (final brightness in Brightness.values) {
        test('A11Y-GR-7: white text on the 0.6 scrim over a white camera '
            'reaches 4.5:1 (${scheme.name} ${brightness.name})', () {
          final p = AppPalette.of(scheme, brightness);
          final layer = Color.alphaBlend(
            p.scrim.withValues(alpha: 0.6),
            Colors.white,
          );
          expect(_contrast(p.onAccent, layer), greaterThanOrEqualTo(4.5));
        });
      }
    }
  });

  group('A11Y-GR-8 joined screen', () {
    semanticsTest(
      'A11Y-GR-8: the "Joined <name>" heading takes the focus; View group is '
      'a 52 dp button',
      (tester) async {
        await pumpHub(tester, V2GroupsRepository());
        await _openJoin(tester);
        await tester.enterText(_field, 'abcd');
        await tester.pump();
        await tester.tap(_button(l10n.groupsJoinAction));
        await tester.pumpAndSettle();
        const name = 'Shared Group (ABCD)';
        final heading = semanticsNodesWhere(
          tester,
          (_, d) =>
              d.label == l10n.groupsJoinedTitle(name) &&
              d.flagsCollection.isHeader,
        );
        expect(heading, hasLength(1));
        expect(_focusLabel(), 'JoinTitle');
        final view = _node(tester, l10n.groupsViewGroup);
        expect(view.flagsCollection.isButton, isTrue);
        expect(
          tester.getSize(_button(l10n.groupsViewGroup)).height,
          greaterThanOrEqualTo(AppSizes.buttonHeight),
        );
      },
    );
  });

  group('A11Y-GR-9 detail', () {
    const tall = Size(393, 2400);

    semanticsTest(
      'A11Y-GR-9: the title is the group name, the role reads "Your role: '
      '<role>" and the sections are headings',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        await pumpDetail(tester, repo, sampleGroupId, size: tall);
        final title = semanticsNodesWhere(
          tester,
          (_, d) => d.label == 'Family Care' && d.flagsCollection.isHeader,
        );
        expect(title, hasLength(1));
        expect(
          _nodes(tester, l10n.groupsYourRole(l10n.uiRoleOwner)),
          hasLength(1),
        );
        expect(l10n.groupsYourRole('Owner'), 'Your role: Owner');
        for (final section in [
          l10n.groupsMembers,
          l10n.groupsSharedPlaces,
          l10n.groupsSharedEvents,
        ]) {
          final nodes = semanticsNodesWhere(
            tester,
            (_, d) => d.label == section && d.flagsCollection.isHeader,
          );
          expect(nodes, hasLength(1), reason: section);
        }
      },
    );

    semanticsTest(
      'A11Y-GR-9: member rows read "<name>, <role>"; each other member is a '
      'tap target with no long press; your own row is not a button',
      (tester) async {
        final repo = V2GroupsRepository(seeded: true);
        await pumpDetail(tester, repo, sampleGroupId, size: tall);
        final mom = _node(
          tester,
          l10n.groupsMemberRowSemantics('Mom (Viewer)', l10n.uiRoleViewer),
        );
        expect(mom.flagsCollection.isButton, isTrue);
        expect(mom.hasAction(SemanticsAction.tap), isTrue);
        expect(mom.hasAction(SemanticsAction.longPress), isFalse);
        expect(mom.hint, l10n.groupsRemoveMemberHint);

        final me = _node(
          tester,
          l10n.groupsMemberRowSemantics(
            l10n.groupsMemberYou('You (Owner)'),
            l10n.uiRoleOwner,
          ),
        );
        expect(me.flagsCollection.isButton, isFalse);
        expect(me.hasAction(SemanticsAction.tap), isFalse);
        expect(me.hasAction(SemanticsAction.longPress), isFalse);
      },
    );

    semanticsTest('A11Y-GR-9: Invite and Delete group are 52 dp rows', (
      tester,
    ) async {
      final repo = V2GroupsRepository(seeded: true);
      await pumpDetail(tester, repo, sampleGroupId, size: tall);
      for (final label in [l10n.groupsInvite, l10n.groupsDeleteGroup]) {
        expect(_node(tester, label).flagsCollection.isButton, isTrue);
        expect(
          tester.getSize(_button(label)).height,
          greaterThanOrEqualTo(AppSizes.buttonHeight),
          reason: label,
        );
      }
    });

    semanticsTest('A11Y-GR-9: Leave group is a 52 dp row for an editor', (
      tester,
    ) async {
      final (repo, group) = await memberRepo();
      await pumpDetail(tester, repo, group.id, size: tall);
      expect(
        _node(tester, l10n.groupsLeaveGroup).flagsCollection.isButton,
        isTrue,
      );
      expect(
        tester.getSize(_button(l10n.groupsLeaveGroup)).height,
        greaterThanOrEqualTo(AppSizes.buttonHeight),
      );
      expect(
        _nodes(tester, l10n.groupsYourRole(l10n.uiRoleEditor)),
        hasLength(1),
      );
    });

    semanticsTest('A11Y-GR-9: members loading is one "Loading members" node; '
        'failure has Retry', (tester) async {
      final gate = Completer<Result<List<GroupMember>, AppFailure>>();
      final (repo, group) = await ownerRepo(name: 'Fam');
      repo.onListMembers = (_) => gate.future;
      await pumpDetail(tester, repo, group.id, size: tall);
      // One node carries the loading text (it is read with the section
      // header, not as separate skeleton blocks).
      expect(
        semanticsNodesLabelled(tester, l10n.groupsLoadingMembers),
        hasLength(1),
      );
      gate.complete(const Err(AppFailure.offline()));
      await tester.pumpAndSettle();
      expect(
        semanticsNodesLabelled(tester, l10n.groupsLoadingMembers),
        isEmpty,
      );
      expect(_node(tester, l10n.groupsRetry).flagsCollection.isButton, isTrue);
    });
  });

  group('A11Y-GR-10 destructive sheets and removal', () {
    semanticsTest(
      'A11Y-GR-10: a destructive sheet names its route and is a route scope',
      (tester) async {
        final (repo, group) = await memberRepo();
        await pumpDetail(tester, repo, group.id);
        await tester.tap(_button(l10n.groupsLeaveGroup));
        await tester.pumpAndSettle();
        final title = l10n.groupsLeaveTitle(group.name);
        final named = semanticsNodesWhere(
          tester,
          (_, d) => d.flagsCollection.namesRoute && d.label == title,
        );
        expect(named, isNotEmpty);
        expect(find.byType(SheetWithActions), findsOneWidget);
      },
    );

    semanticsTest(
      'A11Y-GR-10: after leaving, focus returns to the "Groups" heading and '
      'the toast announces "Left group"',
      (tester) async {
        final log = AnnouncementLog(tester);
        final (repo, group) = await memberRepo();
        await pumpDetail(tester, repo, group.id);
        await tester.tap(_button(l10n.groupsLeaveGroup));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(SheetWithActions),
            matching: _button(l10n.groupsLeaveAction),
          ),
        );
        await showFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(find.byType(GroupsHubPage), findsOneWidget);
        expect(
          log.entries.map((e) => e.message),
          contains(l10n.groupsLeftToast),
        );
        final focused = FocusManager.instance.primaryFocus;
        expect(focused?.context, isNotNull);
        expect(
          find.descendant(
            of: find.byWidget(focused!.context!.widget),
            matching: find.text(l10n.groupsTitle),
          ),
          findsOneWidget,
          reason: 'focus is on the hub "Groups" title',
        );
        await drainToasts(tester);
      },
    );

    semanticsTest(
      'A11Y-GR-10: a group removed while open announces "Removed from <name>"',
      (tester) async {
        final log = AnnouncementLog(tester);
        final (repo, group) = await ownerRepo(name: 'Care Team');
        final h = await pumpDetail(tester, repo, group.id);
        repo.onSyncAll = (_) async => Ok(
          SyncOutcome(
            cursor: 'c2',
            pages: [
              fxPage(revokedGroupIds: [group.id]),
            ],
          ),
        );
        await groupsOf(h).syncAll();
        await showFrames(tester);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(
          log.entries.map((e) => e.message),
          contains(l10n.groupsRemovedFrom('Care Team')),
        );
        await drainToasts(tester);
      },
    );
  });
}
