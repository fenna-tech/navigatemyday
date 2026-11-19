import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/setting_badge.dart';

/// Text scale at which the value always moves under the title (spec 1.5).
const double _stackScale = 1.3;

/// v2 `row/setting` (Figma 121:272, V-SET-1). Badge, title, optional value
/// and chevron, in its own card unless [card] is false. The value stays
/// inline only when it fits (R11-R11); otherwise it stacks under the title.
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.icon,
    required this.badgeColor,
    required this.title,
    this.value,
    this.attention = false,
    this.card = true,
    this.hint,
    this.onTap,
  });

  final AppIcon icon;
  final Color badgeColor;
  final String title;

  /// Visible value, read after [title] as the row's semantics value.
  final String? value;

  /// True for an attention state (warning style and glyph). False for a
  /// neutral value such as "Checking…", which uses the muted style, no glyph.
  final bool attention;

  /// Draws the surface and hairline outline. Pass false inside a parent
  /// card that already draws one.
  final bool card;

  /// Optional semantics hint, set on the row's own node (e.g. why it is
  /// disabled).
  final String? hint;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scaler = MediaQuery.textScalerOf(context);
    final lineHeight = AppTextStyles.rowLineHeight(scaler);
    final titleStyle = AppTextStyles.rowTitle(palette, height: lineHeight);
    final valueStyle = attention
        ? AppTextStyles.attentionValue(palette, height: lineHeight)
        : AppTextStyles.rowValue(palette, height: lineHeight);
    final titleText = Text(title, style: titleStyle);
    final text = value;

    final Widget textArea;
    if (text == null) {
      textArea = Align(
        alignment: AlignmentDirectional.centerStart,
        heightFactor: 1,
        child: titleText,
      );
    } else {
      final stackedValue = _ValueLine(
        text: text,
        style: valueStyle,
        attention: attention,
        textAlign: TextAlign.start,
      );
      textArea = LayoutBuilder(
        builder: (context, constraints) {
          final inline =
              scaler.scale(1) < _stackScale &&
              _fits(
                context,
                title: title,
                titleStyle: titleStyle,
                value: text,
                valueStyle: valueStyle,
                attention: attention,
                maxWidth: constraints.maxWidth,
              );
          if (inline) {
            return Row(
              children: [
                Expanded(child: titleText),
                const SizedBox(width: AppSpacing.md),
                _ValueLine(
                  text: text,
                  style: valueStyle,
                  attention: attention,
                  textAlign: TextAlign.end,
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              titleText,
              const SizedBox(height: AppSpacing.xs),
              stackedValue,
            ],
          );
        },
      );
    }

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowSetting),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            SettingBadge(icon: icon, color: badgeColor),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: textArea),
            const SizedBox(width: AppSpacing.xs),
            ExcludeSemantics(
              child: Icon(
                AppIcons.chevronForward.regular,
                size: AppSizes.iconMd,
                color: palette.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );

    final pressable = AppPressable(
      onPressed: onTap,
      scaleOnPress: false,
      ringInside: true,
      borderRadius: card ? BorderRadius.circular(AppRadius.md) : null,
      child: content,
    );

    final Widget body = card
        ? DecoratedBox(
            key: const ValueKey('setting-row-card'),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: palette.border,
                width: AppStroke.hairline,
              ),
            ),
            child: pressable,
          )
        : pressable;

    // One button node: label is the title, value is the visible value. The
    // tile, the glyph and the chevron are not read (A11Y-R11-3).
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: title,
        value: text,
        hint: hint,
        onTap: onTap,
        child: ExcludeSemantics(child: body),
      ),
    );
  }

  /// R11-R11: the value fits inline when the measured title, the gap, and the
  /// value (plus the glyph and its gap when attention) fit the text area.
  static bool _fits(
    BuildContext context, {
    required String title,
    required TextStyle titleStyle,
    required String value,
    required TextStyle valueStyle,
    required bool attention,
    required double maxWidth,
  }) {
    final titleWidth = _measure(context, title, titleStyle);
    final valueWidth =
        _measure(context, value, valueStyle) +
        (attention ? AppSizes.iconSm + AppSpacing.xs : 0);
    return titleWidth + AppSpacing.md + valueWidth <= maxWidth;
  }

  /// Natural single-line width of [text] at the ambient text scale.
  static double _measure(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

/// The value text, with the warning glyph before it when [attention]. The
/// glyph is decorative (the words carry the state), so it is excluded.
class _ValueLine extends StatelessWidget {
  const _ValueLine({
    required this.text,
    required this.style,
    required this.attention,
    required this.textAlign,
  });

  final String text;
  final TextStyle style;
  final bool attention;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final label = Text(text, style: style, textAlign: textAlign);
    if (!attention) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Icon(
            AppIcons.warning.regular,
            key: const ValueKey('setting-row-attention-glyph'),
            size: AppSizes.iconSm,
            color: context.palette.warning,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: label),
      ],
    );
  }
}
