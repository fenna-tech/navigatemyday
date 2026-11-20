import 'package:flutter/widgets.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

/// Shows the "Disconnect Google?" confirmation sheet (R11-R14, R11-R31) on the
/// root navigator.
///
/// Resolves `true` only when the user taps "Disconnect"; Cancel, scrim, swipe
/// and back all resolve `false`. [sourceName] is the provider name ("Google").
/// [fallbackName] is the source that takes over when the account being
/// disconnected is the active source; when it is non-null the body names it,
/// otherwise the plain body shows.
Future<bool> showDisconnectCalendarAccountSheet(
  BuildContext context, {
  required String sourceName,
  String? fallbackName,
}) {
  final l10n = AppLocalizations.of(context);
  final body = fallbackName == null
      ? l10n.calendarDisconnectConfirmBody
      : l10n.calendarDisconnectConfirmBodyFallback(fallbackName);
  return SheetWithActions.show(
    context,
    kind: SheetActionKind.destructive,
    title: l10n.calendarDisconnectConfirmTitle(sourceName),
    body: body,
    actionLabel: l10n.calendarDisconnect,
  );
}
