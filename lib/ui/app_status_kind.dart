import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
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

  /// Localized status word (`uiStatusInfo` ...) read before the text.
  final String semanticLabel;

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

/// Announces `"<status label>: <text>"` to assistive tech: assertive for
/// [AppStatusKind.error], polite otherwise (V-SYS-3, V-SYS-7).
void announceStatus(BuildContext context, AppStatusKind kind, String text) {
  final style = AppStatusStyle.of(context, kind);
  unawaited(
    SemanticsService.sendAnnouncement(
      View.of(context),
      '${style.semanticLabel}: $text',
      Directionality.of(context),
      assertiveness: kind == AppStatusKind.error
          ? Assertiveness.assertive
          : Assertiveness.polite,
    ),
  );
}

/// Icon, wrapping text and optional text-button action shared by `AppBanner`
/// and `AppToast`. The icon and text form one merged semantics node prefixed
/// with the status label; the action stays its own node. At text scale >= 1.3
/// the action moves under the text (start-aligned). Internal to `lib/ui/`.
class AppStatusContent extends StatelessWidget {
  const AppStatusContent({
    super.key,
    required this.kind,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final AppStatusKind kind;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final style = AppStatusStyle.of(context, kind);
    final message = Semantics(
      container: true,
      label: '${style.semanticLabel}: $text',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Icon(style.iconData, size: AppSizes.iconMd, color: style.iconColor),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(text, style: style.textStyle(context))),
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
