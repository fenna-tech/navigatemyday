import 'package:flutter/material.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// v2 `theme-card` (Figma 124:609). Previews the palette of [scheme] in
/// [brightness]; the card itself uses the current theme.
class ThemeCard extends StatelessWidget {
  const ThemeCard({
    super.key,
    required this.scheme,
    required this.brightness,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppColorScheme scheme;
  final Brightness brightness;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final preview = AppPalette.of(scheme, brightness);
    final radius = BorderRadius.circular(AppRadius.lg);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: radius,
        border: Border.all(
          color: selected ? palette.primary : palette.borderStrong,
          width: selected ? AppStroke.selected : AppStroke.hairline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: preview.background,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: SizedBox(
                      height: AppSizes.themeCardPreview,
                      width: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: preview.primaryFill,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                              child: const SizedBox(
                                width: AppSizes.iconXl,
                                height: AppSpacing.sm,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: preview.surface,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                              ),
                              child: const SizedBox(
                                width: double.infinity,
                                height: AppSizes.iconLg,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (selected)
                  PositionedDirectional(
                    top: AppSpacing.sm,
                    end: AppSpacing.sm,
                    child: ExcludeSemantics(
                      child: Icon(
                        AppIcons.success.fill,
                        size: AppSizes.iconSm,
                        color: palette.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ExcludeSemantics(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: AppFontSize.subhead,
                  fontWeight: FontWeight.w600,
                  color: palette.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      child: AppPressable(onPressed: onTap, borderRadius: radius, child: card),
    );
  }
}
