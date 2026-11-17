import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/providers/pending_event_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_row_card.dart';
import 'package:navigatemyday/features/events/widgets/permission_empty_state.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';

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
    final l10n = AppLocalizations.of(context);
    void openRecovery() {
      PermissionRecoverySheet.show(context);
    }

    return switch (state) {
      CalendarPermissionState.notDetermined => PermissionEmptyState(
        title: l10n.eventsPermissionNotDeterminedTitle,
        message: l10n.eventsPermissionNotDeterminedBody,
        actionLabel: l10n.eventsPermissionAllow,
        onAction: openRecovery,
      ),
      CalendarPermissionState.writeOnly => PermissionEmptyState(
        message: l10n.eventsPermissionWriteOnly,
        actionLabel: l10n.eventsPermissionFix,
        onAction: openRecovery,
      ),
      // denied (fullAccess shows the list and never gets here).
      _ => PermissionEmptyState(
        message: l10n.eventsPermissionDenied,
        actionLabel: l10n.eventsPermissionFix,
        onAction: openRecovery,
      ),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;

    ref.watch(eventsProvider);
    // A tapped leave-by reminder asks for its event's detail sheet: it opens
    // as soon as the event is in the list, and the request is dropped once the
    // first sync after it has finished without the event showing up.
    void openPendingIfPresent(List<CalendarEvent> events) {
      final id = ref.read(pendingEventIdProvider);
      if (id == null || !events.any((e) => e.id == id)) return;
      ref.read(pendingEventIdProvider.notifier).state = null;
      _openDetail(context, id);
    }

    ref.listen<List<CalendarEvent>>(
      eventsProvider,
      (_, events) => openPendingIfPresent(events),
    );
    ref.listen<String?>(pendingEventIdProvider, (_, id) async {
      if (id == null) return;
      openPendingIfPresent(ref.read(eventsProvider));
      if (ref.read(pendingEventIdProvider) != id) return;
      await ref.read(eventsProvider.notifier).refresh();
      if (!context.mounted) return;
      openPendingIfPresent(ref.read(eventsProvider));
      if (ref.read(pendingEventIdProvider) == id) {
        ref.read(pendingEventIdProvider.notifier).state = null;
      }
    });
    final controller = ref.read(eventsProvider.notifier);
    final settings = ref.watch(settingsNotifierProvider);

    final dayGroups = controller.groupedEvents;
    // Null until the OS status is read: no body yet, so the "Allow" empty
    // state never flashes before the real one. For Google and Microsoft it
    // follows the account of the active source.
    final permissionState = ref.watch(activeCalendarAccessProvider);

    // Stale notice: the last refresh failed offline or by timeout, and the
    // cached events are shown.
    final outcome = controller.lastOutcome;
    final isStale =
        outcome != null &&
        outcome.failures.values.any(
          (f) => f is OfflineFailure || f is TimeoutFailure,
        );
    final l10n = AppLocalizations.of(context);
    final lastSuccessAt = controller.lastSuccessAt;
    String? staleText;
    if (isStale &&
        permissionState == CalendarPermissionState.fullAccess &&
        dayGroups.isNotEmpty) {
      if (lastSuccessAt == null) {
        staleText = l10n.eventsOffline;
      } else {
        final last = lastSuccessAt.toLocal();
        final today = controller.now.toLocal();
        final sameDay =
            last.year == today.year &&
            last.month == today.month &&
            last.day == today.day;
        final format = controller.timeFormat;
        staleText = l10n.eventsLastUpdated(
          sameDay
              ? format.time(lastSuccessAt)
              : format.editorDateTime(lastSuccessAt),
        );
      }
    }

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
                          Flexible(
                            child: Text(
                              l10n.navTabEvents,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.5,
                                color: palette.foreground,
                              ),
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
                          SizedBox.square(
                            dimension: AppSizes.minTapTarget,
                            child: Material(
                              color: palette.primaryFill,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => _openEditor(context),
                                child: Icon(
                                  AppIcons.add.regular,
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

              if (staleText != null)
                SliverToBoxAdapter(
                  child: _OfflineNotice(
                    text: staleText,
                    onTap: () => controller.refresh(),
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
                            AppIcons.calendar.regular,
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

/// One-line notice above the list when the shown events may be out of date;
/// tapping it refreshes (temporary UI).
class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: palette.mutedForeground),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
