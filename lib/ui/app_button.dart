import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

enum AppButtonKind { primary, secondary, destructive, text }

/// v2 `btn` (Figma 117:88). Primary, secondary, destructive and text buttons
/// with an optional leading icon and a loading state.
///
/// Filled kinds (primary, secondary, destructive) lay out both the normal and
/// the loading content so the button keeps an identical size between states
/// (V-SYS-10). [AppButtonKind.text] sizes to its current state's content only
/// (label, or spinner + label while loading), so inline actions such as
/// "Retry" or "Undo" don't reserve space for the spinner.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.loading = false,
    this.leading,
    this.expand = false,
    this.disabledHint,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final bool loading;
  final AppIcon? leading;
  final bool expand;

  /// Spoken hint explaining why the button is disabled (D-5.2).
  final String? disabledHint;

  /// Optional focus node for the underlying pressable (focus return).
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final isText = kind == AppButtonKind.text;
    final (bg, fg) = switch (kind) {
      AppButtonKind.primary => (palette.primaryFill, palette.primaryForeground),
      AppButtonKind.secondary => (
        palette.primarySoft,
        palette.primarySoftForeground,
      ),
      AppButtonKind.destructive => (palette.error, palette.errorForeground),
      AppButtonKind.text => (Colors.transparent, palette.primary),
    };
    final radius = BorderRadius.circular(AppRadius.lg);

    final labelWidget = Flexible(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTextStyles.buttonLabel.copyWith(color: fg),
      ),
    );
    final gap = SizedBox(width: AppSpacing.sm);

    Widget row(List<Widget> children) => Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: children,
    );

    final normal = row([
      if (leading != null) ...[
        Icon(leading!.regular, size: AppSizes.iconMd, color: fg),
        gap,
      ],
      labelWidget,
    ]);
    final loadingContent = row([
      SizedBox(
        width: AppSizes.spinner,
        height: AppSizes.spinner,
        child: CircularProgressIndicator(
          strokeWidth: AppStroke.selected,
          color: fg,
        ),
      ),
      gap,
      labelWidget,
    ]);

    Widget hidden(Widget child, bool visible) => Visibility(
      visible: visible,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      // Stop the hidden branch's tickers (e.g. the idle spinner).
      child: TickerMode(enabled: visible, child: child),
    );

    final Widget content = isText
        ? (loading ? loadingContent : normal)
        : Stack(
            alignment: Alignment.center,
            children: [
              hidden(normal, !loading),
              hidden(loadingContent, loading),
            ],
          );

    Widget button = AppPressable(
      // Loading keeps focus and semantics enabled; the tap is a no-op (D-5.4).
      onPressed: loading ? () {} : onPressed,
      focusNode: focusNode,
      scaleOnPress: !loading,
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(color: bg, borderRadius: radius),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: isText ? AppSizes.minTapTarget : AppSizes.buttonHeight,
            minWidth: AppSizes.minTapTarget,
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: isText ? AppSpacing.md : AppSpacing.xl,
            ),
            child: Center(
              widthFactor: expand ? null : 1,
              heightFactor: 1,
              child: content,
            ),
          ),
        ),
      ),
    );

    if (onPressed == null && !loading) {
      button = Opacity(opacity: AppOpacity.disabled, child: button);
    }
    if (expand) button = SizedBox(width: double.infinity, child: button);

    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null || loading,
      onTap: loading ? () {} : onPressed,
      label: label,
      hint: onPressed == null && !loading ? disabledHint : null,
      value: loading ? l10n.uiLoading : null,
      child: ExcludeSemantics(child: button),
    );
  }
}
