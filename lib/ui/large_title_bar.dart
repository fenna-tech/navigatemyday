import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// v2 `nav/large-title` (Figma 119:129). Top row (back + actions) over a
/// wrapping large title. Not a sliver: place at the top of a scroll view.
class LargeTitleBar extends StatelessWidget {
  const LargeTitleBar({
    super.key,
    required this.title,
    this.onBack,
    this.actions = const [],
  });

  final String title;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          child: Row(
            children: [
              if (onBack != null)
                _BackButton(onBack: onBack!)
              else
                const SizedBox.shrink(),
              const Spacer(),
              ...actions,
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.lg,
            end: AppSpacing.lg,
            top: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.largeTitle(palette)),
          ),
        ),
      ],
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).uiBack,
      onTap: onBack,
      excludeSemantics: true,
      child: SizedBox(
        width: AppSizes.minTapTarget,
        height: AppSizes.minTapTarget,
        child: AppPressable(
          onPressed: onBack,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Center(
            child: Transform.flip(
              flipX: AppIcons.back.mirrorInRtl && isRtl,
              child: Icon(
                AppIcons.back.regular,
                size: AppSizes.iconLg,
                color: context.palette.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon action for [LargeTitleBar.actions]: 48x48 target, primary icon.
class LargeTitleBarAction extends StatelessWidget {
  const LargeTitleBarAction({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
  });

  final AppIcon icon;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      onTap: onPressed,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : AppOpacity.disabled,
        child: SizedBox(
          width: AppSizes.minTapTarget,
          height: AppSizes.minTapTarget,
          child: AppPressable(
            onPressed: onPressed,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Center(
              child: Transform.flip(
                flipX: icon.mirrorInRtl && isRtl,
                child: Icon(
                  icon.regular,
                  size: AppSizes.iconLg,
                  color: context.palette.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
