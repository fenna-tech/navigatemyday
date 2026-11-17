import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

const _small = Size(320, 640);

/// Status word spoken before the text. Only warning and error have one
/// (a11y D-2 / A11Y-SYS-2: info and success speak the text alone).
const _statusWord = {
  AppStatusKind.warning: 'Warning',
  AppStatusKind.error: 'Error',
};

/// The text as spoken for [kind] (announcement and merged semantics label).
String _spoken(AppStatusKind kind, String text) =>
    _statusWord.containsKey(kind) ? '${_statusWord[kind]}: $text' : text;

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

Finder _toastButton(String label) => find.byWidgetPredicate(
  (w) => w is AppButton && w.label == label,
  description: 'AppButton "$label"',
);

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
  bool persistentTasks = false,
}) async {
  final controller = ToastController();
  _activeController = controller;
  await pumpUi(
    tester,
    ToastHost(
      controller: controller,
      bottomClearance: bottomClearance,
      persistentTasks: persistentTasks,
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

/// testWidgets that clears the announcer's dedupe timers before the framework
/// checks for pending timers (A11yAnnouncer keeps static timers).
void uiTest(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    A11yAnnouncer.reset();
    try {
      await body(tester);
    } finally {
      A11yAnnouncer.reset();
    }
  });
}

/// testWidgets that disposes the toast controller (cancelling its timers)
/// before the framework verifies that no timers are pending.
void toastTest(String name, Future<void> Function(WidgetTester tester) body) {
  uiTest(name, (tester) async {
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
      uiTest(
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
      uiTest('${kind.name}: has an icon and text, not color alone', (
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

      uiTest('${kind.name}: one semantics node reads the spoken text '
          '(prefix only for warning and error)', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpUi(tester, AppBanner(kind: kind, text: 'Message'));
        final nodes = semanticsNodesLabelled(tester, 'Message');
        expect(nodes, hasLength(1));
        expect(nodes.single.getSemanticsData().label, _spoken(kind, 'Message'));
        handle.dispose();
      });
    }

    uiTest('is not a live region (announced by event, never twice)', (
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

    uiTest('has no dismiss button without an action', (tester) async {
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.error, text: 'Message'),
      );
      expect(find.byType(AppButton), findsNothing);
      expect(find.byType(InkWell), findsNothing);
    });

    uiTest('action shows with label and callback and calls it', (tester) async {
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

    uiTest('action label without a callback shows no action', (tester) async {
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

    uiTest('callback without an action label shows no action', (tester) async {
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

    uiTest('action is its own semantics node, separate from the message', (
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

    uiTest('at text scale 1.0 the action sits beside the text', (tester) async {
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

    uiTest('at text scale 1.3 the action is below the text', (tester) async {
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

    uiTest('action meets tap target guidelines (>= 48 high)', (tester) async {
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

    uiTest('is inline: it pushes content down instead of overlaying', (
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

    uiTest('fills the available width', (tester) async {
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Message'),
      );
      expect(tester.getSize(find.byType(AppBanner)).width, 393);
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      for (final dir in TextDirection.values) {
        uiTest(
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

    uiTest('disableAnimations: appears at full size at once', (tester) async {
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
      uiTest('${kind.name}: announced once after the first frame, '
          '${kind == AppStatusKind.error ? 'assertive' : 'polite'}', (
        tester,
      ) async {
        final log = AnnouncementLog(tester);
        await pumpUi(tester, AppBanner(kind: kind, text: 'Message'));
        expect(log.entries, hasLength(1));
        expect(log.entries.single.message, _spoken(kind, 'Message'));
        expect(log.entries.single.assertive, kind == AppStatusKind.error);
      });
    }

    uiTest('announces again when the text changes', (tester) async {
      final log = AnnouncementLog(tester);
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'One'),
      );
      await _rebuild(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Two'),
      );
      expect(log.entries.map((e) => e.message), ['One', 'Two']);
    });

    uiTest('announces again when the kind changes', (tester) async {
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

    uiTest('does not announce again on an unrelated rebuild', (tester) async {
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

    uiTest('does not announce when removed before the first frame ends', (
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
      uiTest(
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
      uiTest('${kind.name}: has an icon, text and the spoken label', (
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
          semanticsNodesLabelled(tester, _spoken(kind, 'Message')),
          hasLength(1),
        );
        handle.dispose();
      });
    }

    uiTest('action shows only with label and callback', (tester) async {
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

    uiTest('action calls onAction', (tester) async {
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
        expect(log.entries.single.message, _spoken(kind, 'Message'));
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
      expect(log.entries.map((e) => e.message), ['First']);
      await _elapse(tester, 3150);
      expect(log.entries.map((e) => e.message), ['First', 'Error: Second']);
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

  group('D-2 status announcements go through A11yAnnouncer', () {
    uiTest('D-2: the same banner text mounted twice within 1 s is announced '
        'once', (tester) async {
      final log = AnnouncementLog(tester);
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Saved'),
      );
      await _rebuild(tester, const SizedBox());
      await _rebuild(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Saved'),
      );
      expect(log.entries.map((e) => e.message), ['Saved']);
    });

    uiTest('D-2: the same banner text again after 1 s is announced again', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Saved'),
      );
      await _elapse(tester, 1001);
      await _rebuild(tester, const SizedBox());
      await _rebuild(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Saved'),
      );
      expect(log.entries.map((e) => e.message), ['Saved', 'Saved']);
    });

    uiTest('D-2: info then success with the same text is one message (no '
        'kind prefix to tell them apart)', (tester) async {
      final log = AnnouncementLog(tester);
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Saved'),
      );
      await _rebuild(
        tester,
        const AppBanner(kind: AppStatusKind.success, text: 'Saved'),
      );
      expect(log.entries.map((e) => e.message), ['Saved']);
    });

    uiTest('D-2: warning then error with the same text are two messages', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.warning, text: 'Low'),
      );
      await _rebuild(
        tester,
        const AppBanner(kind: AppStatusKind.error, text: 'Low'),
      );
      expect(log.entries.map((e) => e.message), ['Warning: Low', 'Error: Low']);
    });

    uiTest('D-2: info and success have no kind prefix; warning and error do '
        '(announcement and merged label)', (tester) async {
      final handle = tester.ensureSemantics();
      final log = AnnouncementLog(tester);
      const expected = {
        AppStatusKind.info: 'Sync done',
        AppStatusKind.success: 'Sync done',
        AppStatusKind.warning: 'Warning: Sync done',
        AppStatusKind.error: 'Error: Sync done',
      };
      for (final kind in AppStatusKind.values) {
        A11yAnnouncer.reset();
        log.clear();
        await _rebuild(tester, const SizedBox());
        await _rebuild(tester, AppBanner(kind: kind, text: 'Sync done'));
        expect(log.entries.single.message, expected[kind], reason: kind.name);
        expect(
          semanticsNodesLabelled(
            tester,
            'Sync done',
          ).single.getSemanticsData().label,
          expected[kind],
          reason: '${kind.name} label',
        );
      }
      handle.dispose();
    });

    toastTest('D-2: a toast announcement is deduped against the same text '
        'within 1 s', (tester) async {
      final log = AnnouncementLog(tester);
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      await _elapse(tester, 500);
      controller.dismissCurrent();
      // The second toast shows 150 ms later, 650 ms after the first.
      await _elapse(tester, AppMotion.fast.inMilliseconds);
      expect(find.text('Saved'), findsOneWidget);
      expect(log.entries.map((e) => e.message), ['Saved']);
    });
  });

  group('D-3.1 / A11Y-SYS-4 toast time scales with text size', () {
    for (final c in [(2.0, 6000), (1.3, 3900)]) {
      toastTest('a 3 s toast at text scale ${c.$1} is visible until '
          '${c.$2 - 100} ms and gone after ${c.$2} ms + exit', (tester) async {
        final controller = await pumpHost(tester, textScale: c.$1);
        controller.show(kind: AppStatusKind.info, text: 'Saved');
        await tester.pump();
        await _elapse(tester, c.$2 - 100);
        expect(controller.visible, isTrue);
        expect(find.text('Saved'), findsOneWidget);
        await _elapse(tester, 100);
        expect(
          controller.visible,
          isFalse,
          reason: 'exit starts at scaled 3 s',
        );
        await _elapse(tester, AppMotion.fast.inMilliseconds);
        expect(find.byType(AppToast), findsNothing);
      });
    }

    toastTest('a 5 s action toast at text scale 2.0 lasts 10 s', (
      tester,
    ) async {
      final controller = await pumpHost(tester, textScale: 2.0);
      controller.show(
        kind: AppStatusKind.info,
        text: 'Deleted',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      await _elapse(tester, 9900);
      expect(controller.visible, isTrue);
      await _elapse(tester, 100);
      expect(controller.visible, isFalse);
    });

    toastTest('the factor is clamped to 2.0 (text scale 3.0 lasts 6 s)', (
      tester,
    ) async {
      final controller = await pumpHost(tester, textScale: 3.0);
      controller.show(kind: AppStatusKind.info, text: 'Hi');
      await tester.pump();
      await _elapse(tester, 5900);
      expect(controller.visible, isTrue);
      await _elapse(tester, 100);
      expect(controller.visible, isFalse);
    });

    toastTest('the factor is never below 1.0 (a 3 s toast stays 3 s at text '
        'scale 0.8)', (tester) async {
      final controller = await pumpHost(tester, textScale: 0.8);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      await _elapse(tester, 2900);
      expect(controller.visible, isTrue);
      await _elapse(tester, 100);
      expect(controller.visible, isFalse);
    });
  });

  group('D-3.2 the countdown pauses while the user is engaging', () {
    toastTest('D-3.2: a pointer down on the toast pauses it; the remaining '
        'time runs after release', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds + 1000 - 200);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppToast)),
      );
      await _elapse(tester, 20000);
      expect(controller.visible, isTrue, reason: 'held for 20 s');
      expect(find.text('Saved'), findsOneWidget);
      await gesture.up();
      await tester.pump();
      // About 2 s were left (up to 100 ms more because of the tick step).
      await _elapse(tester, 1800);
      expect(controller.visible, isTrue);
      await _elapse(tester, 400);
      expect(controller.visible, isFalse);
      await _elapse(tester, AppMotion.fast.inMilliseconds);
      expect(find.byType(AppToast), findsNothing);
    });

    toastTest('D-3.2: a cancelled pointer also releases the pause', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppToast)),
      );
      await _elapse(tester, 10000);
      expect(controller.visible, isTrue);
      await gesture.cancel();
      await _elapse(tester, 3200);
      expect(controller.visible, isFalse);
    });

    toastTest('D-3.2: keyboard focus on the action pauses the countdown', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      controller.show(
        kind: AppStatusKind.info,
        text: 'Deleted',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      await _elapse(tester, 1000);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, isNotNull);
      await _elapse(tester, 20000);
      expect(controller.visible, isTrue, reason: 'focus holds the toast');
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      // About 4 s were left.
      await _elapse(tester, 3800);
      expect(controller.visible, isTrue);
      await _elapse(tester, 400);
      expect(controller.visible, isFalse);
    });

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.paused,
    ]) {
      toastTest('D-3.2: app lifecycle ${state.name} pauses the countdown; '
          'resumed continues it', (tester) async {
        final controller = await pumpHost(tester);
        controller.show(kind: AppStatusKind.info, text: 'Saved');
        await tester.pump();
        await _elapse(tester, 1000);
        try {
          tester.binding.handleAppLifecycleStateChanged(state);
          await tester.pump();
          await _elapse(tester, 20000);
          expect(controller.visible, isTrue, reason: 'app not resumed');
        } finally {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        }
        await tester.pump();
        await _elapse(tester, 1800);
        expect(controller.visible, isTrue);
        await _elapse(tester, 400);
        expect(controller.visible, isFalse);
      });
    }

    toastTest('D-3.2: manual pause() and resume() hold and restart the '
        'countdown', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      await _elapse(tester, 1000);
      controller.pause();
      await _elapse(tester, 20000);
      expect(controller.visible, isTrue);
      controller.resume();
      await _elapse(tester, 1900);
      expect(controller.visible, isTrue);
      await _elapse(tester, 300);
      expect(controller.visible, isFalse);
    });

    toastTest('D-3.2: the toast stays paused until every reason is released '
        '(manual + app inactive)', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      controller.pause();
      try {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await _elapse(tester, 10000);
        controller.resume();
        await _elapse(tester, 10000);
        expect(controller.visible, isTrue, reason: 'app is still inactive');
      } finally {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      }
      await _elapse(tester, 3100);
      expect(controller.visible, isFalse);
    });

    toastTest('D-3.2: disposing the host releases its lifecycle pause', (
      tester,
    ) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      try {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        // The host goes away while the app is inactive; the controller lives
        // on (it is owned by the caller).
        await _rebuild(tester, const SizedBox.shrink());
        expect(find.byType(ToastHost), findsNothing);
      } finally {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      }
      await _elapse(tester, 3200);
      expect(
        controller.visible,
        isFalse,
        reason: 'no stale lifecycle pause holds the countdown',
      );
    });

    toastTest('D-3.2: pausing releases when the toast goes away (a following '
        'toast is not left paused)', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'First');
      controller.show(kind: AppStatusKind.info, text: 'Second');
      await tester.pump();
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppToast)),
      );
      await _elapse(tester, 500);
      controller.dismissCurrent();
      await _elapse(tester, AppMotion.fast.inMilliseconds);
      expect(find.text('Second'), findsOneWidget);
      await gesture.up();
      await _elapse(tester, 3200);
      expect(find.byType(AppToast), findsNothing);
    });
  });

  group('D-3.3 / PD-A1 persistent task toasts', () {
    toastTest('D-3.3: persistentTasks keeps an Undo toast open; a 48 dp '
        'Dismiss hides it and the queued toast follows', (tester) async {
      final handle = tester.ensureSemantics();
      final controller = await pumpHost(tester, persistentTasks: true);
      var undone = 0;
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () => undone++,
      );
      controller.show(kind: AppStatusKind.info, text: 'Second');
      await tester.pump();
      await _elapse(tester, 60000);
      expect(find.text('Event deleted'), findsOneWidget);
      expect(controller.visible, isTrue);
      expect(find.text('Second'), findsNothing);
      final dismiss = _toastButton('Dismiss');
      expect(dismiss, findsOneWidget);
      expect(tester.getSize(dismiss).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(dismiss).width, greaterThanOrEqualTo(48));
      await expectTapTargetGuidelines(tester);

      await tester.tap(dismiss);
      await tester.pump();
      expect(controller.visible, isFalse);
      expect(undone, 0, reason: 'Dismiss is not the action');
      expect(find.text('Second'), findsNothing, reason: 'A still fading out');
      await _elapse(tester, AppMotion.fast.inMilliseconds);
      expect(find.text('Event deleted'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      handle.dispose();
    });

    toastTest('D-3.3: the Undo action still runs and hides a persistent '
        'toast', (tester) async {
      final controller = await pumpHost(tester, persistentTasks: true);
      var undone = 0;
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () => undone++,
      );
      await tester.pump();
      await _elapse(tester, 30000);
      await tester.tap(_toastButton('Undo'));
      await tester.pump();
      expect(undone, 1);
      expect(controller.visible, isFalse);
    });

    toastTest('D-3.3: a persistent error toast without an action also stays '
        'and has a Dismiss button', (tester) async {
      final controller = await pumpHost(tester, persistentTasks: true);
      controller.show(kind: AppStatusKind.error, text: "Couldn't save");
      await tester.pump();
      await _elapse(tester, 60000);
      expect(controller.visible, isTrue);
      expect(_toastButton('Dismiss'), findsOneWidget);
      await tester.tap(_toastButton('Dismiss'));
      await tester.pump();
      expect(controller.visible, isFalse);
    });

    toastTest('D-3.3: a plain info toast still times out in persistent mode '
        'and has no Dismiss button', (tester) async {
      final controller = await pumpHost(tester, persistentTasks: true);
      controller.show(kind: AppStatusKind.info, text: 'Pinned');
      await tester.pump();
      expect(_toastButton('Dismiss'), findsNothing);
      await _elapse(tester, 2900);
      expect(controller.visible, isTrue);
      await _elapse(tester, 100);
      expect(controller.visible, isFalse);
    });

    toastTest('D-3.3: without the flag there is no Dismiss button and the '
        'Undo toast times out after 5 s', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      expect(_toastButton('Dismiss'), findsNothing);
      await _elapse(tester, 4900);
      expect(controller.visible, isTrue);
      await _elapse(tester, 100);
      expect(controller.visible, isFalse);
    });

    toastTest('D-3.3: accessibleNavigation behaves like persistentTasks', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final controller = await pumpHost(tester);
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () {},
      );
      controller.show(kind: AppStatusKind.info, text: 'Second');
      await tester.pump();
      await _elapse(tester, 60000);
      expect(find.text('Event deleted'), findsOneWidget);
      expect(controller.visible, isTrue);
      expect(
        tester.getSize(_toastButton('Dismiss')).height,
        greaterThanOrEqualTo(48),
      );
      expect(find.text('Second'), findsNothing);
      await tester.tap(_toastButton('Dismiss'));
      await tester.pump();
      await _elapse(tester, AppMotion.fast.inMilliseconds);
      expect(find.text('Second'), findsOneWidget);
      // The plain info toast still times out.
      await _elapse(tester, 3100);
      expect(controller.visible, isFalse);
    });

    toastTest('D-3.3: flipping persistentTasks off while an Undo toast shows '
        'starts its timer and removes Dismiss', (tester) async {
      final flag = ValueNotifier<bool>(true);
      final controller = ToastController();
      _activeController = controller;
      await pumpUi(
        tester,
        ValueListenableBuilder<bool>(
          valueListenable: flag,
          builder: (context, persistent, _) => ToastHost(
            controller: controller,
            persistentTasks: persistent,
            child: const SizedBox.expand(),
          ),
        ),
        center: false,
      );
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      await _elapse(tester, 10000);
      expect(controller.visible, isTrue);
      expect(_toastButton('Dismiss'), findsOneWidget);

      flag.value = false;
      await tester.pump();
      await tester.pump();
      expect(_toastButton('Dismiss'), findsNothing);
      await _elapse(tester, 4800);
      expect(controller.visible, isTrue);
      await _elapse(tester, 400);
      expect(controller.visible, isFalse);
    });

    toastTest('D-3.3: flipping persistentTasks on while an Undo toast shows '
        'stops its timer and adds Dismiss', (tester) async {
      final flag = ValueNotifier<bool>(false);
      final controller = ToastController();
      _activeController = controller;
      await pumpUi(
        tester,
        ValueListenableBuilder<bool>(
          valueListenable: flag,
          builder: (context, persistent, _) => ToastHost(
            controller: controller,
            persistentTasks: persistent,
            child: const SizedBox.expand(),
          ),
        ),
        center: false,
      );
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      await _elapse(tester, 1000);
      flag.value = true;
      await tester.pump();
      await tester.pump();
      await _elapse(tester, 60000);
      expect(controller.visible, isTrue);
      expect(_toastButton('Dismiss'), findsOneWidget);
    });

    toastTest('D-3.3: clear() removes the current toast and the queue at '
        'once', (tester) async {
      final controller = await pumpHost(tester, persistentTasks: true);
      controller.show(
        kind: AppStatusKind.info,
        text: 'First',
        actionLabel: 'Undo',
        onAction: () {},
      );
      controller.show(kind: AppStatusKind.info, text: 'Second');
      await tester.pump();
      await _elapse(tester, 5000);
      expect(find.text('First'), findsOneWidget);
      controller.clear();
      await tester.pump();
      expect(controller.current, isNull);
      expect(find.byType(AppToast), findsNothing);
      await _elapse(tester, 60000);
      expect(find.byType(AppToast), findsNothing, reason: 'queue was dropped');
    });

    toastTest('D-3.3: clear() also drops a timed toast without an exit '
        'animation', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'First');
      controller.show(kind: AppStatusKind.info, text: 'Second');
      await tester.pump();
      await _elapse(tester, 500);
      controller.clear();
      await tester.pump();
      expect(find.byType(AppToast), findsNothing);
      await _elapse(tester, 10000);
      expect(find.byType(AppToast), findsNothing);
      controller.show(kind: AppStatusKind.info, text: 'Third');
      await tester.pump();
      expect(find.text('Third'), findsOneWidget, reason: 'usable after clear');
    });
  });

  group('Review B: ToastHost under MaterialApp.builder', () {
    Future<ToastController> pumpInBuilder(
      WidgetTester tester, {
      double textScale = 1.0,
    }) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final controller = ToastController();
      _activeController = controller;
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(AppColorScheme.earth, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, app) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: ToastHost(controller: controller, child: app!),
          ),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      await tester.pump();
      return controller;
    }

    toastTest('the action label has no text decoration (no underline from a '
        'missing Material)', (tester) async {
      final controller = await pumpInBuilder(tester);
      controller.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      expect(tester.takeException(), isNull);
      final rich = tester.widget<RichText>(
        find.descendant(of: find.text('Undo'), matching: find.byType(RichText)),
      );
      expect(rich.text.style?.decoration, TextDecoration.none);
      final message = tester.widget<RichText>(
        find.descendant(
          of: find.text('Event deleted'),
          matching: find.byType(RichText),
        ),
      );
      expect(message.text.style?.decoration, TextDecoration.none);
    });

    toastTest('a short toast is narrower than the maximum width', (
      tester,
    ) async {
      final controller = await pumpInBuilder(tester);
      controller.show(kind: AppStatusKind.info, text: 'Hi');
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      final width = tester.getSize(find.byType(AppToast)).width;
      expect(width, lessThan(393 - 2 * AppSpacing.lg));
      expect(
        tester.getCenter(find.byType(AppToast)).dx,
        moreOrLessEquals(393 / 2),
      );
    });

    toastTest('a short toast with an action shrink-wraps in the Scaffold '
        'host too', (tester) async {
      final controller = await pumpHost(tester);
      controller.show(
        kind: AppStatusKind.info,
        text: 'Hi',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      expect(
        tester.getSize(find.byType(AppToast)).width,
        lessThan(393 - 2 * AppSpacing.lg),
      );
    });

    toastTest('a long toast fills the width minus 2 x lg', (tester) async {
      final controller = await pumpInBuilder(tester);
      controller.show(
        kind: AppStatusKind.info,
        text:
            'A very long message that has to wrap onto several lines '
            'because it cannot be wider than the screen allows.',
      );
      await tester.pump();
      await _elapse(tester, AppMotion.medium.inMilliseconds);
      expect(
        tester.getSize(find.byType(AppToast)).width,
        moreOrLessEquals(393 - 2 * AppSpacing.lg),
      );
    });

    toastTest(
      'show() under the builder host throws nothing and shows the toast',
      (tester) async {
        final controller = await pumpInBuilder(tester);
        controller.show(kind: AppStatusKind.info, text: 'Hi');
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('Hi'), findsOneWidget);
      },
    );
  });
}
