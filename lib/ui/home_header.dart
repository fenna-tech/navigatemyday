import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// v2 `home/header` (Figma 121:114). Eyebrow over the date, Settings gear at
/// the trailing edge. No outer horizontal padding; the page applies it.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.eyebrow,
    required this.date,
    required this.dateSemanticLabel,
    required this.settingsLabel,
    required this.onSettings,
  });

  final String eyebrow;
  final String date;
  final String dateSemanticLabel;
  final String settingsLabel;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            container: true,
            label: dateSemanticLabel,
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: TextStyle(
                    fontSize: AppFontSize.callout,
                    fontWeight: FontWeight.w400,
                    color: palette.mutedForeground,
                  ),
                ),
                Text(date, style: AppTextStyles.largeTitle(palette)),
              ],
            ),
          ),
        ),
        Semantics(
          container: true,
          button: true,
          label: settingsLabel,
          onTap: onSettings,
          excludeSemantics: true,
          child: SizedBox(
            width: AppSizes.minTapTarget,
            height: AppSizes.minTapTarget,
            child: AppPressable(
              onPressed: onSettings,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: Center(
                child: Icon(
                  AppIcons.settings.regular,
                  size: AppSizes.iconLg,
                  color: palette.foreground,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
