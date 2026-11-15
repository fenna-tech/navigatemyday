import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_row_card.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/features/places/models/place.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';

/// Events screen presenting a 30-day chronological lookahead (S3).
///
/// Rebuilds on [eventsProvider], which also notifies on every settings
/// change (banner and source badge). [NowRefresher] keeps "now" current on
/// app resume and at local midnight (R28).
class EventsPage extends ConsumerWidget {
  const EventsPage({super.key, required this.placesController});

  final PlacesController placesController;

  void _openDetail(BuildContext context, String eventId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => EventDetailSheet(
        placesController: placesController,
        eventId: eventId,
      ),
    );
  }

  void _openEditor(BuildContext context, [CalendarEvent? existingEvent]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => EventEditorSheet(
        placesController: placesController,
        existingEvent: existingEvent,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;

    ref.watch(eventsProvider);
    final controller = ref.read(eventsProvider.notifier);
    final settingsController = ref.watch(settingsControllerProvider);

    final dayGroups = controller.groupedEvents;
    final needsPermissionBanner =
        settingsController.permissionState !=
        CalendarPermissionState.fullAccess;

    final page = Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: CustomScrollView(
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
                            settingsController.activeSource.shortLabel,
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
                            color: palette.primary,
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

                    // Optional warning banner for limited or denied permissions
                    if (needsPermissionBanner) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: palette.warningSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: palette.warning.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.exclamationmark_triangle_fill,
                              color: palette.warning,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                settingsController.permissionState ==
                                        CalendarPermissionState.writeOnly
                                    ? 'Write-only calendar access. Cannot read upcoming events.'
                                    : 'Calendar access denied. Tap Fix to enable access.',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: palette.warning,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              child: CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                color: palette.warning,
                                borderRadius: BorderRadius.circular(8),
                                minimumSize: const Size(44, 44),
                                onPressed: () {
                                  PermissionRecoverySheet.show(
                                    context,
                                    controller: settingsController,
                                  );
                                },
                                child: const Text(
                                  'Fix',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (dayGroups.isEmpty)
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
                              timeRangeText: controller.formatTimeRange(event),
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
    );
    return NowRefresher(child: page);
  }
}
