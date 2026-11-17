// AppScrollReveal (A11Y-GLB-12, V-NAV-14): focus and showOnScreen reveal a
// control above the nav pill clearance and a visible toast.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_scroll_reveal.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';

import 'support/ui_harness.dart';

const _clearance = 120.0;
const _viewport = Size(393, 640);
const _rows = 20;

Finder _row(int i) => find.byKey(ValueKey('row-$i'));

Widget _list({required bool wrapped}) => NavPillClearance(
  extent: _clearance,
  child: ListView(
    padding: const EdgeInsets.only(bottom: _clearance),
    children: [
      for (var i = 0; i < _rows; i++)
        () {
          final row = ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: TextButton(
              key: ValueKey('row-$i'),
              onPressed: () {},
              child: Text('Row $i'),
            ),
          );
          return wrapped ? AppScrollReveal(child: row) : row;
        }(),
    ],
  ),
);

Future<void> _tabTo(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  }
}

double _bottom(WidgetTester tester, int i) => tester.getBottomLeft(_row(i)).dy;

Widget _group(ScrollController controller, FocusNode above, FocusNode a) =>
    NavPillClearance(
      extent: _clearance,
      child: Column(
        children: [
          TextButton(
            key: const ValueKey('above'),
            focusNode: above,
            onPressed: () {},
            child: const Text('Above'),
          ),
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.only(bottom: 400),
              children: [
                const SizedBox(height: 300),
                AppScrollReveal(
                  child: Column(
                    children: [
                      TextButton(
                        key: const ValueKey('a'),
                        focusNode: a,
                        onPressed: () {},
                        child: const Text('A'),
                      ),
                      const SizedBox(height: 60),
                      TextButton(
                        key: const ValueKey('b'),
                        onPressed: () {},
                        child: const Text('B'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

void main() {
  setUpAll(loadUiFonts);

  for (final scale in [1.0, 2.0]) {
    group('AppScrollReveal at text scale $scale', () {
      testWidgets(
        'Tab to a row under the clearance ends it above the clearance',
        (tester) async {
          await pumpUi(
            tester,
            _list(wrapped: true),
            size: _viewport,
            textScale: scale,
            center: false,
          );
          for (var step = 1; step <= 12; step++) {
            await _tabTo(tester, 1);
            final focused = tester.binding.focusManager.primaryFocus;
            expect(focused, isNotNull);
            final index = step - 1;
            expect(
              _bottom(tester, index),
              lessThanOrEqualTo(_viewport.height - _clearance + 0.5),
              reason: 'row $index after $step Tab presses',
            );
          }
        },
      );

      testWidgets(
        'without the wrapper the same row can sit under the clearance',
        (tester) async {
          await pumpUi(
            tester,
            _list(wrapped: false),
            size: _viewport,
            textScale: scale,
            center: false,
          );
          var lowest = 0.0;
          for (var step = 1; step <= 12; step++) {
            await _tabTo(tester, 1);
            lowest = lowest < _bottom(tester, step - 1)
                ? _bottom(tester, step - 1)
                : lowest;
          }
          expect(
            lowest,
            greaterThan(_viewport.height - _clearance),
            reason: 'control: the unwrapped list does not keep the inset',
          );
        },
      );
    });
  }

  testWidgets('the Tab order equals the unwrapped list (no extra stop)', (
    tester,
  ) async {
    Future<List<String>> order(bool wrapped) async {
      await pumpUi(
        tester,
        _list(wrapped: wrapped),
        size: _viewport,
        center: false,
      );
      final seen = <String>[];
      for (var i = 0; i < 6; i++) {
        await _tabTo(tester, 1);
        final context = tester.binding.focusManager.primaryFocus!.context!;
        final key =
            context.widget.key ??
            (context.findAncestorWidgetOfExactType<TextButton>()?.key);
        seen.add(
          key is ValueKey<String>
              ? key.value
              : context.widget.runtimeType.toString(),
        );
      }
      return seen;
    }

    final unwrapped = await order(false);
    await tester.pumpWidget(const SizedBox.shrink());
    final wrapped = await order(true);
    expect(wrapped, unwrapped);
    expect(
      wrapped.toSet().length,
      wrapped.length,
      reason: 'six distinct stops',
    );
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'Tab between two controls in one wrapper reveals the second above the '
      'clearance at text scale $scale',
      (tester) async {
        final controller = ScrollController();
        final above = FocusNode();
        final a = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(above.dispose);
        addTearDown(a.dispose);
        await pumpUi(
          tester,
          _group(controller, above, a),
          size: _viewport,
          textScale: scale,
          center: false,
        );
        a.requestFocus();
        await tester.pumpAndSettle();
        final b = find.byKey(const ValueKey('b'));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(
          tester.binding.focusManager.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<TextButton>()
              ?.key,
          const ValueKey('b'),
        );
        expect(
          tester.getBottomLeft(b).dy,
          lessThanOrEqualTo(_viewport.height - _clearance + 0.5),
        );
      },
    );
  }

  testWidgets('focus moving to a control outside the reveal does not scroll', (
    tester,
  ) async {
    final controller = ScrollController();
    final above = FocusNode();
    final a = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(above.dispose);
    addTearDown(a.dispose);
    await pumpUi(
      tester,
      _group(controller, above, a),
      size: _viewport,
      center: false,
    );
    controller.jumpTo(10);
    await tester.pump();
    a.requestFocus();
    await tester.pumpAndSettle();
    final offset = controller.offset;
    above.requestFocus();
    await tester.pumpAndSettle();
    expect(above.hasPrimaryFocus, isTrue);
    expect(controller.offset, offset);
  });

  testWidgets('adds no semantics node of its own', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpUi(tester, _list(wrapped: true), size: _viewport, center: false);
    final wrappedCount = _semanticsCount(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpUi(tester, _list(wrapped: false), size: _viewport, center: false);
    expect(wrappedCount, _semanticsCount(tester));
    handle.dispose();
  });

  testWidgets('the showOnScreen semantic action reveals above the inset', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpUi(tester, _list(wrapped: true), size: _viewport, center: false);
    // A row near the bottom edge, inside the clearance band or below it.
    final target = _row(8);
    expect(target, findsOneWidget);
    final node = tester.getSemantics(
      find.descendant(of: target, matching: find.text('Row 8')),
    );
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.showOnScreen,
    );
    await tester.pumpAndSettle();
    expect(
      _bottom(tester, 8),
      lessThanOrEqualTo(_viewport.height - _clearance + 0.5),
    );
    handle.dispose();
  });

  testWidgets('with a toast visible a focused row ends above the toast top', (
    tester,
  ) async {
    A11yAnnouncer.reset();
    final controller = ToastController();
    try {
      await pumpUi(
        tester,
        ToastHost(
          controller: controller,
          bottomClearance: _clearance,
          child: _list(wrapped: true),
        ),
        size: _viewport,
        center: false,
      );
      controller.show(
        kind: AppStatusKind.info,
        text: 'A toast that is tall enough to matter ' * 3,
      );
      // Hold the toast open while the test walks the list.
      controller.pause();
      await tester.pump();
      final toastTop =
          _viewport.height -
          controller.visibleBottomOffset -
          controller.visibleHeight;
      expect(controller.visibleHeight, greaterThan(0));
      expect(
        toastTop,
        lessThan(_viewport.height - _clearance),
        reason: 'the toast is the binding inset',
      );

      for (var step = 1; step <= 10; step++) {
        await _tabTo(tester, 1);
        expect(
          _bottom(tester, step - 1),
          lessThanOrEqualTo(toastTop - AppSpacing.sm + 0.5),
          reason: 'row ${step - 1} above the toast',
        );
      }
    } finally {
      controller.dispose();
      A11yAnnouncer.reset();
    }
  });
}

int _semanticsCount(WidgetTester tester) {
  var count = 0;
  void visit(SemanticsNode node) {
    count++;
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return count;
}
