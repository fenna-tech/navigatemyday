import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/ui/nav_pill.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/announce/announced_directions.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/events/widgets/permission_empty_state.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/home/widgets/later_today_stop_card.dart';
import 'package:navigatemyday/features/home/widgets/next_stop_hero_card.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// Next Up primary itinerary view: today's remaining stops with an address,
/// derived from the events data (H-R1) by [homeStopsProvider].
///
/// Read-only (H-R30): directions open the maps app (H-R23); nothing edits
/// events.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  void _showSnackBar(String message) {
    final palette = context.palette;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(color: palette.primaryForeground),
          ),
          backgroundColor: palette.foreground,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  /// Opens directions to [stop]'s address with its travel mode (H-R23); shows
  /// a SnackBar when the maps app cannot be opened (H-R26).
  Future<void> _startDirections(HomeStop stop) async {
    var result = AnnouncedOpenResult.failed;
    try {
      result = await ref
          .read(announcedDirectionsProvider)
          .open(
            target: EventAnnounceTarget(stop.title, stop.address),
            address: stop.address,
            mode: stop.travelMode,
            settings: ref.read(settingsNotifierProvider),
            l10n: AppLocalizations.of(context),
          );
    } on Object {
      result = AnnouncedOpenResult.failed;
    }
    if (result != AnnouncedOpenResult.failed || !mounted) return;
    _showSnackBar(AppLocalizations.of(context).mapsOpenFailed);
  }

  void _showStopDetailSheet(HomeStop stop, EventTimeFormat timeFormat) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  stop.title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                    color: palette.foreground,
                  ),
                ),
                const SizedBox(height: 16),
                _DetailRow(
                  icon: AppIcons.clock.regular,
                  text: timeFormat.timeRange(stop.startsAt, stop.endsAt),
                  isTabular: true,
                ),
                const SizedBox(height: 12),
                _DetailRow(icon: AppIcons.place.regular, text: stop.address),
                const SizedBox(height: 12),
                _DetailRow(
                  icon: AppIcons.compass.regular,
                  text: stop.etaMinutes == null
                      ? stop.travelMode.label
                      : l10n.homeDetailModeEta(
                          stop.travelMode.label,
                          stop.etaMinutes!,
                        ),
                  isTabular: true,
                ),
                if (stop.calendarName.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: AppIcons.calendar.regular,
                    text: stop.calendarName,
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _startDirections(stop);
                    },
                    icon: Icon(AppIcons.navigation.regular, size: 16),
                    label: Text(l10n.homeStartDirections),
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.primaryFill,
                      foregroundColor: palette.primaryForeground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The permission empty state for [state] (not full access), the same copy
  /// and action as Events (H-R31).
  Widget _buildPermissionEmptyState(CalendarPermissionState state) {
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
      _ => PermissionEmptyState(
        message: l10n.eventsPermissionDenied,
        actionLabel: l10n.eventsPermissionFix,
        onAction: openRecovery,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsNotifierProvider);
    // Null until the OS status is read: no body yet, so the "Allow" empty
    // state never flashes before the real one. For Google and Microsoft it
    // follows the account of the active source.
    final calendarPermission = ref.watch(activeCalendarAccessProvider);
    final homeState = ref.watch(homeStopsProvider);
    // The headline depends on "now" even when the stops do not change.
    final now = ref.watch(currentNowProvider);

    return SafeArea(
      bottom: false,
      child: Builder(
        builder: (context) {
          final stops = homeState.stops;
          final clearance = NavPillClearance.of(context);
          final timeFormat = EventTimeFormat(
            use24HourTime: settings.use24HourTime,
          );

          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              clearance > 0 ? clearance : 32,
            ),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.navTabNextUp,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                        color: palette.foreground,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      AppIcons.settings.regular,
                      color: palette.foreground,
                    ),
                    tooltip: l10n.settingsTitle,
                    constraints: const BoxConstraints(
                      minWidth: AppSizes.minTapTarget,
                      minHeight: AppSizes.minTapTarget,
                    ),
                    onPressed: () => context.go(AppRoutes.settings),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (calendarPermission == null)
                const SizedBox.shrink()
              else if (!homeState.hasCalendarAccess)
                _buildPermissionEmptyState(calendarPermission)
              else if (stops.isEmpty)
                const _EmptyScheduleCard()
              else ...<Widget>[
                NextStopHeroCard(
                  stop: stops.first,
                  headline: stops.first.startsAt.isAfter(now)
                      ? l10n.homeStartsAt(timeFormat.time(stops.first.startsAt))
                      : l10n.homeStartedAt(
                          timeFormat.time(stops.first.startsAt),
                        ),
                  timeRange: timeFormat.timeRange(
                    stops.first.startsAt,
                    stops.first.endsAt,
                  ),
                  onStartDirections: () => _startDirections(stops.first),
                  onTap: () => _showStopDetailSheet(stops.first, timeFormat),
                ),
                if (stops.length > 1) ...<Widget>[
                  const SizedBox(height: 24),
                  Text(
                    l10n.assistedCareLaterToday.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: palette.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (int i = 1; i < stops.length; i++) ...<Widget>[
                    if (i > 1) const SizedBox(height: 10),
                    LaterTodayStopCard(
                      stop: stops[i],
                      subtitle: stops[i].etaMinutes == null
                          ? timeFormat.time(stops[i].startsAt)
                          : l10n.homeLaterSubtitleEta(
                              timeFormat.time(stops[i].startsAt),
                              stops[i].etaMinutes!,
                            ),
                      onGo: () => _startDirections(stops[i]),
                      onTap: () => _showStopDetailSheet(stops[i], timeFormat),
                    ),
                  ],
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _EmptyScheduleCard extends StatelessWidget {
  const _EmptyScheduleCard();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              AppIcons.verified.regular,
              size: 28,
              color: palette.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.homeEmptyTitle,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: palette.foreground,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.homeEmptyBody,
            style: TextStyle(
              fontSize: 14,
              color: palette.mutedForeground,
              height: 1.35,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: () =>
                    StatefulNavigationShell.maybeOf(context)
                        ?.goBranch(NavPillDestination.events.index),
                icon: Icon(AppIcons.calendar.regular, size: 16),
                label: Text(l10n.homeViewEvents),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(130, 48),
                  foregroundColor: palette.primary,
                  side: BorderSide(color: palette.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    StatefulNavigationShell.maybeOf(context)
                        ?.goBranch(NavPillDestination.places.index),
                icon: Icon(AppIcons.place.regular, size: 16),
                label: Text(l10n.homeSavedPlaces),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(130, 48),
                  foregroundColor: palette.primary,
                  side: BorderSide(color: palette.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.text,
    this.isTabular = false,
  });

  final IconData icon;
  final String text;
  final bool isTabular;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: palette.foreground,
    );

    return Row(
      children: <Widget>[
        Icon(icon, size: 16, color: palette.mutedForeground),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: isTabular ? AppTextStyles.tabular(style) : style,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
