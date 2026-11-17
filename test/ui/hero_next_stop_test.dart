import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_palette.dart';
import 'package:navigatemyday/ui/hero_next_stop.dart';

import 'support/golden_skip.dart';
import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

const _label = 'Next stop. Dentist. Leave by 9:27 AM. 123 Main St.';
const _directionsLabel = 'Directions to Dentist';

Widget _stop({
  Key? key,
  String? chip = '18 min',
  bool updating = false,
  String? etaLine = 'ETA 18 min by car',
  String metadata = '9:45 AM · 123 Main St, Suite 400, Springfield',
  VoidCallback? onDirections,
  VoidCallback? onTap,
}) => HeroNextStop.stop(
  key: key,
  overline: 'NEXT STOP',
  modeIcon: AppIcons.car,
  etaChipLabel: chip,
  headline: 'Leave by 9:27 AM',
  title: 'Dentist Appointment',
  metadata: metadata,
  etaLine: etaLine,
  updating: updating,
  updatingText: 'Updating ETA',
  updatingSemanticLabel: 'Updating travel time',
  semanticLabel: _label,
  directionsLabel: 'Directions',
  directionsSemanticLabel: _directionsLabel,
  onDirections: onDirections ?? () {},
  onTap: onTap,
);

Widget _empty({VoidCallback? onPrimary, VoidCallback? onSecondary}) =>
    HeroNextStop.empty(
      title: 'All clear',
      body: 'Nothing left today.',
      primaryLabel: 'Add event',
      onPrimary: onPrimary ?? () {},
      secondaryLabel: 'Open Events',
      onSecondary: onSecondary ?? () {},
    );

Widget _padded(Widget child) =>
    Padding(padding: const EdgeInsets.all(16), child: child);

double _luminance(Color c) => c.computeLuminance();

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  setUpAll(loadUiFonts);

  group('HeroNextStop.stop semantics (V-HOME-18, A11Y-HOME-5)', () {
    testWidgets('the text block is one node with the semantic label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, _stop(onTap: () {}));
      final nodes = semanticsNodesLabelled(tester, 'Next stop. Dentist.');
      expect(nodes, hasLength(1));
      expect(nodes.single.getSemanticsData().label, _label);
      expect(semanticsNodesLabelled(tester, 'NEXT STOP'), isEmpty);
      handle.dispose();
    });

    testWidgets('the Directions node is a button at least 52 high', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpUi(tester, _stop(onDirections: () => taps++));
      final nodes = semanticsNodesWhere(
        tester,
        (_, data) =>
            data.label == _directionsLabel && data.flagsCollection.isButton,
      );
      expect(nodes, hasLength(1));
      expect(nodes.single.rect.height, greaterThanOrEqualTo(52));
      tester.semantics.tap(find.semantics.byLabel(_directionsLabel));
      await tester.pump();
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('tapping the Directions button calls onDirections', (
      tester,
    ) async {
      var taps = 0;
      await pumpUi(tester, _stop(onDirections: () => taps++));
      await tester.tap(find.text('Directions'));
      expect(taps, 1);
    });

    testWidgets('tapping the text block calls onTap when given', (
      tester,
    ) async {
      var taps = 0;
      await pumpUi(tester, _stop(onTap: () => taps++));
      await tester.tap(find.text('Dentist Appointment'));
      expect(taps, 1);
    });

    testWidgets('meets tap target and contrast guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, _padded(_stop(onTap: () {})), center: false);
      await expectTapTargetGuidelines(tester);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('HeroNextStop.stop ETA chip and updating (V-HOME-8)', () {
    testWidgets('shows the chip only when etaChipLabel is given', (
      tester,
    ) async {
      await pumpUi(tester, _stop());
      expect(find.text('18 min'), findsOneWidget);
      await pumpUi(tester, _stop(chip: null));
      expect(find.text('18 min'), findsNothing);
      expectNoOverflow(tester);
    });

    testWidgets('updating shows a labelled spinner node and updatingText', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, _stop(updating: true, etaLine: null));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Updating ETA'), findsOneWidget);
      expect(
        semanticsNodesLabelled(tester, 'Updating travel time'),
        hasLength(1),
      );
      // The visible text is excluded; the spinner node speaks for it.
      expect(semanticsNodesLabelled(tester, 'Updating ETA'), isEmpty);
      handle.dispose();
    });

    testWidgets('no spinner when not updating', (tester) async {
      await pumpUi(tester, _stop());
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('ETA 18 min by car'), findsOneWidget);
    });

    testWidgets('a stable key keeps the same element from updating to known', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      const key = ValueKey('hero');
      await pumpUi(tester, _stop(key: key, updating: true, etaLine: null));
      final before = tester.element(find.byKey(key));
      final nodeBefore = semanticsNodesLabelled(tester, 'Next stop. Dentist.');
      expect(nodeBefore, hasLength(1));

      await pumpUi(tester, _stop(key: key));
      expect(tester.element(find.byKey(key)), same(before));
      expect(
        semanticsNodesLabelled(tester, 'Next stop. Dentist.'),
        hasLength(1),
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      handle.dispose();
    });
  });

  group('HeroNextStop.stop text scale (V-HOME-16)', () {
    const long = '9:45 AM · 123 Main St, Suite 400, Springfield, Somewhere';

    testWidgets('metadata stays on one line below 1.3', (tester) async {
      await pumpUi(
        tester,
        _padded(_stop(metadata: long)),
        textScale: 1.2,
        size: const Size(320, 800),
        center: false,
      );
      final text = tester.widget<Text>(find.text(long));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expectNoOverflow(tester);
    });

    testWidgets('metadata wraps at 1.3 and above', (tester) async {
      await pumpUi(
        tester,
        _padded(_stop(metadata: long)),
        textScale: 1.3,
        size: const Size(320, 900),
        center: false,
      );
      final text = tester.widget<Text>(find.text(long));
      expect(text.maxLines, isNull);
      expectNoOverflow(tester);
    });

    testWidgets('does not overflow at 2.0 on 320 dp', (tester) async {
      // Ahem glyphs are square, so text wraps much more than with real fonts;
      // a scroll view stands in for the page's list.
      await pumpUi(
        tester,
        SingleChildScrollView(child: _padded(_stop(metadata: long))),
        textScale: 2.0,
        size: const Size(320, 800),
        center: false,
      );
      expectNoOverflow(tester);
      expect(
        tester.getSize(find.byType(HeroNextStop)).width,
        lessThanOrEqualTo(320),
      );
    });
  });

  group('HeroNextStop.empty (V-HOME-10)', () {
    testWidgets('has a heading node and two buttons at least 52 high', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var primary = 0;
      var secondary = 0;
      await pumpUi(
        tester,
        _empty(onPrimary: () => primary++, onSecondary: () => secondary++),
      );
      final headers = semanticsNodesWhere(
        tester,
        (_, data) => data.flagsCollection.isHeader,
      );
      expect(headers, hasLength(1));
      expect(headers.single.getSemanticsData().label, 'All clear');
      final buttons = semanticsNodesWhere(
        tester,
        (_, data) => data.flagsCollection.isButton,
      );
      expect(buttons, hasLength(2));
      for (final b in buttons) {
        expect(b.rect.height, greaterThanOrEqualTo(52));
      }
      await tester.tap(find.text('Add event'));
      await tester.tap(find.text('Open Events'));
      expect([primary, secondary], [1, 1]);
      handle.dispose();
    });

    testWidgets('meets tap target and contrast guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, _padded(_empty()), center: false);
      await expectTapTargetGuidelines(tester);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('does not overflow at 2.0 on 320 dp', (tester) async {
      await pumpUi(
        tester,
        _padded(_empty()),
        textScale: 2.0,
        size: const Size(320, 1000),
        center: false,
      );
      expectNoOverflow(tester);
    });
  });

  group('hero chip contrast (tokens section 5, VETO-3)', () {
    for (final scheme in AppColorScheme.values) {
      for (final brightness in Brightness.values) {
        test('scrim at 0.20 over primaryFill against primaryForeground is at '
            'least 4.5 in ${scheme.name} ${brightness.name}', () {
          final AppPalette p = AppPalette.of(scheme, brightness);
          final chip = Color.alphaBlend(
            p.scrim.withValues(alpha: 0.20),
            p.primaryFill,
          );
          expect(
            _contrast(p.primaryForeground, chip),
            greaterThanOrEqualTo(4.5),
          );
        });
      }
    }
  });

  group('HeroNextStop goldens', () {
    Map<String, Widget Function()> variants() => {
      'default': () => _stop(),
      'updating': () => _stop(updating: true, etaLine: null),
      'empty': () => _empty(),
    };

    for (final entry in variants().entries) {
      for (final brightness in Brightness.values) {
        testWidgets('hero ${entry.key} ${brightness.name} 1.0 matches golden', (
          tester,
        ) async {
          await pumpUi(
            tester,
            _padded(entry.value()),
            brightness: brightness,
            size: const Size(393, 520),
            center: false,
          );
          expectNoOverflow(tester);
          if (isGoldenPlatform) {
            await expectLater(
              find.byType(Scaffold),
              matchesGoldenFile(
                'goldens/hero_next_stop_${entry.key}_${brightness.name}_1.0.png',
              ),
            );
          }
        }, tags: ['golden']);
      }
    }

    testWidgets('hero default light 1.3 matches golden', (tester) async {
      await pumpUi(
        tester,
        _padded(_stop()),
        textScale: 1.3,
        size: const Size(393, 640),
        center: false,
      );
      expectNoOverflow(tester);
      if (isGoldenPlatform) {
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/hero_next_stop_default_light_1.3.png'),
        );
      }
    }, tags: ['golden']);
  });
}
