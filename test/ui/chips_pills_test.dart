import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_chip.dart';
import 'package:navigatemyday/ui/avatar_initial.dart';
import 'package:navigatemyday/ui/icon_picker_cell.dart';
import 'package:navigatemyday/ui/place_pill.dart';
import 'package:navigatemyday/ui/role_chip.dart';
import 'package:navigatemyday/ui/step_progress.dart';
import 'package:navigatemyday/ui/torch_button.dart';

import 'support/ui_harness.dart';

const _small = Size(320, 640);
const _long = 'A rather long label that keeps going and going and going on';

Finder _icon(IconData d) => find.byWidgetPredicate(
  (w) => w is Icon && w.icon == d,
  description: 'Icon $d',
);

SemanticsData _data(WidgetTester t, Finder f) =>
    t.getSemantics(f).getSemanticsData();

AppPalette _palette(WidgetTester t, Finder f) => t.element(f).palette;

/// Decoration colors of every [DecoratedBox] under [root].
List<Color?> _fills(WidgetTester t, Finder root) => [
  for (final box in t.widgetList<DecoratedBox>(
    find.descendant(of: root, matching: find.byType(DecoratedBox)),
  ))
    if (box.decoration is BoxDecoration)
      (box.decoration as BoxDecoration).color,
];

double _opacityOf(WidgetTester t, Finder root) => t
    .widget<Opacity>(
      find.descendant(of: root, matching: find.byType(Opacity)).first,
    )
    .opacity;

/// Unbounded-height parent (like a scroll view), where the 48 dp hit box
/// height is not stretched by its parent.
Widget _unbounded(Widget child) =>
    Column(mainAxisSize: MainAxisSize.min, children: [child]);

void main() {
  setUpAll(loadUiFonts);

  group('AppChip', () {
    testWidgets('tap on unselected calls onSelected(true)', (tester) async {
      bool? got;
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: false, onSelected: (v) => got = v),
      );
      await tester.tap(find.byType(AppChip));
      await tester.pump(AppMotion.fast);
      expect(got, true);
    });

    testWidgets('tap on selected calls onSelected(false)', (tester) async {
      bool? got;
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: true, onSelected: (v) => got = v),
      );
      await tester.tap(find.byType(AppChip));
      await tester.pump(AppMotion.fast);
      expect(got, false);
    });

    testWidgets('disabled: no callback and opacity is disabled', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const AppChip(label: 'Work', selected: false, onSelected: null),
      );
      await tester.tap(find.byType(AppChip), warnIfMissed: false);
      await tester.pump();
      expect(_opacityOf(tester, find.byType(AppChip)), AppOpacity.disabled);
    });

    testWidgets('semantics: button, selected, labeled', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: true, onSelected: (_) {}),
      );
      final data = _data(tester, find.byType(AppChip));
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.flagsCollection.isSelected.name, 'isTrue');
      expect(data.label, 'Work');
      handle.dispose();
    });

    testWidgets('icon uses the fill glyph only when selected', (tester) async {
      await pumpUi(
        tester,
        AppChip(
          label: 'Work',
          icon: AppIcons.success,
          selected: true,
          onSelected: (_) {},
        ),
      );
      expect(_icon(AppIcons.success.fill), findsOneWidget);
      await pumpUi(
        tester,
        AppChip(
          label: 'Work',
          icon: AppIcons.success,
          selected: false,
          onSelected: (_) {},
        ),
      );
      expect(_icon(AppIcons.success.regular), findsOneWidget);
    });

    testWidgets('visual is 36 dp high inside a 48 dp hit box', (tester) async {
      await pumpUi(
        tester,
        _unbounded(AppChip(label: 'Work', selected: false, onSelected: (_) {})),
      );
      expect(
        tester.getSize(find.byType(AppChip)).height,
        AppSizes.minTapTarget,
      );
      final visual = find
          .descendant(
            of: find.byType(AppChip),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(tester.getSize(visual).height, AppSizes.minTapTarget - 12);
    });

    forEachPalette((scheme, brightness) {
      testWidgets(
        'selected uses primaryFill/primaryForeground (${scheme.name} ${brightness.name})',
        (tester) async {
          await pumpUi(
            tester,
            AppChip(label: 'Work', selected: true, onSelected: (_) {}),
            scheme: scheme,
            brightness: brightness,
          );
          final p = _palette(tester, find.byType(AppChip));
          expect(_fills(tester, find.byType(AppChip)), contains(p.primaryFill));
          final text = tester.widget<Text>(find.text('Work'));
          expect(text.style!.color, p.primaryForeground);
        },
      );
    });

    testWidgets('unselected uses surface fill and foreground text', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: false, onSelected: (_) {}),
      );
      final p = _palette(tester, find.byType(AppChip));
      expect(_fills(tester, find.byType(AppChip)), contains(p.surface));
      expect(tester.widget<Text>(find.text('Work')).style!.color, p.foreground);
    });

    testWidgets('chip keeps a 48 dp hit box under a bounded parent', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: false, onSelected: (_) {}),
      );
      expect(
        tester.getSize(find.byType(AppChip)).height,
        AppSizes.minTapTarget,
      );
    });

    testWidgets('V-GLB-5: tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: true, onSelected: (_) {}),
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: no overflow at $scale on 320 with long label', (
        tester,
      ) async {
        await pumpUi(
          tester,
          SizedBox(
            width: 320,
            child: AppChip(
              label: _long,
              icon: AppIcons.success,
              selected: true,
              onSelected: (_) {},
            ),
          ),
          size: _small,
          textScale: scale,
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        AppChip(label: 'Work', selected: true, onSelected: (_) {}),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('PlacePill and AddPinPill', () {
    testWidgets('PlacePill tap calls onTap', (tester) async {
      var taps = 0;
      await pumpUi(
        tester,
        PlacePill(
          icon: AppIcons.placeHouse,
          label: 'Home',
          onTap: () => taps++,
        ),
      );
      await tester.tap(find.byType(PlacePill));
      await tester.pump(AppMotion.fast);
      expect(taps, 1);
    });

    testWidgets('AddPinPill tap calls onTap and is labeled "Pin"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpUi(tester, AddPinPill(onTap: () => taps++));
      expect(find.text('Pin'), findsOneWidget);
      expect(_data(tester, find.byType(AddPinPill)).label, 'Pin');
      await tester.tap(find.byType(AddPinPill));
      await tester.pump(AppMotion.fast);
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('PlacePill: 44 visual inside a 48 dp hit box', (tester) async {
      await pumpUi(
        tester,
        _unbounded(
          PlacePill(icon: AppIcons.placeHouse, label: 'Home', onTap: () {}),
        ),
      );
      expect(
        tester.getSize(find.byType(PlacePill)).height,
        AppSizes.minTapTarget,
      );
      final visual = find
          .descendant(
            of: find.byType(PlacePill),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(tester.getSize(visual).height, AppSizes.chipPlace);
    });

    testWidgets('AddPinPill: 44 visual inside a 48 dp hit box', (tester) async {
      await pumpUi(tester, _unbounded(AddPinPill(onTap: () {})));
      expect(
        tester.getSize(find.byType(AddPinPill)).height,
        AppSizes.minTapTarget,
      );
      final visual = find
          .descendant(
            of: find.byType(AddPinPill),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(tester.getSize(visual).height, AppSizes.chipPlace);
    });

    testWidgets('semantics: PlacePill is a labeled button', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        PlacePill(icon: AppIcons.placeHouse, label: 'Home', onTap: () {}),
      );
      final data = _data(tester, find.byType(PlacePill));
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.label, 'Home');
      handle.dispose();
    });

    testWidgets('disabled: no callback and opacity is disabled', (
      tester,
    ) async {
      var taps = 0;
      await pumpUi(
        tester,
        const PlacePill(icon: AppIcons.placeHouse, label: 'Home', onTap: null),
      );
      await tester.tap(find.byType(PlacePill), warnIfMissed: false);
      await tester.pump();
      expect(taps, 0);
      expect(_opacityOf(tester, find.byType(PlacePill)), AppOpacity.disabled);
    });

    testWidgets('V-GLB-5: tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlacePill(icon: AppIcons.placeHouse, label: 'Home', onTap: () {}),
            AddPinPill(onTap: () {}),
          ],
        ),
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: no overflow at $scale on 320 with long label', (
        tester,
      ) async {
        await pumpUi(
          tester,
          SizedBox(
            width: 320,
            child: PlacePill(
              icon: AppIcons.placeHouse,
              label: _long,
              onTap: () {},
            ),
          ),
          size: _small,
          textScale: scale,
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlacePill(icon: AppIcons.placeHouse, label: 'Home', onTap: () {}),
            AddPinPill(onTap: () {}),
          ],
        ),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('PlacePill bounded-height', () {
    testWidgets('pills keep a 48 dp hit box under a bounded parent', (
      tester,
    ) async {
      await pumpUi(
        tester,
        PlacePill(icon: AppIcons.placeHouse, label: 'Home', onTap: () {}),
      );
      expect(
        tester.getSize(find.byType(PlacePill)).height,
        AppSizes.minTapTarget,
      );
    });
  });

  group('TorchButton', () {
    testWidgets('tap calls onChanged(!on)', (tester) async {
      bool? got;
      await pumpUi(tester, TorchButton(on: false, onChanged: (v) => got = v));
      await tester.tap(find.byType(TorchButton));
      await tester.pump(AppMotion.fast);
      expect(got, true);
      await pumpUi(tester, TorchButton(on: true, onChanged: (v) => got = v));
      await tester.tap(find.byType(TorchButton));
      await tester.pump(AppMotion.fast);
      expect(got, false);
    });

    testWidgets('semantics: toggled, button, label "Flashlight"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, TorchButton(on: true, onChanged: (_) {}));
      final data = _data(tester, find.byType(TorchButton));
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.flagsCollection.isToggled.name, 'isTrue');
      expect(data.label, 'Flashlight');
      await pumpUi(tester, TorchButton(on: false, onChanged: (_) {}));
      expect(
        _data(tester, find.byType(TorchButton)).flagsCollection.isToggled.name,
        'isFalse',
      );
      handle.dispose();
    });

    testWidgets('on shows the fill glyph, off the regular glyph', (
      tester,
    ) async {
      await pumpUi(tester, TorchButton(on: true, onChanged: (_) {}));
      expect(_icon(AppIcons.flashlight.fill), findsOneWidget);
      await pumpUi(tester, TorchButton(on: false, onChanged: (_) {}));
      expect(_icon(AppIcons.flashlight.regular), findsOneWidget);
    });

    testWidgets('on uses primaryFill background', (tester) async {
      await pumpUi(tester, TorchButton(on: true, onChanged: (_) {}));
      final p = _palette(tester, find.byType(TorchButton));
      expect(_fills(tester, find.byType(TorchButton)), contains(p.primaryFill));
    });

    testWidgets('is 48x48 and disabled has no callback', (tester) async {
      await pumpUi(tester, const TorchButton(on: false, onChanged: null));
      expect(
        tester.getSize(find.byType(TorchButton)),
        const Size.square(AppSizes.minTapTarget),
      );
      await tester.tap(find.byType(TorchButton), warnIfMissed: false);
      await tester.pump();
      expect(_opacityOf(tester, find.byType(TorchButton)), AppOpacity.disabled);
    });

    testWidgets('V-GLB-5: tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, TorchButton(on: true, onChanged: (_) {}));
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    testWidgets('V-GLB-6/7: no overflow at 2.0 on 320, RTL ok', (tester) async {
      await pumpUi(
        tester,
        TorchButton(on: true, onChanged: (_) {}),
        size: _small,
        textScale: 2.0,
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('IconPickerGrid (V-PL-12)', () {
    Widget grid({String? selected, ValueChanged<String?>? onChanged}) =>
        SizedBox(
          width: 320,
          child: IconPickerGrid(
            groupLabel: 'Place icon',
            selectedKey: selected,
            onChanged: onChanged ?? (_) {},
          ),
        );

    testWidgets('renders 16 cells in AppIcons.placeIconKeys order', (
      tester,
    ) async {
      await pumpUi(tester, grid(), size: _small);
      final cells = tester.widgetList<IconPickerCell>(
        find.byType(IconPickerCell),
      );
      expect(cells.map((c) => c.iconKey).toList(), AppIcons.placeIconKeys);
      expect(cells, hasLength(16));
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('lays out 4 cells per row at $scale', (tester) async {
        await pumpUi(tester, grid(), size: _small, textScale: scale);
        final tops = <double, int>{};
        for (final e in find.byType(IconPickerCell).evaluate()) {
          final y = tester.getTopLeft(find.byWidget(e.widget)).dy;
          tops[y] = (tops[y] ?? 0) + 1;
        }
        expect(tops.values.toList(), [4, 4, 4, 4]);
        expectNoOverflow(tester);
      });
    }

    testWidgets('tap on an unselected cell calls onChanged(key)', (
      tester,
    ) async {
      String? got = 'unset';
      await pumpUi(
        tester,
        grid(selected: 'house', onChanged: (v) => got = v),
        size: _small,
      );
      await tester.tap(find.byType(IconPickerCell).at(2));
      await tester.pump(AppMotion.fast);
      expect(got, 'graduation-cap');
    });

    testWidgets('tap on the selected cell calls onChanged(null)', (
      tester,
    ) async {
      String? got = 'unset';
      await pumpUi(
        tester,
        grid(selected: 'house', onChanged: (v) => got = v),
        size: _small,
      );
      await tester.tap(find.byType(IconPickerCell).at(0));
      await tester.pump(AppMotion.fast);
      expect(got, isNull);
    });

    testWidgets('selected cell has AppStroke.selected border and fill glyph', (
      tester,
    ) async {
      await pumpUi(tester, grid(selected: 'house'), size: _small);
      final p = _palette(tester, find.byType(IconPickerGrid));
      BoxDecoration deco(int i) =>
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(IconPickerCell).at(i),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      final selected = deco(0);
      final other = deco(1);
      expect((selected.border! as Border).top.width, AppStroke.selected);
      expect((selected.border! as Border).top.color, p.primary);
      expect(selected.color, p.primarySoft);
      expect((other.border! as Border).top.width, AppStroke.hairline);
      expect(
        find.descendant(
          of: find.byType(IconPickerCell).at(0),
          matching: _icon(AppIcons.placeHouse.fill),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(IconPickerCell).at(1),
          matching: _icon(AppIcons.placeBriefcase.regular),
        ),
        findsOneWidget,
      );
    });

    testWidgets('clearHint is spoken on the selected cell only', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SizedBox(
          width: 320,
          child: IconPickerGrid(
            groupLabel: 'Place icon',
            selectedKey: 'briefcase',
            clearHint: 'Double tap to clear',
            onChanged: (_) {},
          ),
        ),
        size: _small,
      );
      final cells = find.byType(IconPickerCell);
      expect(
        tester.getSemantics(cells.at(1)).getSemanticsData().hint,
        'Double tap to clear',
      );
      for (var i = 0; i < 16; i++) {
        if (i == 1) continue;
        expect(
          tester.getSemantics(cells.at(i)).getSemanticsData().hint,
          isEmpty,
          reason: 'cell $i',
        );
      }
      handle.dispose();
    });

    testWidgets('without clearHint no cell has a hint', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, grid(selected: 'house'), size: _small);
      for (var i = 0; i < 16; i++) {
        expect(
          tester
              .getSemantics(find.byType(IconPickerCell).at(i))
              .getSemanticsData()
              .hint,
          isEmpty,
        );
      }
      handle.dispose();
    });

    testWidgets('IconPickerCell.hint is the semantics hint of the cell', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        IconPickerCell(
          iconKey: 'house',
          selected: true,
          onTap: () {},
          hint: 'Clears the icon',
        ),
        size: _small,
      );
      final data = tester
          .getSemantics(find.byType(IconPickerCell))
          .getSemanticsData();
      expect(data.hint, 'Clears the icon');
      expect(data.label, 'House');
      handle.dispose();
    });

    testWidgets('each cell semantics label is the localized name', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, grid(selected: 'house'), size: _small);
      final cap = _data(tester, find.byType(IconPickerCell).at(2));
      expect(cap.label, 'Graduation cap');
      expect(cap.flagsCollection.isButton, isTrue);
      expect(cap.flagsCollection.isSelected.name, isNot('isTrue'));
      final house = _data(tester, find.byType(IconPickerCell).at(0));
      expect(house.flagsCollection.isSelected.name, 'isTrue');
      for (final key in AppIcons.placeIconKeys) {
        expect(
          find.bySemanticsLabel(RegExp('^${RegExp.escape(key)}\$')),
          findsNothing,
        );
      }
      handle.dispose();
    });

    testWidgets('V-GLB-5: tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, grid(selected: 'house'), size: _small);
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        grid(),
        size: _small,
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('RoleChip', () {
    const expected = {
      GroupRole.owner: ('Owner', AppIcons.owner),
      GroupRole.editor: ('Editor', AppIcons.editor),
      GroupRole.viewer: ('Viewer', AppIcons.viewer),
    };
    for (final entry in expected.entries) {
      testWidgets('${entry.key.name}: shows label and role icon', (
        tester,
      ) async {
        await pumpUi(tester, RoleChip(role: entry.key));
        expect(find.text(entry.value.$1), findsOneWidget);
        expect(_icon(entry.value.$2.regular), findsOneWidget);
      });

      testWidgets('${entry.key.name}: semantics label, not a button', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpUi(tester, RoleChip(role: entry.key));
        final data = _data(tester, find.byType(RoleChip));
        expect(data.label, entry.value.$1);
        expect(data.flagsCollection.isButton, isFalse);
        handle.dispose();
      });
    }

    testWidgets('is not interactive', (tester) async {
      await pumpUi(tester, const RoleChip(role: GroupRole.owner));
      expect(
        find.descendant(
          of: find.byType(RoleChip),
          matching: find.byType(InkWell),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(RoleChip),
          matching: find.byType(GestureDetector),
        ),
        findsNothing,
      );
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: no overflow at $scale on 320', (tester) async {
        await pumpUi(
          tester,
          const RoleChip(role: GroupRole.editor),
          size: _small,
          textScale: scale,
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        const RoleChip(role: GroupRole.viewer),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('AvatarInitial', () {
    testWidgets('uppercases the first grapheme', (tester) async {
      await pumpUi(tester, const AvatarInitial(initial: 'émile'));
      expect(find.text('É'), findsOneWidget);
    });

    testWidgets('keeps a multi-codepoint first grapheme intact', (
      tester,
    ) async {
      await pumpUi(tester, const AvatarInitial(initial: '👩‍👩‍👧 family'));
      expect(find.text('👩‍👩‍👧'), findsOneWidget);
    });

    testWidgets('empty initial renders an empty letter without error', (
      tester,
    ) async {
      await pumpUi(tester, const AvatarInitial(initial: ''));
      expectNoOverflow(tester);
    });

    testWidgets('is excluded from semantics without semanticLabel', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, const AvatarInitial(initial: 'anna'));
      expect(find.bySemanticsLabel('A'), findsNothing);
      expect(find.bySemanticsLabel('Anna'), findsNothing);
      handle.dispose();
    });

    testWidgets('semanticLabel is exposed as an image', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AvatarInitial(initial: 'anna', semanticLabel: 'Anna'),
      );
      final data = _data(tester, find.bySemanticsLabel('Anna'));
      expect(data.flagsCollection.isImage, isTrue);
      handle.dispose();
    });

    testWidgets('has the requested size', (tester) async {
      await pumpUi(
        tester,
        const AvatarInitial(initial: 'a', size: AppSizes.avatarSmall),
      );
      expect(
        tester.getSize(find.byType(AvatarInitial)),
        const Size.square(AppSizes.avatarSmall),
      );
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: size and letter ignore text scale $scale', (
        tester,
      ) async {
        await pumpUi(
          tester,
          const AvatarInitial(initial: 'a'),
          size: _small,
          textScale: scale,
        );
        expect(
          tester.getSize(find.byType(AvatarInitial)),
          const Size.square(AppSizes.avatarLarge),
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        const AvatarInitial(initial: 'a'),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('StepProgress', () {
    testWidgets('semantics label is "Step 2 of 5" as one node', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const SizedBox(width: 300, child: StepProgress(step: 2, total: 5)),
      );
      expect(_data(tester, find.byType(StepProgress)).label, 'Step 2 of 5');
      expect(find.bySemanticsLabel('Step 2 of 5'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('first `step` segments use primary, the rest border', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const SizedBox(width: 300, child: StepProgress(step: 2, total: 5)),
      );
      final p = _palette(tester, find.byType(StepProgress));
      final fills = _fills(tester, find.byType(StepProgress));
      expect(fills, [p.primary, p.primary, p.border, p.border, p.border]);
    });

    testWidgets('last step fills every segment', (tester) async {
      await pumpUi(
        tester,
        const SizedBox(width: 300, child: StepProgress(step: 3, total: 3)),
      );
      final p = _palette(tester, find.byType(StepProgress));
      expect(_fills(tester, find.byType(StepProgress)), [
        p.primary,
        p.primary,
        p.primary,
      ]);
    });

    forEachPalette((scheme, brightness) {
      testWidgets(
        'step segments use primary (${scheme.name} ${brightness.name})',
        (tester) async {
          await pumpUi(
            tester,
            const SizedBox(width: 300, child: StepProgress(step: 1, total: 4)),
            scheme: scheme,
            brightness: brightness,
          );
          final p = _palette(tester, find.byType(StepProgress));
          expect(_fills(tester, find.byType(StepProgress)).first, p.primary);
        },
      );
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: no overflow at $scale on 320', (tester) async {
        await pumpUi(
          tester,
          const SizedBox(width: 288, child: StepProgress(step: 2, total: 5)),
          size: _small,
          textScale: scale,
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL fills from the right without errors', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const SizedBox(width: 300, child: StepProgress(step: 1, total: 3)),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
      final boxes = find.descendant(
        of: find.byType(StepProgress),
        matching: find.byType(DecoratedBox),
      );
      final p = _palette(tester, find.byType(StepProgress));
      final first = tester.widget<DecoratedBox>(boxes.first);
      expect((first.decoration as BoxDecoration).color, p.primary);
      expect(
        tester.getTopLeft(boxes.first).dx,
        greaterThan(tester.getTopLeft(boxes.last).dx),
      );
    });
  });
}
