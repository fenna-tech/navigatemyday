import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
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
  });

  final Widget child;
  final VoidCallback? onPressed;
  final BorderRadius? borderRadius;
  final bool scaleOnPress;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final overlay = appPressedOverlay(context);
    final enabled = widget.onPressed != null;
    final canScale =
        enabled &&
        widget.scaleOnPress &&
        !MediaQuery.disableAnimationsOf(context);
    final radius = widget.borderRadius ?? BorderRadius.zero;
    return AnimatedScale(
      scale: canScale && _pressed ? AppMotion.pressScale : 1,
      duration: AppMotion.fast,
      curve: Curves.easeOut,
      child: Stack(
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
        ],
      ),
    );
  }
}
