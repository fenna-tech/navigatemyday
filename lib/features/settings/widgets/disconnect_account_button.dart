import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// Destructive text button "Disconnect <source>" for a calendar account (R11-R15,
/// R11-R28). While [busy] it keeps its widget identity (pass a stable `key`,
/// `ValueKey('disconnect-<source>')`), shows a spinner with
/// "Disconnecting <source>…", and reads as disabled with the label without the
/// ellipsis for screen readers. Taps do nothing while busy.
///
/// [source] is the provider display name ("Google"). Stateless: the caller owns
/// the busy flag.
class DisconnectAccountButton extends StatelessWidget {
  const DisconnectAccountButton({
    super.key,
    required this.source,
    required this.busy,
    required this.onPressed,
  });

  final String source;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final radius = BorderRadius.circular(AppRadius.lg);

    final idleLabel = l10n.settingsDisconnectSource(source);
    final busyLabel = l10n.settingsDisconnectingSource(source);
    // The visible busy label ends in an ellipsis; the semantics label drops it
    // because VoiceOver reads the ellipsis inconsistently (A11Y-R11-7).
    final busyAnnounced = busyLabel.endsWith('…')
        ? busyLabel.substring(0, busyLabel.length - 1)
        : busyLabel;
    final label = busy ? busyLabel : idleLabel;
    final semanticsLabel = busy ? busyAnnounced : idleLabel;
    final lineHeight = AppTextStyles.rowLineHeight(
      MediaQuery.textScalerOf(context),
    );

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (busy) ...[
          SizedBox(
            width: AppSizes.spinner,
            height: AppSizes.spinner,
            child: CircularProgressIndicator(
              strokeWidth: AppStroke.selected,
              color: palette.error,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.buttonLabel.copyWith(
              height: lineHeight,
              color: palette.error,
            ),
          ),
        ),
      ],
    );

    // No full-width Align here: the keyed root shrink-wraps the button, so the
    // centre of the keyed box is the button itself (the parent column aligns it
    // to the start).
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
      child: Semantics(
        container: true,
        button: true,
        enabled: !busy,
        label: semanticsLabel,
        onTap: busy ? null : onPressed,
        excludeSemantics: true,
        child: AppPressable(
          onPressed: busy ? null : onPressed,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minTapTarget,
              minWidth: AppSizes.minTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.md,
              ),
              child: Center(widthFactor: 1, heightFactor: 1, child: content),
            ),
          ),
        ),
      ),
    );
  }
}
