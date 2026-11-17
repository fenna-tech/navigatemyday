import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// v2 settings icon badge: colored rounded square with a white icon.
class SettingBadge extends StatelessWidget {
  const SettingBadge({super.key, required this.icon, required this.color});

  final AppIcon icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: SizedBox(
          width: AppSizes.settingBadge,
          height: AppSizes.settingBadge,
          child: Center(
            child: Icon(
              icon.regular,
              size: AppSizes.iconMd,
              color: context.palette.onAccent,
            ),
          ),
        ),
      ),
    );
  }
}
