import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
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
    this.actionLabel,
    this.onAction,
  });

  final AppStatusKind kind;
  final String text;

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
    if (oldWidget.text != widget.text || oldWidget.kind != widget.kind) {
      _announceAfterFrame();
    }
  }

  void _announceAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      announceStatus(context, widget.kind, widget.text);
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
            child: AppStatusContent(
              kind: widget.kind,
              text: widget.text,
              actionLabel: widget.actionLabel,
              onAction: widget.onAction,
            ),
          ),
        ),
      ),
    );
  }
}
