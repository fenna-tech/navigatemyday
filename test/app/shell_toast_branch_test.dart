// Toasts and branch changes in the shell (V-SYS-6, A11Y-SYS-4/5): leaving a
// branch clears a persistent task toast and only that. Toast timers, queue and
// persistence themselves are tested in nav_shell_rules_test.dart and test/ui/.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';

import 'support/shell_harness.dart';

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

/// Lets the branch change and the toast frames run without letting a timed
/// toast expire (3 to 5 s).
Future<void> _settleBranch(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Dismisses what is left so no toast timer outlives the test.
Future<void> _drain(WidgetTester tester, ToastController toasts) async {
  toasts.clear();
  await tester.pump();
}

void main() {
  group('V-SYS-6: a persistent task toast ends when its branch is left', () {
    final variants = <({String name, AppStatusKind kind, String? actionLabel})>[
      (name: 'error toast', kind: AppStatusKind.error, actionLabel: null),
      (name: 'Undo toast', kind: AppStatusKind.info, actionLabel: 'Undo'),
    ];
    for (final v in variants) {
      shellTest('T1: a persistent ${v.name} is cleared by Home -> Events and '
          'a later toast still shows', (tester) async {
        final h = ShellHarness(alwaysShowNavigation: true);
        await h.pump(tester);
        final toasts = h.container.read(toastControllerProvider);
        final closed = <ToastCloseReason>[];
        toasts.show(
          kind: v.kind,
          text: 'First toast',
          actionLabel: v.actionLabel,
          onAction: v.actionLabel == null ? null : () {},
          onClosed: closed.add,
        );
        await tester.pumpAndSettle();
        expect(find.byType(AppToast), findsOneWidget);
        expect(toasts.persistTasks, isTrue);

        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();

        expect(toasts.current, isNull);
        expect(find.byType(AppToast), findsNothing);
        expect(closed, [ToastCloseReason.cleared]);

        toasts.show(kind: AppStatusKind.info, text: 'Second toast');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Second toast'), findsOneWidget);
        await _drain(tester, toasts);
      });
    }
  });

  group('V-SYS-6: other toasts stay on a branch change', () {
    shellTest('T2: (a) with persistence off an error toast is kept', (
      tester,
    ) async {
      final h = ShellHarness();
      await h.pump(tester);
      final toasts = h.container.read(toastControllerProvider);
      expect(toasts.persistTasks, isFalse);
      toasts.show(kind: AppStatusKind.error, text: 'Could not save');
      await tester.pump();

      await tester.tap(pillItem(_l10n.navPillEvents));
      await _settleBranch(tester);

      expect(toasts.current?.text, 'Could not save');
      expect(find.byType(AppToast), findsOneWidget);
      await _drain(tester, toasts);
    });

    shellTest('T2: (b) with persistence on an info toast without an action '
        'is kept', (tester) async {
      final h = ShellHarness(alwaysShowNavigation: true);
      await h.pump(tester);
      final toasts = h.container.read(toastControllerProvider);
      toasts.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();

      await tester.tap(pillItem(_l10n.navPillEvents));
      await _settleBranch(tester);

      expect(toasts.current?.text, 'Saved');
      expect(find.byType(AppToast), findsOneWidget);
      await _drain(tester, toasts);
    });

    shellTest('T2: (c) re-selecting the same branch keeps a persistent '
        'toast', (tester) async {
      final h = ShellHarness(alwaysShowNavigation: true);
      await h.pump(tester);
      final toasts = h.container.read(toastControllerProvider);
      toasts.show(kind: AppStatusKind.error, text: 'Could not save');
      await tester.pumpAndSettle();

      await tester.tap(pillItem(_l10n.navPillHome));
      await tester.pumpAndSettle();

      expect(toasts.current?.text, 'Could not save');
      expect(find.byType(AppToast), findsOneWidget);
      await _drain(tester, toasts);
    });
  });
}
