// ToastController close reasons, dismiss(request) and the spoken announcement
// (V-SYS-6, A11Y-SYS-4, A11Y-SYS-5, V-EV-20). Time is driven with the widget
// tester's fake clock.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

void closeTest(
  String name,
  Future<void> Function(WidgetTester tester, ToastController c) body,
) {
  testWidgets(name, (tester) async {
    A11yAnnouncer.reset();
    final controller = ToastController();
    try {
      await body(tester, controller);
    } finally {
      controller.dispose();
      A11yAnnouncer.reset();
    }
  });
}

Future<void> pumpHost(
  WidgetTester tester,
  ToastController controller, {
  bool persistentTasks = false,
}) => pumpUi(
  tester,
  ToastHost(
    controller: controller,
    persistentTasks: persistentTasks,
    child: const SizedBox.expand(),
  ),
  center: false,
);

void main() {
  setUpAll(loadUiFonts);

  group('V-EV-20 / A11Y-SYS-5 ToastRequest.onClosed fires once per reason', () {
    closeTest('expiry reports expired exactly once', (tester, c) async {
      final reasons = <ToastCloseReason>[];
      c.show(kind: AppStatusKind.info, text: 'Hi', onClosed: reasons.add);
      await tester.pump(AppMotion.toast + const Duration(milliseconds: 100));
      expect(reasons, [ToastCloseReason.expired]);
      await tester.pump(AppMotion.fast);
      await tester.pump(const Duration(seconds: 10));
      expect(reasons, [ToastCloseReason.expired]);
    });

    closeTest('dismissCurrent reports dismissed once', (tester, c) async {
      final reasons = <ToastCloseReason>[];
      c.show(kind: AppStatusKind.info, text: 'Hi', onClosed: reasons.add);
      c.dismissCurrent();
      c.dismissCurrent();
      expect(reasons, [ToastCloseReason.dismissed]);
      await tester.pump(AppMotion.fast);
      await tester.pump(const Duration(seconds: 10));
      expect(reasons, [ToastCloseReason.dismissed]);
    });

    closeTest('dismiss(current) reports dismissed once', (tester, c) async {
      final reasons = <ToastCloseReason>[];
      final request = c.show(
        kind: AppStatusKind.info,
        text: 'Hi',
        onClosed: reasons.add,
      );
      expect(identical(request, c.current), isTrue);
      c.dismiss(request);
      c.dismiss(request);
      expect(reasons, [ToastCloseReason.dismissed]);
      await tester.pump(AppMotion.fast);
      expect(c.current, isNull);
    });

    closeTest('dismiss(queued) fires at once and removes it', (
      tester,
      c,
    ) async {
      final first = <ToastCloseReason>[];
      final second = <ToastCloseReason>[];
      c.show(kind: AppStatusKind.info, text: 'One', onClosed: first.add);
      final queued = c.show(
        kind: AppStatusKind.info,
        text: 'Two',
        onClosed: second.add,
      );
      c.dismiss(queued);
      expect(second, [ToastCloseReason.dismissed]);
      expect(first, isEmpty, reason: 'the current toast is untouched');
      expect(c.current?.text, 'One');
      await tester.pump(AppMotion.toast + const Duration(milliseconds: 100));
      await tester.pump(AppMotion.fast);
      expect(c.current, isNull, reason: 'the removed toast never shows');
      expect(second, [ToastCloseReason.dismissed]);
      expect(first, [ToastCloseReason.expired]);
    });

    closeTest('dismiss of an unknown request does nothing', (tester, c) async {
      final reasons = <ToastCloseReason>[];
      final request = c.show(
        kind: AppStatusKind.info,
        text: 'Hi',
        onClosed: reasons.add,
      );
      c.dismissCurrent();
      await tester.pump(AppMotion.fast);
      c.dismiss(request);
      expect(reasons, [ToastCloseReason.dismissed]);
    });

    closeTest('the action button reports action, not dismissed', (
      tester,
      c,
    ) async {
      final reasons = <ToastCloseReason>[];
      var acted = 0;
      await pumpHost(tester, c);
      c.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () => acted++,
        onClosed: reasons.add,
      );
      await tester.pump();
      await tester.tap(
        find.byWidgetPredicate((w) => w is AppButton && w.label == 'Undo'),
      );
      await tester.pump();
      expect(acted, 1);
      expect(reasons, [ToastCloseReason.action]);
      await tester.pump(AppMotion.fast);
      await tester.pump(const Duration(seconds: 10));
      expect(reasons, [ToastCloseReason.action]);
    });

    closeTest('onClosed(action) fires before the action, so a dismissal '
        'inside the action still reports action', (tester, c) async {
      final log = <String>[];
      await pumpHost(tester, c);
      late final ToastRequest request;
      request = c.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onAction: () {
          log.add('action');
          c.dismiss(request);
        },
        onClosed: (r) => log.add('closed:${r.name}'),
      );
      await tester.pump();
      await tester.tap(
        find.byWidgetPredicate((w) => w is AppButton && w.label == 'Undo'),
      );
      await tester.pump();
      await tester.pump(AppMotion.fast);
      expect(log, ['closed:action', 'action']);
      expect(c.current, isNull);
    });

    closeTest('clear reports cleared for the current and queued toasts', (
      tester,
      c,
    ) async {
      final log = <String>[];
      c.show(
        kind: AppStatusKind.info,
        text: 'One',
        onClosed: (r) => log.add('one:${r.name}'),
      );
      c.show(
        kind: AppStatusKind.info,
        text: 'Two',
        onClosed: (r) => log.add('two:${r.name}'),
      );
      c.clear();
      expect(log, ['one:cleared', 'two:cleared']);
      expect(c.current, isNull);
      await tester.pump(const Duration(seconds: 10));
      expect(log, hasLength(2));
    });

    testWidgets('dispose fires no onClosed', (tester) async {
      A11yAnnouncer.reset();
      final c = ToastController();
      final reasons = <ToastCloseReason>[];
      c.show(kind: AppStatusKind.info, text: 'One', onClosed: reasons.add);
      c.show(kind: AppStatusKind.info, text: 'Two', onClosed: reasons.add);
      c.dispose();
      await tester.pump(const Duration(seconds: 10));
      expect(reasons, isEmpty);
      A11yAnnouncer.reset();
    });

    closeTest('a throwing onClosed does not break the queue', (
      tester,
      c,
    ) async {
      final second = <ToastCloseReason>[];
      c.show(
        kind: AppStatusKind.info,
        text: 'One',
        onClosed: (_) => throw StateError('boom'),
      );
      c.show(kind: AppStatusKind.info, text: 'Two', onClosed: second.add);
      await tester.pump(AppMotion.toast + const Duration(milliseconds: 100));
      expect(tester.takeException(), isA<StateError>());
      await tester.pump(AppMotion.fast);
      expect(c.current?.text, 'Two');
      await tester.pump(AppMotion.toast + const Duration(milliseconds: 100));
      expect(second, [ToastCloseReason.expired]);
    });
  });

  group('A11Y-SYS-5 persistent mode', () {
    closeTest('persistTasks: an Undo toast has no expiry and onClosed '
        'waits for a close', (tester, c) async {
      final reasons = <ToastCloseReason>[];
      c.persistTasks = true;
      c.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        actionLabel: 'Undo',
        onClosed: reasons.add,
      );
      await tester.pump(const Duration(minutes: 5));
      expect(c.visible, isTrue);
      expect(reasons, isEmpty);
      c.dismissCurrent();
      expect(reasons, [ToastCloseReason.dismissed]);
    });

    closeTest('persistTasks: a plain toast still expires', (tester, c) async {
      final reasons = <ToastCloseReason>[];
      c.persistTasks = true;
      c.show(kind: AppStatusKind.info, text: 'Saved', onClosed: reasons.add);
      await tester.pump(AppMotion.toast + const Duration(milliseconds: 100));
      expect(reasons, [ToastCloseReason.expired]);
    });
  });

  group('A11Y-SYS-4 / V-EV-20 announcement', () {
    closeTest('the announcement is spoken and the text is shown', (
      tester,
      c,
    ) async {
      final log = AnnouncementLog(tester);
      await pumpHost(tester, c);
      c.show(
        kind: AppStatusKind.info,
        text: 'Event deleted',
        announcement: 'Event deleted. Undo is available.',
      );
      await tester.pump();
      expect(find.text('Event deleted'), findsOneWidget);
      expect(find.text('Event deleted. Undo is available.'), findsNothing);
      expect(log.entries.map((e) => e.message), [
        'Event deleted. Undo is available.',
      ]);
    });

    closeTest('without announcement the text is spoken', (tester, c) async {
      final log = AnnouncementLog(tester);
      await pumpHost(tester, c);
      c.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      expect(log.entries.map((e) => e.message), ['Saved']);
    });
  });
}
