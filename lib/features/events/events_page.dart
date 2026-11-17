import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/calendars/sync/models/sync_outcome.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/event_delete_flow.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/event_restore_focus.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/event_editor_sheet.dart';
import 'package:navigatemyday/features/events/widgets/events_skeleton.dart';
import 'package:navigatemyday/features/events/widgets/events_sync_banner.dart';
import 'package:navigatemyday/features/events/widgets/permission_empty_state.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_scroll_reveal.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/ui/large_title_bar.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';

/// Events screen (S3, v2): large title with "+", the sync banner, then the
/// 30-day lookahead as day groups of [EventRow] cards (V-EV-1..5,
/// V-EV-19..25).
///
/// Rebuilds on [eventsProvider]. `AppShell` mounts `NowRefresher`, which keeps
/// "now" current (R28).
class EventsPage extends ConsumerStatefulWidget {
  const EventsPage({super.key});

  @override
  ConsumerState<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends ConsumerState<EventsPage> {
  static const int _restoreFocusAttempts = 3;

  /// Focus nodes of the visible rows by event id, for the focus restore after
  /// Undo (A11Y-EV-12). Each row slot registers and removes its own.
  final Map<String, FocusNode> _rowFocus = <String, FocusNode>{};

  late final AppLifecycleListener _lifecycle;
  GoRouter? _router;
  bool _wasOnEvents = false;

  /// True while a pull or the "Refresh" action runs, so the "Updating
  /// events..." label shows only for user-initiated refreshes (V-EV-4).
  bool _userRefresh = false;

  @override
  void initState() {
    super.initState();
    // A pending delete is committed when the app is paused (V-EV-20).
    _lifecycle = AppLifecycleListener(
      onPause: _commitDelete,
      onHide: _commitDelete,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context);
    if (!identical(router, _router)) {
      _router?.routerDelegate.removeListener(_onRouteChanged);
      _router = router;
      router?.routerDelegate.addListener(_onRouteChanged);
      _wasOnEvents = _isOnEvents();
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRouteChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  bool _isOnEvents() {
    final router = _router;
    if (router == null) return false;
    final path = router.routerDelegate.currentConfiguration.uri.path;
    return path.startsWith(AppRoutes.events);
  }

  /// Leaving the Events branch commits a pending delete (V-EV-20).
  void _onRouteChanged() {
    final onEvents = _isOnEvents();
    final left = _wasOnEvents && !onEvents;
    _wasOnEvents = onEvents;
    if (left) _commitDelete();
  }

  void _commitDelete() {
    if (!mounted) return;
    unawaited(
      commitEventDeleteNow(
        ProviderScope.containerOf(context),
        AppLocalizations.of(context),
      ),
    );
  }

  void _undoDelete() {
    undoEventDelete(
      ProviderScope.containerOf(context),
      AppLocalizations.of(context),
    );
  }

  /// Pull and the "Refresh" action both come here (A11Y-EV-3). Failure shows
  /// the banner, which announces itself.
  Future<void> _refresh() async {
    A11yAnnouncer.announce(
      context,
      AppLocalizations.of(context).eventsRefreshingAnnouncement,
    );
    setState(() => _userRefresh = true);
    SyncOutcome? outcome;
    try {
      outcome = await ref.read(eventsProvider.notifier).refresh();
    } finally {
      if (mounted) setState(() => _userRefresh = false);
    }
    if (!mounted) return;
    if (outcome != null && outcome.failures.isEmpty) {
      A11yAnnouncer.announce(
        context,
        AppLocalizations.of(context).eventsRefreshedAnnouncement,
      );
    }
  }

  /// Scrolls the restored row into view and focuses it, then clears the
  /// request (A11Y-EV-12). Retries for a few frames until the row is built.
  void _restoreFocus(String id, [int attempt = 1]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final node = _rowFocus[id];
      final rowContext = node?.context;
      if (node == null || rowContext == null || !rowContext.mounted) {
        if (attempt < _restoreFocusAttempts) {
          _restoreFocus(id, attempt + 1);
          return;
        }
      } else {
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        unawaited(
          Scrollable.ensureVisible(
            rowContext,
            duration: reduceMotion ? Duration.zero : AppMotion.medium,
            curve: AppMotion.standard,
          ),
        );
        (node.traversalDescendants.firstOrNull ?? node).requestFocus();
      }
      final request = ref.read(eventsRestoredFocusProvider.notifier);
      if (request.state == id) request.state = null;
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// The R26 empty state for [state] (not full access). `writeOnly` and
  /// `denied` reuse the former banner texts with "Fix"; `notDetermined` has
  /// its own copy and "Allow". Both open [PermissionRecoverySheet].
  Widget _buildPermissionEmptyState(CalendarPermissionState state) {
    final l10n = AppLocalizations.of(context);
    void openRecovery() {
      PermissionRecoverySheet.show(context);
    }

    return switch (state) {
      CalendarPermissionState.notDetermined => PermissionEmptyState(
        title: l10n.eventsPermissionNotDeterminedTitle,
        message: l10n.eventsPermissionNotDeterminedBody,
        actionLabel: l10n.eventsPermissionAllow,
        onAction: openRecovery,
      ),
      CalendarPermissionState.writeOnly => PermissionEmptyState(
        message: l10n.eventsPermissionWriteOnly,
        actionLabel: l10n.eventsPermissionFix,
        onAction: openRecovery,
      ),
      // denied (fullAccess shows the list and never gets here).
      _ => PermissionEmptyState(
        message: l10n.eventsPermissionDenied,
        actionLabel: l10n.eventsPermissionFix,
        onAction: openRecovery,
      ),
    };
  }

  /// `Today · date`, `Tomorrow · date` or the date, from the group's local
  /// day and the notifier's "now".
  String _dayHeader(EventDayGroup group, DateTime now, AppLocalizations l10n) {
    final day = DateTime.parse(group.dateKey);
    final today = DateTime(now.year, now.month, now.day);
    final locale = Localizations.localeOf(context).toString();
    final date = DateFormat('EEE, MMM d', locale).format(day);
    if (day == today) return l10n.eventsDayToday(date);
    if (day == DateTime(today.year, today.month, today.day + 1)) {
      return l10n.eventsDayTomorrow(date);
    }
    return date;
  }

  static AppIcon _modeIcon(TravelMode mode) => switch (mode) {
    TravelMode.driving => AppIcons.car,
    TravelMode.walking => AppIcons.walk,
    TravelMode.transit => AppIcons.transit,
    TravelMode.cycling => AppIcons.bike,
  };

  static String _modePhrase(TravelMode mode, AppLocalizations l10n) =>
      switch (mode) {
        TravelMode.driving => l10n.eventModeByDrive,
        TravelMode.walking => l10n.eventModeByWalk,
        TravelMode.transit => l10n.eventModeByTransit,
        TravelMode.cycling => l10n.eventModeByBike,
      };

  /// Trailing badge by priority: read-only, group, ETA, none (V-EV-2, R22).
  EventRowBadge? _badge(
    Events controller,
    CalendarEvent event,
    AppLocalizations l10n,
  ) {
    if (!event.isWritable) return const EventRowReadOnlyBadge();
    if (event.groupName != null) {
      return EventRowGroupBadge(l10n.eventRowGroupBadge);
    }
    final minutes = controller.etaMinutes(event);
    if (minutes == null) return null;
    final mode = controller.effectiveTravelMode(event);
    return EventRowEtaBadge(
      modeIcon: _modeIcon(mode),
      label: l10n.eventEtaMinutesShort(minutes),
      semanticLabel: l10n.eventEtaSpoken(minutes, _modePhrase(mode, l10n)),
    );
  }

  Widget _buildRow(
    Events controller,
    CalendarEvent event,
    AppLocalizations l10n,
  ) {
    final location = event.location?.trim();
    return _EventRowSlot(
      key: ValueKey<String>('event-slot-${event.id}'),
      eventId: event.id,
      registry: _rowFocus,
      child: _EventRowCard(
        child: EventRow(
          key: ValueKey<String>('event-row-${event.id}'),
          title: event.title,
          time: event.isAllDay
              ? l10n.eventsAllDay
              : controller.timeFormat.timeRange(event.startsAt, event.endsAt),
          location: location == null || location.isEmpty ? null : location,
          badge: _badge(controller, event, l10n),
          onTap: () => unawaited(showEventDetail(context, event.id)),
        ),
      ),
    );
  }

  Widget _buildList(
    Events controller,
    List<EventDayGroup> groups,
    AppLocalizations l10n,
  ) {
    final palette = context.palette;
    final now = controller.now.toLocal();
    return AppScrollReveal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < groups.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.lg,
                end: AppSpacing.lg,
                bottom: AppSpacing.sm,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  _dayHeader(groups[i], now, l10n),
                  style: AppTextStyles.tabular(
                    AppTextStyles.sectionLabel(palette),
                  ),
                ),
              ),
            ),
            for (var j = 0; j < groups[i].events.length; j++) ...[
              if (j > 0) const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.lg,
                ),
                child: _buildRow(controller, groups[i].events[j], l10n),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildBody(
    Events controller,
    CalendarPermissionState permission,
    AppLocalizations l10n,
  ) {
    final groups = controller.groupedEvents;
    final loading = controller.isFirstLoad;
    return AppLoadingSwitcher(
      loading: loading,
      semanticLabel: l10n.eventsLoadingLabel,
      skeleton: const EventsSkeleton(),
      // Empty while loading, so the empty state never flashes before the
      // skeleton or the first events.
      child: loading
          ? const SizedBox.shrink()
          : groups.isEmpty
          ? _EmptyState(
              title: l10n.eventsEmptyTitle,
              body: l10n.eventsEmptyBody,
            )
          : _buildList(controller, groups, l10n),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final clearance = NavPillClearance.of(context);

    ref.watch(eventsProvider);
    final controller = ref.read(eventsProvider.notifier);
    // Null until the OS status is read: no body yet, so the "Allow" empty
    // state never flashes before the real one. For Google and Microsoft it
    // follows the account of the active source.
    final permission = ref.watch(activeCalendarAccessProvider);
    final fullAccess = permission == CalendarPermissionState.fullAccess;
    final pendingDelete = controller.pendingDeleteId != null;

    ref.listen<String?>(eventsRestoredFocusProvider, (_, id) {
      if (id != null) _restoreFocus(id);
    });
    // A pending delete dropped without Undo or commit (source or calendar
    // switch) takes its Undo toast with it (V-EV-20, A11Y-SYS-5). The toast's
    // onClosed then commits nothing: the pending id is no longer its event.
    ref.listen<List<CalendarEvent>>(eventsProvider, (_, _) {
      final pendingId = ref.read(eventsProvider.notifier).pendingDeleteId;
      final stored = ref.read(eventUndoToastProvider);
      if (stored == null || stored.eventId == pendingId) return;
      ref.read(eventUndoToastProvider.notifier).state = null;
      ref.read(toastControllerProvider).dismiss(stored.toast);
    });

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: palette.primary,
        backgroundColor: palette.surface,
        onRefresh: _refresh,
        child: Semantics(
          container: true,
          customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
            CustomSemanticsAction(label: l10n.eventsRefreshAction): () {
              unawaited(_refresh());
            },
            if (pendingDelete)
              CustomSemanticsAction(label: l10n.eventsUndoDeleteAction):
                  _undoDelete,
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: LargeTitleBar(
                  title: l10n.navTabEvents,
                  actions: [
                    LargeTitleBarAction(
                      icon: AppIcons.add,
                      semanticLabel: l10n.eventsAddEventLabel,
                      onPressed: () => unawaited(showEventEditor(context)),
                    ),
                  ],
                ),
              ),

              // No banner while the permission empty state shows (V-EV-25).
              if (fullAccess) ...[
                const SliverToBoxAdapter(child: EventsSyncBanner()),
                if (_userRefresh && controller.isRefreshing)
                  SliverToBoxAdapter(
                    child: _RefreshingLabel(text: l10n.eventsRefreshing),
                  ),
              ],

              if (permission == null)
                const SliverToBoxAdapter(child: SizedBox.shrink())
              else if (!fullAccess)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildPermissionEmptyState(permission),
                )
              else
                SliverPadding(
                  padding: EdgeInsetsDirectional.only(
                    bottom: clearance > 0 ? clearance : AppSpacing.xxl,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _buildBody(controller, permission, l10n),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Owns the focus node of one row and registers it by event id, so the page
/// can focus the row after Undo (A11Y-EV-12). The node is skipped by tab
/// traversal; it only forwards focus to the row's own focusable.
class _EventRowSlot extends StatefulWidget {
  const _EventRowSlot({
    super.key,
    required this.eventId,
    required this.registry,
    required this.child,
  });

  final String eventId;
  final Map<String, FocusNode> registry;
  final Widget child;

  @override
  State<_EventRowSlot> createState() => _EventRowSlotState();
}

class _EventRowSlotState extends State<_EventRowSlot> {
  final FocusNode _node = FocusNode(
    debugLabel: 'EventRowSlot',
    skipTraversal: true,
  );

  @override
  void initState() {
    super.initState();
    // A multi-day event has one slot per day; the first one wins.
    widget.registry.putIfAbsent(widget.eventId, () => _node);
  }

  @override
  void dispose() {
    if (identical(widget.registry[widget.eventId], _node)) {
      widget.registry.remove(widget.eventId);
    }
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _node,
      includeSemantics: false,
      child: widget.child,
    );
  }
}

/// `surface` card with a `border` hairline around a full-bleed [EventRow]
/// (as Home's "Later today"); clips the press overlay and focus ring to the
/// corners.
class _EventRowCard extends StatelessWidget {
  const _EventRowCard({required this.child});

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

/// "Updating events..." status line at the top of the list while a user
/// refresh runs. One status node; the start is also announced once
/// (A11Y-EV-3), so it is not a live region.
class _RefreshingLabel extends StatelessWidget {
  const _RefreshingLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.lg,
        end: AppSpacing.lg,
        bottom: AppSpacing.md,
      ),
      child: Semantics(
        container: true,
        child: Text(
          text,
          style: TextStyle(
            fontSize: AppFontSize.subhead,
            color: context.palette.mutedForeground,
          ),
        ),
      ),
    );
  }
}

/// "No events scheduled" (R6): icon, title and body, centered.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.huge,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              AppIcons.calendar.regular,
              size: AppSizes.iconXl,
              color: palette.mutedForeground,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(color: palette.foreground),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            body,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: palette.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}
