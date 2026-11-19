import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

enum _HeroVariant { stop, empty }

/// v2 `hero/next-stop` (Figma states default / updating / empty).
///
/// [HeroNextStop.stop] shows the next stop (V-HOME-6, V-HOME-7, V-HOME-8);
/// [HeroNextStop.empty] is the all-clear state (V-HOME-10). The caller passes
/// every string (no l10n here). Text wraps at large scale (V-HOME-16); colors
/// come from `primaryFill`/`primaryForeground`/`heroButton*` so dark adapts
/// (V-HOME-17). Semantics follow V-HOME-18, A11Y-HOME-5/6/9.
class HeroNextStop extends StatelessWidget {
  const HeroNextStop.stop({
    super.key,
    required String this.overline,
    required AppIcon this.modeIcon,
    this.etaChipLabel,
    required String this.headline,
    required this.title,
    required String this.metadata,
    this.etaLine,
    this.hint,
    this.updating = false,
    this.updatingText,
    this.updatingSemanticLabel,
    required String this.semanticLabel,
    required String this.directionsLabel,
    required String this.directionsSemanticLabel,
    required VoidCallback this.onDirections,
    this.onTap,
    this.directionsFocusNode,
  }) : _variant = _HeroVariant.stop,
       body = null,
       primaryLabel = null,
       onPrimary = null,
       secondaryLabel = null,
       onSecondary = null;

  const HeroNextStop.empty({
    super.key,
    required this.title,
    required String this.body,
    required String this.primaryLabel,
    required VoidCallback this.onPrimary,
    required String this.secondaryLabel,
    required VoidCallback this.onSecondary,
  }) : _variant = _HeroVariant.empty,
       overline = null,
       modeIcon = null,
       etaChipLabel = null,
       headline = null,
       metadata = null,
       etaLine = null,
       hint = null,
       updating = false,
       updatingText = null,
       updatingSemanticLabel = null,
       semanticLabel = null,
       directionsLabel = null,
       directionsSemanticLabel = null,
       onDirections = null,
       onTap = null,
       directionsFocusNode = null;

  final _HeroVariant _variant;
  final String? overline;
  final AppIcon? modeIcon;
  final String? etaChipLabel;
  final String? headline;
  final String title;
  final String? metadata;
  final String? etaLine;

  /// Plain line in the ETA slot when there is no travel time (B9-R3).
  final String? hint;
  final bool updating;
  final String? updatingText;
  final String? updatingSemanticLabel;
  final String? semanticLabel;
  final String? directionsLabel;
  final String? directionsSemanticLabel;
  final VoidCallback? onDirections;
  final VoidCallback? onTap;

  /// Focus node of the Directions button (focus return after the sheet).
  final FocusNode? directionsFocusNode;
  final String? body;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.primaryFill,
        borderRadius: BorderRadius.circular(AppRadius.xxl),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: _variant == _HeroVariant.stop
            ? _buildStop(context)
            : _buildEmpty(context),
      ),
    );
  }

  Widget _buildStop(BuildContext context) {
    final palette = context.palette;
    final fg = palette.primaryForeground;
    final wrapMeta = MediaQuery.textScalerOf(context).scale(1) >= 1.3;
    final hasChip = etaChipLabel != null;

    final overlineText = Text(
      overline!,
      style: AppTextStyles.sectionLabel(palette).copyWith(color: fg),
    );

    final chip = hasChip
        ? DecoratedBox(
            decoration: BoxDecoration(
              // VETO-3: scrim at 20% over primaryFill; no opacity token exists.
              color: palette.scrim.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(modeIcon!.regular, size: AppSizes.iconSm, color: fg),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      etaChipLabel!,
                      style: AppTextStyles.tabular(
                        TextStyle(
                          fontSize: AppFontSize.footnote,
                          fontWeight: FontWeight.w500,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        : null;

    final metaStyle = TextStyle(fontSize: AppFontSize.subhead, color: fg);

    final textBlock = Semantics(
      key: const ValueKey('hero-next-stop-text'),
      container: true,
      button: onTap != null,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: AppPressable(
        onPressed: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: overlineText),
                  if (chip != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(child: chip),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                headline!,
                style: AppTextStyles.tabular(
                  TextStyle(
                    fontSize: AppFontSize.display1,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                title,
                style: AppTextStyles.rowTitle(palette)
                    .copyWith(fontSize: AppFontSize.title3, color: fg),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Icon(
                      AppIcons.place.regular,
                      size: AppSizes.iconSm,
                      color: fg,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      metadata!,
                      style: AppTextStyles.tabular(metaStyle),
                      maxLines: wrapMeta ? null : 1,
                      overflow: wrapMeta
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    // The ETA line sits outside the merged text node so the spinner can be its
    // own node; its text is excluded because semanticLabel already reads it.
    final etaStyle = TextStyle(fontSize: AppFontSize.footnote, color: fg);
    final Widget etaRow;
    if (updating) {
      etaRow = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Semantics(
            label: updatingSemanticLabel,
            liveRegion: false,
            excludeSemantics: true,
            child: SizedBox(
              width: AppSizes.iconSm,
              height: AppSizes.iconSm,
              child: CircularProgressIndicator(
                strokeWidth: AppStroke.selected,
                color: fg,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: ExcludeSemantics(
              child: Text(updatingText ?? '', style: etaStyle),
            ),
          ),
        ],
      );
    } else if (etaLine != null) {
      etaRow = ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Icon(
                AppIcons.clock.regular,
                size: AppSizes.iconSm,
                color: fg,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(etaLine!, style: AppTextStyles.tabular(etaStyle)),
            ),
          ],
        ),
      );
    } else if (hint != null) {
      etaRow = ExcludeSemantics(child: Text(hint!, style: etaStyle));
    } else {
      etaRow = const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        textBlock,
        const SizedBox(height: AppSpacing.sm),
        etaRow,
        const SizedBox(height: AppSpacing.md),
        _HeroButton(
          label: directionsLabel!,
          semanticLabel: directionsSemanticLabel!,
          icon: AppIcons.navigation,
          onPressed: onDirections!,
          focusNode: directionsFocusNode,
        ),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final palette = context.palette;
    final fg = palette.primaryForeground;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTextStyles.sheetTitle(palette).copyWith(
              fontSize: AppFontSize.title2,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          body!,
          style: TextStyle(fontSize: AppFontSize.subhead, color: fg),
        ),
        const SizedBox(height: AppSpacing.lg),
        _HeroButton(
          label: primaryLabel!,
          semanticLabel: primaryLabel!,
          onPressed: onPrimary!,
        ),
        const SizedBox(height: AppSpacing.sm),
        _HeroButton(
          label: secondaryLabel!,
          semanticLabel: secondaryLabel!,
          onPressed: onSecondary!,
          outlined: true,
        ),
      ],
    );
  }
}

/// Full-width hero button: `heroButton` fill (or a transparent fill with a
/// `primaryForeground` outline), min height [AppSizes.buttonHeight] (52),
/// growing with text scale.
class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.icon,
    this.outlined = false,
    this.focusNode,
  });

  final FocusNode? focusNode;
  final String label;
  final String semanticLabel;
  final VoidCallback onPressed;
  final AppIcon? icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fg = outlined
        ? palette.primaryForeground
        : palette.heroButtonForeground;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      onTap: onPressed,
      excludeSemantics: true,
      child: AppPressable(
        onPressed: onPressed,
        focusNode: focusNode,
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: outlined ? Colors.transparent : palette.heroButton,
            borderRadius: radius,
            border: outlined
                ? Border.all(
                    color: palette.primaryForeground,
                    width: AppStroke.selected,
                  )
                : null,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon!.regular, size: AppSizes.iconMd, color: fg),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.buttonLabel.copyWith(color: fg),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
