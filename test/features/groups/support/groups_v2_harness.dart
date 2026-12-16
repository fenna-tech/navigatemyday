// Shared setup for the Groups v2 tests (V-GR-1..21, A11Y-GR-1..10).
//
// Pumps the real `NavigateMyDayApp` (router, toast host, Settings > Groups
// routes) over fakes with [ShellHarness], then goes to the hub or a detail
// route. No network and no plugins: the repository is a
// [V2GroupsRepository], sharing and the clipboard are recorded.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/links/external_url_launcher.dart';
import 'package:navigatemyday/data/links/invite_share_service.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/settings/models/app_theme_preference.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/widgets/join_group_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

import '../../../app/support/shell_harness.dart';
import '../../../support/back_button_finder.dart';
import '../../../ui/support/semantics_probe.dart';
import '../../../fixtures/groups_fixtures.dart';
import 'groups_test_support.dart';

export '../../../app/support/shell_harness.dart'
    show ShellHarness, shellTest, semanticsTest;

/// English strings, for text finders (never ad-hoc literals).
final AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));

/// A scripted repository that also records the calls the v2 rules look at
/// (create, join, delete, rotate, revoke) and can fail one method once.
class V2GroupsRepository extends ScriptedGroupsRepository {
  V2GroupsRepository({super.seeded});

  /// One-shot failure per method name (`createGroup`, `joinGroup`,
  /// `updateGroup`, `deleteGroup`, `leaveGroup`, `revokeMember`).
  final Map<String, AppFailure> failOnce = {};

  /// When set, the call waits for it (a request in flight).
  Completer<void>? createGate;
  Completer<void>? joinGate;
  Completer<void>? deleteGate;

  final List<String> createCalls = [];
  final List<({String code, bool asViewer})> joinCalls = [];
  final List<String> deleteCalls = [];
  final List<String> rotateCalls = [];
  final List<({String groupId, String memberId})> revokeCalls = [];

  @override
  Future<Result<SharedGroup, AppFailure>> createGroup({required String name}) {
    createCalls.add(name);
    final gate = createGate;
    if (gate != null) {
      return gate.future.then((_) => super.createGroup(name: name));
    }
    final failure = failOnce.remove('createGroup');
    if (failure != null) return Future.value(Err(failure));
    return super.createGroup(name: name);
  }

  @override
  Future<Result<SharedGroup, AppFailure>> joinGroup({
    required String code,
    bool asViewer = false,
  }) {
    joinCalls.add((code: code, asViewer: asViewer));
    final gate = joinGate;
    if (gate != null) {
      return gate.future.then(
        (_) => super.joinGroup(code: code, asViewer: asViewer),
      );
    }
    final failure = failOnce.remove('joinGroup');
    if (failure != null) return Future.value(Err(failure));
    return super.joinGroup(code: code, asViewer: asViewer);
  }

  @override
  Future<Result<SharedGroup, AppFailure>> updateGroup(
    String groupId, {
    String? name,
    bool rotateCode = false,
  }) {
    if (rotateCode) rotateCalls.add(groupId);
    final failure = failOnce.remove('updateGroup');
    if (failure != null) return Future.value(Err(failure));
    return super.updateGroup(groupId, name: name, rotateCode: rotateCode);
  }

  @override
  Future<Result<void, AppFailure>> deleteGroup(String groupId) {
    deleteCalls.add(groupId);
    final gate = deleteGate;
    if (gate != null) {
      return gate.future.then((_) => super.deleteGroup(groupId));
    }
    final failure = failOnce.remove('deleteGroup');
    if (failure != null) return Future.value(Err(failure));
    return super.deleteGroup(groupId);
  }

  @override
  Future<Result<void, AppFailure>> leaveGroup(String groupId) {
    final failure = failOnce.remove('leaveGroup');
    if (failure != null) {
      leaveCalls.add(groupId);
      return Future.value(Err(failure));
    }
    return super.leaveGroup(groupId);
  }

  @override
  Future<Result<void, AppFailure>> revokeMember(
    String groupId,
    String memberId,
  ) {
    revokeCalls.add((groupId: groupId, memberId: memberId));
    final failure = failOnce.remove('revokeMember');
    if (failure != null) return Future.value(Err(failure));
    return super.revokeMember(groupId, memberId);
  }
}

/// Records what the share sheet would be given.
class RecordingShare implements InviteShareService {
  final List<({String text, String subject, Rect? origin})> calls = [];

  @override
  Future<void> shareInvite({
    required String text,
    required String subject,
    Rect? origin,
  }) async {
    calls.add((text: text, subject: subject, origin: origin));
  }
}

/// Records every URL the app asked to open; [result] is what `open` answers.
class RecordingLauncher implements ExternalUrlLauncher {
  final List<Uri> opened = [];
  bool result = true;

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return result;
  }
}

/// Handles the platform clipboard channel for the test and returns the texts
/// written to it.
List<String> mockClipboard(WidgetTester tester) {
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
  return copied;
}

/// Pumps the app over [repo] and goes to [location] (default the hub).
///
/// [settle] false returns after a plain pump, for tests that hold a request
/// open and must not wait for it.
Future<ShellHarness> pumpGroups(
  WidgetTester tester, {
  V2GroupsRepository? repo,
  String location = AppRoutes.groups,
  Size size = const Size(393, 852),
  double textScale = 1.0,
  bool use24Hour = false,
  RecordingShare? share,
  RecordingLauncher? launcher,
  bool settle = true,
  double bottomInset = 0,
  bool dark = false,
}) async {
  final h = ShellHarness(
    overrides: [
      groupsRepositoryProvider.overrideWithValue(repo ?? V2GroupsRepository()),
      inviteShareServiceProvider.overrideWithValue(share ?? RecordingShare()),
      externalUrlLauncherProvider.overrideWithValue(
        launcher ?? RecordingLauncher(),
      ),
    ],
  );
  if (textScale != 1.0) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
  }
  await h.pump(tester, size: size, bottomInset: bottomInset);
  if (use24Hour) h.settings.setUse24HourTime(true);
  if (dark) h.settings.setThemePreference(AppThemePreference.dark);
  h.router.go(location);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
  return h;
}

/// Pumps the hub; the repository already holds the groups the test created.
Future<ShellHarness> pumpHub(
  WidgetTester tester,
  V2GroupsRepository repo, {
  Size size = const Size(393, 852),
  double textScale = 1.0,
  bool settle = true,
  RecordingShare? share,
}) => pumpGroups(
  tester,
  repo: repo,
  size: size,
  textScale: textScale,
  settle: settle,
  share: share,
);

/// Pumps the detail route of [groupId], with the hub underneath (the stack is
/// Home > Settings > Groups > Detail, so "pop to the hub" is observable).
Future<ShellHarness> pumpDetail(
  WidgetTester tester,
  V2GroupsRepository repo,
  String groupId, {
  Size size = const Size(393, 852),
  double textScale = 1.0,
  bool use24Hour = false,
  bool settle = true,
  RecordingShare? share,
  RecordingLauncher? launcher,
  bool dark = false,
}) async {
  final h = await pumpGroups(
    tester,
    repo: repo,
    size: size,
    textScale: textScale,
    use24Hour: use24Hour,
    share: share,
    launcher: launcher,
    dark: dark,
  );
  h.router.push(AppRoutes.groupDetail(groupId));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
  return h;
}

/// The groups notifier of the harness' container.
GroupsNotifier groupsOf(ShellHarness h) =>
    h.container.read(groupsNotifierProvider.notifier);

/// A repo holding one owner group named [name]; returns it too.
Future<(V2GroupsRepository, SharedGroup)> ownerRepo({
  String name = 'Family Care',
}) async {
  final repo = V2GroupsRepository();
  final group = (await repo.createGroup(name: name)).valueOrNull!;
  repo.createCalls.clear();
  return (repo, group);
}

/// A repo holding one group the user joined as editor (or viewer).
Future<(V2GroupsRepository, SharedGroup)> memberRepo({
  bool viewer = false,
}) async {
  final repo = V2GroupsRepository();
  final group = (await repo.joinGroup(
    code: 'ABCD',
    asViewer: viewer,
  )).valueOrNull!;
  repo.joinCalls.clear();
  return (repo, group);
}

/// Members for an owner group: you, plus [others].
List<GroupMember> membersFor({List<GroupMember>? others}) => [
  fxMember('me', name: 'Me', role: GroupRole.owner, isMe: true),
  ...(others ??
      [
        fxMember('ann', name: 'Ann'),
        fxMember('ben', name: 'Ben', role: GroupRole.viewer),
      ]),
];

/// Waits for futures started by taps (repository calls, sheet routes).
Future<void> settle(WidgetTester tester) => tester.pumpAndSettle();

/// Lets a toast appear without waiting for it to leave.
Future<void> showFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// Waits out toasts (3 s info, 5 s error, and the announcer's timer).
Future<void> drainToasts(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pump(const Duration(seconds: 6));
}

/// A [Completer]-gated members response.
typedef MembersGate = Completer<Result<List<GroupMember>, AppFailure>>;

/// Taps the large-title back chevron of the page on top and settles.
Future<void> tapBack(WidgetTester tester) async {
  await tester.tap(largeTitleBackButton().last);
  await tester.pumpAndSettle();
}

/// Runs the semantics custom action labelled [label] (semantics must be on).
void performCustomAction(WidgetTester tester, String label) {
  final nodes = semanticsNodesWhere(
    tester,
    (_, data) =>
        data.customSemanticsActionIds?.any(
          (id) => CustomSemanticsAction.getAction(id)?.label == label,
        ) ??
        false,
  );
  expect(nodes, isNotEmpty, reason: 'custom action "$label"');
  final id = nodes.first
      .getSemanticsData()
      .customSemanticsActionIds!
      .firstWhere((id) => CustomSemanticsAction.getAction(id)?.label == label);
  tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
    nodes.first.id,
    SemanticsAction.customAction,
    id,
  );
}

/// How the mocked camera plugin answers.
enum CameraAnswer {
  /// The user refuses (or has refused) camera access.
  denied,

  /// Access is granted but the camera cannot start.
  unavailable,
}

/// Answers the `mobile_scanner` method channel as [answer], so the real
/// scanner sheet shows its denied or unavailable state without a camera.
void mockCamera(WidgetTester tester, CameraAnswer answer) {
  const channel = MethodChannel(
    'dev.steenbakker.mobile_scanner/scanner/method',
  );
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
    call,
  ) async {
    switch (call.method) {
      case 'state':
        return answer == CameraAnswer.denied ? 2 : 1;
      case 'request':
        return false;
    }
    return null;
  });
  // The preview subscribes to two event channels; answer their listen/cancel.
  const events = [
    MethodChannel('dev.steenbakker.mobile_scanner/scanner/event'),
    MethodChannel('dev.steenbakker.mobile_scanner/scanner/deviceOrientation'),
  ];
  for (final event in events) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      event,
      (call) async => null,
    );
  }
  addTearDown(() {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
    for (final event in events) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        event,
        null,
      );
    }
  });
}

/// The AppButton labelled [label] (the button builds its label twice, so a
/// text finder would match two widgets).
Finder appButton(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

/// True when the button labelled [label] can be pressed.
bool buttonEnabled(WidgetTester tester, String label) =>
    tester.widget<AppButton>(appButton(label)).onPressed != null;

/// The button labelled [label] in the open confirmation sheet.
Finder confirmButton(String label) => find.descendant(
  of: find.byType(SheetWithActions),
  matching: appButton(label),
);

/// The text of the single text field of the open sheet.
String sheetFieldText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

/// The text `finder` inside the open bottom sheet.
Finder inSheet(String text) =>
    find.descendant(of: find.byType(SheetContainer), matching: find.text(text));

/// Opens the Join sheet over the hub with a fake camera preview; [onScanner]
/// receives the callback a scan is reported through. Returns when the sheet
/// closes, so do not await it before interacting.
Future<void> showJoinGroupSheetWithScanner(
  WidgetTester tester,
  void Function(ValueChanged<String> onRaw) onScanner,
) => showJoinGroupSheet(
  tester.element(find.byType(GroupsHubPage)),
  qrScannerOverride: (onRaw) {
    onScanner(onRaw);
    return const SizedBox.expand();
  },
);
