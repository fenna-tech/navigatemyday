import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// v2 `pill/place` (Figma 121:139): a saved-place shortcut pill.
///
/// Visual is at least [AppSizes.chipPlace] high inside a 48 dp hit box and
/// grows taller at large text.
class PlacePill extends StatelessWidget {
  const PlacePill({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.semanticLabel,
    this.focusNode,
  });

  final AppIcon icon;
  final String label;
  final VoidCallback? onTap;

  /// Spoken label; defaults to [label].
  final String? semanticLabel;

  /// Focus node of the pill's press target (e.g. to return focus to it).
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return _PillShell(
      label: label,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      onTap: onTap,
      fill: palette.surface,
      outline: palette.border,
      iconData: icon.regular,
      iconColor: palette.primary,
      labelColor: palette.foreground,
    );
  }
}

/// v2 `pill/add-pin` (Figma 121:152): the "Pin" pill that adds a place.
class AddPinPill extends StatelessWidget {
  const AddPinPill({
    super.key,
    required this.onTap,
    this.semanticLabel,
    this.focusNode,
  });

  final VoidCallback? onTap;

  /// Spoken label; defaults to the visible "Pin" label.
  final String? semanticLabel;

  /// Focus node of the pill's press target (e.g. to return focus to it).
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return _PillShell(
      label: AppLocalizations.of(context).uiAddPin,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      onTap: onTap,
      fill: palette.primarySoft,
      outline: null,
      iconData: AppIcons.add.regular,
      iconColor: palette.primarySoftForeground,
      labelColor: palette.primarySoftForeground,
    );
  }
}

class _PillShell extends StatelessWidget {
  const _PillShell({
    required this.label,
    required this.semanticLabel,
    required this.focusNode,
    required this.onTap,
    required this.fill,
    required this.outline,
    required this.iconData,
    required this.iconColor,
    required this.labelColor,
  });

  final String label;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final Color fill;
  final Color? outline;
  final IconData iconData;
  final Color iconColor;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final radius = BorderRadius.circular(AppRadius.pill);
    final visual = AppPressable(
      onPressed: onTap,
      focusNode: focusNode,
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: outline == null
              ? null
              : Border.all(color: outline!, width: AppStroke.hairline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.chipPlace),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.lg,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(iconData, size: AppSizes.iconMd, color: iconColor),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: AppFontSize.callout,
                      fontWeight: FontWeight.w600,
                      color: labelColor,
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
      enabled: enabled,
      label: semanticLabel ?? label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : AppOpacity.disabled,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minTapTarget,
              ),
              child: Center(widthFactor: 1, heightFactor: 1, child: visual),
            ),
          ),
        ),
      ),
    );
  }
}
