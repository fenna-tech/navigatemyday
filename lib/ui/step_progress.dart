import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// v2 `progress` (Figma 119:108). Segmented onboarding progress; one
/// semantics node "Step x of y".
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.total})
    : assert(step >= 1 && step <= total);

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: AppLocalizations.of(context).uiStepProgress(step, total),
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 1; i <= total; i++) ...[
              if (i > 1) const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: SizedBox(
                  height: AppSpacing.xs,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: i <= step ? palette.primary : palette.border,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
