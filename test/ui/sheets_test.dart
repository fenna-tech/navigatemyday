import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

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
  String body = _body,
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
                builder: (_) => const SheetContainer(child: Text('Locked')),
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
      await pumpUi(tester, const SheetContainer(child: Text('Content')));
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
        const SheetContainer(showGrabber: false, child: Text('Content')),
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
      await pumpUi(tester, const SheetContainer(child: Text('Content')));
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

    testWidgets('short content is not stretched to the max height', (
      tester,
    ) async {
      await pumpUi(tester, const SheetContainer(child: Text('Short')));
      expect(tester.getSize(find.byType(SheetContainer)).height, lessThan(200));
    });

    testWidgets('renders under RTL without overflow', (tester) async {
      await pumpUi(
        tester,
        const SheetContainer(child: Text('Content')),
        textDirection: TextDirection.rtl,
        size: _small,
        textScale: 2.0,
      );
      expectNoOverflow(tester);
    });
  });
}
