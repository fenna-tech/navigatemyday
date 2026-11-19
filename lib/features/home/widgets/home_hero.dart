import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/home/home_headline.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/widgets/home_mode_icon.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/hero_next_stop.dart';

/// Home's hero for the first stop (V-HOME-6..8, V-HOME-18): maps a
/// [HomeStop] to the localized strings of [HeroNextStop.stop].
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.stop,
    required this.now,
    required this.timeFormat,
    required this.onDirections,
    required this.onTap,
    this.directionsFocusNode,
    this.locationOff = false,
  });

  final HomeStop stop;
  final DateTime now;
  final EventTimeFormat timeFormat;
  final VoidCallback onDirections;
  final VoidCallback onTap;
  final FocusNode? directionsFocusNode;
  final bool locationOff;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final eta = stop.etaMinutes;
    final modeLabel = stop.travelMode.label;
    final headline = _headlineText(
      homeHeadline(startsAt: stop.startsAt, now: now, etaMinutes: eta),
      l10n,
    );
    final metadata = l10n.homeLaterSubtitle(
      timeFormat.timeRange(stop.startsAt, stop.endsAt),
      stop.address,
    );
    final live = isLiveEta(
      platform: defaultTargetPlatform,
      mode: stop.travelMode,
    );

    final hint =
        eta == null &&
            !stop.etaPending &&
            stop.startsAt.isAfter(now) &&
            !locationOff
        ? l10n.homeNoEtaHint
        : null;

    final overlineSpoken = l10n.homeHeroOverlineSpoken(modeLabel);
    final sentences = <String>[
      eta == null
          ? overlineSpoken
          : '$overlineSpoken, ${l10n.homeEtaMinutesSpoken(eta)}',
      headline,
      stop.title,
      metadata,
      if (eta != null)
        live ? l10n.homeEtaLiveSpoken(eta) : l10n.homeEtaPlainSpoken(eta),
      ?hint,
      // Pending: the spinner node speaks "Updating travel time" (A11Y-HOME-6).
    ];

    return HeroNextStop.stop(
      overline: l10n.homeHeroOverline(modeLabel).toUpperCase(),
      modeIcon: homeModeIcon(stop.travelMode),
      etaChipLabel: eta == null ? null : l10n.homeEtaPill(eta),
      headline: headline,
      title: stop.title,
      metadata: metadata,
      etaLine: eta == null
          ? null
          : (live ? l10n.homeEtaLive(eta) : l10n.homeEtaPlain(eta)),
      hint: hint,
      updating: stop.etaPending,
      updatingText: l10n.homeEtaUpdating,
      updatingSemanticLabel: l10n.homeEtaUpdatingLabel,
      semanticLabel: '${sentences.join('. ')}.',
      directionsLabel: l10n.homeDirections,
      directionsSemanticLabel: l10n.homeDirectionsTo(stop.title),
      onDirections: onDirections,
      onTap: onTap,
      directionsFocusNode: directionsFocusNode,
    );
  }

  String _headlineText(
    HomeHeadline headline,
    AppLocalizations l10n,
  ) => switch (headline) {
    HomeHeadlineLeaveBy(:final at) => l10n.homeLeaveBy(timeFormat.time(at)),
    HomeHeadlineLeaveNow() => l10n.homeLeaveNow,
    HomeHeadlineStartsAt(:final at) => l10n.homeStartsAt(timeFormat.time(at)),
    HomeHeadlineStartedAt(:final at) => l10n.homeStartedAt(timeFormat.time(at)),
  };
}
