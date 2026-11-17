import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/features/announce/announced_directions.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_places_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_stops_provider.dart';
import 'package:navigatemyday/features/assisted_care/providers/assisted_care_sync_provider.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_icons.dart';

// Component dimensions with no spacing or size token.
const double _heroButtonMinHeight = 56;
const double _placeCardMinHeight = 72;
const double _gearIconSize = 24;
const double _buttonIconSize = 20;
const double _placeIconSize = 24;
const double _dotSize = 8;
const double _chevronSize = 16;

/// Above this text scale the Quick Places use one column (AC-R22, Q15).
const double _singleColumnTextScale = 1.3;

/// Simplified, large-type "next stop" dashboard for Assisted Care Mode.
///
/// Reads [assistedCareStopsProvider] (hero and LATER TODAY) and
/// [assistedCarePlacesProvider] (Quick Places); directions go through the
/// Maps launcher (AC-R9, AC-R15, AC-R25).
class AssistedCareHomePage extends ConsumerStatefulWidget {
  const AssistedCareHomePage({super.key});

  @override
  ConsumerState<AssistedCareHomePage> createState() =>
      _AssistedCareHomePageState();
}

class _AssistedCareHomePageState extends ConsumerState<AssistedCareHomePage> {
  @override
  void initState() {
    super.initState();
    // First time shown after launch: load the Groups data (AC-R27).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(assistedCareSyncProvider.notifier).ensureSynced();
    });
  }

  void _showFailure() {
    final palette = context.palette;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).mapsOpenFailed,
            style: TextStyle(color: palette.primaryForeground),
          ),
          backgroundColor: palette.foreground,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  /// Opens directions to [stop] (AC-R9, AC-R15); SnackBar on failure (AC-R38).
  Future<void> _openStop(HomeStop stop) async {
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
    _showFailure();
  }

  /// Opens directions to [place] (AC-R25); SnackBar on failure (AC-R38).
  Future<void> _openPlace(PlaceEntry place) async {
    final result = await ref.read(placesActionsProvider.notifier).go(place);
    if (!mounted || !result.isErr) return;
    _showFailure();
  }

  void _openSettings() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (ctx) => Scaffold(
          backgroundColor: ctx.palette.background,
          appBar: AppBar(
            backgroundColor: ctx.palette.background,
            scrolledUnderElevation: 0,
            elevation: 0,
            leading: IconButton(
              icon: Icon(AppIcons.back.regular, color: ctx.palette.foreground),
              tooltip: AppLocalizations.of(ctx).assistedCareBackTooltip,
              constraints: const BoxConstraints(
                minWidth: AppSizes.minTapTarget,
                minHeight: AppSizes.minTapTarget,
              ),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ),
          body: const SettingsPage(),
        ),
      ),
    );
  }

  IconData _iconForPlace(PlaceEntry place) {
    // English name heuristics are kept as-is (Q16).
    final name = place.name.toLowerCase();
    if (place.category == PlaceCategory.home || name.contains('home')) {
      return AppIcons.home.regular;
    }
    if (place.category == PlaceCategory.clinic || name.contains('clinic')) {
      return AppIcons.bandage.regular;
    }
    if (place.category == PlaceCategory.fitness || name.contains('gym')) {
      return AppIcons.flash.regular;
    }
    if (place.category == PlaceCategory.work) {
      return AppIcons.briefcase.regular;
    }
    return AppIcons.place.regular;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final stops = ref.watch(assistedCareStopsProvider);
    final places = ref.watch(assistedCarePlacesProvider);
    final now = ref.watch(currentNowProvider);
    final settings = ref.watch(settingsNotifierProvider);
    final timeFormat = EventTimeFormat(use24HourTime: settings.use24HourTime);
    final locale = Localizations.localeOf(context).toString();
    final dateLine = DateFormat.MMMMEEEEd(locale).format(now.toLocal());
    final singleColumn =
        MediaQuery.textScalerOf(context).scale(1) > _singleColumnTextScale;
    final heading = places.isGroupSource
        ? l10n.assistedCareGroupPlaces(places.groupName!)
        : l10n.assistedCareSavedPlaces;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => ref.read(assistedCareSyncProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        dateLine,
                        style: AppTextStyles.tabular(
                          textTheme.labelLarge!.copyWith(
                            color: palette.mutedForeground,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.assistedCareHeading,
                          style: textTheme.headlineLarge!.copyWith(
                            color: palette.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(AppIcons.settings.regular),
                  iconSize: _gearIconSize,
                  tooltip: l10n.assistedCareSettingsTooltip,
                  color: palette.foreground,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.minTapTarget,
                    minHeight: AppSizes.minTapTarget,
                  ),
                  onPressed: _openSettings,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            _HeroCard(
              stop: stops.isEmpty ? null : stops.first,
              timeFormat: timeFormat,
              now: now,
              onDirections: _openStop,
            ),
            if (settings.showLaterToday && stops.length > 1) ...[
              const SizedBox(height: AppSpacing.xxl),
              _LaterTodayCard(
                stops: stops.skip(1).toList(),
                timeFormat: timeFormat,
                onDirections: _openStop,
              ),
            ],
            if (places.entries.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxl),
              Text(
                heading.toUpperCase(),
                style: textTheme.labelSmall!.copyWith(
                  color: palette.mutedForeground,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _PlacesGrid(
                columns: singleColumn ? 1 : 2,
                children: <Widget>[
                  for (final place in places.entries)
                    _CarePlaceCard(
                      place: place,
                      icon: _iconForPlace(place),
                      onTap: () => _openPlace(place),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.stop,
    required this.timeFormat,
    required this.now,
    required this.onDirections,
  });

  final HomeStop? stop;
  final EventTimeFormat timeFormat;
  final DateTime now;
  final ValueChanged<HomeStop> onDirections;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final activeStop = stop;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: palette.primary, width: AppStroke.selected),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: activeStop != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  (activeStop.startsAt.isAfter(now)
                          ? l10n.assistedCareStartsAt(
                              timeFormat.time(activeStop.startsAt),
                            )
                          : l10n.assistedCareStartedAt(
                              timeFormat.time(activeStop.startsAt),
                            ))
                      .toUpperCase(),
                  style: AppTextStyles.tabular(
                    textTheme.labelMedium!.copyWith(
                      color: palette.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  activeStop.title,
                  style: textTheme.headlineMedium!.copyWith(
                    color: palette.foreground,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.assistedCareHeroMeta(
                    timeFormat.timeRange(
                      activeStop.startsAt,
                      activeStop.endsAt,
                    ),
                    activeStop.address,
                  ),
                  style: AppTextStyles.tabular(
                    textTheme.titleSmall!.copyWith(
                      color: palette.mutedForeground,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(_heroButtonMinHeight),
                      backgroundColor: palette.primaryFill,
                      foregroundColor: palette.primaryForeground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      textStyle: textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: Icon(
                      AppIcons.navigation.regular,
                      size: _buttonIconSize,
                    ),
                    label: Text(l10n.assistedCareTakeMeThere),
                    onPressed: () => onDirections(activeStop),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      AppIcons.success.fill,
                      color: palette.success,
                      size: _placeIconSize,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.assistedCareAllClearTitle,
                        style: textTheme.titleLarge!.copyWith(
                          color: palette.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.assistedCareAllClearBody,
                  style: textTheme.bodyLarge!.copyWith(
                    color: palette.mutedForeground,
                  ),
                ),
              ],
            ),
    );
  }
}

class _LaterTodayCard extends StatelessWidget {
  const _LaterTodayCard({
    required this.stops,
    required this.timeFormat,
    required this.onDirections,
  });

  final List<HomeStop> stops;
  final EventTimeFormat timeFormat;
  final ValueChanged<HomeStop> onDirections;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.border, width: AppStroke.hairline),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.assistedCareLaterToday.toUpperCase(),
            style: textTheme.labelSmall!.copyWith(
              color: palette.mutedForeground,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final s in stops)
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                onTap: () => onDirections(s),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.minTapTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                      horizontal: AppSpacing.xs,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          AppIcons.radioOff.fill,
                          size: _dotSize,
                          color: palette.primary,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            l10n.assistedCareLaterRow(
                              timeFormat.time(s.startsAt),
                              s.title,
                            ),
                            style: AppTextStyles.tabular(
                              textTheme.titleMedium!.copyWith(
                                color: palette.foreground,
                              ),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          AppIcons.chevronForward.regular,
                          size: _chevronSize,
                          color: palette.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Quick Places in [columns] equal columns; each row is as tall as its tallest
/// card, so cards size to their content (AC-R22).
class _PlacesGrid extends StatelessWidget {
  const _PlacesGrid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: AppSpacing.md));
      }
      final cells = <Widget>[];
      for (var c = 0; c < columns; c++) {
        if (c > 0) cells.add(const SizedBox(width: AppSpacing.md));
        cells.add(
          Expanded(
            child: i + c < children.length
                ? children[i + c]
                : const SizedBox.shrink(),
          ),
        );
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _CarePlaceCard extends StatelessWidget {
  const _CarePlaceCard({
    required this.place,
    required this.icon,
    required this.onTap,
  });

  final PlaceEntry place;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: _placeCardMinHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: palette.border,
              width: AppStroke.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: _placeIconSize, color: palette.primary),
              const SizedBox(height: AppSpacing.sm),
              Text(
                place.name,
                style: textTheme.titleMedium!.copyWith(
                  color: palette.foreground,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
