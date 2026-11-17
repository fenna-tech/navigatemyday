import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/features/groups/group_time_format.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/settings_section_label.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';

/// "Shared places" and "Shared events" of the group detail, one scroll, no
/// tabs and no editing UI (V-GR-14, G-R17, G-R18, G-R22).
///
/// Places show name and address (no Go pill). Events are in progress or
/// upcoming, sorted by start, grouped by local day under a day header, with
/// times formatted by [GroupTimeFormat] (24-hour setting).
class GroupSharedSections extends ConsumerWidget {
  const GroupSharedSections({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final use24Hour = ref.watch(
      settingsNotifierProvider.select((s) => s.use24HourTime),
    );
    final places = ref.watch(
      groupsNotifierProvider.select(
        (s) => s.places[groupId] ?? const <GroupPlace>[],
      ),
    );
    // Rebuilds whenever the group's events change.
    ref.watch(groupsNotifierProvider.select((s) => s.events[groupId]));
    final now = DateTime.now();
    final events = [
      for (final e
          in ref.read(groupsNotifierProvider.notifier).eventsFor(groupId))
        if (e.endsAt.isAfter(now)) e,
    ];
    final timeFormat = GroupTimeFormat(use24HourTime: use24Hour);

    // A DateTime entry is a local-day header; a GroupEvent is a row.
    final items = <Object>[];
    String? lastDay;
    for (final e in events) {
      final day = GroupTimeFormat.dateKey(e.startsAt);
      if (day != lastDay) {
        items.add(e.startsAt);
        lastDay = day;
      }
      items.add(e);
    }

    Widget emptyText(String text) => Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.sm),
      child: Text(
        text,
        style: TextStyle(
          fontSize: AppFontSize.body,
          color: palette.mutedForeground,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionLabel(l10n.groupsSharedPlaces),
        if (places.isEmpty)
          emptyText(l10n.groupsNoSharedPlaces)
        else
          for (final place in places)
            _SharedCard(
              key: ValueKey<String>('groups-place-${place.id}'),
              title: place.name,
              lines: [place.address],
            ),
        SettingsSectionLabel(l10n.groupsSharedEvents),
        if (events.isEmpty)
          emptyText(l10n.groupsNoSharedEvents)
        else
          for (final item in items)
            if (item is DateTime)
              Semantics(
                header: true,
                child: Padding(
                  key: ValueKey<String>(
                    'groups-events-day-${GroupTimeFormat.dateKey(item)}',
                  ),
                  padding: const EdgeInsetsDirectional.only(
                    top: AppSpacing.sm,
                    bottom: AppSpacing.xs,
                  ),
                  child: Text(
                    timeFormat.dayLabel(item),
                    style: AppTextStyles.tabular(
                      TextStyle(
                        fontSize: AppFontSize.footnote,
                        fontWeight: FontWeight.w600,
                        color: palette.mutedForeground,
                      ),
                    ),
                  ),
                ),
              )
            else if (item is GroupEvent)
              _SharedCard(
                key: ValueKey<String>('groups-event-${item.id}'),
                title: item.title,
                lines: [
                  timeFormat.eventRange(item.startsAt, item.endsAt, now: now),
                  item.address,
                ],
                tabularSecond: true,
              ),
      ],
    );
  }
}

/// A read-only card: title and secondary lines, read as one node.
class _SharedCard extends StatelessWidget {
  const _SharedCard({
    super.key,
    required this.title,
    required this.lines,
    this.tabularSecond = false,
  });

  final String title;
  final List<String> lines;

  /// Sets the first line in tabular figures (an event's time range).
  final bool tabularSecond;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final lineStyle = TextStyle(
      fontSize: AppFontSize.callout,
      color: palette.mutedForeground,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.sm),
      child: MergeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: palette.border,
              width: AppStroke.hairline,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Text(title, style: AppTextStyles.rowTitle(palette)),
                ),
                for (var i = 0; i < lines.length; i++)
                  if (lines[i].isNotEmpty)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: AppSpacing.xs,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          lines[i],
                          style: tabularSecond && i == 0
                              ? AppTextStyles.tabular(lineStyle)
                              : lineStyle,
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
