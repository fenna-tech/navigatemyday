import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';

/// Status kind shared by `AppBanner` and `AppToast` (V-SYS-3, V-SYS-6).
enum AppStatusKind { info, success, warning, error }

/// Resolved colors, icon and semantic label for an [AppStatusKind]
/// (V-SYS-3, V-SYS-12: palette roles only).
@immutable
class AppStatusStyle {
  const AppStatusStyle({
    required this.kind,
    required this.background,
    required this.outline,
    required this.iconColor,
    required this.textColor,
    required this.icon,
    required this.semanticLabel,
  });

  final AppStatusKind kind;
  final Color background;

  /// Status outline; null when the kind has none (info, warning).
  final Color? outline;
  final Color iconColor;
  final Color textColor;
  final AppIcon icon;

  /// Localized status word (`uiStatusInfo` ...). Spoken before the text only
  /// for warning and error; see [spoken].
  final String semanticLabel;

  /// [text] as spoken: prefixed with [semanticLabel] for warning and error
  /// (`"Warning: ..."`, `"Error: ..."`); info and success speak the text alone
  /// (A11Y-SYS-2, A11Y-SYS-4).
  String spoken(String text) =>
      kind == AppStatusKind.warning || kind == AppStatusKind.error
      ? '$semanticLabel: $text'
      : text;

  /// Glyph variant: filled for success, warning and error; regular for info.
  IconData get iconData =>
      kind == AppStatusKind.info ? icon.regular : icon.fill;

  /// Text style for the message (subhead, [textColor]).
  TextStyle textStyle(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium!
          .copyWith(fontSize: AppFontSize.subhead, color: textColor);

  static AppStatusStyle of(BuildContext context, AppStatusKind kind) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    return switch (kind) {
      AppStatusKind.info => AppStatusStyle(
        kind: kind,
        background: palette.primarySoft,
        outline: null,
        iconColor: palette.primary,
        textColor: palette.primarySoftForeground,
        icon: AppIcons.info,
        semanticLabel: l10n.uiStatusInfo,
      ),
      AppStatusKind.success => AppStatusStyle(
        kind: kind,
        background: palette.surface,
        outline: palette.success,
        iconColor: palette.success,
        textColor: palette.foreground,
        icon: AppIcons.success,
        semanticLabel: l10n.uiStatusSuccess,
      ),
      AppStatusKind.warning => AppStatusStyle(
        kind: kind,
        background: palette.warningSoft,
        outline: null,
        iconColor: palette.warning,
        textColor: palette.foreground,
        icon: AppIcons.warning,
        semanticLabel: l10n.uiStatusWarning,
      ),
      AppStatusKind.error => AppStatusStyle(
        kind: kind,
        background: palette.surface,
        outline: palette.error,
        iconColor: palette.error,
        textColor: palette.foreground,
        icon: AppIcons.error,
        semanticLabel: l10n.uiStatusError,
      ),
    };
  }
}

/// Announces [AppStatusStyle.spoken] through [A11yAnnouncer]: assertive for
/// [AppStatusKind.error], polite otherwise (V-SYS-3, V-SYS-7, a11y D-2).
void announceStatus(BuildContext context, AppStatusKind kind, String text) {
  final style = AppStatusStyle.of(context, kind);
  A11yAnnouncer.announce(
    context,
    style.spoken(text),
    assertive: kind == AppStatusKind.error,
  );
}

/// Icon, wrapping text and optional text-button action (plus an optional
/// Dismiss button) shared by `AppBanner` and `AppToast`. The icon and text form
/// one merged semantics node (kind prefix for warning and error only); the
/// buttons stay their own nodes. At text scale >= 1.3 the buttons move under
/// the text (start-aligned). Internal to `lib/ui/`.
class AppStatusContent extends StatelessWidget {
  const AppStatusContent({
    super.key,
    required this.kind,
    required this.text,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.shrinkWrap = false,
    this.onAccessibilityFocus,
  });

  final AppStatusKind kind;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Adds a text-kind "Dismiss" button (`uiDismiss`) after the action.
  final VoidCallback? onDismiss;

  /// When true the content is only as wide as it needs to be (toast); when
  /// false it fills the available width (banner).
  final bool shrinkWrap;

  /// Reports accessibility focus entering (`true`) or leaving (`false`) the
  /// message, action or Dismiss node. [node] is one of [messageNode],
  /// [actionNode], [dismissNode].
  final void Function(Object node, bool focused)? onAccessibilityFocus;

  /// Node ids passed to [onAccessibilityFocus].
  static const Object messageNode = 'message';
  static const Object actionNode = 'action';
  static const Object dismissNode = 'dismiss';

  Widget _trackFocus(Object node, Widget child) {
    final callback = onAccessibilityFocus;
    if (callback == null) return child;
    return Semantics(
      onDidGainAccessibilityFocus: () => callback(node, true),
      onDidLoseAccessibilityFocus: () => callback(node, false),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = AppStatusStyle.of(context, kind);
    final fit = shrinkWrap ? FlexFit.loose : FlexFit.tight;
    final callback = onAccessibilityFocus;
    final message = Semantics(
      container: true,
      label: style.spoken(text),
      onDidGainAccessibilityFocus: callback == null
          ? null
          : () => callback(messageNode, true),
      onDidLoseAccessibilityFocus: callback == null
          ? null
          : () => callback(messageNode, false),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
          children: [
            Icon(style.iconData, size: AppSizes.iconMd, color: style.iconColor),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              fit: fit,
              child: Text(text, style: style.textStyle(context)),
            ),
          ],
        ),
      ),
    );
    final hasAction = actionLabel != null && onAction != null;
    final buttons = <Widget>[
      if (hasAction)
        _trackFocus(
          actionNode,
          AppButton(
            kind: AppButtonKind.text,
            label: actionLabel!,
            onPressed: onAction,
          ),
        ),
      if (onDismiss != null)
        _trackFocus(
          dismissNode,
          AppButton(
            kind: AppButtonKind.text,
            label: AppLocalizations.of(context).uiDismiss,
            onPressed: onDismiss,
          ),
        ),
    ];
    if (buttons.isEmpty) return message;

    final stacked = MediaQuery.textScalerOf(context).scale(1) >= 1.3;
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          message,
          Wrap(spacing: AppSpacing.sm, children: buttons),
        ],
      );
    }
    return Row(
      mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
      children: [
        Flexible(fit: fit, child: message),
        for (final button in buttons) ...[
          const SizedBox(width: AppSpacing.sm),
          button,
        ],
      ],
    );
  }
}
