import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/places/models/place.dart';

/// Modal bottom sheet displaying detailed event information and route settings (S4).
class EventDetailSheet extends StatelessWidget {
  const EventDetailSheet({
    super.key,
    required this.controller,
    required this.placesController,
    required this.eventId,
  });

  final EventsController controller;
  final PlacesController placesController;
  final String eventId;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _formatDate(DateTime dt) {
    final weekday = _weekdays[dt.weekday - 1];
    final month = _months[dt.month - 1];
    return '$weekday, $month ${dt.day}, ${dt.year}';
  }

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

  void _openEditor(BuildContext context, CalendarEvent event) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => EventEditorSheet(
        controller: controller,
        placesController: placesController,
        existingEvent: event,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final matches = controller.events.where((e) => e.id == eventId);
        if (matches.isEmpty) {
          return const SizedBox.shrink();
        }
        final event = matches.first;
        final effectiveMode = controller.effectiveTravelMode(event);

        return Container(
          decoration: BoxDecoration(
            color: palette.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Top Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Close',
                          style: TextStyle(
                            fontSize: 16,
                            color: palette.primary,
                          ),
                        ),
                      ),
                      if (event.isWritable)
                        CupertinoButton(
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          onPressed: () => _openEditor(context, event),
                          child: Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: palette.primary,
                            ),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          child: Text(
                            'Read-only',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: palette.mutedForeground,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Calendar Tag Pill
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Color(event.colorValue)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: Color(event.colorValue),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    event.calendarName,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(event.colorValue),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Title
                        Text(
                          event.title,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: palette.foreground,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Formatted Date & Time
                        Text(
                          '${_formatDate(event.startsAt)} · ${controller.formatTimeRange(event)}',
                          style: AppTextStyles.tabular(
                            TextStyle(
                              fontSize: 14,
                              color: palette.mutedForeground,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Address Card
                        Container(
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: palette.border, width: 1),
                          ),
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    CupertinoIcons.map_pin_ellipse,
                                    size: 20,
                                    color: palette.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      event.location != null &&
                                              event.location!.trim().isNotEmpty
                                          ? event.location!
                                          : 'No location',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                        color: event.location != null &&
                                                event.location!
                                                    .trim()
                                                    .isNotEmpty
                                            ? palette.foreground
                                            : palette.mutedForeground,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (event.etaMinutes != null) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const SizedBox(width: 30),
                                    Text(
                                      '${event.etaMinutes} min ${effectiveMode.label.toLowerCase()}',
                                      style: AppTextStyles.tabular(
                                        TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: palette.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Travel Mode Override Section
                        Container(
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: palette.border, width: 1),
                          ),
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Travel mode override',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: palette.foreground,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: TravelMode.values.map((mode) {
                                  final isSelected =
                                      event.travelModeOverride == mode ||
                                          (event.travelModeOverride == null &&
                                              effectiveMode == mode);
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      child: InkWell(
                                        onTap: () => controller
                                            .setTravelModeOverride(
                                          event.id,
                                          mode,
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        child: Container(
                                          constraints: const BoxConstraints(
                                            minHeight: 44,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? palette.primarySoft
                                                : palette.background,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: isSelected
                                                  ? palette.primary
                                                  : palette.border,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                _getModeIcon(mode),
                                                size: 16,
                                                color: isSelected
                                                    ? palette.primary
                                                    : palette.mutedForeground,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                mode.label,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: isSelected
                                                      ? FontWeight.w600
                                                      : FontWeight.w500,
                                                  color: isSelected
                                                      ? palette.primary
                                                      : palette.foreground,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              if (event.travelModeOverride != null) ...[
                                const SizedBox(height: 10),
                                Center(
                                  child: CupertinoButton(
                                    minimumSize: const Size(44, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    onPressed: () =>
                                        controller.setTravelModeOverride(
                                      event.id,
                                      null,
                                    ),
                                    child: Text(
                                      'Reset to default',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: palette.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Bottom Action Buttons
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: CupertinoButton(
                            color: palette.primary,
                            borderRadius: BorderRadius.circular(14),
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Starting directions to ${event.title}...',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  CupertinoIcons.location_fill,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Start directions',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        if (event.isWritable) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: CupertinoButton(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(44, 44),
                              onPressed: () {
                                controller.deleteEvent(event.id);
                                Navigator.of(context).pop();
                              },
                              child: Text(
                                'Delete event',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: palette.error,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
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
}
