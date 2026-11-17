import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// v2 `row/suggestion` (Figma 132:1319). Search suggestion with a leading
/// icon, a main line and an optional secondary line.
class SuggestionRow extends StatelessWidget {
  const SuggestionRow({
    super.key,
    required this.main,
    this.secondary,
    required this.onTap,
    this.icon = AppIcons.place,
  });

  final String main;
  final String? secondary;
  final VoidCallback? onTap;
  final AppIcon icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final secondary = this.secondary;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    Widget glyph = Icon(
      icon.regular,
      size: AppSizes.iconMd,
      color: palette.mutedForeground,
    );
    if (icon.mirrorInRtl && isRtl) {
      glyph = Transform.flip(flipX: true, child: glyph);
    }
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        onTap: onTap,
        child: Stack(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.rowSetting),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    ExcludeSemantics(child: glyph),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            main,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppFontSize.body,
                              fontWeight: FontWeight.w500,
                              color: palette.foreground,
                            ),
                          ),
                          if (secondary != null)
                            Text(
                              secondary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: AppFontSize.subhead,
                                color: palette.mutedForeground,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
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
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
