import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';

/// One option of an [AppSegmented].
class AppSegment<T> {
  const AppSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// v2 `segmented/4` and `segmented/3` (Figma 117:144, 117:181). Equal-width
/// segments; when a label does not fit on one line at the current text scale
/// and [stackWhenTight] is true, renders vertical [AppRadioRow]s (spec 1.5).
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.stackWhenTight = true,
  });

  final List<AppSegment<T>> segments;
  final T value;
  final ValueChanged<T>? onChanged;
  final bool stackWhenTight;

  TextStyle _labelStyle(Color color, FontWeight weight) => TextStyle(
    fontSize: AppFontSize.callout,
    fontWeight: weight,
    color: color,
  );

  bool _fits(BuildContext context, double maxWidth) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final segmentWidth = (maxWidth - 2 * AppSpacing.xxs) / segments.length;
    // Measure with the widest (selected) weight.
    final style = _labelStyle(Colors.transparent, FontWeight.w600);
    for (final segment in segments) {
      final painter = TextPainter(
        text: TextSpan(text: segment.label, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      if (width + 2 * AppSpacing.sm > segmentWidth) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final callback = onChanged;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (stackWhenTight &&
            constraints.hasBoundedWidth &&
            !_fits(context, constraints.maxWidth)) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final segment in segments)
                AppRadioRow(
                  title: segment.label,
                  selected: segment.value == value,
                  onTap: callback == null
                      ? null
                      : () => callback(segment.value),
                ),
            ],
          );
        }
        final track = DecoratedBox(
          decoration: BoxDecoration(
            color: palette.background,
            border: Border.all(
              color: palette.border,
              width: AppStroke.hairline,
            ),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxs),
            child: Row(
              children: [
                for (final segment in segments)
                  Expanded(
                    child: _Segment(
                      label: segment.label,
                      selected: segment.value == value,
                      onTap: callback == null
                          ? null
                          : () => callback(segment.value),
                      style: _labelStyle,
                    ),
                  ),
              ],
            ),
          ),
        );
        return callback == null
            ? Opacity(opacity: AppOpacity.disabled, child: track)
            : track;
      },
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.style,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final TextStyle Function(Color, FontWeight) style;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppRadius.sm);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: AppPressable(
        onPressed: onTap,
        borderRadius: radius,
        scaleOnPress: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? palette.surface : Colors.transparent,
            borderRadius: radius,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: selected
                      ? style(palette.foreground, FontWeight.w600)
                      : style(palette.mutedForeground, FontWeight.w500),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
