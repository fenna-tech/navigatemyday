import 'package:flutter/animation.dart';

/// Animation durations and curves. See `docs/design/v2/spec.md` section 1.3.
abstract final class AppMotion {
  /// Fast transition (legacy).
  static const Duration fast = Duration(milliseconds: 150);

  /// Medium transition.
  static const Duration medium = Duration(milliseconds: 200);

  /// Slow transition.
  static const Duration slow = Duration(milliseconds: 300);

  /// Standard easing curve.
  static const Curve standard = Cubic(0.2, 0, 0, 1);

  /// Exit easing curve.
  static const Curve exit = Curves.easeOut;

  /// Toast display duration (V-SYS-6).
  static const Duration toast = Duration(seconds: 3);

  /// Toast display duration when the toast has an action (V-SYS-6).
  static const Duration toastAction = Duration(seconds: 5);

  /// Error toast display duration (V-SYS-6).
  static const Duration toastError = Duration(seconds: 5);

  /// Idle time before the nav pill auto-hides (V-NAV-10).
  static const Duration pillIdle = Duration(seconds: 5);

  /// Window in which an action can be undone (V-SYS-2).
  static const Duration undoWindow = Duration(seconds: 5);

  /// Delay before a skeleton appears (V-SYS-10).
  static const Duration skeletonDelay = Duration(milliseconds: 150);

  /// Minimum time a skeleton stays visible once shown (V-SYS-10).
  static const Duration skeletonMinShow = Duration(milliseconds: 300);

  /// Same announcement within this window is dropped (a11y D-2).
  static const Duration announceDedupe = Duration(seconds: 1);

  /// Delay for announcements sent after a route pop (a11y D-2).
  static const Duration announceAfterPop = Duration(milliseconds: 400);

  /// Scale applied to a control while pressed (V-SYS-10).
  static const double pressScale = 0.96;
}
