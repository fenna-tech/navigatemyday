import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

/// Card item representing a subsequent destination scheduled for later in the day.
///
/// [subtitle] is the start time, plus the ETA when known (H-R19); the page
/// formats it.
class LaterTodayStopCard extends StatelessWidget {
  const LaterTodayStopCard({
    super.key,
    required this.stop,
    required this.subtitle,
    required this.onGo,
    required this.onTap,
  });

  final HomeStop stop;
  final String subtitle;
  final VoidCallback onGo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              // Left column: Title and start time / ETA
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      stop.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.foreground,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.tabular(
                        TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: palette.mutedForeground,
                        ),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Right: Quick navigation action pill
              SizedBox(
                width: 48,
                height: 48,
                child: FilledButton(
                  onPressed: onGo,
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.primarySoft,
                    foregroundColor: palette.primarySoftForeground,
                    elevation: 0,
                    padding: EdgeInsets.zero,
                    shape: const StadiumBorder(),
                    minimumSize: const Size(48, 48),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    l10n.homeGo,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: palette.primarySoftForeground,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
