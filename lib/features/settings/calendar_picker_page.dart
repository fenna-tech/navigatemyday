import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/settings_scaffold.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/ui.dart';

/// Settings -> Calendars -> Choose calendars (V-SET-10, A11Y-SET-7).
///
/// Checkbox rows for the calendars of the active source, in catalog order. A
/// checked calendar is visible: it is the primary or an extra of the source's
/// `CalendarChoice`. The default for new events is a separate setting (the
/// Calendars page resolves it on read), so it is not touched here.
class CalendarPickerPage extends ConsumerWidget {
  const CalendarPickerPage({super.key});

  /// The choice after checking or unchecking [id] (V-SET-10).
  ///
  /// - check: becomes the primary when there is none, else an extra.
  /// - uncheck the primary: the first other checked calendar in [catalog]
  ///   order takes over (and stops being an extra), else the primary is empty.
  /// - uncheck an extra: removed from the extras.
  static CalendarChoice nextChoice(
    CalendarChoice choice,
    List<CalendarInfo> catalog,
    String id, {
    required bool check,
  }) {
    final extras = Set<String>.from(choice.extraIds);
    if (check) {
      if (choice.primaryId.isEmpty) {
        extras.remove(id);
        return CalendarChoice(primaryId: id, extraIds: extras);
      }
      extras.add(id);
      return choice.copyWith(extraIds: extras);
    }
    if (id != choice.primaryId) {
      extras.remove(id);
      return choice.copyWith(extraIds: extras);
    }
    var primaryId = '';
    for (final calendar in catalog) {
      if (calendar.id != id && extras.contains(calendar.id)) {
        primaryId = calendar.id;
        break;
      }
    }
    extras.remove(primaryId);
    return CalendarChoice(primaryId: primaryId, extraIds: extras);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final catalog = ref.watch(calendarsBySourceProvider);

    final activeSource =
        settings.activeSource.isAvailableOn(defaultTargetPlatform)
        ? settings.activeSource
        : CalendarSource.platformDefault(defaultTargetPlatform);
    final choice =
        settings.choicesBySource[activeSource] ??
        const CalendarChoice(primaryId: '');
    final calendars = catalog.of(activeSource);
    // Nothing to show once the catalog has loaded (S-R26, S-R39).
    final notSetUp = catalog.hasValue && calendars.isEmpty;

    return SettingsScaffold(
      title: l10n.settingsChooseCalendarsTitle,
      fallbackLocation: AppRoutes.settingsCalendars,
      children: [
        const SizedBox(height: AppSpacing.lg),
        if (notSetUp)
          AppBanner(
            kind: AppStatusKind.info,
            text: l10n.calendarPickerNotSetUp,
          ),
        for (final calendar in calendars)
          _CalendarCheckRow(
            calendar: calendar,
            checked:
                calendar.id == choice.primaryId ||
                choice.extraIds.contains(calendar.id),
            onToggle: (check) => notifier.setChoice(
              activeSource,
              nextChoice(choice, calendars, calendar.id, check: check),
            ),
          ),
      ],
    );
  }
}

/// One `row/checkbox`; the node reads "calendar, account" (plus
/// "Read-only" as text), `checked`; the lock stays out of semantics.
class _CalendarCheckRow extends StatelessWidget {
  const _CalendarCheckRow({
    required this.calendar,
    required this.checked,
    required this.onToggle,
  });

  final CalendarInfo calendar;
  final bool checked;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final readOnly = !calendar.isWritable;
    final base = l10n.settingsCalendarRowSemantic(
      calendar.name,
      calendar.accountLabel,
    );
    void toggle() => onToggle(!checked);

    return Semantics(
      excludeSemantics: true,
      checked: checked,
      enabled: true,
      label: readOnly ? '$base, ${l10n.uiReadOnly}' : base,
      onTap: toggle,
      child: AppCheckboxRow(
        title: calendar.name,
        subtitle: calendar.accountLabel,
        checked: checked,
        readOnly: readOnly,
        leading: ColorDot(color: Color(calendar.colorValue)),
        onTap: toggle,
      ),
    );
  }
}
