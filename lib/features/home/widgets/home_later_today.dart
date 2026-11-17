import 'package:flutter/material.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/widgets/home_mode_icon.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_scroll_reveal.dart';
import 'package:navigatemyday/ui/event_row.dart';

/// "Later today" (V-HOME-9): a heading and one [EventRow] card per stop after
/// the first, [AppSpacing.sm] apart. Each row opens the detail sheet through
/// [onTap]; there is no "Go" button.
class HomeLaterToday extends StatelessWidget {
  const HomeLaterToday({
    super.key,
    required this.stops,
    required this.timeFormat,
    required this.onTap,
    this.focusNodeFor,
  });

  /// The stops after the first, in order.
  final List<HomeStop> stops;
  final EventTimeFormat timeFormat;
  final ValueChanged<HomeStop> onTap;

  /// The focus node of a stop's row, for focus return after its detail.
  final FocusNode? Function(HomeStop stop)? focusNodeFor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(
            l10n.homeLaterTodayHeading.toUpperCase(),
            style: AppTextStyles.sectionLabel(palette),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < stops.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          AppScrollReveal(
            child: _RowCard(
              child: EventRow(
                variant: EventRowVariant.home,
                title: stops[i].title,
                time: timeFormat.time(stops[i].startsAt),
                location: stops[i].address,
                badge: stops[i].etaMinutes == null
                    ? null
                    : EventRowEtaBadge(
                        modeIcon: homeModeIcon(stops[i].travelMode),
                        label: l10n.homeEtaPill(stops[i].etaMinutes!),
                        semanticLabel: l10n.homeEtaMinutesSpoken(
                          stops[i].etaMinutes!,
                        ),
                      ),
                focusNode: focusNodeFor?.call(stops[i]),
                onTap: () => onTap(stops[i]),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// `surface` card with a `border` hairline around a full-bleed [EventRow]
/// (V-HOME-17); clips the press overlay and focus ring to the corners.
class _RowCard extends StatelessWidget {
  const _RowCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppRadius.lg);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: radius,
        border: Border.all(color: palette.border, width: AppStroke.hairline),
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}
