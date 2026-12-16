// AC-R29, AC-R31..AC-R34: the assisted-group selector on the Settings >
// Assisted Care page (M8, V-SET-13).
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/assisted_care_section.dart';

import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import 'support/settings_test_support.dart';

Finder _inSheet(String text) => find.descendant(
  of: find.byType(CupertinoActionSheet),
  matching: find.text(text),
);

void main() {
  Future<TestSettings> pumpSettings(
    WidgetTester tester, {
    List<String> groupNames = const [],
    String? assistedGroupId,
  }) async {
    final repo = FakeGroupsRepository.empty();
    for (final n in groupNames) {
      await fxAddGroup(repo, n);
    }
    final t = TestSettings(
      settings: fxDemoSettings().copyWith(
        assistedCareEnabled: true,
        assistedGroupId: assistedGroupId,
      ),
      overrides: [groupsRepositoryProvider.overrideWithValue(repo)],
    );
    await useTallSurface(tester);
    await tester.pumpWidget(
      t.app(
        const Scaffold(
          body: SingleChildScrollView(child: AssistedCareSection()),
        ),
      ),
    );
    await t.container.read(groupsNotifierProvider.notifier).syncAll();
    await tester.pumpAndSettle();
    return t;
  }

  testWidgets('AC-R29: the selector row appears with the dependent rows', (
    tester,
  ) async {
    await pumpSettings(tester, groupNames: ['Family']);
    expect(find.text('Show later today'), findsOneWidget);
    expect(find.text('Assisted group'), findsOneWidget);
  });

  testWidgets('AC-R31: the Simple display row is hidden', (tester) async {
    await pumpSettings(tester, groupNames: ['Family']);
    expect(find.text('Simple display'), findsNothing);
  });

  testWidgets('AC-R32: the row shows None and opens a sheet with the groups', (
    tester,
  ) async {
    await pumpSettings(tester, groupNames: ['Family', 'Club']);
    expect(find.text('None'), findsOneWidget);
    await tester.tap(find.text('Assisted group'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    expect(_inSheet('Family'), findsOneWidget);
    expect(_inSheet('Club'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('AC-R32: choosing a group writes the id, None clears it', (
    tester,
  ) async {
    final t = await pumpSettings(tester, groupNames: ['Family']);
    await tester.tap(find.text('Assisted group'));
    await tester.pumpAndSettle();
    await tester.tap(_inSheet('Family'));
    await tester.pumpAndSettle();
    final id = t.container.read(groupsNotifierProvider).groups.single.id;
    expect(t.state.assistedGroupId, id);
    expect(find.byType(CupertinoActionSheet), findsNothing);
    expect(find.text('Family'), findsOneWidget);

    await tester.tap(find.text('Assisted group'));
    await tester.pumpAndSettle();
    await tester.tap(_inSheet('None'));
    await tester.pumpAndSettle();
    expect(t.state.assistedGroupId, isNull);
  });

  testWidgets('AC-R33: options are None, then groups A-Z case-insensitive', (
    tester,
  ) async {
    await pumpSettings(tester, groupNames: ['zeta', 'Alpha', 'beta']);
    await tester.tap(find.text('Assisted group'));
    await tester.pumpAndSettle();
    final names = ['None', 'Alpha', 'beta', 'zeta'];
    final ys = [for (final n in names) tester.getTopLeft(_inSheet(n)).dy];
    expect(ys, [...ys]..sort());
  });

  testWidgets('AC-R34: the row is hidden when the user has no groups', (
    tester,
  ) async {
    await pumpSettings(tester);
    expect(find.text('Show later today'), findsOneWidget);
    expect(find.text('Assisted group'), findsNothing);
  });

  testWidgets('AC-R34: a stored id that matches no group shows None', (
    tester,
  ) async {
    final t = await pumpSettings(
      tester,
      groupNames: ['Family'],
      assistedGroupId: 'gone',
    );
    expect(find.text('None'), findsOneWidget);
    expect(t.state.assistedGroupId, 'gone');
  });
}
