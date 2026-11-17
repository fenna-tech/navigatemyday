import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_palette.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/app_button.dart';

import 'support/ui_harness.dart';

Finder get _scale => find.descendant(
  of: find.byType(AppButton),
  matching: find.byType(AnimatedScale),
);

double _scaleValue(WidgetTester t) => t.widget<AnimatedScale>(_scale).scale;

Color _bg(WidgetTester t) {
  final box = t.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(AppButton),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return (box.decoration as BoxDecoration).color!;
}

void main() {
  setUpAll(loadUiFonts);

  for (final kind in AppButtonKind.values) {
    group('AppButton ${kind.name}', () {
      testWidgets('default: tap calls onPressed', (tester) async {
        var taps = 0;
        await pumpUi(
          tester,
          AppButton(label: 'Go', kind: kind, onPressed: () => taps++),
        );
        await tester.tap(find.byType(AppButton));
        await tester.pump();
        expect(taps, 1);
      });

      testWidgets('disabled: tap does nothing, opacity is disabled', (
        tester,
      ) async {
        var taps = 0;
        await pumpUi(
          tester,
          AppButton(label: 'Go', kind: kind, onPressed: null),
        );
        await tester.tap(find.byType(AppButton), warnIfMissed: false);
        await tester.pump();
        expect(taps, 0);
        final opacity = tester.widget<Opacity>(
          find.descendant(
            of: find.byType(AppButton),
            matching: find.byType(Opacity),
          ),
        );
        expect(opacity.opacity, AppOpacity.disabled);
      });

      testWidgets('loading: tap does nothing, spinner shown', (tester) async {
        var taps = 0;
        await pumpUi(
          tester,
          AppButton(
            label: 'Go',
            kind: kind,
            loading: true,
            onPressed: () => taps++,
          ),
        );
        await tester.tap(find.byType(AppButton), warnIfMissed: false);
        await tester.pump();
        expect(taps, 0);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      if (kind != AppButtonKind.text) {
        testWidgets('V-SYS-10: loading keeps the same size', (tester) async {
          await pumpUi(
            tester,
            AppButton(label: 'Save changes', kind: kind, onPressed: () {}),
          );
          final normal = tester.getSize(find.byType(AppButton));
          await pumpUi(
            tester,
            AppButton(
              label: 'Save changes',
              kind: kind,
              loading: true,
              onPressed: () {},
            ),
          );
          expect(tester.getSize(find.byType(AppButton)), normal);
        });
      } else {
        testWidgets('V-SYS-10: text buttons size to their current content', (
          tester,
        ) async {
          await pumpUi(
            tester,
            AppButton(label: 'Retry', kind: kind, onPressed: () {}),
          );
          final labelWidth = tester.getSize(find.text('Retry')).width;
          final width = tester.getSize(find.byType(AppButton)).width;
          final expected = labelWidth + 2 * AppSpacing.md;
          expect(
            width,
            closeTo(
              expected < AppSizes.minTapTarget
                  ? AppSizes.minTapTarget
                  : expected,
              1,
            ),
          );
          expect(find.byType(CircularProgressIndicator), findsNothing);
          await pumpUi(
            tester,
            AppButton(
              label: 'Retry',
              kind: kind,
              loading: true,
              onPressed: () {},
            ),
          );
          expect(
            tester.getSize(find.byType(AppButton)).width,
            closeTo(
              labelWidth + AppSizes.spinner + AppSpacing.sm + 2 * AppSpacing.md,
              1,
            ),
          );
        });
      }

      testWidgets('V-GLB-8: pressed scales to pressScale', (tester) async {
        await pumpUi(
          tester,
          AppButton(label: 'Go', kind: kind, onPressed: () {}),
        );
        expect(_scaleValue(tester), 1);
        final g = await tester.startGesture(
          tester.getCenter(find.byType(AppButton)),
        );
        await tester.pump();
        await tester.pump(AppMotion.fast);
        expect(_scaleValue(tester), AppMotion.pressScale);
        await g.up();
        await tester.pump();
        await tester.pump(AppMotion.fast);
        expect(_scaleValue(tester), 1);
      });

      testWidgets('V-GLB-9: reduce motion keeps scale at 1 while pressed', (
        tester,
      ) async {
        await pumpUi(
          tester,
          AppButton(label: 'Go', kind: kind, onPressed: () {}),
          disableAnimations: true,
        );
        final g = await tester.startGesture(
          tester.getCenter(find.byType(AppButton)),
        );
        await tester.pump(AppMotion.fast);
        expect(_scaleValue(tester), 1);
        await g.up();
      });

      testWidgets('V-GLB-8: disabled never scales', (tester) async {
        await pumpUi(
          tester,
          AppButton(label: 'Go', kind: kind, onPressed: null),
        );
        final g = await tester.startGesture(
          tester.getCenter(find.byType(AppButton)),
        );
        await tester.pump(AppMotion.fast);
        expect(_scaleValue(tester), 1);
        await g.up();
      });

      testWidgets('min height follows kind', (tester) async {
        await pumpUi(
          tester,
          AppButton(label: 'Go', kind: kind, onPressed: () {}),
        );
        final h = tester.getSize(find.byType(AppButton)).height;
        if (kind == AppButtonKind.text) {
          expect(h, greaterThanOrEqualTo(AppSizes.minTapTarget));
        } else {
          expect(h, greaterThanOrEqualTo(AppSizes.buttonHeight));
        }
      });

      testWidgets('expand fills the available width', (tester) async {
        await pumpUi(
          tester,
          AppButton(label: 'Go', kind: kind, expand: true, onPressed: () {}),
          center: false,
        );
        expect(tester.getSize(find.byType(AppButton)).width, 393);
      });

      testWidgets('semantics: button with label and tap action', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpUi(
          tester,
          AppButton(label: 'Go', kind: kind, onPressed: () {}),
        );
        expect(
          tester.getSemantics(find.byType(AppButton)),
          matchesSemantics(
            isButton: true,
            isEnabled: true,
            hasEnabledState: true,
            hasTapAction: true,
            label: 'Go',
          ),
        );
        handle.dispose();
      });

      testWidgets(
        'D-5.4: loading semantics: button, enabled, tap action, value Loading',
        (tester) async {
          final handle = tester.ensureSemantics();
          await pumpUi(
            tester,
            AppButton(label: 'Go', kind: kind, loading: true, onPressed: () {}),
          );
          final node = tester.getSemantics(find.byType(AppButton));
          final data = node.getSemanticsData();
          expect(data.flagsCollection.isButton, isTrue);
          expect(data.flagsCollection.isEnabled.name, 'isTrue');
          expect(data.hasAction(SemanticsAction.tap), isTrue);
          expect(data.value, 'Loading');
          handle.dispose();
        },
      );

      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('no overflow at text scale $scale with a long label', (
          tester,
        ) async {
          await pumpUi(
            tester,
            AppButton(
              label: 'A very long button label that wraps around',
              kind: kind,
              expand: true,
              onPressed: () {},
            ),
            textScale: scale,
            size: const Size(320, 640),
            center: false,
          );
          expectNoOverflow(tester);
        });
      }

      testWidgets('tap target guidelines', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpUi(
          tester,
          AppButton(label: 'Go', kind: kind, onPressed: () {}),
        );
        await expectTapTargetGuidelines(tester);
        handle.dispose();
      });
    });
  }

  group('AppButton colors', () {
    forEachPalette((scheme, brightness) {
      testWidgets('primary uses primaryFill / primaryForeground in '
          '${scheme.name} ${brightness.name}', (tester) async {
        await pumpUi(
          tester,
          AppButton(label: 'Go', onPressed: () {}),
          scheme: scheme,
          brightness: brightness,
        );
        final p = AppPalette.of(scheme, brightness);
        expect(_bg(tester), p.primaryFill);
        final text = tester.widget<Text>(find.text('Go').first);
        expect(text.style!.color, p.primaryForeground);
      });
    });

    testWidgets('destructive uses error fill and errorForeground', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppButton(
          label: 'Del',
          kind: AppButtonKind.destructive,
          onPressed: () {},
        ),
      );
      final p = AppPalette.of(AppColorScheme.earth, Brightness.light);
      expect(_bg(tester), p.error);
      expect(
        tester.widget<Text>(find.text('Del').first).style!.color,
        p.errorForeground,
      );
    });

    testWidgets('secondary uses primarySoft; text kind is transparent', (
      tester,
    ) async {
      await pumpUi(
        tester,
        AppButton(label: 'S', kind: AppButtonKind.secondary, onPressed: () {}),
      );
      final p = AppPalette.of(AppColorScheme.earth, Brightness.light);
      expect(_bg(tester), p.primarySoft);
      await pumpUi(
        tester,
        AppButton(label: 'T', kind: AppButtonKind.text, onPressed: () {}),
      );
      expect(_bg(tester), Colors.transparent);
      expect(tester.widget<Text>(find.text('T').first).style!.color, p.primary);
    });
  });

  testWidgets('V-SYS-10: idle button has no running animations', (
    tester,
  ) async {
    await pumpUi(tester, AppButton(label: 'Go', onPressed: () {}));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('RTL: leading directional icon renders and mirrors', (
    tester,
  ) async {
    await pumpUi(
      tester,
      AppButton(
        label: 'Next',
        leading: AppIcons.chevronForward,
        onPressed: () {},
      ),
      textDirection: TextDirection.rtl,
    );
    expectNoOverflow(tester);
    final icon = tester.widget<Icon>(find.byType(Icon).first);
    expect(icon.icon!.matchTextDirection, isTrue);
  });
}
