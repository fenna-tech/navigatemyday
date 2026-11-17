import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

void _uiTest(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    A11yAnnouncer.reset();
    try {
      await body(tester);
    } finally {
      A11yAnnouncer.reset();
    }
  });
}

void main() {
  group('AppBanner.title (Figma 141:5797)', () {
    _uiTest('renders the title and the text', (tester) async {
      await pumpUi(
        tester,
        const AppBanner(
          kind: AppStatusKind.info,
          title: 'Calendar access off',
          text: 'Turn it on to see stops.',
        ),
      );
      expect(find.text('Calendar access off'), findsOneWidget);
      expect(find.text('Turn it on to see stops.'), findsOneWidget);
      final title = tester.widget<Text>(find.text('Calendar access off'));
      expect(title.style?.fontWeight, FontWeight.w600);
    });

    _uiTest('is one message node, then the action button node', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppBanner(
          kind: AppStatusKind.info,
          title: 'Calendar access off',
          text: 'Turn it on to see stops.',
          actionLabel: 'Open settings',
          onAction: () {},
        ),
      );
      final message = semanticsNodesLabelled(tester, 'Calendar access off');
      expect(message, hasLength(1));
      expect(
        message.single.getSemanticsData().label,
        'Calendar access off. Turn it on to see stops.',
      );
      expect(semanticsNodesLabelled(tester, 'Turn it on'), hasLength(1));
      final button = semanticsNodesWhere(
        tester,
        (_, data) =>
            data.label == 'Open settings' && data.flagsCollection.isButton,
      );
      expect(button, hasLength(1));
      // Message first, action after it (reading order).
      expect(
        message.single.rect.top + message.single.transform!.getTranslation().y,
        lessThanOrEqualTo(
          button.single.rect.top + button.single.transform!.getTranslation().y,
        ),
      );
      handle.dispose();
    });

    _uiTest('the action calls onAction', (tester) async {
      var calls = 0;
      await pumpUi(
        tester,
        AppBanner(
          kind: AppStatusKind.warning,
          title: 'Title',
          text: 'Body',
          actionLabel: 'Fix',
          onAction: () => calls++,
        ),
      );
      await tester.tap(find.byType(AppButton));
      expect(calls, 1);
    });

    _uiTest(
      'the action stacks below the message at 1.3 and does not overflow',
      (tester) async {
        await pumpUi(
          tester,
          AppBanner(
            kind: AppStatusKind.warning,
            title: 'Title',
            text: 'Body text',
            actionLabel: 'Fix',
            onAction: () {},
          ),
          textScale: 2.0,
          size: const Size(320, 640),
        );
        expectNoOverflow(tester);
        expect(
          tester.getTopLeft(find.byType(AppButton)).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(find.text('Body text')).dy),
        );
      },
    );

    _uiTest('title null renders as before: one text, no title line', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppBanner(kind: AppStatusKind.info, text: 'Plain message'),
      );
      expect(find.text('Plain message'), findsOneWidget);
      expect(find.byType(Text), findsOneWidget);
      expect(semanticsNodesLabelled(tester, 'Plain message'), hasLength(1));
      expect(semanticsNodesLabelled(tester, '. Plain'), isEmpty);
      handle.dispose();
    });
  });
}
