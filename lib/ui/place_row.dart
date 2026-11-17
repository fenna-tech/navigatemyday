import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/pin_button.dart';

/// v2 `row/place` (Figma 121:254). The body is one button node; the pin
/// stays its own node.
class PlaceRow extends StatelessWidget {
  const PlaceRow({
    super.key,
    required this.icon,
    required this.name,
    this.address,
    required this.pinned,
    this.onPinChanged,
    this.onTap,
    this.semanticLabel,
    this.limitLines = false,
  });

  final AppIcon icon;
  final String name;
  final String? address;
  final bool pinned;
  final ValueChanged<bool>? onPinChanged;
  final VoidCallback? onTap;

  /// Spoken label of the body node; replaces the merged name and address.
  final String? semanticLabel;

  /// Limits name and address to 1 line (ellipsis), or 2 lines at text scale
  /// >= 1.3 (A11Y-PL-14). Off: unbounded, as before.
  final bool limitLines;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final int? maxLines = limitLines
        ? (MediaQuery.textScalerOf(context).scale(1) >= 1.3 ? 2 : 1)
        : null;
    final overflow = limitLines ? TextOverflow.ellipsis : null;
    final body = Row(
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: SizedBox(
              width: AppSizes.avatarLarge,
              height: AppSizes.avatarLarge,
              child: Center(
                child: Icon(
                  icon.regular,
                  size: AppSizes.iconMd,
                  color: palette.primary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: maxLines,
                overflow: overflow,
                style: AppTextStyles.rowTitle(palette),
              ),
              if (address != null)
                Text(
                  address!,
                  maxLines: maxLines,
                  overflow: overflow,
                  style: TextStyle(
                    fontSize: AppFontSize.callout,
                    color: palette.mutedForeground,
                  ),
                ),
            ],
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: AppSpacing.xs),
          ExcludeSemantics(
            child: Icon(
              AppIcons.chevronForward.regular,
              size: AppSizes.iconMd,
              color: palette.mutedForeground,
            ),
          ),
        ],
      ],
    );

    final pressable = AppPressable(
      onPressed: onTap,
      scaleOnPress: false,
      ringInside: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowPlace),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: body,
        ),
      ),
    );

    final bodyNode = semanticLabel == null
        ? MergeSemantics(
            child: Semantics(
              button: onTap != null,
              onTap: onTap,
              child: pressable,
            ),
          )
        : Semantics(
            button: onTap != null,
            onTap: onTap,
            label: semanticLabel,
            excludeSemantics: true,
            child: pressable,
          );

    if (onPinChanged == null) return bodyNode;
    return Row(
      children: [
        Expanded(child: bodyNode),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
          child: PinButton(
            pinned: pinned,
            onChanged: onPinChanged,
            placeName: name,
          ),
        ),
      ],
    );
  }
}
