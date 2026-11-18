import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/providers/groups_state.dart';

import '../../../fixtures/settings_fixtures.dart';
import '../../../support/override_utils.dart';

/// A [ProviderContainer] on [repo], disposed with the test.
ProviderContainer groupsContainer(GroupsRepository repo) {
  final container = ProviderContainer(
    overrides: dedupeOverrides([
      groupsRepositoryProvider.overrideWithValue(repo),
      ...fxSettingsOverrides(settings: fxDemoSettings()),
    ]),
    retry: noProviderRetry,
  );
  addTearDown(container.dispose);
  return container;
}

extension GroupsContainerX on ProviderContainer {
  GroupsNotifier get groups => read(groupsNotifierProvider.notifier);
  GroupsState get groupsState => read(groupsNotifierProvider);
}

/// Pumps [child] in a themed app with [repo] behind the groups provider.
/// Returns the container so the test can drive the notifier.
Future<ProviderContainer> pumpGroupsApp(
  WidgetTester tester,
  Widget child, {
  required GroupsRepository repo,
  bool syncFirst = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: dedupeOverrides([
        groupsRepositoryProvider.overrideWithValue(repo),
        ...fxSettingsOverrides(settings: fxDemoSettings()),
      ]),
      retry: noProviderRetry,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  if (syncFirst) {
    await container.groups.syncAll();
    await tester.pump();
  }
  return container;
}

/// A [FakeGroupsRepository] (empty) whose sync, restore and member calls can
/// be scripted, and whose calls are counted.
class ScriptedGroupsRepository extends FakeGroupsRepository {
  ScriptedGroupsRepository({super.seeded = false});

  Future<Result<SyncOutcome, AppFailure>> Function(String? cursor)? onSyncAll;
  Future<Result<List<SharedGroup>, AppFailure>> Function()? onRestoreIfEmpty;
  Future<Result<List<GroupMember>, AppFailure>> Function(String groupId)?
  onListMembers;

  final List<String?> syncAllCursors = [];
  int restoreIfEmptyCalls = 0;
  final List<String> listMembersCalls = [];
  Future<Result<void, AppFailure>> Function(String groupId)? onLeaveGroup;
  final List<String> leaveCalls = [];

  @override
  Future<Result<SyncOutcome, AppFailure>> syncAll({String? cursor}) {
    syncAllCursors.add(cursor);
    final script = onSyncAll;
    return script != null ? script(cursor) : super.syncAll(cursor: cursor);
  }

  @override
  Future<Result<List<SharedGroup>, AppFailure>> restoreIfEmpty() {
    restoreIfEmptyCalls++;
    final script = onRestoreIfEmpty;
    return script != null ? script() : super.restoreIfEmpty();
  }

  @override
  Future<Result<List<GroupMember>, AppFailure>> listMembers(String groupId) {
    listMembersCalls.add(groupId);
    final script = onListMembers;
    return script != null ? script(groupId) : super.listMembers(groupId);
  }

  @override
  Future<Result<void, AppFailure>> leaveGroup(String groupId) {
    leaveCalls.add(groupId);
    final script = onLeaveGroup;
    return script != null ? script(groupId) : super.leaveGroup(groupId);
  }
}
