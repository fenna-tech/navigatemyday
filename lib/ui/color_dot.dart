import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_sizes.dart';

/// v2 color dot: decorative 12 dp circle.
class ColorDot extends StatelessWidget {
  const ColorDot({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: const SizedBox(
          width: AppSizes.colorDot,
          height: AppSizes.colorDot,
        ),
      ),
    );
  }
}
