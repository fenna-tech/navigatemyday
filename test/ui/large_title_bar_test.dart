import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/ui/large_title_bar.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

void main() {
  setUpAll(loadUiFonts);

  group('LargeTitleBar title semantics', () {
    testWidgets('A11Y-GLB-10: the title is a header with heading level 1', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, const LargeTitleBar(title: 'Places'), center: false);
      final nodes = semanticsNodesWhere(
        tester,
        (_, data) => data.label == 'Places',
      );
      expect(nodes, hasLength(1));
      final data = nodes.single.getSemanticsData();
      expect(data.flagsCollection.isHeader, isTrue);
      expect(data.headingLevel, 1);
      handle.dispose();
    });

    testWidgets('the title keeps heading level 1 with a back button and '
        'actions', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        LargeTitleBar(
          title: 'Places',
          onBack: () {},
          actions: [
            LargeTitleBarAction(
              icon: AppIcons.add,
              semanticLabel: 'Add place',
              onPressed: () {},
            ),
          ],
        ),
        center: false,
      );
      final nodes = semanticsNodesWhere(
        tester,
        (_, data) => data.label == 'Places',
      );
      expect(nodes.single.getSemanticsData().headingLevel, 1);
      // The buttons are not headings.
      final buttons = semanticsNodesWhere(
        tester,
        (_, data) => data.flagsCollection.isButton,
      );
      expect(buttons, isNotEmpty);
      for (final node in buttons) {
        expect(node.getSemanticsData().headingLevel, 0);
      }
      handle.dispose();
    });

    testWidgets('a long title wraps at text scale 2.0 without overflow', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const SingleChildScrollView(
          child: LargeTitleBar(title: 'Appointments and reminders'),
        ),
        center: false,
        size: const Size(320, 640),
        textScale: 2.0,
      );
      expectNoOverflow(tester);
    });
  });
}
