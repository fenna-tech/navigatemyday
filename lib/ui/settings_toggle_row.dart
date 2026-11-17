import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_switch.dart';
import 'package:navigatemyday/ui/setting_badge.dart';

/// v2 `settings/row-toggle` (Figma 131:798). Badge, title/subtitle and an
/// [AppSwitch]; the whole row toggles. One semantics node.
class SettingsToggleRow extends StatelessWidget {
  const SettingsToggleRow({
    super.key,
    this.icon,
    this.badgeColor,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final AppIcon? icon;
  final Color? badgeColor;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final onChanged = this.onChanged;
    final VoidCallback? toggle = onChanged == null
        ? null
        : () => onChanged(!value);
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowSetting),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            if (icon != null && badgeColor != null) ...[
              SettingBadge(icon: icon!, color: badgeColor!),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.rowTitle(palette),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppFontSize.callout,
                        color: palette.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            ExcludeSemantics(
              child: AppSwitch(value: value, onChanged: onChanged),
            ),
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        enabled: onChanged != null,
        label: title,
        onTap: toggle,
        child: Stack(
          children: [
            content,
            // Row-wide tap area on top of the content (switch included): a tap
            // anywhere, even on the switch, toggles through the row.
            Positioned.fill(
              child: AppPressable(
                onPressed: toggle,
                scaleOnPress: false,
                child: const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
