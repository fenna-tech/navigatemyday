import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    required this.semanticTitle,
    this.onDismiss,
    this.showGrabber = true,
    this.header,
  });

  final Widget child;

  /// Accessible name of the sheet (names the route for screen readers).
  final String semanticTitle;

  /// Called on Escape and the screen-reader dismiss gesture. Defaults to
  /// `Navigator.maybePop`.
  final VoidCallback? onDismiss;
  final bool showGrabber;

  /// Pinned above the scrolling [child] (after the grabber), e.g. an editor's
  /// Cancel / title / Save row. Null keeps the whole sheet scrolling.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    final bottomInset = math.max(
      0.0,
      MediaQuery.viewPaddingOf(context).bottom -
          MediaQuery.viewInsetsOf(context).bottom,
    );
    void dismiss() => (onDismiss ?? () => Navigator.maybePop(context))();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): dismiss},
        // Holds focus inside the sheet from the first frame so Escape reaches
        // the shortcut above without a Tab first.
        child: _SheetFocusHolder(
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: semanticTitle,
            onDismiss: dismiss,
            child: FocusTraversalGroup(
              policy: ReadingOrderTraversalPolicy(),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: const BorderRadiusDirectional.vertical(
                      top: Radius.circular(AppRadius.sheet),
                    ),
                  ),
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
                      if (header case final pinned?)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSpacing.xl,
                            top: AppSpacing.xl,
                            end: AppSpacing.xl,
                          ),
                          child: pinned,
                        ),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: header == null
                                ? EdgeInsetsDirectional.fromSTEB(
                                    AppSpacing.xl,
                                    AppSpacing.xl,
                                    AppSpacing.xl,
                                    AppSpacing.xl + bottomInset,
                                  )
                                : EdgeInsetsDirectional.only(
                                    start: AppSpacing.xl,
                                    end: AppSpacing.xl,
                                    bottom: AppSpacing.xl + bottomInset,
                                  ),
                            child: child,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Takes focus for the sheet once it is built, unless something inside it
/// already took it (e.g. an autofocus field), so key events such as Escape
/// reach the sheet's shortcuts without a Tab. The node is not traversable,
/// adds no semantics and draws nothing, so no control gets focus or a ring.
class _SheetFocusHolder extends StatefulWidget {
  const _SheetFocusHolder({required this.child});

  final Widget child;

  @override
  State<_SheetFocusHolder> createState() => _SheetFocusHolderState();
}

class _SheetFocusHolderState extends State<_SheetFocusHolder> {
  final FocusNode _node = FocusNode(
    debugLabel: 'SheetContainer',
    skipTraversal: true,
  );

  @override
  void initState() {
    super.initState();
    // Descendant autofocus requests are applied in a microtask queued during
    // the first build; queue ours after them so they win.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => scheduleMicrotask(() {
        if (mounted && !_node.hasFocus) _node.requestFocus();
      }),
    );
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, includeSemantics: false, child: widget.child);
}

/// Shows a v2 sheet. The [builder] should return a [SheetContainer].
///
/// With Reduce Motion enabled the sheet fades in at the bottom instead of
/// sliding. Returns null when dismissed by scrim, swipe or back. When the route
/// completes, focus returns to [returnFocusTo] if it can take focus.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
  FocusNode? returnFocusTo,
}) async {
  try {
    return await _showAppSheetRoute<T>(
      context,
      builder: builder,
      isDismissible: isDismissible,
    );
  } finally {
    if (returnFocusTo != null && returnFocusTo.canRequestFocus) {
      returnFocusTo.requestFocus();
    }
  }
}

Future<T?> _showAppSheetRoute<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  required bool isDismissible,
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
    useRootNavigator: true,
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
