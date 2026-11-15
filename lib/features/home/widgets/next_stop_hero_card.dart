import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

/// Hero card highlighting the user's next upcoming stop and recommended departure time.
class NextStopHeroCard extends StatelessWidget {
  const NextStopHeroCard({
    super.key,
    required this.stop,
    required this.onStartDirections,
    required this.onTap,
  });

  final HomeStop stop;
  final VoidCallback onStartDirections;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final buttonBackground = isLight ? Colors.white : palette.surface;
    final buttonTextColor = isLight
        ? palette.primary
        : palette.primarySoftForeground;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          color: palette.primary,
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              palette.primary,
              palette.primary.withValues(alpha: 0.92),
            ],
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: palette.primary.withValues(alpha: 0.25),
              offset: const Offset(0, 4),
              blurRadius: 16,
            ),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Top row: Travel mode overline and ETA pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'NEXT STOP · ${stop.travelMode.label.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: palette.primaryForeground.withValues(
                          alpha: 0.82,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${stop.etaMinutes} min',
                        style: AppTextStyles.tabular(
                          TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.primaryForeground,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Bold headline: Leave by time
                Text(
                  'Leave by ${stop.leaveByLabel}',
                  style: AppTextStyles.tabular(
                    TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.3,
                      color: palette.primaryForeground,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // Stop title
                Text(
                  stop.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: palette.primaryForeground.withValues(alpha: 0.95),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // Metadata row: pin icon + time range & location
                Row(
                  children: <Widget>[
                    Icon(
                      CupertinoIcons.map_pin_ellipse,
                      size: 14,
                      color: palette.primaryForeground.withValues(alpha: 0.82),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${stop.timeRangeLabel} · ${stop.location}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: palette.primaryForeground.withValues(
                            alpha: 0.85,
                          ),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Full-width light button
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: onStartDirections,
                    icon: Icon(
                      CupertinoIcons.location_fill,
                      size: 16,
                      color: buttonTextColor,
                    ),
                    label: Text(
                      'Start directions',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: buttonTextColor,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonBackground,
                      foregroundColor: buttonTextColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: const Size.fromHeight(46),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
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
