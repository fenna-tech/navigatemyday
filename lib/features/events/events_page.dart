import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/events/events_strings.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_row_card.dart';
import 'package:navigatemyday/features/events/widgets/permission_empty_state.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

/// Events screen presenting a 30-day chronological lookahead (S3).
///
/// Rebuilds on [eventsProvider], which also notifies on every settings
/// change (permission empty state and source badge). `AppShell` mounts
/// `NowRefresher`, which keeps "now" current (R28).
class EventsPage extends ConsumerWidget {
  const EventsPage({super.key});

  void _openDetail(BuildContext context, String eventId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => EventDetailSheet(eventId: eventId),
    );
  }

  void _openEditor(BuildContext context, [CalendarEvent? existingEvent]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => EventEditorSheet(existingEvent: existingEvent),
    );
  }

  /// The R26 empty state for [state] (not full access). `writeOnly` and
  /// `denied` reuse the former banner texts with "Fix"; `notDetermined` has
  /// its own copy and "Allow". Both open [PermissionRecoverySheet].
  Widget _buildPermissionEmptyState(
    BuildContext context,
    CalendarPermissionState state,
  ) {
    void openRecovery() {
      PermissionRecoverySheet.show(context);
    }

    return switch (state) {
      CalendarPermissionState.notDetermined => PermissionEmptyState(
        title: EventsStrings.permissionNotDeterminedTitle,
        message: EventsStrings.permissionNotDeterminedBody,
        actionLabel: EventsStrings.permissionAllowAction,
        onAction: openRecovery,
      ),
      CalendarPermissionState.writeOnly => PermissionEmptyState(
        message: EventsStrings.permissionWriteOnlyMessage,
        actionLabel: EventsStrings.permissionFixAction,
        onAction: openRecovery,
      ),
      // denied (fullAccess shows the list and never gets here).
      _ => PermissionEmptyState(
        message: EventsStrings.permissionDeniedMessage,
        actionLabel: EventsStrings.permissionFixAction,
        onAction: openRecovery,
      ),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;

    ref.watch(eventsProvider);
    final controller = ref.read(eventsProvider.notifier);
    final settings = ref.watch(settingsNotifierProvider);

    final dayGroups = controller.groupedEvents;
    // Null until the OS status is read: no body yet, so the "Allow" empty
    // state never flashes before the real one. For Google and Microsoft it
    // follows the account of the active source.
    final permissionState = ref.watch(activeCalendarAccessProvider);

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        // Pull to refresh the active source's events from its provider.
        child: RefreshIndicator(
          onRefresh: () async {
            await controller.refresh();
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header row
                      Row(
                        children: [
                          Text(
                            'Events',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                              color: palette.foreground,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              AppLocalizations.of(
                                context,
                              ).calendarSourceShortLabel(settings.activeSource),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: palette.primarySoftForeground,
                              ),
                            ),
                          ),
                          const Spacer(),
                          SizedBox(
                            width: 44,
                            height: 44,
                            child: Material(
                              color: palette.primaryFill,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => _openEditor(context),
                                child: Icon(
                                  CupertinoIcons.add,
                                  size: 20,
                                  color: palette.primaryForeground,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Not full access: the permission empty state replaces the list
              // (and there is no banner) (R26, D5).
              if (permissionState == null)
                const SliverToBoxAdapter(child: SizedBox.shrink())
              else if (permissionState != CalendarPermissionState.fullAccess)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildPermissionEmptyState(context, permissionState),
                )
              else if (dayGroups.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 48,
                        horizontal: 24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.calendar,
                            size: 48,
                            color: palette.mutedForeground,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No events scheduled',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: palette.foreground,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your upcoming appointments for the next 30 days will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final group = dayGroups[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 16, bottom: 8),
                            child: Text(
                              group.headerLabel,
                              style: AppTextStyles.tabular(
                                TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: palette.mutedForeground,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ),
                          ...group.events.map((event) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: EventRowCard(
                                event: event,
                                effectiveMode: controller.effectiveTravelMode(
                                  event,
                                ),
                                timeRangeText: controller.formatTimeRange(
                                  event,
                                ),
                                etaMinutes: controller.etaMinutes(event),
                                onTap: () => _openDetail(context, event.id),
                              ),
                            );
                          }),
                        ],
                      );
                    }, childCount: dayGroups.length),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
