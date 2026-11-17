import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

const _small = Size(320, 640);
const _title = 'Delete event?';
const _body = 'This removes it from your calendar.';
const _action = 'Delete event';

/// Result holder for a sheet opened from the test button.
class _Opened {
  bool? result;
  bool get done => result != null;
}

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is AppButton && w.label == label,
  description: 'AppButton "$label"',
);

Color _fill(WidgetTester t, Finder button) {
  final box = t.widget<DecoratedBox>(
    find.descendant(of: button, matching: find.byType(DecoratedBox)).first,
  );
  return (box.decoration as BoxDecoration).color!;
}

bool _isInside(BuildContext? context, Element ancestor) {
  if (context == null) return false;
  if (identical(context, ancestor)) return true;
  var inside = false;
  context.visitAncestorElements((e) {
    if (identical(e, ancestor)) {
      inside = true;
      return false;
    }
    return true;
  });
  return inside;
}

Future<_Opened> _open(
  WidgetTester tester, {
  SheetActionKind kind = SheetActionKind.destructive,
  String? body = _body,
  String? cancelLabel,
  double textScale = 1.0,
  Size size = const Size(393, 852),
  bool disableAnimations = false,
  TextDirection textDirection = TextDirection.ltr,
  Brightness brightness = Brightness.light,
}) async {
  final opened = _Opened();
  await pumpUi(
    tester,
    Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          opened.result = await SheetWithActions.show(
            context,
            kind: kind,
            title: _title,
            body: body,
            actionLabel: _action,
            cancelLabel: cancelLabel,
          );
        },
        child: const Text('Open'),
      ),
    ),
    textScale: textScale,
    size: size,
    disableAnimations: disableAnimations,
    textDirection: textDirection,
    brightness: brightness,
  );
  await tester.tap(find.text('Open'));
  await tester.pump();
  await tester.pump(AppMotion.slow + const Duration(milliseconds: 50));
  return opened;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadUiFonts);

  group('V-SYS-9 SheetWithActions.show', () {
    testWidgets('shows title, body, action and the default Cancel label', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text(_title), findsOneWidget);
      expect(find.text(_body), findsOneWidget);
      expect(_button(_action), findsOneWidget);
      expect(_button('Cancel'), findsOneWidget);
    });

    testWidgets('with body null renders no body text and no gap', (
      tester,
    ) async {
      await _open(tester, body: null);
      expect(find.text(_title), findsOneWidget);
      expect(_button(_action), findsOneWidget);
      expect(find.text(_body), findsNothing);
      expect(find.text(''), findsNothing);

      final gap =
          tester.getTopLeft(_button(_action)).dy -
          tester.getBottomLeft(find.text(_title)).dy;
      expect(gap, lessThan(AppSpacing.xxl + 20));
    });

    testWidgets('with a body the title, body and action keep their order', (
      tester,
    ) async {
      await _open(tester);
      final titleBottom = tester.getBottomLeft(find.text(_title)).dy;
      final bodyTop = tester.getTopLeft(find.text(_body)).dy;
      expect(
        bodyTop - titleBottom,
        moreOrLessEquals(AppSpacing.sm, epsilon: 6),
      );
      expect(
        tester.getTopLeft(_button(_action)).dy,
        greaterThan(tester.getBottomLeft(find.text(_body)).dy),
      );
    });

    testWidgets('uses a custom cancel label when given', (tester) async {
      await _open(tester, cancelLabel: 'Keep it');
      expect(_button('Keep it'), findsOneWidget);
      expect(_button('Cancel'), findsNothing);
    });

    testWidgets('present: modal bottom sheet slides in over AppMotion.slow', (
      tester,
    ) async {
      final opened = _Opened();
      await pumpUi(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              opened.result = await SheetWithActions.show(
                context,
                kind: SheetActionKind.primary,
                title: _title,
                body: _body,
                actionLabel: _action,
              );
            },
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(AppMotion.slow ~/ 2);
      final midTop = tester.getTopLeft(find.byType(SheetContainer)).dy;
      await tester.pump(AppMotion.slow);
      final endTop = tester.getTopLeft(find.byType(SheetContainer)).dy;
      expect(midTop, greaterThan(endTop));
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('action button resolves true', (tester) async {
      final opened = await _open(tester);
      await tester.tap(_button(_action));
      await _settle(tester);
      expect(opened.result, isTrue);
      expect(find.byType(SheetWithActions), findsNothing);
    });

    testWidgets('Cancel button resolves false', (tester) async {
      final opened = await _open(tester);
      await tester.tap(_button('Cancel'));
      await _settle(tester);
      expect(opened.result, isFalse);
      expect(find.byType(SheetWithActions), findsNothing);
    });

    testWidgets('scrim tap resolves false', (tester) async {
      final opened = await _open(tester);
      await tester.tapAt(const Offset(20, 20));
      await _settle(tester);
      expect(opened.result, isFalse);
      expect(find.byType(SheetWithActions), findsNothing);
    });

    testWidgets('swipe down resolves false', (tester) async {
      final opened = await _open(tester);
      await tester.fling(
        find.byType(SheetContainer),
        const Offset(0, 500),
        1500,
      );
      await _settle(tester);
      expect(opened.result, isFalse);
      expect(find.byType(SheetWithActions), findsNothing);
    });

    testWidgets('system back resolves false', (tester) async {
      final opened = await _open(tester);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(opened.result, isFalse);
      expect(find.byType(SheetWithActions), findsNothing);
    });

    testWidgets('destructive kind fills the action with the error color', (
      tester,
    ) async {
      await _open(tester, kind: SheetActionKind.destructive);
      final palette = tester.element(find.byType(SheetWithActions)).palette;
      expect(_fill(tester, _button(_action)), palette.error);
    });

    testWidgets('primary kind fills the action with primaryFill', (
      tester,
    ) async {
      await _open(tester, kind: SheetActionKind.primary);
      final palette = tester.element(find.byType(SheetWithActions)).palette;
      expect(_fill(tester, _button(_action)), palette.primaryFill);
    });

    testWidgets('no button has focus initially', (tester) async {
      await _open(tester, kind: SheetActionKind.destructive);
      final primary = FocusManager.instance.primaryFocus;
      for (final label in [_action, 'Cancel']) {
        final button = tester.element(_button(label));
        expect(
          _isInside(primary?.context, button),
          isFalse,
          reason: 'primary focus must not be inside the "$label" button',
        );
      }
    });

    testWidgets('title is a header and is the first text in the sheet', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      final data = tester.getSemantics(find.text(_title)).getSemanticsData();
      expect(data.flagsCollection.isHeader, isTrue);
      expect(data.label, _title);
      handle.dispose();
    });

    testWidgets('action and Cancel meet tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    testWidgets('renders in dark mode without exceptions', (tester) async {
      await _open(tester, brightness: Brightness.dark);
      expectNoOverflow(tester);
      expect(find.byType(SheetWithActions), findsOneWidget);
    });

    testWidgets('renders under RTL without overflow', (tester) async {
      await _open(tester, textDirection: TextDirection.rtl);
      expectNoOverflow(tester);
      expect(find.byType(SheetWithActions), findsOneWidget);
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('text scale $scale on 320x640 has no overflow', (
        tester,
      ) async {
        await _open(
          tester,
          textScale: scale,
          size: _small,
          body: 'This removes it from your calendar for everyone in the group.',
        );
        expectNoOverflow(tester);
      });
    }

    testWidgets('at text scale 2.0 on 320x640 the content scrolls and Cancel '
        'stays reachable', (tester) async {
      final opened = await _open(
        tester,
        textScale: 2.0,
        size: _small,
        body:
            'This removes it from your calendar for everyone in the group '
            'and cannot be undone after the undo window closes.',
      );
      expectNoOverflow(tester);
      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SheetContainer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      await tester.drag(find.byType(SheetContainer), const Offset(0, -600));
      await tester.pump();
      await tester.tap(_button('Cancel'));
      await _settle(tester);
      expect(opened.result, isFalse);
    });
  });

  group('V-GLB-9 showAppSheet presentation', () {
    testWidgets('with animations on it presents a modal bottom sheet', (
      tester,
    ) async {
      await _open(tester);
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('with disableAnimations it fades: no BottomSheet and no '
        'SlideTransition', (tester) async {
      await _open(tester, disableAnimations: true);
      expect(find.byType(SheetWithActions), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.ancestor(
          of: find.byType(SheetContainer),
          matching: find.byType(FadeTransition),
        ),
        findsWidgets,
      );
      expect(
        find.ancestor(
          of: find.byType(SheetContainer),
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );
    });

    testWidgets('with disableAnimations the sheet sits at the bottom edge', (
      tester,
    ) async {
      await _open(tester, disableAnimations: true);
      expect(
        tester.getBottomLeft(find.byType(SheetContainer)).dy,
        moreOrLessEquals(852),
      );
    });

    testWidgets('with disableAnimations the action resolves true', (
      tester,
    ) async {
      final opened = await _open(tester, disableAnimations: true);
      await tester.tap(_button(_action));
      await _settle(tester);
      expect(opened.result, isTrue);
    });

    testWidgets('with disableAnimations a scrim tap resolves false', (
      tester,
    ) async {
      final opened = await _open(tester, disableAnimations: true);
      await tester.tapAt(const Offset(20, 20));
      await _settle(tester);
      expect(opened.result, isFalse);
    });

    testWidgets('isDismissible false ignores scrim taps', (tester) async {
      var closed = false;
      await pumpUi(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              await showAppSheet<void>(
                context,
                isDismissible: false,
                builder: (_) => const SheetContainer(
                  semanticTitle: 'Sheet',
                  child: Text('Locked'),
                ),
              );
              closed = true;
            },
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(AppMotion.slow + const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(20, 20));
      await _settle(tester);
      expect(closed, isFalse);
      expect(find.text('Locked'), findsOneWidget);
    });
  });

  group('SheetContainer (Figma 119:136)', () {
    testWidgets('grabber is 36x5 and excluded from semantics', (tester) async {
      await pumpUi(
        tester,
        const SheetContainer(semanticTitle: 'Sheet', child: Text('Content')),
      );
      final grabber = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.constraints ==
                BoxConstraints.tightFor(
                  width: AppSizes.grabberWidth,
                  height: AppSizes.grabberHeight,
                ),
        description: 'grabber Container',
      );
      expect(grabber, findsOneWidget);
      // The Container adds a top margin; the painted bar is its DecoratedBox.
      expect(
        tester.getSize(
          find.descendant(of: grabber, matching: find.byType(DecoratedBox)),
        ),
        const Size(AppSizes.grabberWidth, AppSizes.grabberHeight),
      );
      expect(
        find.ancestor(of: grabber, matching: find.byType(ExcludeSemantics)),
        findsOneWidget,
      );
    });

    testWidgets('showGrabber false omits the grabber', (tester) async {
      await pumpUi(
        tester,
        const SheetContainer(
          semanticTitle: 'Sheet',
          showGrabber: false,
          child: Text('Content'),
        ),
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.constraints ==
                  BoxConstraints.tightFor(
                    width: AppSizes.grabberWidth,
                    height: AppSizes.grabberHeight,
                  ),
        ),
        findsNothing,
      );
    });

    testWidgets('uses the surface color', (tester) async {
      await pumpUi(
        tester,
        const SheetContainer(semanticTitle: 'Sheet', child: Text('Content')),
      );
      final palette = tester.element(find.byType(SheetContainer)).palette;
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(SheetContainer),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((box.decoration as BoxDecoration).color, palette.surface);
    });

    testWidgets('height is at most 90 percent of the screen and it scrolls', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const SheetContainer(
          semanticTitle: 'Sheet',
          child: SizedBox(height: 3000, child: Text('Tall')),
        ),
      );
      expectNoOverflow(tester);
      expect(
        tester.getSize(find.byType(SheetContainer)).height,
        lessThanOrEqualTo(852 * 0.9 + 0.01),
      );
      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SheetContainer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
    });

    testWidgets('header stays pinned while a tall child scrolls', (
      tester,
    ) async {
      Widget sheet({Widget? header}) => SheetContainer(
        semanticTitle: 'Sheet',
        header: header,
        child: const SizedBox(height: 3000, child: Text('Tall')),
      );
      await pumpUi(tester, sheet(header: const Text('Pinned header')));
      final before = tester.getTopLeft(find.text('Pinned header'));
      final tallBefore = tester.getTopLeft(find.text('Tall')).dy;
      await tester.drag(
        find.descendant(
          of: find.byType(SheetContainer),
          matching: find.byType(SingleChildScrollView),
        ),
        const Offset(0, -300),
      );
      await tester.pump();
      expect(tester.getTopLeft(find.text('Pinned header')), before);
      expect(tester.getTopLeft(find.text('Tall')).dy, lessThan(tallBefore));
      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SheetContainer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scrollable.position.pixels, greaterThan(0));
    });

    testWidgets('without a header the whole content scrolls as before', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const SheetContainer(
          semanticTitle: 'Sheet',
          child: Column(children: [Text('First'), SizedBox(height: 3000)]),
        ),
      );
      final before = tester.getTopLeft(find.text('First'));
      await tester.drag(find.text('First'), const Offset(0, -300));
      await tester.pump();
      expect(tester.getTopLeft(find.text('First')).dy, lessThan(before.dy));
    });

    testWidgets('short content is not stretched to the max height', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const SheetContainer(semanticTitle: 'Sheet', child: Text('Short')),
      );
      expect(tester.getSize(find.byType(SheetContainer)).height, lessThan(200));
    });

    testWidgets('renders under RTL without overflow', (tester) async {
      await pumpUi(
        tester,
        const SheetContainer(semanticTitle: 'Sheet', child: Text('Content')),
        textDirection: TextDirection.rtl,
        size: _small,
        textScale: 2.0,
      );
      expectNoOverflow(tester);
    });
  });

  group('A11Y-GLB-5/10 sheet semantics and dismissal', () {
    List<SemanticsNode> routeNodes(WidgetTester tester, String title) =>
        semanticsNodesWhere(
          tester,
          (_, data) => data.flagsCollection.namesRoute && data.label == title,
        );

    void performDismiss(WidgetTester tester, String title) =>
        tester.semantics.performAction(
          find.semantics.byPredicate((node) {
            final data = node.getSemanticsData();
            return data.flagsCollection.namesRoute && data.label == title;
          }),
          SemanticsAction.dismiss,
        );

    testWidgets('A11Y-GLB-10: the sheet route node is named by semanticTitle '
        'and scopes the route', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const SheetContainer(
          semanticTitle: 'Edit place',
          child: Text('Content'),
        ),
      );
      final nodes = routeNodes(tester, 'Edit place');
      expect(nodes, hasLength(1));
      expect(
        nodes.single.getSemanticsData().flagsCollection.scopesRoute,
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('A11Y-GLB-10: SheetWithActions names its route by the title', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      expect(routeNodes(tester, _title), hasLength(1));
      handle.dispose();
    });

    testWidgets('A11Y-GLB-10: the onDismiss semantic action calls onDismiss', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var dismissed = 0;
      await pumpUi(
        tester,
        SheetContainer(
          semanticTitle: 'Edit place',
          onDismiss: () => dismissed++,
          child: const Text('Content'),
        ),
      );
      final node = routeNodes(tester, 'Edit place').single;
      expect(
        node.getSemanticsData().hasAction(SemanticsAction.dismiss),
        isTrue,
      );
      performDismiss(tester, 'Edit place');
      await tester.pump();
      expect(dismissed, 1);
      handle.dispose();
    });

    testWidgets('A11Y-GLB-10: without onDismiss the semantic dismiss action '
        'closes the sheet', (tester) async {
      final handle = tester.ensureSemantics();
      var closed = false;
      await pumpUi(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              await showAppSheet<void>(
                context,
                builder: (_) => const SheetContainer(
                  semanticTitle: 'Plain sheet',
                  child: Text('Body'),
                ),
              );
              closed = true;
            },
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(AppMotion.slow + const Duration(milliseconds: 50));
      performDismiss(tester, 'Plain sheet');
      await _settle(tester);
      expect(closed, isTrue);
      expect(find.text('Body'), findsNothing);
      handle.dispose();
    });

    testWidgets('A11Y-GLB-10: SheetWithActions semantic dismiss resolves '
        'false', (tester) async {
      final handle = tester.ensureSemantics();
      final opened = await _open(tester);
      performDismiss(tester, _title);
      await _settle(tester);
      expect(opened.result, isFalse);
      expect(find.byType(SheetWithActions), findsNothing);
      handle.dispose();
    });

    testWidgets('A11Y-GLB-10: Escape with focus inside calls onDismiss', (
      tester,
    ) async {
      var dismissed = 0;
      await pumpUi(
        tester,
        SheetContainer(
          semanticTitle: 'Edit place',
          onDismiss: () => dismissed++,
          child: TextButton(onPressed: () {}, child: const Text('Ok')),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(dismissed, 1);
    });

    testWidgets('A11Y-GLB-10: Escape without onDismiss closes the sheet', (
      tester,
    ) async {
      var closed = false;
      await pumpUi(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              await showAppSheet<void>(
                context,
                builder: (_) => SheetContainer(
                  semanticTitle: 'Plain sheet',
                  child: TextButton(onPressed: () {}, child: const Text('Ok')),
                ),
              );
              closed = true;
            },
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(AppMotion.slow + const Duration(milliseconds: 50));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(closed, isTrue);
      expect(find.text('Ok'), findsNothing);
    });

    testWidgets('A11Y-GLB-10: Escape in SheetWithActions resolves false', (
      tester,
    ) async {
      final opened = await _open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(opened.result, isFalse);
      expect(find.byType(SheetWithActions), findsNothing);
    });
  });

  group('A11Y-GLB-10 Escape before any Tab', () {
    for (final reduceMotion in [false, true]) {
      final suffix = reduceMotion ? ' (Reduce Motion)' : '';

      testWidgets('SheetWithActions resolves false on Escape with no Tab'
          '$suffix', (tester) async {
        final opened = await _open(tester, disableAnimations: reduceMotion);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _settle(tester);
        expect(opened.result, isFalse);
        expect(find.byType(SheetWithActions), findsNothing);
      });

      testWidgets('showAppSheet closes on Escape with no Tab$suffix', (
        tester,
      ) async {
        var closed = false;
        await pumpUi(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                await showAppSheet<void>(
                  context,
                  builder: (_) => SheetContainer(
                    semanticTitle: 'Plain sheet',
                    child: TextButton(
                      onPressed: () {},
                      child: const Text('Ok'),
                    ),
                  ),
                );
                closed = true;
              },
              child: const Text('Open'),
            ),
          ),
          disableAnimations: reduceMotion,
        );
        await tester.tap(find.text('Open'));
        await tester.pump();
        await tester.pump(AppMotion.slow + const Duration(milliseconds: 50));
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _settle(tester);
        expect(closed, isTrue);
        expect(find.text('Ok'), findsNothing);
      });

      testWidgets('Escape with no Tab calls the sheet onDismiss$suffix', (
        tester,
      ) async {
        var dismissed = 0;
        await pumpUi(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppSheet<void>(
                context,
                isDismissible: false,
                builder: (_) => SheetContainer(
                  semanticTitle: 'Edit place',
                  onDismiss: () => dismissed++,
                  child: TextButton(onPressed: () {}, child: const Text('Ok')),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
          disableAnimations: reduceMotion,
        );
        await tester.tap(find.text('Open'));
        await tester.pump();
        await tester.pump(AppMotion.slow + const Duration(milliseconds: 50));
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(dismissed, 1);
      });

      testWidgets('a field with autofocus inside the sheet still gets focus'
          '$suffix', (tester) async {
        await pumpUi(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppSheet<void>(
                context,
                builder: (_) => const SheetContainer(
                  semanticTitle: 'Edit place',
                  child: TextField(autofocus: true),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
          disableAnimations: reduceMotion,
        );
        await tester.tap(find.text('Open'));
        await tester.pump();
        await tester.pump(AppMotion.slow + const Duration(milliseconds: 50));
        final editable = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        expect(editable.widget.focusNode.hasPrimaryFocus, isTrue);
      });

      testWidgets('the autofocus holder shows no ring and focuses no button'
          '$suffix', (tester) async {
        await _open(tester, disableAnimations: reduceMotion);
        final primary = FocusManager.instance.primaryFocus;
        for (final label in [_action, 'Cancel']) {
          expect(
            _isInside(primary?.context, tester.element(_button(label))),
            isFalse,
          );
        }
        expect(primary?.skipTraversal, isTrue);
        expect(primary?.descendantsAreFocusable, isTrue);
        // The first Tab still lands on a control in the sheet.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final next = FocusManager.instance.primaryFocus?.context;
        expect(
          _isInside(next, tester.element(_button(_action))) ||
              _isInside(next, tester.element(_button('Cancel'))),
          isTrue,
        );
      });
    }
  });

  group('A11Y-GLB-5 returnFocusTo', () {
    // How the sheet is closed, per case.
    final closers = <String, Future<void> Function(WidgetTester tester)>{
      'Cancel': (tester) => tester.tap(_button('Cancel')),
      'the action': (tester) => tester.tap(_button(_action)),
      'a scrim tap': (tester) => tester.tapAt(const Offset(20, 20)),
    };

    for (final reduceMotion in [false, true]) {
      for (final entry in closers.entries) {
        testWidgets('focus returns to the node after ${entry.key}'
            '${reduceMotion ? ' (Reduce Motion)' : ''}', (tester) async {
          final target = FocusNode(debugLabel: 'return target');
          final opened = _Opened();
          await pumpUi(
            tester,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Builder(
                  builder: (context) => TextButton(
                    onPressed: () async {
                      opened.result = await SheetWithActions.show(
                        context,
                        kind: SheetActionKind.destructive,
                        title: _title,
                        body: _body,
                        actionLabel: _action,
                        returnFocusTo: target,
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
                Focus(
                  focusNode: target,
                  child: const SizedBox(
                    width: 80,
                    height: 48,
                    child: Text('Target'),
                  ),
                ),
              ],
            ),
            disableAnimations: reduceMotion,
          );
          expect(target.hasFocus, isFalse, reason: 'not focused to start');
          await tester.tap(find.text('Open'));
          await tester.pump();
          await tester.pump(AppMotion.slow + const Duration(milliseconds: 50));
          expect(target.hasFocus, isFalse, reason: 'the sheet owns focus');
          await entry.value(tester);
          await _settle(tester);
          expect(opened.done, isTrue);
          expect(target.hasFocus, isTrue);
          await tester.pumpWidget(const SizedBox());
          target.dispose();
        });
      }

      testWidgets('showAppSheet returns focus after an Escape dismissal'
          '${reduceMotion ? ' (Reduce Motion)' : ''}', (tester) async {
        final target = FocusNode(debugLabel: 'return target');
        await pumpUi(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Builder(
                builder: (context) => TextButton(
                  onPressed: () => showAppSheet<void>(
                    context,
                    returnFocusTo: target,
                    builder: (_) => SheetContainer(
                      semanticTitle: 'Plain sheet',
                      child: TextButton(
                        onPressed: () {},
                        child: const Text('Ok'),
                      ),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
              Focus(
                focusNode: target,
                child: const SizedBox(
                  width: 80,
                  height: 48,
                  child: Text('Target'),
                ),
              ),
            ],
          ),
          disableAnimations: reduceMotion,
        );
        await tester.tap(find.text('Open'));
        await tester.pump();
        await tester.pump(AppMotion.slow + const Duration(milliseconds: 50));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _settle(tester);
        expect(find.text('Ok'), findsNothing);
        expect(target.hasFocus, isTrue);
        await tester.pumpWidget(const SizedBox());
        target.dispose();
      });
    }
  });

  group('SheetContainer keyboard inset rule', () {
    const contentKey = ValueKey('content');

    /// Pumps a bottom-aligned SheetContainer (no Scaffold, so the view insets
    /// reach it) with the given insets and returns the gap between the
    /// content's bottom edge and the screen bottom.
    Future<double> gap(
      WidgetTester tester, {
      required double viewPadding,
      required double viewInsets,
    }) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      tester.view.viewPadding = FakeViewPadding(bottom: viewPadding);
      tester.view.viewInsets = FakeViewPadding(bottom: viewInsets);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewPadding();
        tester.view.resetViewInsets();
      });
      await tester.pumpWidget(
        uiApp(
          const Align(
            alignment: Alignment.bottomCenter,
            child: SheetContainer(
              semanticTitle: 'Sheet',
              showGrabber: false,
              child: SizedBox(key: contentKey, height: 40),
            ),
          ),
        ),
      );
      await tester.pump();
      return 852 - tester.getBottomLeft(find.byKey(contentKey)).dy;
    }

    testWidgets('no keyboard: the safe-area inset is added below the content', (
      tester,
    ) async {
      final g = await gap(tester, viewPadding: 34, viewInsets: 0);
      expect(g, moreOrLessEquals(AppSpacing.xl + 34));
    });

    testWidgets('keyboard taller than the safe area: no extra safe-area '
        'padding, the sheet sits on the keyboard', (tester) async {
      final g = await gap(tester, viewPadding: 34, viewInsets: 300);
      expect(g, moreOrLessEquals(300 + AppSpacing.xl));
    });

    testWidgets('keyboard shorter than the safe area: only the remaining '
        'safe-area part is added', (tester) async {
      final g = await gap(tester, viewPadding: 34, viewInsets: 20);
      expect(g, moreOrLessEquals(20 + AppSpacing.xl + 14));
    });

    testWidgets('no safe area and no keyboard: xl only', (tester) async {
      final g = await gap(tester, viewPadding: 0, viewInsets: 0);
      expect(g, moreOrLessEquals(AppSpacing.xl));
    });
  });
}
