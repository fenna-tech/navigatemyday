import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// Section label of the Settings v2 pages. Takes sentence-case [text],
/// shows it uppercased, and exposes the sentence-case text as a header.
class SettingsSectionLabel extends StatelessWidget {
  const SettingsSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      header: true,
      label: text,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          top: AppSpacing.xxl,
          bottom: AppSpacing.sm,
        ),
        child: Text(
          text.toUpperCase(),
          style: AppTextStyles.sectionLabel(palette),
        ),
      ),
    );
  }
}
