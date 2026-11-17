import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/color_dot.dart';
import 'package:navigatemyday/ui/pin_button.dart';
import 'package:navigatemyday/ui/setting_badge.dart';

import 'support/golden_skip.dart';
import 'support/ui_harness.dart';

Widget _gallery() => Builder(
  builder: (context) {
    final p = context.palette;
    Widget row(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(spacing: 8, runSpacing: 8, children: children),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final kind in AppButtonKind.values)
            row([
              AppButton(label: 'Label', kind: kind, onPressed: () {}),
              AppButton(
                label: 'Label',
                kind: kind,
                loading: true,
                onPressed: () {},
              ),
              AppButton(label: 'Label', kind: kind, onPressed: null),
            ]),
          row([
            PinButton(pinned: true, onChanged: (_) {}, placeName: 'Home'),
            PinButton(pinned: false, onChanged: (_) {}, placeName: 'Home'),
            AppSwitch(value: true, onChanged: (_) {}),
            AppSwitch(value: false, onChanged: (_) {}),
          ]),
          row([
            SettingBadge(icon: AppIcons.settings, color: p.badgeBlue),
            ColorDot(color: p.badgeGreen),
          ]),
        ],
      ),
    );
  },
);

void main() {
  setUpAll(loadUiFonts);

  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'buttons gallery ${brightness.name} $scale matches golden',
        (tester) async {
          await pumpUi(
            tester,
            _gallery(),
            brightness: brightness,
            textScale: scale,
            center: false,
          );
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile(
              'goldens/buttons_${brightness.name}_${scale.toStringAsFixed(1)}.png',
            ),
          );
        },
        tags: ['golden'],
        skip: !isGoldenPlatform,
      );
    }
  }
}
