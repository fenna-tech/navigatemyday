import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/features/announce/announced_directions.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// Modal bottom sheet displaying detailed event information and route settings (S4).
class EventDetailSheet extends ConsumerStatefulWidget {
  const EventDetailSheet({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<EventDetailSheet> createState() => _EventDetailSheetState();
}

class _EventDetailSheetState extends ConsumerState<EventDetailSheet> {
  /// Why the last delete failed, shown in the sheet (a SnackBar would sit
  /// behind the modal sheet).
  String? _deleteError;

  /// A delete (confirm dialog or request) is in flight; guards double taps.
  bool _deleting = false;

  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  static IconData _getModeIcon(TravelMode mode) {
    switch (mode) {
      case TravelMode.driving:
        return AppIcons.car.regular;
      case TravelMode.walking:
        return AppIcons.walk.regular;
      case TravelMode.transit:
        return AppIcons.transit.regular;
      case TravelMode.cycling:
        return AppIcons.directions.regular;
    }
  }

  void _openEditor(BuildContext context, CalendarEvent event) {
    showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => EventEditorSheet(existingEvent: event),
    );
  }

  /// Asks for confirmation, then deletes [event] and closes the sheet
  /// (R38, D7). Cancelling or dismissing keeps the event and the sheet.
  Future<void> _confirmAndDelete(
    BuildContext context,
    Events controller,
    CalendarEvent event,
  ) async {
    if (_deleting) return;
    setState(() => _deleting = true);
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final palette = dialogContext.palette;
        final l10n = AppLocalizations.of(dialogContext);
        return CupertinoAlertDialog(
          title: Text(l10n.eventsDeleteConfirmTitle),
          content: Text(l10n.eventsDeleteConfirmBody(event.title)),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              textStyle: TextStyle(color: palette.error),
              child: Text(l10n.commonDelete),
            ),
          ],
        );
      },
    );
    if (!context.mounted) return;
    if (confirmed != true) {
      setState(() => _deleting = false);
      return;
    }
    setState(() => _deleteError = null);
    final result = await controller.deleteEvent(event.id);
    if (!context.mounted) return;
    if (result.isErr) {
      final l10n = AppLocalizations.of(context);
      setState(() {
        _deleting = false;
        _deleteError = result.errorOrNull is ForbiddenFailure
            ? l10n.eventReadOnly
            : l10n.eventDeleteFailed;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  /// Opens directions to [event]'s address in [mode] (H-R28, same launcher as
  /// Home); shows a SnackBar when the maps app cannot be opened (H-R26).
  Future<void> _startDirections(
    BuildContext context,
    WidgetRef ref,
    CalendarEvent event,
    TravelMode mode,
  ) async {
    var result = AnnouncedOpenResult.failed;
    try {
      result = await ref
          .read(announcedDirectionsProvider)
          .open(
            target: EventAnnounceTarget(
              event.title,
              event.location?.trim() ?? '',
            ),
            address: event.location?.trim() ?? '',
            mode: mode,
            settings: ref.read(settingsNotifierProvider),
            l10n: AppLocalizations.of(context),
          );
    } on Object {
      result = AnnouncedOpenResult.failed;
    }
    if (result != AnnouncedOpenResult.failed || !context.mounted) return;
    // The sheet's own messenger, so the SnackBar shows above the sheet.
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).mapsOpenFailed),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    ref.watch(eventsProvider);
    final controller = ref.read(eventsProvider.notifier);

    final matches = controller.events.where((e) => e.id == widget.eventId);
    if (matches.isEmpty) {
      return const SizedBox.shrink();
    }
    final event = matches.first;
    final effectiveMode = controller.effectiveTravelMode(event);
    final etaMinutes = controller.etaMinutes(event);

    final sheet = Container(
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
                    minimumSize: const Size.square(AppSizes.minTapTarget),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Close',
                      style: TextStyle(fontSize: 16, color: palette.primary),
                    ),
                  ),
                  if (event.isWritable)
                    CupertinoButton(
                      minimumSize: const Size.square(AppSizes.minTapTarget),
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
                      '${controller.timeFormat.detailDate(event.startsAt)} · ${controller.formatTimeRange(event)}',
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
                                AppIcons.place.regular,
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
                                    color:
                                        event.location != null &&
                                            event.location!.trim().isNotEmpty
                                        ? palette.foreground
                                        : palette.mutedForeground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (etaMinutes != null) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const SizedBox(width: 30),
                                Text(
                                  '$etaMinutes min ${effectiveMode.label.toLowerCase()}',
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
                                        .setTravelModeOverride(event.id, mode),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        minHeight: AppSizes.minTapTarget,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? palette.primarySoft
                                            : palette.background,
                                        borderRadius: BorderRadius.circular(10),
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
                                minimumSize: const Size.square(
                                  AppSizes.minTapTarget,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                onPressed: () => controller
                                    .setTravelModeOverride(event.id, null),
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
                    if (event.location?.trim().isNotEmpty ?? false)
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: CupertinoButton(
                          color: palette.primaryFill,
                          borderRadius: BorderRadius.circular(14),
                          padding: EdgeInsets.zero,
                          onPressed: () => _startDirections(
                            context,
                            ref,
                            event,
                            effectiveMode,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                AppIcons.navigation.regular,
                                size: 18,
                                color: palette.primaryForeground,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Start directions',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: palette.primaryForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    if (event.isWritable) ...[
                      if (_deleteError case final deleteError?) ...[
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            deleteError,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: palette.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: AppSizes.minTapTarget,
                        child: CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size.square(AppSizes.minTapTarget),
                          onPressed: _deleting
                              ? null
                              : () => _confirmAndDelete(
                                  context,
                                  controller,
                                  event,
                                ),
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

    // Own messenger and a transparent Scaffold so SnackBars (maps failed) sit
    // above the sheet instead of behind it. Taps outside the sheet still
    // dismiss it.
    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).pop(),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              excludeFromSemantics: true,
              onTap: () {},
              child: sheet,
            ),
          ),
        ),
      ),
    );
  }
}
