import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/color_dot.dart';
import 'package:navigatemyday/ui/pin_button.dart';
import 'package:navigatemyday/ui/setting_badge.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(loadUiFonts);

  group('PinButton', () {
    for (final pinned in [false, true]) {
      testWidgets('pinned=$pinned: tap calls onChanged(${!pinned})', (
        tester,
      ) async {
        bool? result;
        await pumpUi(
          tester,
          PinButton(
            pinned: pinned,
            onChanged: (v) => result = v,
            placeName: 'Home',
          ),
        );
        await tester.tap(find.byType(PinButton));
        expect(result, !pinned);
      });

      testWidgets('pinned=$pinned: semantics toggled with label', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpUi(
          tester,
          PinButton(pinned: pinned, onChanged: (_) {}, placeName: 'Home'),
        );
        final data = tester
            .getSemantics(find.byType(PinButton))
            .getSemanticsData();
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.flagsCollection.isToggled.name, isNot('none'));
        expect(
          data.flagsCollection.isToggled.name,
          pinned ? 'isTrue' : 'isFalse',
        );
        expect(data.label, 'Pin to Home: Home');
        handle.dispose();
      });

      testWidgets('pinned=$pinned: glyph matches state', (tester) async {
        await pumpUi(
          tester,
          PinButton(pinned: pinned, onChanged: (_) {}, placeName: 'Home'),
        );
        final icon = tester.widget<Icon>(find.byType(Icon));
        expect(icon.icon, AppIcons.pin.resolve(active: pinned));
        if (pinned) expect(icon.icon, AppIcons.pin.fill);
      });
    }

    testWidgets('hit size is 48x48 and passes tap target guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        PinButton(pinned: false, onChanged: (_) {}, placeName: 'Home'),
      );
      expect(
        tester.getSize(find.byType(PinButton)),
        const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    testWidgets('null onChanged is disabled', (tester) async {
      await pumpUi(
        tester,
        const PinButton(pinned: false, onChanged: null, placeName: 'Home'),
      );
      await tester.tap(find.byType(PinButton), warnIfMissed: false);
      expect(tester.takeException(), isNull);
    });
  });

  group('AppSwitch', () {
    testWidgets('tap toggles via onChanged', (tester) async {
      bool? result;
      await pumpUi(
        tester,
        AppSwitch(value: false, onChanged: (v) => result = v),
      );
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pump();
      expect(result, isTrue);
    });

    testWidgets('null onChanged is disabled', (tester) async {
      await pumpUi(tester, const AppSwitch(value: false, onChanged: null));
      expect(
        tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).onChanged,
        isNull,
      );
    });

    testWidgets('hit area is at least 48x48', (tester) async {
      await pumpUi(tester, AppSwitch(value: true, onChanged: (_) {}));
      final size = tester.getSize(find.byType(AppSwitch));
      expect(size.width, greaterThanOrEqualTo(AppSizes.minTapTarget));
      expect(size.height, greaterThanOrEqualTo(AppSizes.minTapTarget));
    });

    testWidgets('semanticLabel is exposed', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        AppSwitch(
          value: true,
          onChanged: (_) {},
          semanticLabel: 'Notifications',
        ),
      );
      expect(find.bySemanticsLabel('Notifications'), findsOneWidget);
      handle.dispose();
    });
  });

  testWidgets('SettingBadge has settingBadge size and no semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpUi(
      tester,
      const SettingBadge(icon: AppIcons.settings, color: Color(0xFF123456)),
    );
    expect(
      tester.getSize(find.byType(SettingBadge)),
      const Size(AppSizes.settingBadge, AppSizes.settingBadge),
    );
    expect(
      tester
          .widget<ExcludeSemantics>(
            find
                .descendant(
                  of: find.byType(SettingBadge),
                  matching: find.byType(ExcludeSemantics),
                )
                .first,
          )
          .excluding,
      isTrue,
    );
    handle.dispose();
  });

  testWidgets('ColorDot has colorDot size and no semantics', (tester) async {
    await pumpUi(tester, const ColorDot(color: Color(0xFF123456)));
    expect(
      tester.getSize(find.byType(ColorDot)),
      const Size(AppSizes.colorDot, AppSizes.colorDot),
    );
    expect(
      tester
          .widget<ExcludeSemantics>(
            find.descendant(
              of: find.byType(ColorDot),
              matching: find.byType(ExcludeSemantics),
            ),
          )
          .excluding,
      isTrue,
    );
  });
}
