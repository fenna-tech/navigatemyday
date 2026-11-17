import 'package:flutter/widgets.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

/// Shows the "Remove calendar account?" confirmation sheet (V-SET-9,
/// A11Y-SET-7) on the root navigator.
///
/// Resolves `true` only when the user taps "Remove"; Cancel, scrim, swipe and
/// back all resolve `false`. [sourceName] is the provider name ("Google").
Future<bool> showRemoveCalendarAccountSheet(
  BuildContext context, {
  required String sourceName,
}) {
  final l10n = AppLocalizations.of(context);
  return SheetWithActions.show(
    context,
    kind: SheetActionKind.destructive,
    title: l10n.settingsRemoveAccountTitle,
    body: l10n.settingsRemoveAccountBody(sourceName),
    actionLabel: l10n.settingsRemoveAccountConfirm,
  );
}
