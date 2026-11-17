import 'package:flutter/widgets.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

/// V-PL-3, A11Y-PL-5, A11Y-PL-13: primary "Unpin from Home?". true = unpin.
Future<bool> showUnpinPlaceSheet(
  BuildContext context, {
  required String placeName,
}) {
  final l10n = AppLocalizations.of(context);
  return SheetWithActions.show(
    context,
    kind: SheetActionKind.primary,
    title: l10n.placesUnpinTitle,
    body: l10n.placesUnpinBody(placeName),
    actionLabel: l10n.placesUnpinConfirm,
  );
}

/// V-PL-17, A11Y-PL-13: destructive "Delete this place?". [groupName] non-null
/// for a shared place adds the "removes it for everyone in `<group>`" body.
/// true = delete.
Future<bool> showDeletePlaceSheet(BuildContext context, {String? groupName}) {
  final l10n = AppLocalizations.of(context);
  return SheetWithActions.show(
    context,
    kind: SheetActionKind.destructive,
    title: l10n.placeEditorDeleteTitle,
    body: groupName != null
        ? l10n.placeEditorDeleteSharedBody(groupName)
        : l10n.placeEditorDeleteBody,
    actionLabel: l10n.commonDelete,
  );
}

/// V-PL-16, A11Y-PL-12: destructive "Discard changes?"; true = discard,
/// false = keep editing (Cancel, scrim, back, Esc all mean keep editing).
Future<bool> showDiscardPlaceChangesSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return SheetWithActions.show(
    context,
    kind: SheetActionKind.destructive,
    title: l10n.placeEditorDiscardTitle,
    body: null,
    actionLabel: l10n.placeEditorDiscardAction,
    cancelLabel: l10n.placeEditorKeepEditing,
  );
}
