import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_radio_group.dart';

/// Localized name of a place icon [key] (V-PL-12); unknown keys return [key].
String placeIconLabel(AppLocalizations l10n, String key) => switch (key) {
  'house' => l10n.uiPlaceIconHouse,
  'briefcase' => l10n.uiPlaceIconBriefcase,
  'graduation-cap' => l10n.uiPlaceIconGraduationCap,
  'barbell' => l10n.uiPlaceIconBarbell,
  'coffee' => l10n.uiPlaceIconCoffee,
  'first-aid' => l10n.uiPlaceIconFirstAid,
  'shopping-cart' => l10n.uiPlaceIconShoppingCart,
  'tree' => l10n.uiPlaceIconTree,
  'airplane' => l10n.uiPlaceIconAirplane,
  'fork-knife' => l10n.uiPlaceIconForkKnife,
  'heart' => l10n.uiPlaceIconHeart,
  'star' => l10n.uiPlaceIconStar,
  'church' => l10n.uiPlaceIconChurch,
  'book-open' => l10n.uiPlaceIconBookOpen,
  'baby' => l10n.uiPlaceIconBaby,
  'dog' => l10n.uiPlaceIconDog,
  _ => key,
};

/// v2 `picker/icon-cell` (Figma 132:1274): one place-icon button; fills its
/// grid slot's width.
class IconPickerCell extends StatelessWidget {
  const IconPickerCell({
    super.key,
    required this.iconKey,
    required this.selected,
    required this.onTap,
    this.hint,
  });

  final String iconKey;
  final bool selected;
  final VoidCallback? onTap;

  /// Spoken as the semantics hint (e.g. how to clear a selected cell).
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onTap != null;
    final radius = BorderRadius.circular(AppRadius.lg);
    final icon = AppIcons.placeIcon(iconKey);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      enabled: enabled,
      label: placeIconLabel(AppLocalizations.of(context), iconKey),
      hint: hint,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : AppOpacity.disabled,
          child: AppPressable(
            onPressed: onTap,
            borderRadius: radius,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? palette.primarySoft : palette.surface,
                borderRadius: radius,
                border: Border.all(
                  color: selected ? palette.primary : palette.borderStrong,
                  width: selected ? AppStroke.selected : AppStroke.hairline,
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.iconCell,
                  minWidth: AppSizes.minTapTarget,
                ),
                child: Center(
                  heightFactor: 1,
                  child: Icon(
                    icon.resolve(active: selected),
                    size: AppSizes.iconLg,
                    color: selected ? palette.primary : palette.foreground,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The 4 x 4 place-icon picker (V-PL-12). Tapping the selected cell clears the
/// selection (`onChanged(null)`, default map pin).
class IconPickerGrid extends StatelessWidget {
  const IconPickerGrid({
    super.key,
    required this.selectedKey,
    required this.onChanged,
    required this.groupLabel,
    this.clearHint,
  });

  /// Accessible name of the group (e.g. "Icon").
  final String groupLabel;

  /// Hint spoken on the selected cell (how to clear it); null for none.
  final String? clearHint;
  final String? selectedKey;
  final ValueChanged<String?> onChanged;

  static const int _columns = 4;

  @override
  Widget build(BuildContext context) {
    const keys = AppIcons.placeIconKeys;
    final rows = <Widget>[];
    for (var start = 0; start < keys.length; start += _columns) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.sm));
      final cells = <Widget>[];
      for (var i = start; i < start + _columns; i++) {
        if (cells.isNotEmpty) cells.add(const SizedBox(width: AppSpacing.sm));
        if (i >= keys.length) {
          cells.add(const Expanded(child: SizedBox.shrink()));
          continue;
        }
        final key = keys[i];
        final selected = key == selectedKey;
        cells.add(
          Expanded(
            child: IconPickerCell(
              iconKey: key,
              selected: selected,
              hint: selected ? clearHint : null,
              onTap: () => onChanged(selected ? null : key),
            ),
          ),
        );
      }
      rows.add(Row(children: cells));
    }
    return AppRadioGroup(
      label: groupLabel,
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }
}
