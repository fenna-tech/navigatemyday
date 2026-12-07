// Rule tests for the v2 nav pill widget (docs/design/v2/spec.md V-NAV-2..5,
// V-NAV-10, V-NAV-11, V-NAV-15; a11y.md D-1, A11Y-NAV-1, 3, 4, 5, 9) and for
// `NavPillClearance` (V-NAV-13, V-NAV-14).
//
// No goldens this round (V-NAV-3 golden light and dark comes later).
//
// Test text is the Ahem font (every glyph one em wide), about twice the width
// of the real UI font. The large-text matrix therefore asserts a label fits
// its item only where the pill is not capped at screen width minus 32; the
// 2.0 at 320 dp fit check in a11y.md A11Y-NAV-9 is a real-font device check.
import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/nav_pill.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

/// A widget test that keeps semantics on and disposes the handle in the body
/// (a handle left to a tearDown fails the test).
void semanticsTest(
  String description,
  Future<void> Function(WidgetTester) body,
) {
  testWidgets(description, (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await body(tester);
    } finally {
      handle.dispose();
    }
  });
}

/// Records what the pill reports, in order.
class _Calls {
  final List<String> log = [];
  final List<double> heights = [];
  final List<bool> focus = [];

  int get reveals => log.where((e) => e == 'reveal').length;
  List<NavPillDestination> get selected => [
    for (final e in log)
      if (e.startsWith('select:'))
        NavPillDestination.values.byName(e.substring(7)),
  ];
}

NavPill _pill(
  _Calls calls, {
  NavPillDestination selected = NavPillDestination.home,
  bool visible = true,
}) => NavPill(
  selected: selected,
  visible: visible,
  onSelect: (d) => calls.log.add('select:${d.name}'),
  onReveal: () => calls.log.add('reveal'),
  onFocusChange: calls.focus.add,
  onHeightChanged: calls.heights.add,
);

/// The pill finder and its three `Icon`s in item order.
Finder get _pillFinder => find.byType(NavPill);
List<Icon> _icons(WidgetTester tester) => tester
    .widgetList<Icon>(
      find.descendant(of: _pillFinder, matching: find.byType(Icon)),
    )
    .toList();

/// The pressable of the item labelled [name] (its text is not hit-testable).
Finder _item(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(AppPressable));

AppPalette _palette(WidgetTester tester) =>
    Theme.of(tester.element(_pillFinder)).extension<AppPalette>()!;

/// The semantics nodes of the three tabs, in traversal order.
List<SemanticsNode> _tabs(WidgetTester tester) =>
    semanticsNodesWhere(tester, (_, data) => data.role == SemanticsRole.tab);

SemanticsData _data(SemanticsNode node) => node.getSemanticsData();

/// Opacity the pill is painted with.
double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find.descendant(of: _pillFinder, matching: find.byType(FadeTransition)),
    )
    .opacity
    .value;

void _perform(WidgetTester tester, SemanticsNode node, SemanticsAction a) {
  tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
    node.id,
    a,
  );
}

/// The pill centered in a stack above a full-screen tap target.
Widget _pillOverContent(
  _Calls calls,
  ValueNotifier<int> belowTaps, {
  bool visible = true,
}) {
  return Stack(
    fit: StackFit.expand,
    children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => belowTaps.value++,
        child: const ColoredBox(color: Colors.white),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.navPillBottomGap),
          child: _pill(calls, visible: visible),
        ),
      ),
    ],
  );
}

void main() {
  group('NavPill look and geometry', () {
    for (final selected in NavPillDestination.values) {
      testWidgets(
        'V-NAV-2: ${selected.name} selected shows a Fill icon on a primaryFill '
        'capsule and the others Regular in mutedForeground',
        (tester) async {
          await loadUiFonts();
          final calls = _Calls();
          await pumpUi(tester, _pill(calls, selected: selected));
          final palette = _palette(tester);
          const icons = [AppIcons.place, AppIcons.home, AppIcons.calendar];
          final shown = _icons(tester);
          expect(shown, hasLength(3));
          for (final d in NavPillDestination.values) {
            final isSelected = d == selected;
            final icon = shown[d.index];
            expect(
              icon.icon,
              isSelected ? icons[d.index].fill : icons[d.index].regular,
              reason: '${d.name} glyph',
            );
            expect(
              icon.color,
              isSelected ? palette.primaryForeground : palette.mutedForeground,
              reason: '${d.name} icon color',
            );
          }
          // The capsule: one primaryFill box, behind the selected item only.
          final capsules = find.descendant(
            of: _pillFinder,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).color == palette.primaryFill,
            ),
          );
          expect(capsules, findsOneWidget);
          final capsuleRect = tester.getRect(capsules);
          final selectedIcon = tester.getCenter(
            find.byWidget(shown[selected.index]),
          );
          expect(capsuleRect.contains(selectedIcon), isTrue);
          // MAR-136: the capsule fills its slot (Figma 121:105), inset by the
          // pill padding on every side, so it reads as a pill and not a
          // narrow box hugging the icon and label.
          const inset = AppSizes.navPillPadding;
          final pillRect = tester.getRect(_pillFinder);
          final slotWidth = (pillRect.width - 2 * inset) / 3;
          expect(capsuleRect.width, closeTo(slotWidth, 0.01));
          expect(
            capsuleRect.left,
            closeTo(pillRect.left + inset + selected.index * slotWidth, 0.01),
          );
          expect(capsuleRect.top, closeTo(pillRect.top + inset, 0.01));
          expect(capsuleRect.bottom, closeTo(pillRect.bottom - inset, 0.01));
          expect(capsuleRect.width, greaterThan(capsuleRect.height));
          expect(
            capsuleRect.center.dx,
            closeTo(selectedIcon.dx, 0.01),
            reason: 'icon centred in the capsule',
          );
          // Each item has icon and label.
          final l10n = lookupAppLocalizations(const Locale('en'));
          for (final label in [
            l10n.navPillPlaces,
            l10n.navPillHome,
            l10n.navPillEvents,
          ]) {
            expect(find.text(label), findsOneWidget);
          }
        },
      );
    }

    for (final width in [393.0, 320.0]) {
      testWidgets(
        'V-NAV-3: pill at $width dp is min(296, width - 32) wide, 68 tall and '
        'centered, fully rounded',
        (tester) async {
          final calls = _Calls();
          await pumpUi(tester, _pill(calls), size: Size(width, 852));
          final rect = tester.getRect(_pillFinder);
          final expectedWidth = width >= 328 ? 296.0 : width - 32;
          expect(rect.width, expectedWidth);
          expect(rect.height, AppSizes.navPillHeight);
          expect(rect.center.dx, closeTo(width / 2, 0.01));
          expect(rect.left, greaterThanOrEqualTo(16));
          final clip = tester.widget<ClipRRect>(
            find.descendant(of: _pillFinder, matching: find.byType(ClipRRect)),
          );
          expect(clip.borderRadius, BorderRadius.circular(AppRadius.pill));
        },
      );
    }

    testWidgets(
      'V-NAV-3: pill blurs the backdrop by AppSizes.navPillBlurSigma over navSurface at alpha 0.92 '
      'and casts the light navShadow at alpha 0.18, blur 24, y 8',
      (tester) async {
        await pumpUi(tester, _pill(_Calls()));
        final palette = _palette(tester);
        final blur = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
        expect(
          AppSizes.navPillBlurSigma,
          10,
          reason: 'Figma blur radius 20 / 2',
        );
        expect(
          blur.filter,
          ImageFilter.blur(
            sigmaX: AppSizes.navPillBlurSigma,
            sigmaY: AppSizes.navPillBlurSigma,
          ),
        );
        final surfaces = find.descendant(
          of: _pillFinder,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color ==
                    palette.navSurface.withValues(alpha: 0.92),
          ),
        );
        expect(surfaces, findsOneWidget);
        final shadow = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: _pillFinder,
                matching: find.byType(DecoratedBox),
              ),
            )
            .map((w) => w.decoration)
            .whereType<BoxDecoration>()
            .expand((d) => d.boxShadow ?? const <BoxShadow>[])
            .single;
        expect(shadow.color, palette.navShadow.withValues(alpha: 0.18));
        expect(shadow.blurRadius, 24);
        expect(shadow.offset, const Offset(0, 8));
      },
    );

    testWidgets('V-NAV-3: dark pill casts navShadow at alpha 0.5', (
      tester,
    ) async {
      await pumpUi(tester, _pill(_Calls()), brightness: Brightness.dark);
      final palette = _palette(tester);
      final shadow = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: _pillFinder,
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((w) => w.decoration)
          .whereType<BoxDecoration>()
          .expand((d) => d.boxShadow ?? const <BoxShadow>[])
          .single;
      expect(shadow.color, palette.navShadow.withValues(alpha: 0.5));
    });

    testWidgets(
      'V-NAV-3: high contrast drops the blur and makes navSurface opaque',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          uiApp(
            Scaffold(
              body: Center(
                child: Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(highContrast: true),
                    child: _pill(_Calls()),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(BackdropFilter), findsNothing);
        final palette = _palette(tester);
        final opaque = find.descendant(
          of: _pillFinder,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color == palette.navSurface,
          ),
        );
        expect(opaque, findsOneWidget);
        expect(palette.navSurface.a, 1.0);
      },
    );
  });

  group('NavPill semantics', () {
    for (final selected in NavPillDestination.values) {
      semanticsTest(
        'V-NAV-4 / A11Y-NAV-1: ${selected.name} selected exposes three tab '
        'buttons labelled "<Name>, tab <i> of 3" in order, selected only on '
        'the current one',
        (tester) async {
          await pumpUi(tester, _pill(_Calls(), selected: selected));
          final tabs = _tabs(tester);
          expect(tabs, hasLength(3));
          expect(
            [for (final n in tabs) _data(n).label],
            ['Places, tab 1 of 3', 'Home, tab 2 of 3', 'Events, tab 3 of 3'],
          );
          for (final d in NavPillDestination.values) {
            final data = _data(tabs[d.index]);
            expect(data.flagsCollection.isButton, isTrue);
            expect(
              data.flagsCollection.isSelected.name,
              d == selected ? 'isTrue' : 'isFalse',
              reason: d.name,
            );
            expect(data.hasAction(SemanticsAction.tap), isTrue);
            expect(
              data.label.toLowerCase().contains('selected'),
              isFalse,
              reason: 'the flag carries "selected", never the label',
            );
          }
        },
      );
    }

    semanticsTest(
      'A11Y-NAV-1: the pill container is a tab bar with no label of its own',
      (tester) async {
        await pumpUi(tester, _pill(_Calls()));
        final bars = semanticsNodesWhere(
          tester,
          (_, data) => data.role == SemanticsRole.tabBar,
        );
        expect(bars, hasLength(1));
        expect(_data(bars.single).label, isEmpty);
        expect(_data(bars.single).value, isEmpty);
      },
    );

    semanticsTest(
      'V-NAV-4: pill items meet tap target, labeled target and contrast '
      'guidelines',
      (tester) async {
        await pumpUi(tester, _pill(_Calls()));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      },
    );
  });

  group('NavPill selection', () {
    testWidgets(
      'V-NAV-5: tapping an unselected item reports it once, tapping the '
      'selected item reports nothing',
      (tester) async {
        final calls = _Calls();
        await pumpUi(tester, _pill(calls));
        await tester.tap(_item('Events'));
        await tester.pump();
        expect(calls.selected, [NavPillDestination.events]);
        await tester.tap(_item('Home'));
        await tester.pump();
        expect(calls.selected, [NavPillDestination.events]);
        await tester.tap(_item('Places'));
        await tester.pump();
        expect(calls.selected, [
          NavPillDestination.events,
          NavPillDestination.places,
        ]);
      },
    );

    testWidgets('V-NAV-5: a visible pill never calls onReveal for a tap', (
      tester,
    ) async {
      final calls = _Calls();
      await pumpUi(tester, _pill(calls));
      await tester.tap(_item('Events'));
      await tester.pump();
      expect(calls.reveals, 0);
    });
  });

  group('NavPill auto-hide fade', () {
    Future<ValueNotifier<bool>> pumpFading(
      WidgetTester tester, {
      bool disableAnimations = false,
    }) async {
      final visible = ValueNotifier<bool>(true);
      addTearDown(visible.dispose);
      await pumpUi(
        tester,
        ValueListenableBuilder<bool>(
          valueListenable: visible,
          builder: (context, v, _) => _pill(_Calls(), visible: v),
        ),
        disableAnimations: disableAnimations,
      );
      return visible;
    }

    testWidgets(
      'V-NAV-10: hiding fades opacity over AppMotion.medium and changes '
      'nothing else',
      (tester) async {
        expect(AppMotion.medium, const Duration(milliseconds: 200));
        final visible = await pumpFading(tester);
        final before = tester.getRect(_pillFinder);
        expect(_opacity(tester), 1.0);

        visible.value = false;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final mid = _opacity(tester);
        expect(mid, greaterThan(0.0));
        expect(mid, lessThan(1.0));
        expect(tester.getRect(_pillFinder), before);
        await tester.pump(const Duration(milliseconds: 100));
        expect(_opacity(tester), 0.0);
        expect(tester.getRect(_pillFinder), before);

        visible.value = true;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(_opacity(tester), allOf(greaterThan(0.0), lessThan(1.0)));
        await tester.pump(const Duration(milliseconds: 100));
        expect(_opacity(tester), 1.0);
      },
    );

    testWidgets(
      'V-NAV-10: hiding and showing are instant under disableAnimations',
      (tester) async {
        final visible = await pumpFading(tester, disableAnimations: true);
        visible.value = false;
        await tester.pump();
        expect(_opacity(tester), 0.0);
        visible.value = true;
        await tester.pump();
        expect(_opacity(tester), 1.0);
      },
    );

    semanticsTest(
      'V-NAV-10 / A11Y-NAV-3: the hidden pill keeps all three nodes with a '
      'tap action',
      (tester) async {
        final visible = await pumpFading(tester);
        visible.value = false;
        await tester.pump();
        await tester.pump(AppMotion.medium);
        expect(_opacity(tester), 0.0);
        final tabs = _tabs(tester);
        expect(tabs, hasLength(3));
        expect(
          [for (final n in tabs) _data(n).label],
          ['Places, tab 1 of 3', 'Home, tab 2 of 3', 'Events, tab 3 of 3'],
        );
        for (final n in tabs) {
          expect(_data(n).hasAction(SemanticsAction.tap), isTrue);
        }
        expect(
          semanticsNodesWhere(
            tester,
            (_, data) => data.role == SemanticsRole.tabBar,
          ),
          hasLength(1),
        );
      },
    );

    for (final file in [
      'lib/ui/nav_pill.dart',
      'lib/ui/nav_pill_clearance.dart',
    ]) {
      test('V-NAV-10 / A11Y-NAV-3: $file wraps nothing in IgnorePointer, '
          'ExcludeSemantics or Offstage', () {
        final source = File(file).readAsStringSync();
        for (final banned in [
          'IgnorePointer',
          'ExcludeSemantics',
          'Offstage',
        ]) {
          expect(source.contains(banned), isFalse, reason: banned);
        }
        // Opacity may only be used with alwaysIncludeSemantics.
        expect(RegExp(r'\bOpacity\(').hasMatch(source), isFalse);
        expect(
          RegExp(r'Visibility\(').hasMatch(source),
          isFalse,
          reason: 'Visibility would drop the hidden pill from semantics',
        );
      });
    }

    test('V-NAV-10: nav_pill.dart fades with alwaysIncludeSemantics', () {
      final source = File('lib/ui/nav_pill.dart').readAsStringSync();
      expect(source, contains('FadeTransition('));
      expect(source, contains('alwaysIncludeSemantics: true'));
    });
  });

  group('NavPill hidden pill reveals', () {
    testWidgets(
      'V-NAV-11 / A11Y-NAV-4: a tap in the hidden pill area reaches the '
      'content below and does not select',
      (tester) async {
        final calls = _Calls();
        final below = ValueNotifier<int>(0);
        addTearDown(below.dispose);
        await pumpUi(
          tester,
          _pillOverContent(calls, below, visible: false),
          center: false,
        );
        final rect = tester.getRect(_pillFinder);
        await tester.tapAt(rect.center);
        await tester.tapAt(rect.centerRight - const Offset(20, 0));
        await tester.pump();
        expect(below.value, 2);
        expect(calls.selected, isEmpty);
      },
    );

    testWidgets(
      'V-NAV-11: a visible pill takes the tap and the content below does not',
      (tester) async {
        final calls = _Calls();
        final below = ValueNotifier<int>(0);
        addTearDown(below.dispose);
        await pumpUi(tester, _pillOverContent(calls, below), center: false);
        await tester.tap(_item('Events'));
        await tester.pump();
        expect(below.value, 0);
        expect(calls.selected, [NavPillDestination.events]);
      },
    );

    semanticsTest(
      'V-NAV-11 / A11Y-NAV-5: a semantic tap on a hidden item calls onReveal '
      'before onSelect',
      (tester) async {
        final calls = _Calls();
        await pumpUi(tester, _pill(calls, visible: false));
        _perform(tester, _tabs(tester)[2], SemanticsAction.tap);
        await tester.pump();
        expect(calls.log, ['reveal', 'select:events']);
      },
    );

    semanticsTest(
      'A11Y-NAV-5: a semantic tap on the selected hidden item reveals but '
      'does not select',
      (tester) async {
        final calls = _Calls();
        await pumpUi(tester, _pill(calls, visible: false));
        _perform(tester, _tabs(tester)[1], SemanticsAction.tap);
        await tester.pump();
        expect(calls.log, ['reveal']);
      },
    );

    semanticsTest(
      'A11Y-NAV-5: accessibility focus on a hidden item calls onReveal',
      (tester) async {
        final calls = _Calls();
        await pumpUi(tester, _pill(calls, visible: false));
        _perform(
          tester,
          _tabs(tester)[0],
          SemanticsAction.didGainAccessibilityFocus,
        );
        await tester.pump();
        expect(calls.log, ['reveal']);
      },
    );

    semanticsTest(
      'A11Y-NAV-5: semantic focus on a hidden item calls onReveal and moves '
      'keyboard focus to it',
      (tester) async {
        final calls = _Calls();
        await pumpUi(tester, _pill(calls, visible: false));
        _perform(tester, _tabs(tester)[0], SemanticsAction.focus);
        await tester.pump();
        expect(calls.reveals, greaterThanOrEqualTo(1));
        expect(calls.log.first, 'reveal');
        expect(calls.focus, contains(true));
      },
    );

    testWidgets(
      'A11Y-NAV-5: keyboard focus entering the hidden pill calls onReveal',
      (tester) async {
        final calls = _Calls();
        await pumpUi(tester, _pill(calls, visible: false));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(calls.reveals, 1);
        expect(calls.focus, [true]);
      },
    );

    testWidgets(
      'V-NAV-12: onFocusChange reports true while an item has focus and '
      'false when focus leaves',
      (tester) async {
        final calls = _Calls();
        await pumpUi(tester, _pill(calls));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(calls.focus, [true]);
        // Moving between items keeps it true; leaving reports false.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(calls.focus, [true]);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        expect(calls.focus, [true, false]);
        expect(calls.reveals, 0, reason: 'a visible pill needs no reveal');
      },
    );
  });

  group('NavPill with large text', () {
    for (final width in [320.0, 393.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
          'V-NAV-15 / A11Y-NAV-9: at text scale $scale on $width dp the pill '
          'has no overflow, one-line labels, fits the screen and grows tall '
          'enough',
          (tester) async {
            final calls = _Calls();
            await pumpUi(
              tester,
              _pill(calls),
              size: Size(width, 640),
              textScale: scale,
            );
            expect(tester.takeException(), isNull);

            final rect = tester.getRect(_pillFinder);
            expect(rect.left, greaterThanOrEqualTo(16 - 0.01));
            expect(rect.right, lessThanOrEqualTo(width - 16 + 0.01));
            // Never narrower than the 296 dp design width (or the screen
            // limit), never wider than the screen minus both margins.
            expect(
              rect.width,
              greaterThanOrEqualTo(
                (width - 32 < 296 ? width - 32 : 296) - 0.01,
              ),
            );
            expect(rect.width, lessThanOrEqualTo(width - 32 + 0.01));

            for (final label in ['Places', 'Home', 'Events']) {
              final paragraph = tester.renderObject<RenderParagraph>(
                find.text(label),
              );
              expect(paragraph.didExceedMaxLines, isFalse, reason: label);
              expect(
                paragraph.getBoxesForSelection(
                  TextSelection(baseOffset: 0, extentOffset: label.length),
                ),
                hasLength(1),
                reason: '$label stays on one line',
              );
              final text = tester.widget<Text>(find.text(label));
              expect(text.overflow, isNot(TextOverflow.ellipsis));
              expect(text.maxLines, 1);
            }
            if (rect.width < width - 32 - 0.01) {
              // Not capped by the screen: every label fits inside its item.
              for (final label in ['Places', 'Home', 'Events']) {
                final paragraph = tester.renderObject<RenderParagraph>(
                  find.text(label),
                );
                final itemWidth = (rect.width - 12) / 3;
                expect(
                  paragraph.getMaxIntrinsicWidth(double.infinity),
                  lessThanOrEqualTo(itemWidth),
                  reason: '$label fits its item',
                );
              }
            }
            if (scale == 2.0) {
              expect(rect.height, greaterThan(AppSizes.navPillHeight));
            }
            if (scale == 1.0) {
              expect(rect.height, AppSizes.navPillHeight);
            }
          },
        );
      }
    }

    testWidgets(
      'V-NAV-15: label scale is clamped at 2.0, so 3.0 lays out like 2.0',
      (tester) async {
        await pumpUi(
          tester,
          _pill(_Calls()),
          size: const Size(320, 640),
          textScale: 2.0,
        );
        final at2 = tester.getRect(_pillFinder);
        await pumpUi(
          tester,
          _pill(_Calls()),
          size: const Size(320, 640),
          textScale: 3.0,
        );
        expect(tester.getRect(_pillFinder), at2);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'V-NAV-15: onHeightChanged reports 68 at 1.0 and a taller value at 2.0',
      (tester) async {
        final calls = _Calls();
        await pumpUi(tester, _pill(calls), textScale: 1.0);
        await tester.pump();
        expect(calls.heights, [AppSizes.navPillHeight]);
        final big = _Calls();
        await pumpUi(tester, _pill(big), textScale: 2.0);
        await tester.pump();
        expect(big.heights.single, greaterThan(AppSizes.navPillHeight));
        expect(big.heights.single, tester.getRect(_pillFinder).height);
      },
    );

    semanticsTest('V-NAV-15: items keep 48 dp tap targets at 2.0 on 320 dp', (
      tester,
    ) async {
      await pumpUi(
        tester,
        _pill(_Calls()),
        size: const Size(320, 640),
        textScale: 2.0,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    });
  });

  group('NavPillClearance', () {
    test(
      'V-NAV-14: compute adds pill height, gap, safe inset and AppSpacing.lg',
      () {
        expect(
          NavPillClearance.compute(pillHeight: 68, bottomInset: 0),
          68 + AppSizes.navPillBottomGap + AppSpacing.lg,
        );
        expect(
          NavPillClearance.compute(pillHeight: 68, bottomInset: 34),
          68 + 8 + 34 + 16,
        );
        expect(
          NavPillClearance.compute(pillHeight: 74, bottomInset: 34),
          74 + 8 + 34 + 16,
        );
      },
    );

    testWidgets('V-NAV-14: of returns 0 without an ancestor', (tester) async {
      late double extent;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            extent = NavPillClearance.of(context);
            return const SizedBox.shrink();
          },
        ),
      );
      expect(extent, 0);
    });

    testWidgets(
      'V-NAV-13: of returns the nearest ancestor and dependents rebuild only '
      'when the extent changes',
      (tester) async {
        var builds = 0;
        late double seen;
        final probe = Builder(
          builder: (context) {
            builds++;
            seen = NavPillClearance.of(context);
            return const SizedBox.shrink();
          },
        );
        Widget app(double extent) =>
            NavPillClearance(extent: extent, child: probe);
        await tester.pumpWidget(app(126));
        expect((seen, builds), (126.0, 1));
        await tester.pumpWidget(app(126));
        expect(builds, 1, reason: 'same extent does not notify dependents');
        await tester.pumpWidget(app(140));
        expect((seen, builds), (140.0, 2));
      },
    );

    testWidgets('V-NAV-14: the nearest NavPillClearance wins', (tester) async {
      late double seen;
      await tester.pumpWidget(
        NavPillClearance(
          extent: 100,
          child: NavPillClearance(
            extent: 40,
            child: Builder(
              builder: (context) {
                seen = NavPillClearance.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(seen, 40);
    });
  });

  testWidgets(
    'V-NAV-3: the pill builds in every scheme and brightness without errors',
    (tester) async {
      for (final scheme in AppColorScheme.values) {
        for (final brightness in Brightness.values) {
          await pumpUi(
            tester,
            _pill(_Calls()),
            scheme: scheme,
            brightness: brightness,
          );
          expect(tester.takeException(), isNull, reason: '$scheme $brightness');
        }
      }
    },
  );

  group('B8', () {
    testWidgets(
      'B8-R1: nav pill labels render without the fallback underline outside '
      'a Material',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          uiApp(
            Align(
              alignment: Alignment.bottomCenter,
              child: NavPill(
                selected: NavPillDestination.home,
                onSelect: (_) {},
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.ancestor(
            of: find.byType(NavPill),
            matching: find.byType(Material),
          ),
          findsNothing,
        );
        final l10n = AppLocalizations.of(tester.element(find.byType(NavPill)));
        for (final label in [
          l10n.navPillPlaces,
          l10n.navPillHome,
          l10n.navPillEvents,
        ]) {
          final rich = tester.widget<RichText>(
            find.descendant(
              of: find.text(label),
              matching: find.byType(RichText),
            ),
          );
          final style = rich.text.style!;
          expect(
            style.decoration,
            anyOf(isNull, TextDecoration.none),
            reason: '$label decoration',
          );
          expect(
            style.decorationStyle,
            isNot(TextDecorationStyle.double),
            reason: '$label decorationStyle',
          );
          expect(
            style.decorationColor,
            isNot(const Color(0xFFFFFF00)),
            reason: '$label decorationColor is the fallback yellow',
          );
        }
      },
    );
  });
}
