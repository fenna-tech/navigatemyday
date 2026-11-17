import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/announce/announced_directions.dart';
import 'package:navigatemyday/features/events/event_delete_flow.dart';
import 'package:navigatemyday/features/events/event_leave_by.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_confirm_sheets.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_segmented.dart';
import 'package:navigatemyday/ui/color_dot.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

/// Opens the event detail sheet for [eventId] (V-EV-6).
Future<void> showEventDetail(BuildContext context, String eventId) {
  return showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => EventDetailSheet(eventId: eventId),
  );
}

/// Modal bottom sheet with an event's details, travel card, mode override,
/// Directions, Edit and Delete (V-EV-6..10, V-EV-19).
class EventDetailSheet extends ConsumerStatefulWidget {
  const EventDetailSheet({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<EventDetailSheet> createState() => _EventDetailSheetState();
}

class _EventDetailSheetState extends ConsumerState<EventDetailSheet> {
  /// The user confirmed a delete; the event vanishing is expected then and
  /// must not trigger the "removed" announcement (V-EV-19).
  bool _deleting = false;

  /// The removed-while-open handling already ran (announce once, pop once).
  bool _removalHandled = false;

  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  static AppIcon _modeIcon(TravelMode mode) => switch (mode) {
    TravelMode.driving => AppIcons.car,
    TravelMode.walking => AppIcons.walk,
    TravelMode.transit => AppIcons.transit,
    TravelMode.cycling => AppIcons.bike,
  };

  static String _modeLabel(AppLocalizations l10n, TravelMode mode) =>
      switch (mode) {
        TravelMode.driving => l10n.eventModeDrive,
        TravelMode.transit => l10n.eventModeTransit,
        TravelMode.walking => l10n.eventModeWalk,
        TravelMode.cycling => l10n.eventModeBike,
      };

  static String _modePhrase(AppLocalizations l10n, TravelMode mode) =>
      switch (mode) {
        TravelMode.driving => l10n.eventModeByDrive,
        TravelMode.transit => l10n.eventModeByTransit,
        TravelMode.walking => l10n.eventModeByWalk,
        TravelMode.cycling => l10n.eventModeByBike,
      };

  void _handleRemoved() {
    if (_removalHandled || _deleting) return;
    _removalHandled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      A11yAnnouncer.announce(
        context,
        AppLocalizations.of(context).eventDetailRemovedAnnouncement,
      );
      // Close this sheet's own route, not the topmost one: an editor, the
      // "Delete event?" sheet or a picker may be open above it (V-EV-6).
      final route = ModalRoute.of(context);
      if (route == null) return;
      final navigator = Navigator.of(context);
      if (route.isCurrent) {
        navigator.pop();
      } else if (route.isActive) {
        navigator.removeRoute(route);
      }
    });
  }

  Future<void> _confirmAndDelete(CalendarEvent event) async {
    if (_deleting) return;
    final confirmed = await showDeleteEventSheet(context, title: event.title);
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    setState(() => _deleting = true);
    navigator.pop();
    startEventDelete(container, l10n, event);
  }

  /// Hands off to the maps app as today (H-R28); the Starting directions
  /// sheet is R10-1. Shows a SnackBar when the maps app cannot be opened.
  Future<void> _startDirections(CalendarEvent event, TravelMode mode) async {
    var result = AnnouncedOpenResult.failed;
    final l10n = AppLocalizations.of(context);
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
            l10n: l10n,
          );
    } on Object {
      result = AnnouncedOpenResult.failed;
    }
    if (result != AnnouncedOpenResult.failed || !mounted) return;
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(l10n.mapsOpenFailed),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    ref.watch(eventsProvider);
    final controller = ref.read(eventsProvider.notifier);

    final matches = controller.events.where((e) => e.id == widget.eventId);
    if (matches.isEmpty) {
      _handleRemoved();
      return const SizedBox.shrink();
    }
    final event = matches.first;
    final effectiveMode = controller.effectiveTravelMode(event);
    final defaultMode = event.travelModeOverride == null
        ? effectiveMode
        : ref.read(settingsNotifierProvider).defaultTravelMode;
    final etaMinutes = controller.etaMinutes(event);
    final timeFormat = controller.timeFormat;

    final location = event.location?.trim() ?? '';
    final hasLocation = location.isNotEmpty;

    final subtleStyle = TextStyle(
      fontSize: AppFontSize.callout,
      color: palette.mutedForeground,
    );
    final bodyStyle = TextStyle(
      fontSize: AppFontSize.body,
      color: palette.foreground,
    );

    final dateText = event.isAllDay
        ? '${timeFormat.detailDate(event.startsAt)} · ${l10n.eventsAllDay}'
        : '${timeFormat.detailDate(event.startsAt)} · '
              '${timeFormat.timeRange(event.startsAt, event.endsAt)}';

    Widget infoRow(IconData icon, Widget text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              icon,
              size: AppSizes.iconMd,
              color: palette.mutedForeground,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: text),
        ],
      ),
    );

    // Travel card (V-EV-7, A11Y-EV-5): one merged node. An all-day event has
    // no start time to leave for, so it gets no leave-by.
    final leaveBy = leaveByFor(
      startsAt: event.startsAt,
      etaMinutes: event.isAllDay ? null : etaMinutes,
      now: controller.now,
    );
    final modePhrase = _modePhrase(l10n, effectiveMode);
    String? visualLeave;
    String spoken;
    if (etaMinutes == null) {
      spoken = _modeLabel(l10n, effectiveMode);
    } else {
      final etaSpoken = l10n.eventEtaSpoken(etaMinutes, modePhrase);
      switch (leaveBy) {
        case LeaveByAt(:final at):
          final time = timeFormat.time(at);
          visualLeave = l10n.homeLeaveBy(time);
          spoken = l10n.eventTravelLeaveBySpoken(etaSpoken, time);
        case LeaveNow():
          visualLeave = l10n.homeLeaveNow;
          spoken = l10n.eventTravelLeaveNowSpoken(etaSpoken);
        case null:
          spoken = etaSpoken;
      }
    }
    final travelCard = Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: palette.border, width: AppStroke.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Icon(
                _modeIcon(effectiveMode).regular,
                size: AppSizes.iconLg,
                color: palette.primary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (etaMinutes != null)
                      Text(
                        l10n.eventEtaMinutesShort(etaMinutes),
                        style: AppTextStyles.tabular(
                          bodyStyle.copyWith(fontWeight: FontWeight.w600),
                        ),
                      )
                    else
                      Text(_modeLabel(l10n, effectiveMode), style: bodyStyle),
                    if (visualLeave != null)
                      Text(
                        visualLeave,
                        style: AppTextStyles.tabular(bodyStyle),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Mode override (V-EV-8).
    final override = event.travelModeOverride;
    final modeSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.eventDetailModeTitle,
          style: AppTextStyles.sectionLabel(palette),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSegmented<TravelMode>(
          groupLabel: l10n.eventDetailModeTitle,
          segments: [
            for (final mode in const [
              TravelMode.driving,
              TravelMode.transit,
              TravelMode.walking,
              TravelMode.cycling,
            ])
              AppSegment(value: mode, label: _modeLabel(l10n, mode)),
          ],
          value: override ?? effectiveMode,
          onChanged: (mode) => controller.setTravelModeOverride(event.id, mode),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.eventDetailModeCaption(_modeLabel(l10n, defaultMode)),
          style: TextStyle(
            fontSize: AppFontSize.footnote,
            color: palette.mutedForeground,
          ),
        ),
        if (override != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              label: l10n.eventDetailResetMode,
              kind: AppButtonKind.text,
              onPressed: () => controller.setTravelModeOverride(event.id, null),
            ),
          ),
      ],
    );

    final readOnly = !event.isWritable;
    final sheet = SheetContainer(
      semanticTitle: event.title,
      // Pinned so Close stays reachable while the body scrolls (V-EV-6,
      // A11Y-EV-5).
      header: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Semantics(
                header: true,
                child: Text(
                  event.title,
                  style: AppTextStyles.sheetTitle(palette),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.commonClose,
            constraints: const BoxConstraints.tightFor(
              width: AppSizes.minTapTarget,
              height: AppSizes.minTapTarget,
            ),
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(
              AppIcons.close.regular,
              size: AppSizes.iconLg,
              color: palette.foreground,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          infoRow(
            AppIcons.calendar.regular,
            Text(dateText, style: AppTextStyles.tabular(bodyStyle)),
          ),
          if (hasLocation)
            infoRow(AppIcons.pin.regular, Text(location, style: bodyStyle)),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Row(
              children: [
                const SizedBox(width: AppSpacing.xxs),
                ColorDot(color: Color(event.colorValue)),
                const SizedBox(width: AppSpacing.md + AppSpacing.xxs),
                Expanded(child: Text(event.calendarName, style: subtleStyle)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          travelCard,
          const SizedBox(height: AppSpacing.lg),
          modeSection,
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: l10n.eventDetailDirections,
            leading: AppIcons.navigation,
            expand: true,
            disabledHint: hasLocation ? null : l10n.eventDetailNoLocationHint,
            onPressed: hasLocation
                ? () => _startDirections(event, effectiveMode)
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: l10n.eventDetailEdit,
                  kind: AppButtonKind.secondary,
                  leading: AppIcons.edit,
                  expand: true,
                  disabledHint: readOnly ? l10n.eventDetailReadOnlyNote : null,
                  onPressed: readOnly
                      ? null
                      : () => showEventEditor(context, existingEvent: event),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppButton(
                  label: l10n.eventDetailDelete,
                  kind: AppButtonKind.destructive,
                  leading: AppIcons.delete,
                  expand: true,
                  disabledHint: readOnly ? l10n.eventDetailReadOnlyNote : null,
                  onPressed: readOnly || _deleting
                      ? null
                      : () => _confirmAndDelete(event),
                ),
              ),
            ],
          ),
          if (readOnly) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.eventDetailReadOnlyNote,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppFontSize.footnote,
                color: palette.mutedForeground,
              ),
            ),
          ],
        ],
      ),
    );

    // Own messenger and a transparent Scaffold so the maps-failed SnackBar
    // sits above the sheet. Taps outside the sheet still dismiss it.
    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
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
