import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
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
    this.disabledHint,
    this.focusNode,
    this.card = false,
  });

  final AppIcon? icon;
  final Color? badgeColor;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Spoken as the semantics hint only while the row is disabled.
  final String? disabledHint;

  /// Optional focus node of the row's pressable area, so a caller can return
  /// focus to the control (for example after a confirmation sheet).
  final FocusNode? focusNode;

  /// Draws the same surface and hairline outline as a [SettingRow] card, for
  /// toggles that sit between card rows (the Settings root, V-SET-13).
  final bool card;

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
                  Text(title, style: AppTextStyles.rowTitle(palette)),
                  if (subtitle != null)
                    Text(
                      subtitle!,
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
    final Widget row = MergeSemantics(
      child: Semantics(
        toggled: value,
        enabled: onChanged != null,
        hint: onChanged == null ? disabledHint : null,
        onTap: toggle,
        child: Stack(
          children: [
            content,
            // Row-wide tap area on top of the content (switch included): a tap
            // anywhere, even on the switch, toggles through the row.
            Positioned.fill(
              child: AppPressable(
                onPressed: toggle,
                focusNode: focusNode,
                scaleOnPress: false,
                ringInside: true,
                borderRadius: card ? BorderRadius.circular(AppRadius.md) : null,
                child: const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
    if (!card) return row;
    return DecoratedBox(
      key: const ValueKey('settings-toggle-row-card'),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.border, width: AppStroke.hairline),
      ),
      child: row,
    );
  }
}
