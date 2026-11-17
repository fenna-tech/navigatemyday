import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

enum SheetActionKind { primary, destructive }

/// v2 `sheet/with-actions` (Figma 141:6541, V-SYS-9). Confirmation sheet with a
/// title, body, a stacked action button and a Cancel text button.
class SheetWithActions extends StatelessWidget {
  const SheetWithActions({
    super.key,
    required this.kind,
    required this.title,
    this.body,
    required this.actionLabel,
    this.cancelLabel,
    required this.onAction,
    this.onCancel,
  });

  final SheetActionKind kind;
  final String title;

  /// Optional supporting text; when null, no body text and no gap render.
  final String? body;
  final String actionLabel;
  final String? cancelLabel;
  final VoidCallback onAction;
  final VoidCallback? onCancel;

  /// Shows the sheet; resolves `true` on action, `false` on Cancel or any
  /// dismissal (scrim, swipe, back).
  static Future<bool> show(
    BuildContext context, {
    required SheetActionKind kind,
    required String title,
    String? body,
    required String actionLabel,
    String? cancelLabel,
    FocusNode? returnFocusTo,
  }) async {
    final result = await showAppSheet<bool>(
      context,
      returnFocusTo: returnFocusTo,
      builder: (c) => SheetWithActions(
        kind: kind,
        title: title,
        body: body,
        actionLabel: actionLabel,
        cancelLabel: cancelLabel,
        onAction: () => Navigator.of(c).pop(true),
        onCancel: () => Navigator.of(c).pop(false),
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    void cancel() => (onCancel ?? () => Navigator.of(context).pop(false))();

    return SheetContainer(
      semanticTitle: title,
      onDismiss: cancel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.sheetTitle(palette)),
          ),
          if (body case final body?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              body,
              style: TextStyle(
                fontSize: AppFontSize.body,
                color: palette.mutedForeground,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          AppButton(
            kind: kind == SheetActionKind.destructive
                ? AppButtonKind.destructive
                : AppButtonKind.primary,
            expand: true,
            label: actionLabel,
            onPressed: onAction,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            kind: AppButtonKind.text,
            expand: true,
            label: cancelLabel ?? l10n.commonCancel,
            onPressed: cancel,
          ),
        ],
      ),
    );
  }
}
