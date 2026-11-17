import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';

/// v2 `banner` (Figma 119:173). Inline, full-width status banner (V-SYS-3):
/// info, success, warning or error with an icon, wrapping text and an
/// optional text-button action. It pushes content (never overlays) and has no
/// dismiss button; the caller removes it when its condition ends (V-SYS-4).
///
/// Announced once after the first frame, and again when [text] or [kind]
/// changes through `A11yAnnouncer`: polite for info, success and warning,
/// assertive for error; the kind is spoken as a prefix only for warning and
/// error. No `liveRegion` is set, so it is not read twice.
class AppBanner extends StatefulWidget {
  const AppBanner({
    super.key,
    required this.kind,
    required this.text,
    this.title,
    this.actionLabel,
    this.onAction,
  });

  final AppStatusKind kind;
  final String text;

  /// Optional bold title line above [text] (Figma 141:5797). Spoken as
  /// "title. text" in one node, before the action.
  final String? title;

  /// Text-button label; shown only when [onAction] is also given.
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<AppBanner> createState() => _AppBannerState();
}

class _AppBannerState extends State<AppBanner> {
  @override
  void initState() {
    super.initState();
    _announceAfterFrame();
  }

  @override
  void didUpdateWidget(AppBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.title != widget.title ||
        oldWidget.kind != widget.kind) {
      _announceAfterFrame();
    }
  }

  String get _spokenText =>
      widget.title == null ? widget.text : '${widget.title}. ${widget.text}';

  void _announceAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      announceStatus(context, widget.kind, _spokenText);
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = AppStatusStyle.of(context, widget.kind);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final outline = style.outline;
    return AnimatedSize(
      duration: reduceMotion ? Duration.zero : AppMotion.medium,
      curve: AppMotion.standard,
      alignment: AlignmentDirectional.topStart,
      child: SizedBox(
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: style.background,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: outline == null
                ? null
                : Border.all(color: outline, width: AppStroke.hairline),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.md),
            child: widget.title == null
                ? AppStatusContent(
                    kind: widget.kind,
                    text: widget.text,
                    actionLabel: widget.actionLabel,
                    onAction: widget.onAction,
                  )
                : _TitledContent(
                    kind: widget.kind,
                    title: widget.title!,
                    text: widget.text,
                    spoken: _spokenText,
                    actionLabel: widget.actionLabel,
                    onAction: widget.onAction,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Banner content with a bold title over the body (Figma 141:5797/5889). One
/// merged message node ("title. text"); the action stays its own button node.
class _TitledContent extends StatelessWidget {
  const _TitledContent({
    required this.kind,
    required this.title,
    required this.text,
    required this.spoken,
    this.actionLabel,
    this.onAction,
  });

  final AppStatusKind kind;
  final String title;
  final String text;
  final String spoken;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final style = AppStatusStyle.of(context, kind);
    final textStyle = style.textStyle(context);
    final message = Semantics(
      container: true,
      label: style.spoken(spoken),
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(style.iconData, size: AppSizes.iconMd, color: style.iconColor),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: textStyle.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(text, style: textStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final hasAction = actionLabel != null && onAction != null;
    if (!hasAction) return message;
    final action = AppButton(
      kind: AppButtonKind.text,
      label: actionLabel!,
      onPressed: onAction,
    );
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= 1.3;
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [message, action],
      );
    }
    return Row(
      children: [
        Expanded(child: message),
        const SizedBox(width: AppSpacing.sm),
        action,
      ],
    );
  }
}
