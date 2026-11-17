import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';

/// v2 `avatar/initial` (Figma 145:6126). Circle with the first letter of
/// [initial]; a fixed-size graphic, so the letter ignores text scaling.
class AvatarInitial extends StatelessWidget {
  const AvatarInitial({
    super.key,
    required this.initial,
    this.size = AppSizes.avatarLarge,
    this.semanticLabel,
  });

  final String initial;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final letter = initial.characters.isEmpty
        ? ''
        : initial.characters.first.toUpperCase();
    final fontSize = size <= AppSizes.avatarSmall
        ? AppFontSize.callout
        : AppFontSize.headline;
    final avatar = SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.primarySoft,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.0,
            child: Text(
              letter,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: palette.primarySoftForeground,
              ),
            ),
          ),
        ),
      ),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: avatar);
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: avatar,
    );
  }
}
