import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/widgets/later_today_stop_card.dart';
import 'package:navigatemyday/features/home/widgets/next_stop_hero_card.dart';

/// Next Up primary itinerary view displaying the user's daily schedule.
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    this.onSwitchTab,
  });

  final HomeController controller;
  final ValueChanged<int>? onSwitchTab;

  void _showRouteAllSnackBar(BuildContext context, int count) {
    final palette = context.palette;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Routing all $count stops in Maps...',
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

  void _startDirections(BuildContext context, HomeStop stop) {
    final palette = context.palette;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Starting directions to ${stop.title}...',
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

  void _showStopDetailSheet(BuildContext context, HomeStop stop) {
    final palette = context.palette;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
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
                  icon: CupertinoIcons.clock,
                  text: '${stop.timeRangeLabel} · Leave by ${stop.leaveByLabel}',
                  isTabular: true,
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  icon: CupertinoIcons.map_pin_ellipse,
                  text: stop.location,
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  icon: CupertinoIcons.compass,
                  text: '${stop.travelMode.label} · ${stop.etaMinutes} min ETA',
                  isTabular: true,
                ),
                if (stop.calendarName.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: CupertinoIcons.calendar,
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
                      _startDirections(context, stop);
                    },
                    icon: const Icon(CupertinoIcons.location_fill, size: 16),
                    label: const Text('Start directions'),
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.primary,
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final stops = controller.stops;
          final notice = controller.notice;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: <Widget>[
              // Header row: Screen title and optional Route All button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Text(
                    'Next Up',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                      color: palette.foreground,
                    ),
                  ),
                  if (stops.length > 1)
                    SizedBox(
                      height: 44,
                      child: Center(
                        child: OutlinedButton(
                          onPressed: () =>
                              _showRouteAllSnackBar(context, stops.length),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: palette.surface,
                            foregroundColor: palette.foreground,
                            side: BorderSide(color: palette.border),
                            shape: const StadiumBorder(),
                            minimumSize: const Size(44, 36),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          child: Text(
                            'Route all (${stops.length})',
                            style: AppTextStyles.tabular(
                              TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: palette.foreground,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              // Non-blocking notice banner if present
              if (notice != null) ...<Widget>[
                _NoticeBanner(
                  notice: notice,
                  onAction: () => controller.clearNotice(),
                ),
                const SizedBox(height: 16),
              ],
              // Empty State or Scheduled Stops
              if (stops.isEmpty)
                _EmptyScheduleCard(onSwitchTab: onSwitchTab)
              else ...<Widget>[
                NextStopHeroCard(
                  stop: stops.first,
                  onStartDirections: () =>
                      _startDirections(context, stops.first),
                  onTap: () => _showStopDetailSheet(context, stops.first),
                ),
                if (stops.length > 1) ...<Widget>[
                  const SizedBox(height: 24),
                  Text(
                    'LATER TODAY',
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
                      onGo: () => _startDirections(context, stops[i]),
                      onTap: () => _showStopDetailSheet(context, stops[i]),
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

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.notice,
    required this.onAction,
  });

  final HomeNotice notice;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: palette.warningSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: palette.warning.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            CupertinoIcons.exclamationmark_triangle,
            size: 18,
            color: palette.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              notice.message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: palette.foreground,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              foregroundColor: palette.warning,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(
              notice.actionLabel,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyScheduleCard extends StatelessWidget {
  const _EmptyScheduleCard({
    this.onSwitchTab,
  });

  final ValueChanged<int>? onSwitchTab;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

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
              CupertinoIcons.checkmark_seal,
              size: 28,
              color: palette.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "You're all clear for today",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: palette.foreground,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "No remaining stops with addresses on today's schedule.",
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
                onPressed: () => onSwitchTab?.call(1),
                icon: const Icon(CupertinoIcons.calendar, size: 16),
                label: const Text('View Events'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(130, 44),
                  foregroundColor: palette.primary,
                  side: BorderSide(color: palette.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => onSwitchTab?.call(2),
                icon: const Icon(CupertinoIcons.map_pin, size: 16),
                label: const Text('Saved Places'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(130, 44),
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
