import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// Pressed overlay color per V-SYS-10: scrim@pressedLight (light),
/// onAccent@pressedDark (dark).
Color appPressedOverlay(BuildContext context) {
  final palette = context.palette;
  return Theme.of(context).brightness == Brightness.dark
      ? palette.onAccent.withValues(alpha: AppOpacity.pressedDark)
      : palette.scrim.withValues(alpha: AppOpacity.pressedLight);
}

/// Shared press feedback (V-SYS-10, V-GLB-8): overlay plus a scale to
/// [AppMotion.pressScale]. Adds no semantics (the InkWell is excluded), so
/// callers must provide `Semantics(button: true, onTap: ...)`.
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.child,
    required this.onPressed,
    this.borderRadius,
    this.scaleOnPress = true,
    this.focusNode,
    this.autofocus = false,
    this.showFocusRing = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final BorderRadius? borderRadius;
  final bool scaleOnPress;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Draws the keyboard/switch focus ring (A11Y-GLB-11). Never shown for touch.
  final bool showFocusRing;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _pressed = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_onHighlightMode);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onHighlightMode);
    super.dispose();
  }

  void _onHighlightMode(FocusHighlightMode mode) {
    if (mounted && _focused) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final overlay = appPressedOverlay(context);
    final enabled = widget.onPressed != null;
    final canScale =
        enabled &&
        widget.scaleOnPress &&
        !MediaQuery.disableAnimationsOf(context);
    final radius = widget.borderRadius ?? BorderRadius.zero;
    final showRing =
        widget.showFocusRing &&
        enabled &&
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return AnimatedScale(
      scale: canScale && _pressed ? AppMotion.pressScale : 1,
      duration: AppMotion.fast,
      curve: Curves.easeOut,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: widget.onPressed,
                onHighlightChanged: (value) {
                  if (_pressed != value) setState(() => _pressed = value);
                },
                onFocusChange: (value) {
                  if (_focused != value) setState(() => _focused = value);
                },
                focusNode: widget.focusNode,
                autofocus: widget.autofocus,
                splashFactory: NoSplash.splashFactory,
                customBorder: RoundedRectangleBorder(borderRadius: radius),
                excludeFromSemantics: true,
                overlayColor: WidgetStateProperty.resolveWith(
                  (states) =>
                      states.contains(WidgetState.pressed) ||
                          states.contains(WidgetState.hovered) ||
                          states.contains(WidgetState.focused)
                      ? overlay
                      : Colors.transparent,
                ),
              ),
            ),
          ),
          if (showRing)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _FocusRingPainter(
                      radius: radius,
                      ringColor: context.palette.primary,
                      gapColor: context.palette.surface,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Paints the gap then the ring outside the child's bounds; no layout impact.
class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter({
    required this.radius,
    required this.ringColor,
    required this.gapColor,
  });

  final BorderRadius radius;
  final Color ringColor;
  final Color gapColor;

  @override
  void paint(Canvas canvas, Size size) {
    final base = radius.toRRect(Offset.zero & size);
    const gap = AppStroke.focusGap;
    const ring = AppStroke.focusRing;
    canvas.drawRRect(
      base.inflate(gap / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = gap
        ..color = gapColor,
    );
    canvas.drawRRect(
      base.inflate(gap + ring / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring
        ..color = ringColor,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter old) =>
      old.radius != radius ||
      old.ringColor != ringColor ||
      old.gapColor != gapColor;
}
