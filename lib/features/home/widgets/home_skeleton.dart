import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';

/// Loading placeholder of Home's body (V-HOME-12, V-SYS-10): a hero block and
/// two row blocks, static, with the loaded hero and row geometry. The pinned
/// row skeleton joins in R4-2. The page gates it with `AppLoadingSwitcher`
/// (shown after 150 ms, kept for at least 300 ms).
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSkeleton(kind: AppSkeletonKind.hero),
        SizedBox(height: AppSpacing.lg),
        AppSkeleton(kind: AppSkeletonKind.row),
        SizedBox(height: AppSpacing.sm),
        AppSkeleton(kind: AppSkeletonKind.row),
      ],
    );
  }
}
