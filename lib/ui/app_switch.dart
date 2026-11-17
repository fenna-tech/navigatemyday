import 'package:flutter/cupertino.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// v2 `toggle` (Figma 117:101). Native-sized switch centered in a 48 dp box.
/// Rows that contain it exclude its semantics and merge their own.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    Widget result = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSizes.minTapTarget,
        minHeight: AppSizes.minTapTarget,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: CupertinoSwitch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: palette.primaryFill,
          inactiveTrackColor: palette.borderStrong,
          // On state is not color-only (A11Y-SYS-7).
          thumbIcon: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Icon(
                    AppIcons.check.regular,
                    size: AppSizes.iconSm,
                    color: palette.primaryFill,
                  )
                : null,
          ),
        ),
      ),
    );
    if (semanticLabel != null) {
      result = MergeSemantics(
        child: Semantics(label: semanticLabel, child: result),
      );
    }
    return result;
  }
}
