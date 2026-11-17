import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/ui/home_header.dart';

import 'support/golden_skip.dart';
import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

Widget _header({VoidCallback? onSettings}) => HomeHeader(
  eyebrow: 'Good morning',
  date: 'Tue, Nov 17',
  dateSemanticLabel: 'Good morning, Tuesday, November 17',
  settingsLabel: 'Settings',
  onSettings: onSettings ?? () {},
);

Widget _padded({VoidCallback? onSettings}) => Padding(
  padding: const EdgeInsets.all(16),
  child: _header(onSettings: onSettings),
);

void main() {
  setUpAll(loadUiFonts);

  group('HomeHeader semantics (A11Y-HOME-1, A11Y-HOME-2)', () {
    testWidgets('exposes one header node with the spoken date label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, _header());
      final headers = semanticsNodesWhere(
        tester,
        (_, data) => data.flagsCollection.isHeader,
      );
      expect(headers, hasLength(1));
      expect(
        headers.single.getSemanticsData().label,
        'Good morning, Tuesday, November 17',
      );
      expect(semanticsNodesLabelled(tester, 'Tue, Nov 17'), isEmpty);
      handle.dispose();
    });

    testWidgets('settings gear is a 48x48 button named Settings', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, _header());
      final nodes = semanticsNodesWhere(
        tester,
        (_, data) => data.label == 'Settings' && data.flagsCollection.isButton,
      );
      expect(nodes, hasLength(1));
      final size = tester.getSize(
        find
            .ancestor(
              of: find.byIcon(tester.widget<Icon>(find.byType(Icon)).icon!),
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(size, const Size(48, 48));
      expect(find.byType(Tooltip), findsNothing);
      handle.dispose();
    });

    testWidgets('tapping the gear calls onSettings', (tester) async {
      var taps = 0;
      await pumpUi(tester, _header(onSettings: () => taps++));
      await tester.tap(find.byType(Icon));
      expect(taps, 1);
    });

    testWidgets('semantic tap on the Settings node calls onSettings', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpUi(tester, _header(onSettings: () => taps++));
      tester.semantics.tap(find.semantics.byLabel('Settings'));
      await tester.pump();
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('meets tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, _padded());
      await expectTapTargetGuidelines(tester);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('HomeHeader layout (V-HOME-2)', () {
    testWidgets('wraps at text scale 2.0 on 320 dp without overflow', (
      tester,
    ) async {
      await pumpUi(
        tester,
        _padded(),
        textScale: 2.0,
        size: const Size(320, 640),
        center: false,
      );
      expectNoOverflow(tester);
      expect(find.text('Tue, Nov 17'), findsOneWidget);
      expect(
        tester.getSize(find.byType(HomeHeader)).width,
        lessThanOrEqualTo(320),
      );
    });
  });

  group('HomeHeader goldens', () {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 1.3]) {
        if (brightness == Brightness.dark && scale != 1.0) continue;
        testWidgets('header ${brightness.name} $scale matches golden', (
          tester,
        ) async {
          await pumpUi(
            tester,
            _padded(),
            brightness: brightness,
            textScale: scale,
            size: const Size(393, 240),
            center: false,
          );
          expectNoOverflow(tester);
          if (isGoldenPlatform) {
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile(
                'goldens/home_header_${brightness.name}_${scale.toStringAsFixed(1)}.png',
              ),
            );
          }
        }, tags: ['golden']);
      }
    }
  });
}
