import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/ui/app_checkbox_row.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';
import 'package:navigatemyday/ui/app_segmented.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/settings_toggle_row.dart';

import 'support/ui_harness.dart';

const _small = Size(320, 640);
const _longLabel = 'A rather long option label that keeps going and going';

SemanticsData _data(WidgetTester t, Finder f) =>
    t.getSemantics(f).getSemanticsData();

Finder _icon(IconData d) => find.byWidgetPredicate(
  (w) => w is Icon && w.icon == d,
  description: 'Icon $d',
);

double _opacityOf(WidgetTester t, Type type) => t
    .widget<Opacity>(
      find.descendant(of: find.byType(type), matching: find.byType(Opacity)),
    )
    .opacity;

List<AppSegment<int>> _segs(List<String> labels) => [
  for (var i = 0; i < labels.length; i++)
    AppSegment(value: i, label: labels[i]),
];

void main() {
  setUpAll(loadUiFonts);

  group('AppSegmented', () {
    testWidgets('tap on a segment calls onChanged with its value', (
      tester,
    ) async {
      int? got;
      await pumpUi(
        tester,
        AppSegmented<int>(
          segments: _segs(['One', 'Two', 'Three']),
          value: 0,
          onChanged: (v) => got = v,
        ),
      );
      await tester.tap(find.text('Two'), warnIfMissed: false);
      await tester.pump(AppMotion.fast);
      expect(got, 1);
    });

    testWidgets('selected segment has selected + exclusive-group semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppSegmented<int>(
          segments: _segs(['One', 'Two']),
          value: 1,
          onChanged: (_) {},
        ),
      );
      final selected = _data(tester, find.bySemanticsLabel('Two'));
      final other = _data(tester, find.bySemanticsLabel('One'));
      expect(selected.flagsCollection.isButton, isTrue);
      expect(selected.flagsCollection.isSelected.name, 'isTrue');
      expect(selected.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(other.flagsCollection.isSelected.name, isNot('isTrue'));
      handle.dispose();
    });

    testWidgets('disabled: no callback and opacity is disabled', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppSegmented<int>(
          segments: _segs(['One', 'Two']),
          value: 0,
          onChanged: null,
        ),
      );
      await tester.tap(find.text('Two'), warnIfMissed: false);
      await tester.pump();
      expect(_opacityOf(tester, AppSegmented<int>), AppOpacity.disabled);
    });

    testWidgets('spec 1.5: 4 long labels at 2.0 on 320 render radio rows', (
      tester,
    ) async {
      int? got;
      await pumpUi(
        tester,
        AppSegmented<int>(
          segments: _segs(['Morning', 'Afternoon', 'Evening', 'Overnight']),
          value: 0,
          onChanged: (v) => got = v,
        ),
        size: _small,
        textScale: 2.0,
      );
      expect(find.byType(AppRadioRow), findsNWidgets(4));
      expectNoOverflow(tester);
      await tester.tap(find.byType(AppRadioRow).at(2));
      await tester.pump(AppMotion.fast);
      expect(got, 2);
    });

    testWidgets('spec 1.5: short labels at 1.0 stay as a segmented track', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppSegmented<int>(
          segments: _segs(['A', 'B', 'C', 'D']),
          value: 0,
          onChanged: (_) {},
        ),
        size: _small,
      );
      expect(find.byType(AppRadioRow), findsNothing);
    });

    testWidgets('stackWhenTight false never renders radio rows', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppSegmented<int>(
          segments: _segs(['Morning', 'Afternoon', 'Evening', 'Overnight']),
          value: 0,
          onChanged: (_) {},
          stackWhenTight: false,
        ),
        size: _small,
        textScale: 2.0,
      );
      expect(find.byType(AppRadioRow), findsNothing);
    });

    testWidgets('V-GLB-5: tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppSegmented<int>(
          segments: _segs(['One', 'Two', 'Three']),
          value: 0,
          onChanged: (_) {},
        ),
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: no overflow at $scale on 320 with long labels', (
        tester,
      ) async {
        await pumpUi(
          tester,
          SingleChildScrollView(
            child: AppSegmented<int>(
              segments: _segs([_longLabel, _longLabel, _longLabel]),
              value: 0,
              onChanged: (_) {},
            ),
          ),
          size: _small,
          textScale: scale,
          center: false,
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        AppSegmented<int>(
          segments: _segs(['One', 'Two']),
          value: 0,
          onChanged: (_) {},
        ),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('AppRadioRow', () {
    testWidgets('tap calls onTap', (tester) async {
      var taps = 0;
      await pumpUi(
        tester,
        AppRadioRow(title: 'Earth', selected: false, onTap: () => taps++),
      );
      await tester.tap(find.byType(AppRadioRow));
      await tester.pump(AppMotion.fast);
      expect(taps, 1);
    });

    testWidgets('selected shows the fill radio glyph, unselected does not', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppRadioRow(title: 'Earth', selected: true, onTap: () {}),
      );
      expect(_icon(AppIcons.radioOn.fill), findsOneWidget);
      expect(_icon(AppIcons.radioOff.regular), findsNothing);
      await pumpUi(
        tester,
        AppRadioRow(title: 'Earth', selected: false, onTap: () {}),
      );
      expect(_icon(AppIcons.radioOn.fill), findsNothing);
      expect(_icon(AppIcons.radioOff.regular), findsOneWidget);
    });

    testWidgets('readOnly shows the lock and "Read-only"', (tester) async {
      await pumpUi(
        tester,
        AppRadioRow(
          title: 'Earth',
          selected: true,
          onTap: () {},
          readOnly: true,
        ),
      );
      expect(find.text('Read-only'), findsOneWidget);
      expect(_icon(AppIcons.readOnly.regular), findsOneWidget);
    });

    testWidgets('not readOnly shows no lock text', (tester) async {
      await pumpUi(
        tester,
        AppRadioRow(title: 'Earth', selected: true, onTap: () {}),
      );
      expect(find.text('Read-only'), findsNothing);
    });

    testWidgets('disabled: no callback and opacity is disabled', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const AppRadioRow(title: 'Earth', selected: false, onTap: null),
      );
      await tester.tap(find.byType(AppRadioRow), warnIfMissed: false);
      await tester.pump();
      expect(_opacityOf(tester, AppRadioRow), AppOpacity.disabled);
    });

    testWidgets('semantics: one merged node, checked, exclusive group', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppRadioRow(
          title: 'Earth',
          subtitle: 'Warm tones',
          selected: true,
          onTap: () {},
        ),
      );
      final data = _data(tester, find.byType(AppRadioRow));
      expect(data.flagsCollection.isChecked.name, 'isTrue');
      expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(data.label, 'Earth\nWarm tones');
      expect(
        find.descendant(
          of: find.byType(AppRadioRow),
          matching: find.byType(Semantics),
        ),
        findsWidgets,
      );
      handle.dispose();
    });

    testWidgets('V-GLB-5: tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppRadioRow(title: 'Earth', selected: true, onTap: () {}),
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: no overflow at $scale on 320 with long text', (
        tester,
      ) async {
        await pumpUi(
          tester,
          SingleChildScrollView(
            child: AppRadioRow(
              title: _longLabel,
              subtitle: '$_longLabel $_longLabel',
              selected: true,
              readOnly: true,
              onTap: () {},
            ),
          ),
          size: _small,
          textScale: scale,
          center: false,
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        AppRadioRow(title: 'Earth', selected: true, onTap: () {}),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('AppCheckboxRow', () {
    testWidgets('tap calls onTap', (tester) async {
      var taps = 0;
      await pumpUi(
        tester,
        AppCheckboxRow(title: 'Mon', checked: false, onTap: () => taps++),
      );
      await tester.tap(find.byType(AppCheckboxRow));
      await tester.pump(AppMotion.fast);
      expect(taps, 1);
    });

    testWidgets('checked shows the success fill glyph', (tester) async {
      await pumpUi(
        tester,
        AppCheckboxRow(title: 'Mon', checked: true, onTap: () {}),
      );
      expect(_icon(AppIcons.success.fill), findsOneWidget);
      await pumpUi(
        tester,
        AppCheckboxRow(title: 'Mon', checked: false, onTap: () {}),
      );
      expect(_icon(AppIcons.success.fill), findsNothing);
    });

    testWidgets('readOnly shows the lock and "Read-only"; stays tappable', (
      tester,
    ) async {
      var taps = 0;
      await pumpUi(
        tester,
        AppCheckboxRow(
          title: 'Mon',
          checked: true,
          readOnly: true,
          onTap: () => taps++,
        ),
      );
      expect(find.text('Read-only'), findsOneWidget);
      expect(_icon(AppIcons.readOnly.regular), findsOneWidget);
      await tester.tap(find.byType(AppCheckboxRow));
      await tester.pump(AppMotion.fast);
      expect(taps, 1);
    });

    testWidgets('disabled: no callback and opacity is disabled', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const AppCheckboxRow(title: 'Mon', checked: false, onTap: null),
      );
      await tester.tap(find.byType(AppCheckboxRow), warnIfMissed: false);
      await tester.pump();
      expect(_opacityOf(tester, AppCheckboxRow), AppOpacity.disabled);
    });

    testWidgets('semantics: checked, not in an exclusive group', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppCheckboxRow(title: 'Mon', checked: true, onTap: () {}),
      );
      final data = _data(tester, find.byType(AppCheckboxRow));
      expect(data.flagsCollection.isChecked.name, 'isTrue');
      expect(data.flagsCollection.isInMutuallyExclusiveGroup, isFalse);
      expect(data.label, 'Mon');
      handle.dispose();
    });

    testWidgets('V-GLB-5: tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppCheckboxRow(title: 'Mon', checked: true, onTap: () {}),
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: no overflow at $scale on 320 with long text', (
        tester,
      ) async {
        await pumpUi(
          tester,
          SingleChildScrollView(
            child: AppCheckboxRow(
              title: _longLabel,
              subtitle: '$_longLabel $_longLabel',
              checked: true,
              readOnly: true,
              onTap: () {},
            ),
          ),
          size: _small,
          textScale: scale,
          center: false,
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        AppCheckboxRow(title: 'Mon', checked: true, onTap: () {}),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('SettingsToggleRow', () {
    testWidgets('tapping the row toggles via onChanged(!value)', (
      tester,
    ) async {
      bool? got;
      await pumpUi(
        tester,
        SettingsToggleRow(
          title: 'Notifications',
          value: false,
          onChanged: (v) => got = v,
        ),
        size: _small,
      );
      await tester.tapAt(
        tester.getTopLeft(find.byType(SettingsToggleRow)) +
            const Offset(20, 20),
      );
      await tester.pump(AppMotion.fast);
      expect(got, true);
    });

    testWidgets('tapping over the switch toggles from on to off', (
      tester,
    ) async {
      bool? got;
      await pumpUi(
        tester,
        SettingsToggleRow(
          title: 'Notifications',
          value: true,
          onChanged: (v) => got = v,
        ),
        size: _small,
      );
      await tester.tap(find.byType(AppSwitch), warnIfMissed: false);
      await tester.pump(AppMotion.fast);
      expect(got, false);
    });

    testWidgets('exposes one node with toggled state and the title label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SettingsToggleRow(
          title: 'Notifications',
          subtitle: 'Alerts before you leave',
          value: true,
          onChanged: (_) {},
        ),
      );
      final data = _data(tester, find.byType(SettingsToggleRow));
      expect(data.flagsCollection.isToggled.name, 'isTrue');
      expect(data.label, 'Notifications\nAlerts before you leave');
      expect(
        find.descendant(
          of: find.byType(SettingsToggleRow),
          matching: find.byType(AppSwitch),
        ),
        findsOneWidget,
      );
      // The inner switch is excluded from the semantics tree.
      expect(
        find.descendant(
          of: find.byType(SettingsToggleRow),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      expect(
        tester.getSemantics(find.byType(AppSwitch)).id,
        tester.getSemantics(find.byType(SettingsToggleRow)).id,
      );
      handle.dispose();
    });

    testWidgets('disabled: no callback, enabled flag false', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const SettingsToggleRow(
          title: 'Notifications',
          value: false,
          onChanged: null,
        ),
      );
      await tester.tap(find.byType(SettingsToggleRow), warnIfMissed: false);
      await tester.pump();
      final data = _data(tester, find.byType(SettingsToggleRow));
      expect(data.flagsCollection.isEnabled.name, 'isFalse');
      handle.dispose();
    });

    testWidgets('V-GLB-5: tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SettingsToggleRow(
          title: 'Notifications',
          value: true,
          onChanged: (_) {},
        ),
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: no overflow at $scale on 320 with long text', (
        tester,
      ) async {
        await pumpUi(
          tester,
          SingleChildScrollView(
            child: SettingsToggleRow(
              icon: AppIcons.settings,
              badgeColor: Colors.blue,
              title: _longLabel,
              subtitle: '$_longLabel $_longLabel',
              value: true,
              onChanged: (_) {},
            ),
          ),
          size: _small,
          textScale: scale,
          center: false,
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        SettingsToggleRow(
          title: 'Notifications',
          value: true,
          onChanged: (_) {},
        ),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });
}
