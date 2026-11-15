import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/home/home_strings.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/features/places/places_selection.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';

/// High-contrast, simplified care dashboard for Assisted Care Mode (S2).
class AssistedCareHomePage extends ConsumerWidget {
  const AssistedCareHomePage({super.key, required this.settingsController});

  final SettingsController settingsController;

  static const List<String> _weekdays = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String _formatDate(DateTime dt) {
    final weekday = _weekdays[dt.weekday - 1];
    final month = _months[dt.month - 1];
    return '$weekday, $month ${dt.day}';
  }

  IconData _iconForPlace(PlaceEntry place) {
    if (place.category == PlaceCategory.home ||
        place.name.toLowerCase().contains('home')) {
      return CupertinoIcons.house_fill;
    }
    if (place.category == PlaceCategory.clinic ||
        place.name.toLowerCase().contains('clinic')) {
      return CupertinoIcons.bandage_fill;
    }
    if (place.category == PlaceCategory.fitness ||
        place.name.toLowerCase().contains('gym')) {
      return CupertinoIcons.bolt_fill;
    }
    if (place.category == PlaceCategory.work) {
      return CupertinoIcons.briefcase_fill;
    }
    return CupertinoIcons.map_pin_ellipse;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    // Same stops as Home (H-R36).
    final stops = ref.watch(homeStopsProvider).stops;
    final now = ref.watch(currentNowProvider);

    // Places page order: pinned, then private A-Z, then shared (P-R54).
    final sections = buildPlacesSections(
      ref.watch(placeEntriesProvider).valueOrNull ?? const <PlaceEntry>[],
      query: '',
      filter: PlacesFilter.all,
    );
    final allPlaces = <PlaceEntry>[
      ...sections.pinned,
      ...sections.mine,
      for (final section in sections.shared) ...section.places,
    ];

    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        final timeFormat = EventTimeFormat(
          use24HourTime: settingsController.use24HourTime,
        );
        final hasStops = stops.isNotEmpty;
        final carePlaces = allPlaces
            .where((p) => p.isShared || p.isPinned)
            .take(4)
            .toList();
        final displayPlaces = carePlaces.isNotEmpty
            ? carePlaces
            : allPlaces.take(4).toList();

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              // Header row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _formatDate(DateTime.now()),
                          style: AppTextStyles.tabular(
                            TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: palette.mutedForeground,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Your next stop',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                            color: palette.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      icon: const Icon(CupertinoIcons.gear),
                      iconSize: 24,
                      tooltip: 'Open settings',
                      color: palette.foreground,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (ctx) => Scaffold(
                              backgroundColor: ctx.palette.background,
                              appBar: AppBar(
                                backgroundColor: ctx.palette.background,
                                surfaceTintColor: Colors.transparent,
                                elevation: 0,
                                leading: IconButton(
                                  icon: Icon(
                                    CupertinoIcons.back,
                                    color: ctx.palette.foreground,
                                  ),
                                  tooltip: 'Back',
                                  onPressed: () => Navigator.of(ctx).pop(),
                                ),
                              ),
                              body: SettingsPage(
                                settingsController: settingsController,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Hero Card
              _HeroCard(
                stop: hasStops ? stops.first : null,
                timeFormat: timeFormat,
                now: now,
              ),

              // Later Today
              if (settingsController.showLaterToday && stops.length > 1) ...[
                const SizedBox(height: 24),
                _LaterTodayCard(
                  stops: stops.skip(1).toList(),
                  timeFormat: timeFormat,
                ),
              ],

              // Saved Places · Care Group
              const SizedBox(height: 24),
              Text(
                'SAVED PLACES · CARE GROUP',
                style: AppTextStyles.tabular(
                  TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: palette.mutedForeground,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: displayPlaces.map((place) {
                  return _CarePlaceCard(
                    place: place,
                    icon: _iconForPlace(place),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({this.stop, required this.timeFormat, required this.now});

  final HomeStop? stop;
  final EventTimeFormat timeFormat;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final activeStop = stop;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.primary, width: 2),
      ),
      padding: const EdgeInsets.all(18),
      child: activeStop != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  (activeStop.startsAt.isAfter(now)
                          ? HomeStrings.startsAt(
                              timeFormat.time(activeStop.startsAt),
                            )
                          : HomeStrings.startedAt(
                              timeFormat.time(activeStop.startsAt),
                            ))
                      .toUpperCase(),
                  style: AppTextStyles.tabular(
                    TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: palette.primary,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  activeStop.title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: palette.foreground,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${timeFormat.timeRange(activeStop.startsAt, activeStop.endsAt)} · ${activeStop.address}',
                  style: AppTextStyles.tabular(
                    TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: palette.mutedForeground,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.primaryFill,
                      foregroundColor: palette.primaryForeground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(CupertinoIcons.location_fill, size: 20),
                    label: const Text('Take me there'),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Starting directions to ${activeStop.title}...',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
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
                      CupertinoIcons.checkmark_circle_fill,
                      color: palette.success,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "You're all clear today",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: palette.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap any saved place below for directions.',
                  style: TextStyle(
                    fontSize: 15,
                    color: palette.mutedForeground,
                  ),
                ),
              ],
            ),
    );
  }
}

class _LaterTodayCard extends StatelessWidget {
  const _LaterTodayCard({required this.stops, required this.timeFormat});

  final List<HomeStop> stops;
  final EventTimeFormat timeFormat;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'LATER TODAY',
            style: AppTextStyles.tabular(
              TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: palette.mutedForeground,
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final s in stops)
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Starting directions to ${s.title}...'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          CupertinoIcons.circle_fill,
                          size: 8,
                          color: palette.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${timeFormat.time(s.startsAt)} · ${s.title}',
                            style: AppTextStyles.tabular(
                              TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: palette.foreground,
                              ),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          CupertinoIcons.chevron_right,
                          size: 16,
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

class _CarePlaceCard extends StatelessWidget {
  const _CarePlaceCard({required this.place, required this.icon});

  final PlaceEntry place;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Starting directions to ${place.name}...'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.border, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 24, color: palette.primary),
              const SizedBox(height: 8),
              Text(
                place.name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: palette.foreground,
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
