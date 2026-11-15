import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

/// Single calendar event row card used in the 30-day itinerary lookahead (S3).
class EventRowCard extends StatelessWidget {
  const EventRowCard({
    super.key,
    required this.event,
    required this.effectiveMode,
    required this.timeRangeText,
    required this.onTap,
  });

  final CalendarEvent event;
  final TravelMode effectiveMode;
  final String timeRangeText;
  final VoidCallback onTap;

  static IconData _getModeIcon(TravelMode mode) {
    switch (mode) {
      case TravelMode.driving:
        return CupertinoIcons.car;
      case TravelMode.walking:
        return CupertinoIcons.person;
      case TravelMode.transit:
        return CupertinoIcons.tram_fill;
      case TravelMode.cycling:
        return CupertinoIcons.arrow_right_circle;
    }
  }

  Widget? _buildTrailingBadge(BuildContext context) {
    final palette = context.palette;

    if (!event.isWritable) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.lock,
            size: 13,
            color: palette.mutedForeground,
          ),
          const SizedBox(width: 4),
          Text(
            'Read-only',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: palette.mutedForeground,
            ),
          ),
        ],
      );
    }

    if (event.groupName != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: palette.primarySoft,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          'Group',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: palette.primarySoftForeground,
          ),
        ),
      );
    }

    if (event.etaMinutes != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getModeIcon(effectiveMode),
            size: 13,
            color: palette.primary,
          ),
          const SizedBox(width: 4),
          Text(
            '${event.etaMinutes}m',
            style: AppTextStyles.tabular(
              TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.primary,
              ),
            ),
          ),
        ],
      );
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final trailingBadge = _buildTrailingBadge(context);
    final subtitleText =
        event.location != null && event.location!.trim().isNotEmpty
            ? '$timeRangeText · ${event.location}'
            : timeRangeText;

    return Semantics(
      button: true,
      label: event.title,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Ink(
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.border, width: 1),
              ),
              padding: const EdgeInsets.all(12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 4,
                      decoration: BoxDecoration(
                        color: Color(event.colorValue),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  event.title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (trailingBadge != null) ...[
                                const SizedBox(width: 8),
                                trailingBadge,
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitleText,
                            style: AppTextStyles.tabular(
                              TextStyle(
                                fontSize: 13,
                                color: palette.mutedForeground,
                              ),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
