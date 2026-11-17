import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';

/// Focus reveal for branch-root lists (A11Y-GLB-12, V-NAV-14, A11Y-NAV-8).
///
/// Wrap each row or control (or a group of controls) of a branch-root
/// scrollable in it. When keyboard, switch or accessibility focus moves to a
/// control inside, or a screen reader sends the semantic `showOnScreen`
/// action, the enclosing scrollable scrolls until the control sits above
/// [NavPillClearance] plus the height of a visible toast and an
/// [AppSpacing.sm] gap, not merely inside the viewport (WCAG 2.4.11 Focus Not
/// Obscured). The clearance is constant, so the result is the same while the
/// pill is auto-hidden.
///
/// It adds no focus stop, no semantics node and no layout of its own. Do not
/// nest two of them: the inset would be applied twice. R5/R6 lists (Places,
/// Events) adopt it with the Home list.
class AppScrollReveal extends StatelessWidget {
  const AppScrollReveal({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _RevealBox(
      clearance: NavPillClearance.of(context),
      toast: ToastController.maybeOf(context),
      reduceMotion: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
      child: Builder(
        builder: (context) => Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (hasFocus) {
            if (hasFocus) _revealAfterFrame(context);
          },
          child: child,
        ),
      ),
    );
  }

  static void _revealAfterFrame(BuildContext context) {
    final binding = SchedulerBinding.instance;
    binding.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final reveal = context.findAncestorRenderObjectOfType<_RenderReveal>();
      final focused = FocusManager.instance.primaryFocus?.context
          ?.findRenderObject();
      if (reveal == null ||
          focused == null ||
          !focused.attached ||
          (focused is RenderBox && !focused.hasSize)) {
        return;
      }
      reveal.showOnScreen(
        descendant: focused,
        duration: reveal.reduceMotion ? Duration.zero : AppMotion.medium,
        curve: AppMotion.standard,
      );
    });
    binding.ensureVisualUpdate();
  }
}

class _RevealBox extends SingleChildRenderObjectWidget {
  const _RevealBox({
    required this.clearance,
    required this.toast,
    required this.reduceMotion,
    required super.child,
  });

  final double clearance;
  final ToastController? toast;
  final bool reduceMotion;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReveal(clearance, toast, reduceMotion);

  @override
  void updateRenderObject(BuildContext context, _RenderReveal renderObject) {
    renderObject
      ..clearance = clearance
      ..toast = toast
      ..reduceMotion = reduceMotion;
  }
}

/// A proxy box that grows the rect it asks its scrollable to reveal by the
/// bottom inset, for focus and for the semantic `showOnScreen` action alike.
class _RenderReveal extends RenderProxyBox {
  _RenderReveal(this.clearance, this.toast, this.reduceMotion);

  double clearance;
  ToastController? toast;
  bool reduceMotion;

  /// [NavPillClearance], raised to sit above a visible toast (read now, so a
  /// toast shown after the last build is honored).
  double get bottomInset {
    final toast = this.toast;
    final height = toast?.visibleHeight ?? 0;
    if (toast == null || height <= 0) return clearance;
    return math.max(
      clearance,
      toast.visibleBottomOffset + height + AppSpacing.sm,
    );
  }

  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) {
    final base = rect ?? (descendant ?? this).paintBounds;
    final inset = bottomInset;
    super.showOnScreen(
      descendant: descendant,
      rect: inset > 0
          ? Rect.fromLTRB(base.left, base.top, base.right, base.bottom + inset)
          : base,
      duration: duration,
      curve: curve,
    );
  }
}
