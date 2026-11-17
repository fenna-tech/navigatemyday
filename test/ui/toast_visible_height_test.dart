// ToastController.visibleHeight / visibleBottomOffset (A11Y-GLB-12): the
// measured card height `AppScrollReveal` keeps focused controls above.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';

import 'support/ui_harness.dart';

void main() {
  late ToastController controller;

  Future<void> pumpHost(WidgetTester tester, {double clearance = 0}) async {
    controller = ToastController();
    await pumpUi(
      tester,
      ToastHost(
        controller: controller,
        bottomClearance: clearance,
        child: const SizedBox.expand(),
      ),
      center: false,
    );
  }

  void toastTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      A11yAnnouncer.reset();
      try {
        await body(tester);
      } finally {
        controller.dispose();
        A11yAnnouncer.reset();
      }
    });
  }

  group('ToastController.visibleHeight', () {
    toastTest('is 0 with no toast', (tester) async {
      await pumpHost(tester);
      expect(controller.visibleHeight, 0);
      expect(controller.visibleBottomOffset, 0);
    });

    toastTest('is the laid-out card height while a toast is shown', (
      tester,
    ) async {
      await pumpHost(tester, clearance: 100);
      controller.show(kind: AppStatusKind.info, text: 'Place saved');
      await tester.pump();
      expect(controller.visibleHeight, greaterThan(0));
      expect(
        controller.visibleHeight,
        tester.getSize(find.byType(AppToast)).height,
      );
      expect(controller.visibleBottomOffset, 100 + AppSpacing.lg);
    });

    toastTest('is 0 while the toast fades out and after it is gone', (
      tester,
    ) async {
      await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      expect(controller.visibleHeight, greaterThan(0));
      controller.dismissCurrent();
      await tester.pump();
      expect(controller.visibleHeight, 0, reason: 'exit started');
      await tester.pump(AppMotion.fast);
      expect(controller.current, isNull);
      expect(controller.visibleHeight, 0);
      expect(controller.visibleBottomOffset, 0);
    });

    toastTest('is 0 after clear()', (tester) async {
      await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'Saved');
      await tester.pump();
      controller.clear();
      await tester.pump();
      expect(controller.visibleHeight, 0);
      expect(controller.visibleBottomOffset, 0);
    });

    toastTest('grows with a longer wrapped text', (tester) async {
      await pumpHost(tester);
      controller.show(kind: AppStatusKind.info, text: 'Short');
      await tester.pump();
      final short = controller.visibleHeight;
      controller.clear();
      await tester.pump();
      controller.show(kind: AppStatusKind.info, text: 'Long text ' * 30);
      await tester.pump();
      expect(controller.visibleHeight, greaterThan(short));
    });
  });
}
