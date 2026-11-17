import 'package:flutter/widgets.dart';
import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_radio_group.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';
import 'package:navigatemyday/ui/color_dot.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

/// Shows the "Default for new events" choice sheet (V-SET-10, A11Y-SET-7) on
/// the root navigator: one radio row per writable, checked calendar.
///
/// Resolves the tapped calendar id (the sheet closes at once), or null when
/// dismissed by scrim, swipe or back.
Future<String?> showDefaultCalendarSheet(
  BuildContext context, {
  required List<CalendarInfo> candidates,
  required String selectedId,
}) {
  return showAppSheet<String>(
    context,
    builder: (c) =>
        _DefaultCalendarSheet(candidates: candidates, selectedId: selectedId),
  );
}

class _DefaultCalendarSheet extends StatelessWidget {
  const _DefaultCalendarSheet({
    required this.candidates,
    required this.selectedId,
  });

  final List<CalendarInfo> candidates;
  final String selectedId;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final title = l10n.settingsDefaultCalendarTitle;

    return SheetContainer(
      semanticTitle: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.sheetTitle(palette)),
          ),
          const SizedBox(height: AppSpacing.md),
          AppRadioGroup(
            label: title,
            child: Column(
              children: [
                for (final calendar in candidates)
                  AppRadioRow(
                    title: calendar.name,
                    subtitle: calendar.accountLabel,
                    selected: calendar.id == selectedId,
                    leading: ColorDot(color: Color(calendar.colorValue)),
                    onTap: () => Navigator.of(context).pop(calendar.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
