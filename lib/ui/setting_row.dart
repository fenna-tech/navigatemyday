import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/setting_badge.dart';

/// Text scale at which the value moves under the title (spec 1.5).
const double _stackScale = 1.3;

/// v2 `row/setting` (Figma 121:272, V-SET-1). Badge, title, optional value
/// and chevron; the value moves under the title at text scale >= 1.3.
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.icon,
    required this.badgeColor,
    required this.title,
    this.value,
    this.onTap,
  });

  final AppIcon icon;
  final Color badgeColor;
  final String title;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= _stackScale;
    final valueStyle = TextStyle(
      fontSize: AppFontSize.callout,
      color: palette.mutedForeground,
    );
    final titleText = Text(
      title,
      style: AppTextStyles.rowTitle(palette),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );

    final Widget textArea;
    if (value == null) {
      textArea = Align(
        alignment: AlignmentDirectional.centerStart,
        child: titleText,
      );
    } else if (stacked) {
      textArea = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          titleText,
          Text(
            value!,
            style: valueStyle,
            textAlign: TextAlign.start,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    } else {
      textArea = Row(
        children: [
          Expanded(child: titleText),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value!,
              style: valueStyle,
              textAlign: TextAlign.end,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    return MergeSemantics(
      child: Semantics(
        button: true,
        onTap: onTap,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            splashFactory: NoSplash.splashFactory,
            excludeFromSemantics: true,
            overlayColor: WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.pressed) ||
                      states.contains(WidgetState.hovered) ||
                      states.contains(WidgetState.focused)
                  ? appPressedOverlay(context)
                  : Colors.transparent,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.rowSetting),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    SettingBadge(icon: icon, color: badgeColor),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: textArea),
                    const SizedBox(width: AppSpacing.xs),
                    ExcludeSemantics(
                      child: Transform.flip(
                        flipX: isRtl,
                        child: Icon(
                          AppIcons.chevronForward.regular,
                          size: AppSizes.iconMd,
                          color: palette.mutedForeground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
