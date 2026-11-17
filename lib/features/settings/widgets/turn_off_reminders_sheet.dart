import 'package:flutter/widgets.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

/// Shows the "Turn off reminders?" confirmation sheet (V-SET-7, A11Y-SET-6)
/// on the root navigator.
///
/// Resolves `true` only when the user taps "Turn off"; Cancel, scrim, swipe
/// and back all resolve `false`. When the sheet closes, focus returns to
/// [returnFocusTo] if it can take focus.
Future<bool> showTurnOffRemindersSheet(
  BuildContext context, {
  FocusNode? returnFocusTo,
}) {
  final l10n = AppLocalizations.of(context);
  return SheetWithActions.show(
    context,
    kind: SheetActionKind.primary,
    title: l10n.settingsTurnOffRemindersTitle,
    body: l10n.settingsTurnOffRemindersBody,
    actionLabel: l10n.settingsTurnOffRemindersConfirm,
    returnFocusTo: returnFocusTo,
  );
}
