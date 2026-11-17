import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_radio_group.dart';
import 'package:navigatemyday/ui/app_segmented.dart';
import 'package:navigatemyday/ui/icon_picker_cell.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

List<AppSegment<int>> _segs(List<String> labels) => [
  for (var i = 0; i < labels.length; i++)
    AppSegment(value: i, label: labels[i]),
];

AppSegmented<int> _segmented({
  required int value,
  required List<int> log,
  String? groupLabel = 'Mode',
  bool enabled = true,
  String? disabledHint,
}) => AppSegmented<int>(
  segments: _segs(['One', 'Two', 'Three']),
  value: value,
  onChanged: enabled ? log.add : null,
  groupLabel: groupLabel,
  disabledHint: disabledHint,
);

Future<void> _tab(WidgetTester tester, [int times = 1]) async {
  for (var i = 0; i < times; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
  }
}

void main() {
  setUpAll(loadUiFonts);

  group('AppRadioGroup (A11Y-GLB-1)', () {
    testWidgets('exposes one radio-group node with the label', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppRadioGroup(
          label: 'Theme',
          child: SizedBox(width: 50, height: 50),
        ),
      );
      final nodes = semanticsNodesWhere(
        tester,
        (_, d) => d.role == SemanticsRole.radioGroup,
      );
      expect(nodes, hasLength(1));
      expect(nodes.single.getSemanticsData().label, 'Theme');
      handle.dispose();
    });

    testWidgets('AppSegmented(groupLabel) is a radio group with that label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, _segmented(value: 0, log: []));
      final nodes = semanticsNodesWhere(
        tester,
        (_, d) => d.role == SemanticsRole.radioGroup,
      );
      expect(nodes, hasLength(1));
      expect(nodes.single.getSemanticsData().label, 'Mode');
      handle.dispose();
    });

    testWidgets('AppSegmented without groupLabel has no radio-group node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, _segmented(value: 0, log: [], groupLabel: null));
      expect(
        semanticsNodesWhere(
          tester,
          (_, d) => d.role == SemanticsRole.radioGroup,
        ),
        isEmpty,
      );
      handle.dispose();
    });

    testWidgets('IconPickerGrid is a radio group with its groupLabel', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SizedBox(
          width: 320,
          child: IconPickerGrid(
            groupLabel: 'Place icon',
            selectedKey: 'coffee',
            onChanged: (_) {},
          ),
        ),
        size: const Size(320, 640),
      );
      final nodes = semanticsNodesWhere(
        tester,
        (_, d) => d.role == SemanticsRole.radioGroup,
      );
      expect(nodes, hasLength(1));
      expect(nodes.single.getSemanticsData().label, 'Place icon');
      handle.dispose();
    });
  });

  group('IconPickerCell', () {
    testWidgets('is in a mutually exclusive group, selected state exposed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        IconPickerCell(iconKey: 'coffee', selected: true, onTap: () {}),
      );
      final data = tester
          .getSemantics(find.byType(IconPickerCell))
          .getSemanticsData();
      expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(data.flagsCollection.isSelected.name, 'isTrue');
      expect(data.flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets('unselected outline is borderStrong', (tester) async {
      await pumpUi(
        tester,
        IconPickerCell(iconKey: 'coffee', selected: false, onTap: () {}),
      );
      final p = tester.element(find.byType(IconPickerCell)).palette;
      final deco = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(IconPickerCell),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((d) => d.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.border != null);
      expect((deco.border! as Border).top.color, p.borderStrong);
    });

    testWidgets('Review B: keeps its natural height under Align(topLeft)', (
      tester,
    ) async {
      Widget cell() =>
          IconPickerCell(iconKey: 'coffee', selected: false, onTap: () {});
      await pumpUi(tester, cell());
      final natural = tester.getSize(find.byType(IconPickerCell)).height;
      await pumpUi(
        tester,
        Align(alignment: Alignment.topLeft, child: cell()),
        center: false,
      );
      expect(
        tester.getSize(find.byType(IconPickerCell)).height,
        lessThanOrEqualTo(natural),
      );
    });

    testWidgets('sanity: icon glyph resolves for the key', (tester) async {
      await pumpUi(
        tester,
        IconPickerCell(iconKey: 'coffee', selected: false, onTap: () {}),
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is Icon && w.icon == AppIcons.placeIcon('coffee').regular,
        ),
        findsOneWidget,
      );
    });
  });

  group('AppSegmented', () {
    testWidgets('Review B: keeps its natural height under Align(topLeft)', (
      tester,
    ) async {
      await pumpUi(tester, _segmented(value: 0, log: []));
      final natural = tester.getSize(find.byType(AppSegmented<int>)).height;
      await pumpUi(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: _segmented(value: 0, log: []),
        ),
        center: false,
      );
      expect(
        tester.getSize(find.byType(AppSegmented<int>)).height,
        lessThanOrEqualTo(natural),
      );
    });

    testWidgets('D-5.2: disabledHint on each segment only when disabled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        _segmented(value: 0, log: [], enabled: false, disabledHint: 'Locked'),
      );
      for (final label in ['One', 'Two', 'Three']) {
        expect(
          tester
              .getSemantics(find.bySemanticsLabel(label))
              .getSemanticsData()
              .hint,
          'Locked',
        );
      }
      await pumpUi(
        tester,
        _segmented(value: 0, log: [], disabledHint: 'Locked'),
      );
      for (final label in ['One', 'Two', 'Three']) {
        expect(
          tester
              .getSemantics(find.bySemanticsLabel(label))
              .getSemanticsData()
              .hint,
          '',
        );
      }
      handle.dispose();
    });

    group('arrow keys', () {
      testWidgets('ArrowRight on a focused segment selects the next (LTR)', (
        tester,
      ) async {
        final log = <int>[];
        await pumpUi(tester, _segmented(value: 0, log: log));
        await _tab(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        expect(log, [1]);
      });

      testWidgets('ArrowLeft selects the previous (LTR)', (tester) async {
        final log = <int>[];
        await pumpUi(tester, _segmented(value: 1, log: log));
        await _tab(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        expect(log, [0]);
      });

      testWidgets('clamped: ArrowRight on the last and ArrowLeft on the '
          'first do nothing', (tester) async {
        final log = <int>[];
        await pumpUi(tester, _segmented(value: 2, log: log));
        await _tab(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        expect(log, isEmpty);
        await pumpUi(tester, _segmented(value: 0, log: log));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        expect(log, isEmpty);
      });

      testWidgets('RTL: ArrowRight selects the previous, ArrowLeft the next', (
        tester,
      ) async {
        final log = <int>[];
        await pumpUi(
          tester,
          _segmented(value: 1, log: log),
          textDirection: TextDirection.rtl,
        );
        await _tab(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        expect(log, [0]);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        expect(log, [0, 2]);
      });

      testWidgets('RTL clamped: ArrowLeft on the last does nothing', (
        tester,
      ) async {
        final log = <int>[];
        await pumpUi(
          tester,
          _segmented(value: 2, log: log),
          textDirection: TextDirection.rtl,
        );
        await _tab(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        expect(log, isEmpty);
      });

      testWidgets('other keys are ignored', (tester) async {
        final log = <int>[];
        await pumpUi(tester, _segmented(value: 0, log: log));
        await _tab(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        expect(log, isEmpty);
      });

      testWidgets('disabled: nothing to focus and no callback', (tester) async {
        final log = <int>[];
        await pumpUi(tester, _segmented(value: 0, log: log, enabled: false));
        await _tab(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        expect(log, isEmpty);
      });
    });
  });
}
