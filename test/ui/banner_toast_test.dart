import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_palette.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

const _small = Size(320, 640);

const _statusWord = {
  AppStatusKind.info: 'Info',
  AppStatusKind.success: 'Success',
  AppStatusKind.warning: 'Warning',
  AppStatusKind.error: 'Error',
};

/// Expected glyph per kind (V-SYS-3: info regular, the others fill).
IconData _glyph(AppStatusKind kind) => switch (kind) {
  AppStatusKind.info => AppIcons.info.regular,
  AppStatusKind.success => AppIcons.success.fill,
  AppStatusKind.warning => AppIcons.warning.fill,
  AppStatusKind.error => AppIcons.error.fill,
};

Color _background(AppPalette p, AppStatusKind kind) => switch (kind) {
  AppStatusKind.info => p.primarySoft,
  AppStatusKind.success => p.surface,
  AppStatusKind.warning => p.warningSoft,
  AppStatusKind.error => p.surface,
};

Color? _outline(AppPalette p, AppStatusKind kind) => switch (kind) {
  AppStatusKind.success => p.success,
  AppStatusKind.error => p.error,
  _ => null,
};

Color _iconColor(AppPalette p, AppStatusKind kind) => switch (kind) {
  AppStatusKind.info => p.primary,
  AppStatusKind.success => p.success,
  AppStatusKind.warning => p.warning,
  AppStatusKind.error => p.error,
};

Color _textColor(AppPalette p, AppStatusKind kind) =>
    kind == AppStatusKind.info ? p.primarySoftForeground : p.foreground;

/// The status card's own decoration (the first DecoratedBox under [of]).
BoxDecoration _decoration(WidgetTester t, Type of) =>
    t
            .widget<DecoratedBox>(
              find
                  .descendant(
                    of: find.byType(of),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

void _expectStatusVisuals(
  WidgetTester t,
  Type widgetType,
  AppPalette p,
  AppStatusKind kind,
) {
  final decoration = _decoration(t, widgetType);
  final reason = '$widgetType ${kind.name}';
  expect(decoration.color, _background(p, kind), reason: '$reason background');
  final outline = _outline(p, kind);
  if (outline == null) {
    expect(decoration.border, isNull, reason: '$reason has no outline');
  } else {
    final border = decoration.border! as Border;
    expect(border.top.color, outline, reason: '$reason outline color');
    expect(border.top.width, AppStroke.hairline, reason: '$reason width');
  }
  final icon = t.widget<Icon>(
    find.descendant(of: find.byType(widgetType), matching: find.byType(Icon)),
  );
  expect(icon.icon, _glyph(kind), reason: '$reason glyph');
  expect(icon.color, _iconColor(p, kind), reason: '$reason icon color');
  final text = t.widget<Text>(
    find.descendant(
      of: find.byType(widgetType),
      matching: find.text('Message'),
    ),
  );
  expect(text.style?.color, _textColor(p, kind), reason: '$reason text color');
}

Future<void> _rebuild(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(uiApp(Scaffold(body: Center(child: child))));
  await tester.pump();
}

Future<void> _elapse(WidgetTester tester, int ms) =>
    tester.pump(Duration(milliseconds: ms));

ToastController? _activeController;

/// Pumps a [ToastHost] over [child] and returns its controller. The
/// controller is disposed by [toastTest] before the test ends, so no timer is
/// pending when the framework checks invariants.
Future<ToastController> pumpHost(
  WidgetTester tester, {
  double bottomClearance = 0,
  Size size = const Size(393, 852),
  double textScale = 1.0,
  bool disableAnimations = false,
  TextDirection textDirection = TextDirection.ltr,
  Widget child = const SizedBox.expand(),
}) async {
  final controller = ToastController();
  _activeController = controller;
  await pumpUi(
    tester,
    ToastHost(
      controller: controller,
      bottomClearance: bottomClearance,
      child: child,
    ),
    center: false,
    size: size,
    textScale: textScale,
    disableAnimations: disableAnimations,
    textDirection: textDirection,
  );
  return controller;
}

/// testWidgets that disposes the toast controller (cancelling its timers)
/// before the framework verifies that no timers are pending.
void toastTest(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    try {
      await body(tester);
    } finally {
      _activeController?.dispose();
      _activeController = null;
    }
  });
}

void main() {
  setUpAll(loadUiFonts);

  group('V-SYS-3 AppBanner', () {
    forEachPalette((scheme, brightness) {
      testWidgets(
        'kinds use their palette roles in ${scheme.name} ${brightness.name}',
        (tester) async {
          final p = AppPalette.of(scheme, brightness);
          for (final kind in AppStatusKind.values) {
            await pumpUi(
              tester,
              AppBanner(kind: kind, text: 'Message'),
              scheme: scheme,
              brightness: brightness,
            );
            _expectStatusVisuals(tester, AppBanner, p, kind);
          }
        },
      );
    });

    for (final kind in AppStatusKind.values) {
      testWidgets('${kind.name}: has an icon and text, not color alone', (
        tester,
      ) async {
        await pumpUi(tester, AppBanner(kind: kind, text: 'Message'));
        expect(
          find.descendant(
            of: find.byType(AppBanner),
            matching: find.byType(Icon),
          ),
          findsOneWidget,
        );
        expect(find.text('Message'), findsOneWidget);
      });

      testWidgets('${kind.name}: one semantics node reads status word and '
          'text', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpUi(tester, AppBanner(kind: kind, text: 'Message'));
        final nodes = semanticsNodesLabelled(tester, 'Message');
        expect(nodes, hasLength(1));
        expect(
          nodes.single.getSemanticsData().label,
          '${_statusWord[kind]}: Message',
        );
        handle.dispose();
      });
    }

    testWidgets('is not a live region (announced by event, never twice)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Message'),
      );
      final node = semanticsNodesLabelled(tester, 'Message').single;
      expect(node.getSemanticsData().flagsCollection.isLiveRegion, isFalse);
      handle.dispose();
    });

    testWidgets('has no dismiss button without an action', (tester) async {
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.error, text: 'Message'),
      );
      expect(find.byType(AppButton), findsNothing);
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('action shows with label and callback and calls it', (
      tester,
    ) async {
      var calls = 0;
      await pumpUi(
        tester,
        AppBanner(
          kind: AppStatusKind.warning,
          text: 'Message',
          actionLabel: 'Retry',
          onAction: () => calls++,
        ),
      );
      expect(find.byType(AppButton), findsOneWidget);
      await tester.tap(find.byType(AppButton));
      await tester.pump();
      expect(calls, 1);
    });

    testWidgets('action label without a callback shows no action', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const AppBanner(
          kind: AppStatusKind.warning,
          text: 'Message',
          actionLabel: 'Retry',
        ),
      );
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('callback without an action label shows no action', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppBanner(
          kind: AppStatusKind.warning,
          text: 'Message',
          onAction: () {},
        ),
      );
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('action is its own semantics node, separate from the message', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppBanner(
          kind: AppStatusKind.info,
          text: 'Message',
          actionLabel: 'Retry',
          onAction: () {},
        ),
      );
      final message = semanticsNodesLabelled(tester, 'Message').single;
      final action = semanticsNodesLabelled(tester, 'Retry').single;
      expect(action.id, isNot(message.id));
      expect(action.getSemanticsData().flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets('at text scale 1.0 the action sits beside the text', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppBanner(
          kind: AppStatusKind.info,
          text: 'Message',
          actionLabel: 'Fix',
          onAction: () {},
        ),
      );
      expect(
        tester.getTopLeft(find.byType(AppButton)).dy,
        lessThan(tester.getBottomLeft(find.text('Message')).dy),
      );
    });

    testWidgets('at text scale 1.3 the action is below the text', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppBanner(
          kind: AppStatusKind.info,
          text: 'Message',
          actionLabel: 'Fix',
          onAction: () {},
        ),
        textScale: 1.3,
      );
      expect(
        tester.getTopLeft(find.byType(AppButton)).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text('Message')).dy),
      );
    });

    testWidgets('action meets tap target guidelines (>= 48 high)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppBanner(
          kind: AppStatusKind.error,
          text: 'Message',
          actionLabel: 'Retry',
          onAction: () {},
        ),
      );
      expect(
        tester.getSize(find.byType(AppButton)).height,
        greaterThanOrEqualTo(48),
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    testWidgets('is inline: it pushes content down instead of overlaying', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBanner(kind: AppStatusKind.info, text: 'Message'),
            Text('Below'),
          ],
        ),
      );
      expect(
        tester.getTopLeft(find.text('Below')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AppBanner)).dy),
      );
    });

    testWidgets('fills the available width', (tester) async {
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Message'),
      );
      expect(tester.getSize(find.byType(AppBanner)).width, 393);
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      for (final dir in TextDirection.values) {
        testWidgets(
          'long text and action: no overflow at scale $scale ${dir.name} on '
          '320x640',
          (tester) async {
            await pumpUi(
              tester,
              AppBanner(
                kind: AppStatusKind.error,
                text:
                    'Calendar sync failed because the account needs to be '
                    'signed in again.',
                actionLabel: 'Retry',
                onAction: () {},
              ),
              size: _small,
              textScale: scale,
              textDirection: dir,
            );
            expectNoOverflow(tester);
          },
        );
      }
    }

    testWidgets('disableAnimations: appears at full size at once', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Message'),
        disableAnimations: true,
      );
      final size = tester.getSize(find.byType(AppBanner));
      await tester.pump(AppMotion.medium);
      expect(tester.getSize(find.byType(AppBanner)), size);
    });
  });

  group('V-SYS-3/7 AppBanner announcements', () {
    for (final kind in AppStatusKind.values) {
      testWidgets('${kind.name}: announced once after the first frame, '
          '${kind == AppStatusKind.error ? 'assertive' : 'polite'}', (
        tester,
      ) async {
        final log = AnnouncementLog(tester);
        await pumpUi(tester, AppBanner(kind: kind, text: 'Message'));
        expect(log.entries, hasLength(1));
        expect(log.entries.single.message, '${_statusWord[kind]}: Message');
        expect(log.entries.single.assertive, kind == AppStatusKind.error);
      });
    }

    testWidgets('announces again when the text changes', (tester) async {
      final log = AnnouncementLog(tester);
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'One'),
      );
      await _rebuild(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Two'),
      );
      expect(log.entries.map((e) => e.message), ['Info: One', 'Info: Two']);
    });

    testWidgets('announces again when the kind changes', (tester) async {
      final log = AnnouncementLog(tester);
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.warning, text: 'One'),
      );
      await _rebuild(
        tester,
        const AppBanner(kind: AppStatusKind.error, text: 'One'),
      );
      expect(log.entries, hasLength(2));
      expect(log.entries.last.message, 'Error: One');
      expect(log.entries.last.assertive, isTrue);
    });

    testWidgets('does not announce again on an unrelated rebuild', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'One'),
      );
      await _rebuild(
        tester,
        AppBanner(
          kind: AppStatusKind.info,
          text: 'One',
          actionLabel: 'Fix',
          onAction: () {},
        ),
      );
      await _rebuild(
        tester,
        AppBanner(
          kind: AppStatusKind.info,
          text: 'One',
          actionLabel: 'Fix',
          onAction: () {},
        ),
      );
      expect(log.entries, hasLength(1));
    });

    testWidgets('does not announce when removed before the first frame ends', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      await pumpUi(tester, const SizedBox());
      expect(log.entries, isEmpty);
    });
  });

  group('V-SYS-6 ToastRequest.duration', () {
    test('plain info, success and warning toasts last AppMotion.toast', () {
      for (final kind in [
        AppStatusKind.info,
        AppStatusKind.success,
        AppStatusKind.warning,
      ]) {
        expect(
          ToastRequest(kind: kind, text: 'x').duration,
          AppMotion.toast,
          reason: kind.name,
        );
      }
    });

    test('a toast with an action lasts AppMotion.toastAction', () {
      expect(
        ToastRequest(
          kind: AppStatusKind.info,
          text: 'x',
          actionLabel: 'Undo',
          onAction: () {},
        ).duration,
        AppMotion.toastAction,
      );
    });

    test('an error toast lasts AppMotion.toastError', () {
      expect(
        const ToastRequest(kind: AppStatusKind.error, text: 'x').duration,
        AppMotion.toastError,
      );
    });

    test('the documented values are 3 s and 5 s', () {
      expect(AppMotion.toast, const Duration(seconds: 3));
      expect(AppMotion.toastAction, const Duration(seconds: 5));
      expect(AppMotion.toastError, const Duration(seconds: 5));
    });
  });

  group('V-SYS-6 AppToast', () {
    forEachPalette((scheme, brightness) {
      testWidgets(
        'kinds use their palette roles in ${scheme.name} ${brightness.name}',
        (tester) async {
          final p = AppPalette.of(scheme, brightness);
          for (final kind in AppStatusKind.values) {
            await pumpUi(
              tester,
              AppToast(kind: kind, text: 'Message'),
              scheme: scheme,
              brightness: brightness,
            );
            _expectStatusVisuals(tester, AppToast, p, kind);
          }
        },
      );
    });

    for (final kind in AppStatusKind.values) {
      testWidgets('${kind.name}: has an icon, text and a status-word label', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpUi(tester, AppToast(kind: kind, text: 'Message'));
        expect(
          find.descendant(
            of: find.byType(AppToast),
            matching: find.byType(Icon),
          ),
          findsOneWidget,
        );
        expect(find.text('Message'), findsOneWidget);
        expect(
          semanticsNodesLabelled(tester, '${_statusWord[kind]}: Message'),
          hasLength(1),
        );
        handle.dispose();
      });
    }

    testWidgets('action shows only with label and callback', (tester) async {
      await pumpUi(
        tester,
        const AppToast(
          kind: AppStatusKind.info,
          text: 'Message',
          actionLabel: 'Undo',
        ),
      );
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('action calls onAction', (tester) async {
      var calls = 0;
      await pumpUi(
        tester,
        AppToast(
          kind: AppStatusKind.info,
          text: 'Message',
          actionLabel: 'Undo',
          onAction: () => calls++,
        ),
      );
      await tester.tap(find.byType(AppButton));
      expect(calls, 1);
    });
  });

  group('V-SYS-6/7 ToastController + ToastHost', () {
    toastTest('nothing is shown before show()', (tester) async {
      final controller = await pumpHost(tester);
      expect(controller.current, isNull);
      expect(find.byType(AppToast), findsNothing);
    });

    toastTest('show makes the toast visible', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.success, text: 'Place saved');
      await tester.pump();
      expect(find.text('Place saved'), findsOneWidget);
      expect(controller.visible, isTrue);
    });

    toastTest('a plain toast hides after AppMotion.toast and not before', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.success, text: 'Saved');
      await tester.pump();
      await _elapse(tester, AppMotion.toast.inMilliseconds - 1);
      expect(controller.visible, isTrue);
      expect(find.text('Saved'), findsOneWidget);
      await _elapse(tester, 1);
      expect(controller.visible, isFalse, reason: 'exit starts at 3 s');
      await _elapse(tester, AppMotion.fast.inMilliseconds - 1);
      expect(find.text('Saved'), findsOneWidget, reason: 'still fading out');
      await _elapse(tester, 1);
      expect(find.text('Saved'), findsNothing);
      expect(controller.current, isNull);
    });

    toastTest('a toast with an action lasts AppMotion.toastAction', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      await _elapse(tester, AppMotion.toast.inMilliseconds + 500);
      expect(controller.visible, isTrue, reason: 'still up after 3.5 s');
      await _elapse(
        tester,
        AppMotion.toastAction.inMilliseconds -
            AppMotion.toast.inMilliseconds -
            500 -
            1,
      );
      expect(controller.visible, isTrue);
      await _elapse(tester, 1);
      expect(controller.visible, isFalse);
      await _elapse(tester, AppMotion.fast.inMilliseconds);
      expect(find.byType(AppToast), findsNothing);
    });

    toastTest('an error toast lasts AppMotion.toastError', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.error, text: "Couldn't open Maps");
      await tester.pump();
      await _elapse(tester, AppMotion.toast.inMilliseconds + 1000);
      expect(controller.visible, isTrue);
      await _elapse(
        tester,
        AppMotion.toastError.inMilliseconds -
            AppMotion.toast.inMilliseconds -
            1000,
      );
      expect(controller.visible, isFalse);
    });

    toastTest('queue: B appears only after the full time and exit of A', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.success, text: 'First');
      controller.show(kind: AppStatusKind.info, text: 'Second');
      await tester.pump();
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsNothing);

      await _elapse(tester, 2999);
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsNothing);

      await _elapse(tester, 1); // 3000: A starts its exit.
      expect(find.text('Second'), findsNothing);

      await _elapse(tester, 149); // 3149: A still fading.
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsNothing);

      await _elapse(tester, 1); // 3150: B shows.
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      expect(controller.visible, isTrue);

      // B gets its own full 3 s.
      await _elapse(tester, 2999);
      expect(controller.visible, isTrue);
      await _elapse(tester, 1);
      expect(controller.visible, isFalse);
      await _elapse(tester, AppMotion.fast.inMilliseconds);
      expect(find.byType(AppToast), findsNothing);
    });

    toastTest('queue keeps the order of three toasts', (tester) async {
      final controller = await pumpHost(tester);
      for (final text in ['A', 'B', 'C']) {
        controller.show(kind: AppStatusKind.info, text: text);
      }
      final seen = <String>[];
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        seen.add(controller.current!.text);
        await _elapse(tester, 3150);
      }
      expect(seen, ['A', 'B', 'C']);
      expect(controller.current, isNull);
    });

    toastTest('a toast shown after the queue drained appears at once', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'A');
      await tester.pump();
      await _elapse(tester, 3150);
      expect(controller.current, isNull);
      controller.show(kind: AppStatusKind.info, text: 'B');
      await tester.pump();
      expect(find.text('B'), findsOneWidget);
    });

    toastTest('action tap calls onAction and dismisses the toast', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      var undone = 0;
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () => undone++,
      );
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      await tester.tap(find.byType(AppButton));
      await tester.pump();
      expect(undone, 1);
      expect(controller.visible, isFalse);
      await _elapse(tester, AppMotion.fast.inMilliseconds);
      expect(find.byType(AppToast), findsNothing);
    });

    toastTest('dismissing the current toast lets the next one show', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'First');
      controller.show(kind: AppStatusKind.info, text: 'Second');
      await tester.pump();
      await _elapse(tester, 500);
      controller.dismissCurrent();
      await _elapse(tester, AppMotion.fast.inMilliseconds);
      expect(find.text('Second'), findsOneWidget);
    });

    toastTest('ToastController.of(context) works below the host', (
      tester,
    ) async {
      final controller = await pumpHost(
        tester,
        child: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => ToastController.of(context)
                  .show(kind: AppStatusKind.success, text: 'Pinned to Home'),
              child: const Text('Pin'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Pin'));
      await tester.pump();
      expect(controller.current?.text, 'Pinned to Home');
      expect(find.text('Pinned to Home'), findsOneWidget);
    });

    toastTest('ToastController.maybeOf is null without a host', (tester) async {
      var checked = false;
      ToastController? found;
      await pumpUi(
        tester,
        Builder(
          builder: (context) {
            found = ToastController.maybeOf(context);
            checked = true;
            return const SizedBox();
          },
        ),
      );
      expect(checked, isTrue);
      expect(found, isNull);
    });

    toastTest('position: bottom edge is clearance + safe inset + lg above '
        'the screen bottom', (tester) async {
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      final controller = await pumpHost(tester, bottomClearance: 100);
      final inset = MediaQuery.viewPaddingOf(
        tester.element(find.byType(ToastHost)),
      ).bottom;
      expect(inset, 34, reason: 'safe inset must reach the host');
      controller.show(kind: AppStatusKind.success, text: 'Saved');
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      expect(
        tester.getBottomLeft(find.byType(AppToast)).dy,
        moreOrLessEquals(852 - (100 + 34 + AppSpacing.lg)),
      );
    });

    toastTest('position: without clearance or inset it is lg above the '
        'bottom', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.success, text: 'Saved');
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      expect(
        tester.getBottomLeft(find.byType(AppToast)).dy,
        moreOrLessEquals(852 - AppSpacing.lg),
      );
    });

    toastTest('position: stays at the same height while the next toast '
        'shows', (tester) async {
      final controller = await pumpHost(tester, bottomClearance: 100);
      controller.show(kind: AppStatusKind.info, text: 'A');
      controller.show(kind: AppStatusKind.info, text: 'B');
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      final first = tester.getBottomLeft(find.byType(AppToast)).dy;
      await _elapse(tester, 3150);
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      expect(tester.getBottomLeft(find.byType(AppToast)).dy, first);
    });

    toastTest('width: at most the screen minus 2 x lg and centered', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      controller.show(
        kind: AppStatusKind.info,
        text:
            'A very long message that has to wrap onto several lines '
            'because it cannot be wider than the screen allows.',
      );
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      final size = tester.getSize(find.byType(AppToast));
      expect(size.width, lessThanOrEqualTo(393 - 2 * AppSpacing.lg));
      final center = tester.getCenter(find.byType(AppToast)).dx;
      expect(center, moreOrLessEquals(393 / 2));
    });

    toastTest('width: a short message is also within the margins', (
      tester,
    ) async {
      final controller = await pumpHost(tester, size: _small);
      controller.show(kind: AppStatusKind.info, text: 'Hi');
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      final rect = tester.getRect(find.byType(AppToast));
      expect(rect.left, greaterThanOrEqualTo(AppSpacing.lg));
      expect(rect.right, lessThanOrEqualTo(320 - AppSpacing.lg));
    });

    for (final kind in AppStatusKind.values) {
      toastTest('${kind.name}: announced when shown, '
          '${kind == AppStatusKind.error ? 'assertive' : 'polite'}', (
        tester,
      ) async {
        final log = AnnouncementLog(tester);
        final controller = await pumpHost(tester);
        controller.show(kind: kind, text: 'Message');
        await tester.pump();
        expect(log.entries, hasLength(1));
        expect(log.entries.single.message, '${_statusWord[kind]}: Message');
        expect(log.entries.single.assertive, kind == AppStatusKind.error);
      });
    }

    toastTest('a queued toast is announced when it is shown, not queued', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'First');
      controller.show(kind: AppStatusKind.error, text: 'Second');
      await tester.pump();
      expect(log.entries.map((e) => e.message), ['Info: First']);
      await _elapse(tester, 3150);
      expect(log.entries.map((e) => e.message), [
        'Info: First',
        'Error: Second',
      ]);
      expect(log.entries.last.assertive, isTrue);
      await _elapse(tester, 1000);
      expect(log.entries, hasLength(2), reason: 'no re-announce on rebuilds');
    });

    toastTest('enter: fades in and rises by AppSpacing.md over medium', (
      tester,
    ) async {
      final controller = await pumpHost(tester, bottomClearance: 100);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      final start = tester.getBottomLeft(find.byType(AppToast)).dy;
      Opacity opacity() => tester.widget<Opacity>(
        find
            .ancestor(of: find.byType(AppToast), matching: find.byType(Opacity))
            .first,
      );
      expect(opacity().opacity, 0);
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      final end = tester.getBottomLeft(find.byType(AppToast)).dy;
      expect(opacity().opacity, 1);
      expect(start - end, moreOrLessEquals(AppSpacing.md));
    });

    toastTest('exit: fades out without moving', (tester) async {
      final controller = await pumpHost(tester, bottomClearance: 100);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      await _elapse(tester, AppMotion.toast.inMilliseconds);
      final before = tester.getBottomLeft(find.byType(AppToast)).dy;
      await _elapse(tester, 75);
      final opacity = tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.byType(AppToast),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(opacity, inExclusiveRange(0, 1));
      expect(
        tester.getBottomLeft(find.byType(AppToast)).dy,
        greaterThanOrEqualTo(before),
      );
    });

    toastTest('Reduce Motion: opacity only, no translation', (tester) async {
      final controller = await pumpHost(
        tester,
        bottomClearance: 100,
        disableAnimations: true,
      );
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      final start = tester.getBottomLeft(find.byType(AppToast)).dy;
      final opacityAtStart = tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.byType(AppToast),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(opacityAtStart, lessThan(1), reason: 'still fades in');
      await _elapse(tester, 100);
      expect(tester.getBottomLeft(find.byType(AppToast)).dy, start);
      await _elapse(tester, 100);
      expect(tester.getBottomLeft(find.byType(AppToast)).dy, start);
      // Exit: still no movement.
      await _elapse(tester, AppMotion.toast.inMilliseconds - 200);
      await _elapse(tester, 75);
      expect(tester.getBottomLeft(find.byType(AppToast)).dy, start);
    });

    toastTest('Reduce Motion: no translation transform above the toast', (
      tester,
    ) async {
      final controller = await pumpHost(tester, disableAnimations: true);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      final transforms = tester.widgetList<Transform>(
        find.ancestor(
          of: find.byType(AppToast),
          matching: find.byType(Transform),
        ),
      );
      for (final t in transforms) {
        expect(t.transform.getTranslation().y, 0);
        expect(t.transform.getTranslation().x, 0);
      }
    });

    toastTest('action meets tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      final controller = await pumpHost(tester, bottomClearance: 100);
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      for (final dir in TextDirection.values) {
        toastTest('long error toast with action: no overflow at scale $scale '
            '${dir.name} on 320x640', (tester) async {
          final controller = await pumpHost(
            tester,
            size: _small,
            textScale: scale,
            textDirection: dir,
            bottomClearance: 100,
          );
          controller.show(
            kind: AppStatusKind.error,
            text: "Couldn't open Maps. Check that a maps app is installed.",
            actionLabel: 'Retry',
            onAction: () {},
          );
          await tester.pump();
          await _elapse(tester, AppMotion.medium.inMilliseconds);
          expectNoOverflow(tester);
        });
      }
    }

    toastTest('dispose ignores later show calls', (tester) async {
      final controller = ToastController();
      controller.dispose();
      expect(
        () => controller.show(kind: AppStatusKind.info, text: 'x'),
        returnsNormally,
      );
      expect(controller.current, isNull);
    });
  });
}
