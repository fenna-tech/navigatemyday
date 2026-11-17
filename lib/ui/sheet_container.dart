import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// v2 `sheet/container` (Figma 119:136). Bottom-sheet surface with a grabber,
/// sheet-radius top corners, safe-area and keyboard padding. Scrolls when its
/// content is taller than 90 % of the screen.
class SheetContainer extends StatelessWidget {
  const SheetContainer({
    super.key,
    required this.child,
    this.showGrabber = true,
  });

  final Widget child;
  final bool showGrabber;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: const BorderRadiusDirectional.vertical(
              top: Radius.circular(AppRadius.sheet),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showGrabber)
                  ExcludeSemantics(
                    child: Center(
                      child: Container(
                        width: AppSizes.grabberWidth,
                        height: AppSizes.grabberHeight,
                        margin: const EdgeInsets.only(top: AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: palette.borderStrong,
                          borderRadius: BorderRadius.circular(
                            AppSizes.grabberHeight,
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.xl + bottomInset,
                  ),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows a v2 sheet. The [builder] should return a [SheetContainer].
///
/// With Reduce Motion enabled the sheet fades in at the bottom instead of
/// sliding. Returns null when dismissed by scrim, swipe or back.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
}) {
  final scrim = context.palette.scrim.withValues(alpha: AppOpacity.scrim);

  if (MediaQuery.disableAnimationsOf(context)) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: isDismissible,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: scrim,
      transitionDuration: AppMotion.fast,
      pageBuilder: (c, _, _) => Align(
        alignment: AlignmentDirectional.bottomCenter,
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(top: false, bottom: false, child: builder(c)),
        ),
      ),
      transitionBuilder: (c, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    builder: (c) => builder(c),
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: isDismissible,
    backgroundColor: Colors.transparent,
    barrierColor: scrim,
    elevation: 0,
    sheetAnimationStyle: AnimationStyle(
      duration: AppMotion.slow,
      reverseDuration: AppMotion.fast,
      curve: AppMotion.standard,
      reverseCurve: AppMotion.exit,
    ),
  );
}
