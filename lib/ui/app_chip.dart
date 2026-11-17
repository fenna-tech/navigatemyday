import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// v2 `chip` (Figma 119:42): a selectable filter chip.
///
/// The visual is 36 dp high inside a 48 dp hit box; the label wraps at large
/// text. [onSelected] null disables the chip.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    this.disabledHint,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final AppIcon? icon;

  /// Spoken hint explaining why the chip is disabled (D-5.2).
  final String? disabledHint;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onSelected != null;
    final fill = selected ? palette.primaryFill : palette.surface;
    final content = selected ? palette.primaryForeground : palette.foreground;
    final radius = BorderRadius.circular(AppRadius.md);
    void toggle() => onSelected?.call(!selected);

    final visual = AppPressable(
      onPressed: enabled ? toggle : null,
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: selected
              ? null
              : Border.all(
                  color: palette.borderStrong,
                  width: AppStroke.hairline,
                ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.minTapTarget - AppSpacing.md,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon!.resolve(active: selected),
                    size: AppSizes.iconMd,
                    color: content,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: AppFontSize.subhead,
                      fontWeight: FontWeight.w600,
                      color: content,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      hint: enabled ? null : disabledHint,
      onTap: enabled ? toggle : null,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : AppOpacity.disabled,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? toggle : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minTapTarget,
                minWidth: AppSizes.minTapTarget,
              ),
              child: Center(widthFactor: 1, heightFactor: 1, child: visual),
            ),
          ),
        ),
      ),
    );
  }
}
