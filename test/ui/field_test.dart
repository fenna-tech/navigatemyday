import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_field.dart';
import 'package:navigatemyday/ui/suggestion_row.dart';

import 'support/semantics_probe.dart';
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
      expect(_side(d.enabledBorder).color, _palette(tester).borderStrong);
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
      await pumpUi(tester, AppField(label: 'Name', controller: controller));
      expect(_icon(AppIcons.clear.regular), findsNothing);
    });

    testWidgets('showClear false: no clear button when focused and filled', (
      tester,
    ) async {
      await pumpUi(tester, const AppField(label: 'Name', showClear: false));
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
        AppField(label: 'Name', controller: controller, onChanged: changes.add),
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
      await pumpUi(tester, const AppField(label: 'Name'));
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      final data = _data(tester, find.bySemanticsLabel('Clear text'));
      expect(data.flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets(
      'clearWhenUnfocused: the clear button shows with text and no focus',
      (tester) async {
        final controller = TextEditingController(text: 'abc');
        addTearDown(controller.dispose);
        await pumpUi(
          tester,
          AppField(
            label: 'Search',
            controller: controller,
            clearWhenUnfocused: true,
          ),
        );
        expect(
          tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
          isFalse,
        );
        expect(_icon(AppIcons.clear.regular), findsOneWidget);
      },
    );

    testWidgets(
      'clearWhenUnfocused: no clear button while the field is empty',
      (tester) async {
        await pumpUi(
          tester,
          const AppField(label: 'Search', clearWhenUnfocused: true),
        );
        expect(_icon(AppIcons.clear.regular), findsNothing);
      },
    );

    testWidgets('clearWhenUnfocused: showClear false still hides the button', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(
          label: 'Search',
          controller: controller,
          showClear: false,
          clearWhenUnfocused: true,
        ),
      );
      expect(_icon(AppIcons.clear.regular), findsNothing);
    });

    testWidgets('clearWhenUnfocused: tapping clear empties the text', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(
          label: 'Search',
          controller: controller,
          clearWhenUnfocused: true,
        ),
      );
      await tester.tap(_icon(AppIcons.clear.regular), warnIfMissed: false);
      await tester.pump(AppMotion.fast);
      expect(controller.text, '');
      expect(_icon(AppIcons.clear.regular), findsNothing);
    });

    testWidgets('clearLabel: names the clear button and its tooltip', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(
          label: 'Search',
          controller: controller,
          clearLabel: 'Clear search',
          clearWhenUnfocused: true,
        ),
      );
      final data = _data(tester, find.bySemanticsLabel('Clear search'));
      expect(data.flagsCollection.isButton, isTrue);
      expect(find.bySemanticsLabel('Clear text'), findsNothing);
      expect(find.byTooltip('Clear search'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('clearLabel null: the generic "Clear text" label and tooltip', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(
          label: 'Search',
          controller: controller,
          clearWhenUnfocused: true,
        ),
      );
      expect(find.bySemanticsLabel('Clear text'), findsOneWidget);
      expect(find.byTooltip('Clear text'), findsOneWidget);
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

    testWidgets('error text is not a live region (announced instead)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppField(label: 'Name', errorText: 'Name is required'),
      );
      final live = semanticsNodesWhere(
        tester,
        (_, d) => d.flagsCollection.isLiveRegion,
      );
      expect(live, isEmpty);
      handle.dispose();
    });

    testWidgets('no error: no error icon', (tester) async {
      await pumpUi(tester, const AppField(label: 'Name'));
      expect(_icon(AppIcons.error.fill), findsNothing);
    });

    testWidgets('loading: spinner shown instead of clear button', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(
          label: 'Name',
          controller: controller,
          loading: true,
          autofocus: true,
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(_icon(AppIcons.clear.regular), findsNothing);
    });

    testWidgets('maxLength is enforced', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(label: 'Name', controller: controller, maxLength: 5),
      );
      await tester.enterText(find.byType(TextField), 'abcdefgh');
      await tester.pump();
      expect(controller.text, 'abcde');
      A11yAnnouncer.reset();
    });

    testWidgets('onChanged and onSubmitted are forwarded', (tester) async {
      final changes = <String>[];
      final submits = <String>[];
      await pumpUi(
        tester,
        AppField(
          label: 'Name',
          onChanged: changes.add,
          onSubmitted: submits.add,
        ),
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
      await pumpUi(
        tester,
        AppField(label: 'Name', controller: controller, enabled: false),
      );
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
      final fields = semanticsNodesWhere(
        tester,
        (_, d) => d.flagsCollection.isTextField,
      );
      expect(fields, hasLength(1));
      expect(fields.single.getSemanticsData().label, 'Name');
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

  group('AppField a11y (F4)', () {
    tearDown(A11yAnnouncer.reset);

    SemanticsData fieldNode(WidgetTester t) {
      final nodes = semanticsNodesWhere(
        t,
        (_, d) => d.flagsCollection.isTextField,
      );
      expect(nodes, hasLength(1));
      return nodes.single.getSemanticsData();
    }

    testWidgets(
      'A11Y-GLB-5: exactly one text-field node with label, required, hint, error',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpUi(
          tester,
          const AppField(
            label: 'Title',
            required: true,
            hint: 'Hint',
            errorText: 'Too short',
          ),
        );
        final data = fieldNode(tester);
        expect(data.label, 'Title, required\nHint');
        expect(data.hint, 'Too short');
        handle.dispose();
      },
    );

    testWidgets('semanticLabel replaces the visible label in speech', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppField(label: 'Q', semanticLabel: 'Search places'),
      );
      expect(fieldNode(tester).label, 'Search places');
      handle.dispose();
    });

    testWidgets('semanticLabel alone (no visible label) names the field', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, const AppField(semanticLabel: 'Search places'));
      expect(fieldNode(tester).label, 'Search places');
      handle.dispose();
    });

    test('constructor asserts a label or semanticLabel', () {
      expect(() => AppField(), throwsAssertionError);
    });

    testWidgets('visible label, error and Required rows are not semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppField(label: 'Title', required: true, errorText: 'Too short'),
      );
      expect(semanticsNodesLabelled(tester, 'Too short'), isEmpty);
      expect(find.bySemanticsLabel('Required'), findsNothing);
      handle.dispose();
    });

    testWidgets('required: visible "Required" caption next to the label', (
      tester,
    ) async {
      await pumpUi(tester, const AppField(label: 'Title', required: true));
      expect(find.text('Required'), findsOneWidget);
      final p = _palette(tester);
      expect(
        tester.widget<Text>(find.text('Required')).style!.color,
        p.mutedForeground,
      );
    });

    testWidgets('not required or no visible label: no "Required" caption', (
      tester,
    ) async {
      await pumpUi(tester, const AppField(label: 'Title'));
      expect(find.text('Required'), findsNothing);
      await pumpUi(
        tester,
        const AppField(semanticLabel: 'Title', required: true),
      );
      expect(find.text('Required'), findsNothing);
    });

    testWidgets('error: announced assertively once when it appears, not on '
        'first build, not on clear', (tester) async {
      final log = AnnouncementLog(tester);
      final error = ValueNotifier<String?>(null);
      addTearDown(error.dispose);
      await pumpUi(
        tester,
        ValueListenableBuilder<String?>(
          valueListenable: error,
          builder: (_, e, _) => AppField(label: 'Name', errorText: e),
        ),
      );
      expect(log.entries, isEmpty);
      error.value = 'Name is required';
      await tester.pump();
      expect(log.entries.map((e) => e.toString()).toList(), [
        'assertive: Name is required',
      ]);
      // Rebuild with the same error: nothing new.
      error.value = 'Name is required';
      await tester.pump();
      expect(log.entries, hasLength(1));
      // Clearing the error does not announce.
      error.value = null;
      await tester.pump();
      expect(log.entries, hasLength(1));
      A11yAnnouncer.reset();
    });

    testWidgets('error: starting with an error does not announce', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      await pumpUi(tester, const AppField(label: 'Name', errorText: 'Bad'));
      expect(log.entries, isEmpty);
    });

    testWidgets('error: a changed message is announced again', (tester) async {
      final log = AnnouncementLog(tester);
      final error = ValueNotifier<String?>('First');
      addTearDown(error.dispose);
      await pumpUi(
        tester,
        ValueListenableBuilder<String?>(
          valueListenable: error,
          builder: (_, e, _) => AppField(label: 'Name', errorText: e),
        ),
      );
      error.value = 'Second';
      await tester.pump();
      expect(log.entries.map((e) => e.toString()).toList(), [
        'assertive: Second',
      ]);
      A11yAnnouncer.reset();
    });

    testWidgets('maxLength: polite announcement once at the limit, again '
        'after dropping below', (tester) async {
      final log = AnnouncementLog(tester);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(label: 'Name', controller: controller, maxLength: 3),
      );
      await tester.enterText(find.byType(TextField), 'ab');
      await tester.pump();
      expect(log.entries, isEmpty);
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      expect(log.entries.map((e) => e.toString()).toList(), [
        'polite: Character limit reached',
      ]);
      // Typing past the limit is rejected; no repeat.
      await tester.enterText(find.byType(TextField), 'abcd');
      await tester.pump();
      expect(log.entries, hasLength(1));
      // Drop below, wait out the dedupe window, reach it again.
      await tester.enterText(find.byType(TextField), 'ab');
      await tester.pump();
      A11yAnnouncer.reset();
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      expect(log.entries, hasLength(2));
      expect(log.entries.last.assertive, isFalse);
      A11yAnnouncer.reset();
    });

    testWidgets('maxLength: a raised limit is re-armed, so reaching the new '
        'limit announces; the recompute itself is silent', (tester) async {
      final log = AnnouncementLog(tester);
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      final max = ValueNotifier<int>(3);
      addTearDown(max.dispose);
      await pumpUi(
        tester,
        ValueListenableBuilder<int>(
          valueListenable: max,
          builder: (_, m, _) =>
              AppField(label: 'Name', controller: controller, maxLength: m),
        ),
      );
      expect(log.entries, isEmpty, reason: 'starting at the limit is silent');
      // Focus first so no focus change re-reads the limit later.
      await tester.showKeyboard(find.byType(TextField));
      await tester.pump();
      max.value = 5;
      await tester.pump();
      expect(log.entries, isEmpty);
      await tester.enterText(find.byType(TextField), 'abcde');
      await tester.pump();
      expect(log.entries.map((e) => e.toString()).toList(), [
        'polite: Character limit reached',
      ]);
      A11yAnnouncer.reset();
    });

    testWidgets('maxLength: swapping to a controller already at the limit '
        'does not announce on its next change', (tester) async {
      final log = AnnouncementLog(tester);
      final first = TextEditingController();
      final second = TextEditingController(text: 'abc');
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      final current = ValueNotifier<TextEditingController>(first);
      addTearDown(current.dispose);
      await pumpUi(
        tester,
        ValueListenableBuilder<TextEditingController>(
          valueListenable: current,
          builder: (_, c, _) =>
              AppField(label: 'Name', controller: c, maxLength: 3),
        ),
      );
      current.value = second;
      await tester.pump();
      expect(log.entries, isEmpty);
      // A selection change notifies without changing the length.
      second.selection = const TextSelection.collapsed(offset: 1);
      await tester.pump();
      expect(log.entries, isEmpty);
      A11yAnnouncer.reset();
    });

    testWidgets('readOnly: focusable but rejects input', (tester) async {
      final controller = TextEditingController(text: 'fixed');
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await pumpUi(
        tester,
        AppField(
          label: 'Name',
          controller: controller,
          focusNode: focus,
          readOnly: true,
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(controller.text, 'fixed');
    });

    testWidgets('autocorrect, enableSuggestions and inputFormatters are '
        'forwarded', (tester) async {
      final formatter = FilteringTextInputFormatter.digitsOnly;
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpUi(
        tester,
        AppField(
          label: 'Code',
          controller: controller,
          autocorrect: false,
          enableSuggestions: false,
          inputFormatters: [formatter],
        ),
      );
      final tf = tester.widget<TextField>(find.byType(TextField));
      expect(tf.autocorrect, isFalse);
      expect(tf.enableSuggestions, isFalse);
      expect(tf.inputFormatters, [formatter]);
      await tester.enterText(find.byType(TextField), 'a1b2');
      expect(controller.text, '12');
    });

    testWidgets('loading spinner is labelled "Loading"', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, const AppField(label: 'Name', loading: true));
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('borders: default, enabled and disabled use borderStrong', (
      tester,
    ) async {
      await pumpUi(tester, const AppField(label: 'Name', enabled: false));
      final d = _decoration(tester);
      final strong = _palette(tester).borderStrong;
      expect(_side(d.border).color, strong);
      expect(_side(d.enabledBorder).color, strong);
      expect(_side(d.disabledBorder).color, strong);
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
      expect(data.label, 'Central Park\nNew York, NY');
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
          SingleChildScrollView(
            child: SuggestionRow(
              main: _long,
              secondary: '$_long $_long',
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
        SuggestionRow(main: 'Central Park', secondary: 'NY', onTap: () {}),
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });
}
