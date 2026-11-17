import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// Shared body of `row/radio` and `row/checkbox` (Figma 119:16, 119:31).
/// Used by [AppRadioRow] and `AppCheckboxRow`; not meant for direct use.
class AppChoiceRowBase extends StatelessWidget {
  const AppChoiceRowBase({
    super.key,
    required this.title,
    required this.subtitle,
    required this.checked,
    required this.onTap,
    required this.leading,
    required this.readOnly,
    required this.onGlyph,
    required this.exclusiveGroup,
  });

  final String title;
  final String? subtitle;
  final bool checked;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool readOnly;

  /// Glyph shown when [checked].
  final AppIcon onGlyph;

  /// True for radios (`inMutuallyExclusiveGroup`).
  final bool exclusiveGroup;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final enabled = onTap != null;
    final glyph = checked
        ? Icon(onGlyph.fill, size: AppSizes.iconLg, color: palette.primary)
        : Icon(
            AppIcons.radioOff.regular,
            size: AppSizes.iconLg,
            color: palette.borderStrong,
          );

    Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowSetting),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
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
            if (readOnly) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(
                AppIcons.readOnly.regular,
                size: AppSizes.iconSm,
                color: palette.mutedForeground,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                l10n.uiReadOnly,
                style: TextStyle(
                  fontSize: AppFontSize.caption,
                  color: palette.mutedForeground,
                ),
              ),
            ],
            const SizedBox(width: AppSpacing.md),
            glyph,
          ],
        ),
      ),
    );

    row = Stack(
      children: [
        row,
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
    );

    row = MergeSemantics(
      child: Semantics(
        checked: checked,
        inMutuallyExclusiveGroup: exclusiveGroup ? true : null,
        enabled: enabled,
        onTap: onTap,
        child: row,
      ),
    );
    return enabled ? row : Opacity(opacity: AppOpacity.disabled, child: row);
  }
}

/// v2 `row/radio` (Figma 119:16). One selectable option in a single-choice
/// list; optional [leading] (logo or `ColorDot`) and a read-only lock.
class AppRadioRow extends StatelessWidget {
  const AppRadioRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
    this.leading,
    this.readOnly = false,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return AppChoiceRowBase(
      title: title,
      subtitle: subtitle,
      checked: selected,
      onTap: onTap,
      leading: leading,
      readOnly: readOnly,
      onGlyph: AppIcons.radioOn,
      exclusiveGroup: true,
    );
  }
}
