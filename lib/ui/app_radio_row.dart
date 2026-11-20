import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// Shared body of `row/radio` and `row/checkbox` (Figma 119:16, 119:31).
/// Used by [AppRadioRow] and `AppCheckboxRow`; not meant for direct use.
class AppChoiceRowBase extends StatefulWidget {
  const AppChoiceRowBase({
    super.key,
    required this.title,
    required this.subtitle,
    required this.checked,
    required this.onTap,
    required this.leading,
    required this.readOnly,
    required this.onGlyph,
    required this.exclusiveGroup,
    this.disabledHint,
    this.focusNode,
  });

  final String title;
  final String? subtitle;
  final bool checked;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool readOnly;

  /// Glyph shown when [checked].
  final AppIcon onGlyph;

  /// True for radios (`inMutuallyExclusiveGroup`).
  final bool exclusiveGroup;

  /// Spoken as the semantics hint only while the row is disabled.
  final String? disabledHint;

  /// Optional focus node of the row, so a caller can move focus to it (for
  /// example to the source row after a disconnect).
  final FocusNode? focusNode;

  @override
  State<AppChoiceRowBase> createState() => _AppChoiceRowBaseState();
}

class _AppChoiceRowBaseState extends State<AppChoiceRowBase> {
  final FocusNode _ownFocusNode = FocusNode();
  FocusNode? _listenedNode;

  FocusNode get _node => widget.focusNode ?? _ownFocusNode;

  @override
  void initState() {
    super.initState();
    _listen(_node);
    FocusManager.instance.addHighlightModeListener(_onHighlightMode);
  }

  @override
  void didUpdateWidget(AppChoiceRowBase oldWidget) {
    super.didUpdateWidget(oldWidget);
    _listen(_node);
  }

  @override
  void dispose() {
    _listenedNode?.removeListener(_onFocusChanged);
    FocusManager.instance.removeHighlightModeListener(_onHighlightMode);
    _ownFocusNode.dispose();
    super.dispose();
  }

  void _listen(FocusNode node) {
    if (identical(_listenedNode, node)) return;
    _listenedNode?.removeListener(_onFocusChanged);
    node.addListener(_onFocusChanged);
    _listenedNode = node;
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onHighlightMode(FocusHighlightMode mode) {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final enabled = widget.onTap != null;
    final checked = widget.checked;
    final readOnly = widget.readOnly;
    final glyph = checked
        ? Icon(
            widget.onGlyph.fill,
            size: AppSizes.iconLg,
            color: palette.primary,
          )
        : Icon(
            AppIcons.radioOff.regular,
            size: AppSizes.iconLg,
            color: palette.borderStrong,
          );

    Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowSetting),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            if (widget.leading != null) ...[
              widget.leading!,
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.title, style: AppTextStyles.rowTitle(palette)),
                  if (widget.subtitle != null)
                    Text(
                      widget.subtitle!,
                      style: TextStyle(
                        fontSize: AppFontSize.callout,
                        color: palette.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
            if (readOnly) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(
                AppIcons.readOnly.regular,
                size: AppSizes.iconSm,
                color: palette.mutedForeground,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                l10n.uiReadOnly,
                style: TextStyle(
                  fontSize: AppFontSize.caption,
                  color: palette.mutedForeground,
                ),
              ),
            ],
            const SizedBox(width: AppSpacing.md),
            glyph,
          ],
        ),
      ),
    );

    // Keyboard or switch focus draws the inner ring inside the pressable's
    // outer ring (a11y.md section 7); never at rest.
    final showInnerRing =
        enabled &&
        _node.hasFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    row = Stack(
      children: [
        row,
        Positioned.fill(
          child: AppPressable(
            onPressed: widget.onTap,
            focusNode: _node,
            scaleOnPress: false,
            ringInside: true,
            child: const SizedBox.shrink(),
          ),
        ),
        if (showInnerRing)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: _InnerFocusRingPainter(color: palette.foreground),
                ),
              ),
            ),
          ),
      ],
    );

    row = MergeSemantics(
      child: Semantics(
        checked: checked,
        inMutuallyExclusiveGroup: widget.exclusiveGroup ? true : null,
        enabled: enabled,
        hint: enabled ? null : widget.disabledHint,
        onTap: widget.onTap,
        child: row,
      ),
    );
    return enabled ? row : Opacity(opacity: AppOpacity.disabled, child: row);
  }
}

/// Paints the second focus ring: 2 dp in `foreground`, centred 5 dp in from
/// the edge, so it sits 2 dp inside the outer 2 dp stroke (a11y.md section 7).
class _InnerFocusRingPainter extends CustomPainter {
  const _InnerFocusRingPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const inset =
        AppStroke.focusRing + AppStroke.focusGap + AppStroke.focusRing / 2;
    canvas.drawRect(
      (Offset.zero & size).deflate(inset),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppStroke.focusRing
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_InnerFocusRingPainter old) => old.color != color;
}

/// v2 `row/radio` (Figma 119:16). One selectable option in a single-choice
/// list; optional [leading] (logo or `ColorDot`) and a read-only lock.
class AppRadioRow extends StatelessWidget {
  const AppRadioRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
    this.leading,
    this.readOnly = false,
    this.disabledHint,
    this.focusNode,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool readOnly;
  final String? disabledHint;

  /// Focus node of the row; a caller can move focus here.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return AppChoiceRowBase(
      title: title,
      subtitle: subtitle,
      checked: selected,
      onTap: onTap,
      leading: leading,
      readOnly: readOnly,
      onGlyph: AppIcons.radioOn,
      exclusiveGroup: true,
      disabledHint: disabledHint,
      focusNode: focusNode,
    );
  }
}
