import 'package:flutter/widgets.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

/// "Delete event?" destructive sheet (V-EV-19, frame 133:5860). True on confirm.
Future<bool> showDeleteEventSheet(
  BuildContext context, {
  required String title,
}) {
  final l10n = AppLocalizations.of(context);
  return SheetWithActions.show(
    context,
    kind: SheetActionKind.destructive,
    title: l10n.eventsDeleteConfirmTitle,
    body: l10n.eventsDeleteConfirmBody(title),
    actionLabel: l10n.eventsDeleteConfirmAction,
  );
}

/// "Discard changes?" destructive sheet (V-EV-18). True = discard, false =
/// keep editing (Cancel, scrim, back, Esc all mean keep editing).
Future<bool> showDiscardEventChangesSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return SheetWithActions.show(
    context,
    kind: SheetActionKind.destructive,
    title: l10n.eventEditorDiscardTitle,
    body: l10n.eventEditorDiscardBody,
    actionLabel: l10n.eventEditorDiscardAction,
    cancelLabel: l10n.eventEditorKeepEditing,
  );
}
