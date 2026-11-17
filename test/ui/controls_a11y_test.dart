import 'package:flutter/cupertino.dart' show CupertinoSwitch;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_chip.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/setting_row.dart';
import 'package:navigatemyday/ui/torch_button.dart';

import 'support/ui_harness.dart';

Finder get _ring => find.byWidgetPredicate(
  (w) =>
      w is CustomPaint &&
      w.painter.runtimeType.toString() == '_FocusRingPainter',
  description: 'focus ring',
);

SemanticsData _data(WidgetTester t, Finder f) =>
    t.getSemantics(f).getSemanticsData();

/// Tab-focuses the first focusable widget under the given highlight strategy.
Future<void> _tabFocus(
  WidgetTester tester,
  FocusHighlightStrategy strategy,
) async {
  FocusManager.instance.highlightStrategy = strategy;
  addTearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pump();
}

void main() {
  setUpAll(loadUiFonts);

  group('A11Y-GLB-11 focus ring', () {
    final subjects = <String, Widget Function()>{
      'AppButton': () => AppButton(label: 'Go', onPressed: () {}),
      'AppChip': () =>
          AppChip(label: 'Work', selected: false, onSelected: (_) {}),
      'SettingRow': () => SettingRow(
        icon: AppIcons.settings,
        badgeColor: Colors.blue,
        title: 'Notifications',
        onTap: () {},
      ),
    };

    subjects.forEach((name, build) {
      testWidgets('$name: ring shown on keyboard focus (traditional)', (
        tester,
      ) async {
        await pumpUi(tester, build());
        expect(_ring, findsNothing);
        await _tabFocus(tester, FocusHighlightStrategy.alwaysTraditional);
        expect(_ring, findsOneWidget);
      });

      testWidgets('$name: no ring under touch highlight mode', (tester) async {
        await pumpUi(tester, build());
        await _tabFocus(tester, FocusHighlightStrategy.alwaysTouch);
        expect(_ring, findsNothing);
      });

      testWidgets('$name: ring does not change the widget size', (
        tester,
      ) async {
        await pumpUi(tester, build());
        final before = tester.getSize(find.byType(build().runtimeType));
        await _tabFocus(tester, FocusHighlightStrategy.alwaysTraditional);
        expect(_ring, findsOneWidget);
        expect(tester.getSize(find.byType(build().runtimeType)), before);
      });
    });

    testWidgets('AppButton disabled: nothing to focus, no ring', (
      tester,
    ) async {
      await pumpUi(tester, const AppButton(label: 'Go', onPressed: null));
      await _tabFocus(tester, FocusHighlightStrategy.alwaysTraditional);
      expect(_ring, findsNothing);
    });

    testWidgets('SettingRow disabled: no ring', (tester) async {
      await pumpUi(
        tester,
        SettingRow(
          icon: AppIcons.settings,
          badgeColor: Colors.blue,
          title: 'Notifications',
        ),
      );
      await _tabFocus(tester, FocusHighlightStrategy.alwaysTraditional);
      expect(_ring, findsNothing);
    });

    testWidgets('AppChip disabled: no ring', (tester) async {
      await pumpUi(
        tester,
        const AppChip(label: 'Work', selected: false, onSelected: null),
      );
      await _tabFocus(tester, FocusHighlightStrategy.alwaysTraditional);
      expect(_ring, findsNothing);
    });

    testWidgets('AppPressable(showFocusRing: false): no ring when focused', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppPressable(
          onPressed: () {},
          showFocusRing: false,
          child: const SizedBox(width: 80, height: 48),
        ),
      );
      await _tabFocus(tester, FocusHighlightStrategy.alwaysTraditional);
      expect(FocusManager.instance.primaryFocus, isNotNull);
      expect(_ring, findsNothing);
    });

    testWidgets('AppPressable default: ring shown when focused', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppPressable(
          onPressed: () {},
          child: const SizedBox(width: 80, height: 48),
        ),
      );
      await _tabFocus(tester, FocusHighlightStrategy.alwaysTraditional);
      expect(_ring, findsOneWidget);
    });
  });

  group('AppButton loading (D-5.4)', () {
    testWidgets('keeps focus when loading flips on and ignores the tap', (
      tester,
    ) async {
      var taps = 0;
      await pumpUi(tester, AppButton(label: 'Save', onPressed: () => taps++));
      await _tabFocus(tester, FocusHighlightStrategy.alwaysTraditional);
      final focused = FocusManager.instance.primaryFocus;
      expect(focused, isNotNull);
      await pumpUi(
        tester,
        AppButton(label: 'Save', loading: true, onPressed: () => taps++),
      );
      expect(FocusManager.instance.primaryFocus, same(focused));
      expect(focused!.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      await tester.pump();
      expect(taps, 0);
    });

    testWidgets('semantics: enabled, tap action present, value "Loading"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppButton(label: 'Save', loading: true, onPressed: () {}),
      );
      final data = _data(tester, find.byType(AppButton));
      expect(data.flagsCollection.isEnabled.name, 'isTrue');
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(data.value, 'Loading');
      expect(data.label, 'Save');
      handle.dispose();
    });

    testWidgets('performing the semantics tap does not call onPressed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpUi(
        tester,
        AppButton(label: 'Save', loading: true, onPressed: () => taps++),
      );
      tester.semantics.tap(find.semantics.byLabel('Save'));
      await tester.pump();
      expect(taps, 0);
      handle.dispose();
    });
  });

  group('D-5.2 disabledHint', () {
    testWidgets('AppButton: hint only when disabled', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppButton(label: 'Go', onPressed: null, disabledHint: 'Why'),
      );
      expect(_data(tester, find.byType(AppButton)).hint, 'Why');
      await pumpUi(
        tester,
        AppButton(label: 'Go', onPressed: () {}, disabledHint: 'Why'),
      );
      expect(_data(tester, find.byType(AppButton)).hint, '');
      handle.dispose();
    });

    testWidgets('AppButton: no hint while loading', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppButton(
          label: 'Go',
          loading: true,
          onPressed: () {},
          disabledHint: 'Why',
        ),
      );
      expect(_data(tester, find.byType(AppButton)).hint, '');
      handle.dispose();
    });

    testWidgets('AppChip: hint only when disabled', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppChip(
          label: 'Work',
          selected: false,
          onSelected: null,
          disabledHint: 'Why',
        ),
      );
      expect(_data(tester, find.byType(AppChip)).hint, 'Why');
      await pumpUi(
        tester,
        AppChip(
          label: 'Work',
          selected: false,
          onSelected: (_) {},
          disabledHint: 'Why',
        ),
      );
      expect(_data(tester, find.byType(AppChip)).hint, '');
      handle.dispose();
    });
  });

  group('Review B: no stretch under Align(topLeft)', () {
    Future<void> expectNatural(
      WidgetTester tester,
      Widget Function() build,
      Type type,
    ) async {
      await pumpUi(tester, build());
      final natural = tester.getSize(find.byType(type));
      await pumpUi(
        tester,
        Align(alignment: Alignment.topLeft, child: build()),
        center: false,
      );
      final aligned = tester.getSize(find.byType(type));
      expect(aligned.height, lessThanOrEqualTo(natural.height));
      expect(aligned.width, lessThanOrEqualTo(natural.width));
    }

    for (final kind in AppButtonKind.values) {
      testWidgets('AppButton ${kind.name} keeps its natural size', (
        tester,
      ) async {
        await expectNatural(
          tester,
          () => AppButton(label: 'Go', kind: kind, onPressed: () {}),
          AppButton,
        );
      });
    }

    testWidgets('AppSwitch keeps its natural size', (tester) async {
      await expectNatural(
        tester,
        () => AppSwitch(value: true, onChanged: (_) {}),
        AppSwitch,
      );
      expect(tester.getSize(find.byType(AppSwitch)).height, 48);
    });

    testWidgets('AppChip keeps its natural size', (tester) async {
      await expectNatural(
        tester,
        () => AppChip(label: 'Work', selected: false, onSelected: (_) {}),
        AppChip,
      );
    });
  });

  group('A11Y-SYS-7 AppSwitch thumb', () {
    // CupertinoSwitch paints the thumb icon itself (no Icon widget in the
    // tree), so assert on the resolved thumbIcon property.
    Icon? thumb(WidgetTester tester, {required bool on}) {
      final sw = tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch));
      return sw.thumbIcon!.resolve({if (on) WidgetState.selected});
    }

    testWidgets('on: thumb shows the check icon', (tester) async {
      await pumpUi(tester, AppSwitch(value: true, onChanged: (_) {}));
      final icon = thumb(tester, on: true);
      expect(icon, isNotNull);
      expect(icon!.icon, AppIcons.check.regular);
    });

    testWidgets('off: thumb has no icon', (tester) async {
      await pumpUi(tester, AppSwitch(value: false, onChanged: (_) {}));
      expect(thumb(tester, on: false), isNull);
    });
  });

  group('AppChip', () {
    testWidgets('one-character label is at least 48 wide', (tester) async {
      await pumpUi(
        tester,
        AppChip(label: '5', selected: false, onSelected: (_) {}),
      );
      final size = tester.getSize(find.byType(AppChip));
      expect(size.width, greaterThanOrEqualTo(AppSizes.minTapTarget));
      expect(size.height, greaterThanOrEqualTo(AppSizes.minTapTarget));
    });

    testWidgets('unselected outline is borderStrong; selected has none', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: false, onSelected: (_) {}),
      );
      final p = tester.element(find.byType(AppChip)).palette;
      BoxDecoration deco() => tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(AppChip),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((d) => d.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.borderRadius != null);
      expect((deco().border! as Border).top.color, p.borderStrong);
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: true, onSelected: (_) {}),
      );
      expect(deco().border, isNull);
    });

    testWidgets('semantics: exact label, selected, button', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: true, onSelected: (_) {}),
      );
      expect(
        tester.getSemantics(find.byType(AppChip)),
        matchesSemantics(
          label: 'Work',
          isButton: true,
          isSelected: true,
          isEnabled: true,
          hasEnabledState: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('TorchButton', () {
    testWidgets('off: unselected outline is borderStrong', (tester) async {
      await pumpUi(tester, TorchButton(on: false, onChanged: (_) {}));
      final p = tester.element(find.byType(TorchButton)).palette;
      final deco = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(TorchButton),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((d) => d.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.shape == BoxShape.circle);
      expect((deco.border! as Border).top.color, p.borderStrong);
    });
  });
}
