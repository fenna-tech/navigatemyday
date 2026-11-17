import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';

/// Bottom space a branch-root scrollable (and toasts and banners) must keep
/// free for the floating nav pill (V-NAV-14).
///
/// [extent] is constant whether the pill is shown or auto-hidden (V-NAV-13).
class NavPillClearance extends InheritedWidget {
  const NavPillClearance({
    super.key,
    required this.extent,
    required super.child,
  });

  /// Pill height + [AppSizes.navPillBottomGap] + bottom safe inset +
  /// [AppSpacing.lg]; see [compute].
  final double extent;

  /// The clearance of the nearest ancestor, or 0 when there is none.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavPillClearance>()?.extent ??
      0;

  /// The extent for a laid-out [pillHeight] and the [bottomInset] safe area.
  static double compute({
    required double pillHeight,
    required double bottomInset,
  }) => pillHeight + AppSizes.navPillBottomGap + bottomInset + AppSpacing.lg;

  @override
  bool updateShouldNotify(NavPillClearance oldWidget) =>
      extent != oldWidget.extent;
}
