import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_checkbox_row.dart';
import 'package:navigatemyday/ui/app_chip.dart';
import 'package:navigatemyday/ui/app_field.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';
import 'package:navigatemyday/ui/app_segmented.dart';
import 'package:navigatemyday/ui/avatar_initial.dart';
import 'package:navigatemyday/ui/icon_picker_cell.dart';
import 'package:navigatemyday/ui/place_pill.dart';
import 'package:navigatemyday/ui/role_chip.dart';
import 'package:navigatemyday/ui/settings_toggle_row.dart';
import 'package:navigatemyday/ui/step_progress.dart';
import 'package:navigatemyday/ui/suggestion_row.dart';
import 'package:navigatemyday/ui/torch_button.dart';

import 'support/golden_skip.dart';
import 'support/ui_harness.dart';

Widget _gallery() => Builder(
  builder: (context) {
    final p = context.palette;
    Widget wrap(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StepProgress(step: 2, total: 5),
          const SizedBox(height: 8),
          AppSegmented<int>(
            segments: const [
              AppSegment(value: 0, label: 'Day'),
              AppSegment(value: 1, label: 'Week'),
              AppSegment(value: 2, label: 'Month'),
            ],
            value: 1,
            onChanged: (_) {},
          ),
          AppRadioRow(
            title: 'Earth',
            subtitle: 'Warm tones',
            selected: true,
            onTap: () {},
          ),
          AppRadioRow(title: 'Ocean', selected: false, onTap: () {}),
          AppRadioRow(
            title: 'Forest',
            selected: true,
            readOnly: true,
            onTap: () {},
          ),
          AppCheckboxRow(title: 'Monday', checked: true, onTap: () {}),
          AppCheckboxRow(title: 'Tuesday', checked: false, onTap: () {}),
          SettingsToggleRow(
            icon: AppIcons.settings,
            badgeColor: p.badgeBlue,
            title: 'Notifications',
            subtitle: 'Alerts before you leave',
            value: true,
            onChanged: (_) {},
          ),
          SettingsToggleRow(title: 'Sounds', value: false, onChanged: (_) {}),
          const SizedBox(height: 8),
          const AppField(label: 'Name', hint: 'Your name'),
          const SizedBox(height: 8),
          const AppField(label: 'Email', errorText: 'Enter a valid email'),
          const SizedBox(height: 8),
          const AppField(label: 'Search', hint: 'Find a place', loading: true),
          SuggestionRow(
            main: 'Central Park',
            secondary: 'New York, NY',
            onTap: () {},
          ),
          wrap([
            AppChip(label: 'Work', selected: true, onSelected: (_) {}),
            AppChip(label: 'Home', selected: false, onSelected: (_) {}),
            AppChip(
              label: 'Gym',
              icon: AppIcons.success,
              selected: true,
              onSelected: (_) {},
            ),
          ]),
          wrap([
            PlacePill(icon: AppIcons.placeHouse, label: 'Home', onTap: () {}),
            AddPinPill(onTap: () {}),
            TorchButton(on: true, onChanged: (_) {}),
            TorchButton(on: false, onChanged: (_) {}),
          ]),
          wrap([
            const RoleChip(role: GroupRole.owner),
            const RoleChip(role: GroupRole.editor),
            const RoleChip(role: GroupRole.viewer),
            const AvatarInitial(initial: 'émile'),
            const AvatarInitial(initial: 'k', size: 36),
          ]),
          const SizedBox(height: 8),
          IconPickerGrid(
            groupLabel: 'Place icon',
            selectedKey: 'coffee',
            onChanged: (_) {},
          ),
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
        'controls gallery ${brightness.name} $scale matches golden',
        (tester) async {
          await pumpUi(
            tester,
            _gallery(),
            brightness: brightness,
            textScale: scale,
            size: const Size(393, 1560),
            center: false,
          );
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile(
              'goldens/controls_${brightness.name}_${scale.toStringAsFixed(1)}.png',
            ),
          );
        },
        tags: ['golden'],
        skip: !isGoldenPlatform,
      );
    }
  }
}
