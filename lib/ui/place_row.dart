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
  });

  final AppIcon icon;
  final String name;
  final String? address;
  final bool pinned;
  final ValueChanged<bool>? onPinChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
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
                style: AppTextStyles.rowTitle(palette),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (address != null)
                Text(
                  address!,
                  style: TextStyle(
                    fontSize: AppFontSize.callout,
                    color: palette.mutedForeground,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        if (onTap != null) ...[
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
      ],
    );

    final bodyNode = MergeSemantics(
      child: Semantics(
        button: onTap != null,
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
              constraints: const BoxConstraints(minHeight: AppSizes.rowPlace),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: body,
              ),
            ),
          ),
        ),
      ),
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
