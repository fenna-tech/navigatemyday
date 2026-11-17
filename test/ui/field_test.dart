import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_field.dart';
import 'package:navigatemyday/ui/suggestion_row.dart';

import 'support/ui_harness.dart';

const _small = Size(320, 640);
const _long =
    'A rather long piece of text that keeps going and going and going';

Finder _icon(IconData d) => find.byWidgetPredicate(
  (w) => w is Icon && w.icon == d,
  description: 'Icon $d',
);

InputDecoration _decoration(WidgetTester t) =>
    t.widget<TextField>(find.byType(TextField)).decoration!;

BorderSide _side(InputBorder? b) => (b! as OutlineInputBorder).borderSide;

AppPalette _palette(WidgetTester t) => t.element(find.byType(AppField)).palette;

SemanticsData _data(WidgetTester t, Finder f) =>
    t.getSemantics(f).getSemanticsData();

void main() {
  setUpAll(loadUiFonts);

  group('AppField', () {
    testWidgets('empty: hint shown, no clear button, hairline border', (
      tester,
    ) async {
      await pumpUi(tester, const AppField(label: 'Name', hint: 'Your name'));
      expect(find.text('Your name'), findsOneWidget);
      expect(find.bySemanticsLabel('Clear text'), findsNothing);
      expect(_icon(AppIcons.clear.regular), findsNothing);
      final d = _decoration(tester);
      expect(_side(d.enabledBorder).width, AppStroke.hairline);
      expect(_side(d.enabledBorder).color, _palette(tester).border);
    });

    testWidgets('focused: border is primary at AppStroke.selected', (
      tester,
    ) async {
      await pumpUi(tester, const AppField(label: 'Name'));
      final d = _decoration(tester);
      expect(_side(d.focusedBorder).width, AppStroke.selected);
      expect(_side(d.focusedBorder).color, _palette(tester).primary);
    });

    testWidgets('filled and focused: clear button appears', (tester) async {
      await pumpUi(tester, const AppField(label: 'Name'));
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      expect(_icon(AppIcons.clear.regular), findsOneWidget);
    });

    testWidgets('filled but not focused: no clear button', (tester) async {
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      await pumpUi(tester, AppField(controller: controller));
      expect(_icon(AppIcons.clear.regular), findsNothing);
    });

    testWidgets('showClear false: no clear button when focused and filled', (
      tester,
    ) async {
      await pumpUi(tester, const AppField(showClear: false));
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      expect(_icon(AppIcons.clear.regular), findsNothing);
    });

    testWidgets('tapping clear empties the text and calls onChanged("")', (
      tester,
    ) async {
      final changes = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(controller: controller, onChanged: changes.add),
      );
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      await tester.tap(_icon(AppIcons.clear.regular), warnIfMissed: false);
      await tester.pump(AppMotion.fast);
      expect(controller.text, '');
      expect(changes.last, '');
      expect(_icon(AppIcons.clear.regular), findsNothing);
    });

    testWidgets('clear button semantics: button labeled "Clear text"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, const AppField());
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      final data = _data(tester, find.bySemanticsLabel('Clear text'));
      expect(data.flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets('error: text, error fill icon and error border color', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const AppField(label: 'Name', errorText: 'Name is required'),
      );
      expect(find.text('Name is required'), findsOneWidget);
      expect(_icon(AppIcons.error.fill), findsOneWidget);
      final p = _palette(tester);
      final d = _decoration(tester);
      expect(_side(d.enabledBorder).color, p.error);
      expect(_side(d.enabledBorder).width, AppStroke.selected);
      expect(_side(d.focusedBorder).color, p.error);
      final text = tester.widget<Text>(find.text('Name is required'));
      expect(text.style!.color, p.error);
    });

    testWidgets('error text is announced as a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, const AppField(errorText: 'Name is required'));
      final data = _data(tester, find.bySemanticsLabel('Name is required'));
      expect(data.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets('no error: no error icon', (tester) async {
      await pumpUi(tester, const AppField());
      expect(_icon(AppIcons.error.fill), findsNothing);
    });

    testWidgets('loading: spinner shown instead of clear button', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(controller: controller, loading: true, autofocus: true),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(_icon(AppIcons.clear.regular), findsNothing);
    });

    testWidgets('maxLength is enforced', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpUi(tester, AppField(controller: controller, maxLength: 5));
      await tester.enterText(find.byType(TextField), 'abcdefgh');
      await tester.pump();
      expect(controller.text, 'abcde');
    });

    testWidgets('onChanged and onSubmitted are forwarded', (tester) async {
      final changes = <String>[];
      final submits = <String>[];
      await pumpUi(
        tester,
        AppField(onChanged: changes.add, onSubmitted: submits.add),
      );
      await tester.enterText(find.byType(TextField), 'hi');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(changes, ['hi']);
      expect(submits, ['hi']);
    });

    testWidgets('disabled: opacity is disabled and input ignored', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpUi(tester, AppField(controller: controller, enabled: false));
      final opacity = tester.widget<Opacity>(
        find
            .descendant(
              of: find.byType(AppField),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, AppOpacity.disabled);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, false);
    });

    testWidgets('semantics: text field labeled with the label', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, const AppField(label: 'Name'));
      final data = _data(tester, find.bySemanticsLabel('Name'));
      expect(data.flagsCollection.isTextField, isTrue);
      handle.dispose();
    });

    testWidgets('V-GLB-5: tap target guidelines (filled, focused)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, const AppField(label: 'Name'));
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('V-GLB-6: no overflow at $scale on 320 with long text', (
        tester,
      ) async {
        final controller = TextEditingController(text: _long);
        addTearDown(controller.dispose);
        await pumpUi(
          tester,
          SingleChildScrollView(
            child: AppField(
              controller: controller,
              label: _long,
              hint: _long,
              errorText: '$_long $_long',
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
        const AppField(label: 'Name', errorText: 'Required'),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });

  group('SuggestionRow', () {
    testWidgets('tap calls onTap', (tester) async {
      var taps = 0;
      await pumpUi(
        tester,
        SuggestionRow(main: 'Central Park', onTap: () => taps++),
      );
      await tester.tap(find.byType(SuggestionRow));
      await tester.pump(AppMotion.fast);
      expect(taps, 1);
    });

    testWidgets('main and secondary text are in one semantics node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SuggestionRow(
          main: 'Central Park',
          secondary: 'New York, NY',
          onTap: () {},
        ),
      );
      final data = _data(tester, find.byType(SuggestionRow));
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.label, contains('Central Park'));
      expect(data.label, contains('New York, NY'));
      handle.dispose();
    });

    testWidgets('disabled: enabled flag false and tap ignored', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const SuggestionRow(main: 'Central Park', onTap: null),
      );
      await tester.tap(find.byType(SuggestionRow), warnIfMissed: false);
      await tester.pump();
      expect(
        _data(
          tester,
          find.byType(SuggestionRow),
        ).flagsCollection.isEnabled.name,
        'isFalse',
      );
      handle.dispose();
    });

    testWidgets('custom icon is shown', (tester) async {
      await pumpUi(
        tester,
        SuggestionRow(main: 'Home', icon: AppIcons.placeHouse, onTap: () {}),
      );
      expect(_icon(AppIcons.placeHouse.regular), findsOneWidget);
    });

    testWidgets('V-GLB-5: tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SuggestionRow(main: 'Central Park', secondary: 'NY', onTap: () {}),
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
          SuggestionRow(main: _long, secondary: '$_long $_long', onTap: () {}),
          size: _small,
          textScale: scale,
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('V-GLB-7: RTL pump has no errors', (tester) async {
      await pumpUi(
        tester,
        SuggestionRow(main: 'Central Park', secondary: 'NY', onTap: () {}),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });
}
