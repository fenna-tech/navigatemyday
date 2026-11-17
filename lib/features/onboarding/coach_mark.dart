import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_button.dart';

/// The one-time Home coach mark (Figma 124:969, V-ONB-9): a dark bubble with a
/// pointer towards the nav pill, "Tap anywhere to bring it back", a hint and a
/// "Got it" button.
///
/// Purely visual: [CoachMarkHost] decides when it shows, positions it and
/// handles every dismissal. The bubble is a semantics container, not a live
/// region (V-ONB-16); the pointer is decorative.
class CoachMark extends StatelessWidget {
  const CoachMark({super.key, required this.onDismiss});

  /// "Got it" was activated.
  final VoidCallback onDismiss;

  /// Widest the bubble gets; it wraps its text at large text sizes.
  static const double maxWidth = 320;

  /// Pointer triangle size.
  static const double _pointerWidth = AppSpacing.lg;
  static const double _pointerHeight = AppSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final onBubble = palette.background;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxWidth),
      child: Semantics(
        container: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.foreground,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: [
                  BoxShadow(
                    // No dedicated shadow-opacity token exists yet; reuses the
                    // pressed-light alpha, as the toast does.
                    color: palette.shadow.withValues(
                      alpha: AppOpacity.pressedLight,
                    ),
                    blurRadius: AppSpacing.lg,
                    offset: const Offset(0, AppSpacing.xs),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.coachMarkTitle,
                      style: TextStyle(
                        fontSize: AppFontSize.body,
                        fontWeight: FontWeight.w600,
                        color: onBubble,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.coachMarkHint,
                      style: TextStyle(
                        fontSize: AppFontSize.subhead,
                        color: onBubble,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // The secondary kind carries its own fill and text pair, so
                    // it reads on the dark bubble in every palette. Its height
                    // is at least the 48 dp target (A11Y-ONB-9).
                    AppButton(
                      label: l10n.coachMarkGotIt,
                      kind: AppButtonKind.secondary,
                      expand: true,
                      onPressed: onDismiss,
                    ),
                  ],
                ),
              ),
            ),
            ExcludeSemantics(
              child: CustomPaint(
                size: const Size(_pointerWidth, _pointerHeight),
                painter: _PointerPainter(color: palette.foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A downward triangle, as wide as [CoachMark._pointerWidth].
class _PointerPainter extends CustomPainter {
  const _PointerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.color != color;
}
