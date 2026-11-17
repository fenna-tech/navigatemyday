import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';

/// Loading placeholder of the Events list (V-EV-5, V-SYS-2): a day header line
/// and four event rows, static, with the loaded header and row geometry
/// (margin [AppSpacing.lg], header to row [AppSpacing.sm], rows
/// [AppSpacing.sm] apart). The page gates it with `AppLoadingSwitcher`, which
/// owns the 150 ms delay, the 300 ms minimum and the one "Loading events"
/// semantics node.
class EventsSkeleton extends StatelessWidget {
  const EventsSkeleton({super.key});

  static const int _rows = 4;
  static const double _headerWidthFactor = 0.4;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FractionallySizedBox(
            widthFactor: _headerWidthFactor,
            alignment: AlignmentDirectional.centerStart,
            child: AppSkeleton(kind: AppSkeletonKind.line),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < _rows; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            const AppSkeleton(kind: AppSkeletonKind.row),
          ],
        ],
      ),
    );
  }
}
