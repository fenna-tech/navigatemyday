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
/// It adds no focus stop, no semantics node and no layout of its own. A group
/// of controls reveals whichever one takes focus, including moves between two
/// controls inside the same wrapper. Do not nest two of them: the inset would
/// be applied twice. R5/R6 lists (Places, Events) adopt it with the Home list.
///
/// Limits:
/// - Do not wrap a list that scrolls inside. A nested scrollable inside one
///   reveal is handled only by Flutter's default traversal `ensureVisible`
///   (focus traversal reveals the focused control in its own scrollables);
///   this widget then only adds the outer inset.
/// - The inset is added to the focused control's rect in the control's own
///   coordinate space, which assumes unscaled, unrotated descendants and a
///   non-reversed vertical viewport.
/// - The toast math assumes the bottom of the viewport is the bottom of the
///   `ToastHost` (the Home list runs full height under the pill).
class AppScrollReveal extends StatefulWidget {
  const AppScrollReveal({super.key, required this.child});

  final Widget child;

  @override
  State<AppScrollReveal> createState() => _AppScrollRevealState();
}

class _AppScrollRevealState extends State<AppScrollReveal> {
  final FocusNode _node = FocusNode(
    debugLabel: 'AppScrollReveal',
    canRequestFocus: false,
    skipTraversal: true,
  );

  /// The primary focus the last reveal was scheduled for; null while focus is
  /// outside this wrapper.
  FocusNode? _lastRevealed;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onPrimaryFocusChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onPrimaryFocusChanged);
    _node.dispose();
    super.dispose();
  }

  // The wrapper stays on the focus path while focus moves between its own
  // controls, so `onFocusChange` would not fire; watch the primary focus.
  void _onPrimaryFocusChanged() {
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null || identical(primary, _node) || !_node.hasFocus) {
      _lastRevealed = null;
      return;
    }
    if (identical(primary, _lastRevealed)) return;
    _lastRevealed = primary;
    _revealAfterFrame();
  }

  void _revealAfterFrame() {
    final binding = SchedulerBinding.instance;
    binding.addPostFrameCallback((_) {
      if (!mounted || !_node.hasFocus) return;
      final reveal = context.findRenderObject();
      final focused = FocusManager.instance.primaryFocus?.context
          ?.findRenderObject();
      if (reveal is! _RenderReveal ||
          focused == null ||
          !focused.attached ||
          (focused is RenderBox && !focused.hasSize) ||
          !_isInSubtree(focused, reveal)) {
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

  static bool _isInSubtree(RenderObject node, RenderObject root) {
    for (RenderObject? current = node; current != null;) {
      if (identical(current, root)) return true;
      current = current.parent;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return _RevealBox(
      clearance: NavPillClearance.of(context),
      toast: ToastController.maybeOf(context),
      reduceMotion: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
      child: Focus(
        focusNode: _node,
        includeSemantics: false,
        child: widget.child,
      ),
    );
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
