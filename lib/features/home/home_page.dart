import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/features/directions/directions_destination.dart';
import 'package:navigatemyday/features/directions/start_directions_flow.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/events/models/events_sync_status.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/permission_empty_state.dart';
import 'package:navigatemyday/features/home/home_time_format.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';
import 'package:navigatemyday/features/home/widgets/home_hero.dart';
import 'package:navigatemyday/features/home/widgets/home_later_today.dart';
import 'package:navigatemyday/features/home/widgets/home_pinned_row_slot.dart';
import 'package:navigatemyday/features/home/widgets/home_skeleton.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_scroll_reveal.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/hero_next_stop.dart';
import 'package:navigatemyday/ui/home_header.dart';
import 'package:navigatemyday/ui/nav_pill.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

/// Next Up primary itinerary view (v2 Home): today's remaining stops with an
/// address, derived from the events data (H-R1) by [homeStopsProvider].
///
/// Top to bottom: banner (reads first, V-HOME-1), header, pinned row slot
/// (R4-2), hero or its empty / permission / skeleton state, "Later today".
///
/// Read-only (H-R30): directions open the maps app (H-R23); nothing edits
/// events. No pull-to-refresh (V-HOME-19).
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  /// The last body inputs that were not loading, so a reload (source or
  /// calendar choice change) keeps the hero until the skeleton takes over
  /// (V-SYS-10). Assigned in `build` on purpose: a plain cache that needs no
  /// `setState`. Cleared when the active source changes, so another
  /// account's stops never show while the new source loads.
  ({HomeStopsState state, CalendarPermissionState permission})? _lastLoaded;
  CalendarSource? _lastSource;

  /// The hero's Directions button: where focus returns after the directions
  /// sheet (or the detail sheet opened from the hero) closes (D-4).
  final FocusNode _heroDirectionsFocus = FocusNode(
    debugLabel: 'HomeHeroDirections',
  );

  /// One node per later-today stop (by event id), created lazily, so focus
  /// returns to the row that opened a detail sheet (D-4).
  final Map<String, FocusNode> _rowFocus = <String, FocusNode>{};

  FocusNode _rowFocusFor(HomeStop stop) => _rowFocus.putIfAbsent(
    stop.eventId,
    () => FocusNode(debugLabel: 'HomeLaterTodayRow'),
  );

  @override
  void dispose() {
    for (final node in _rowFocus.values) {
      node.dispose();
    }
    _heroDirectionsFocus.dispose();
    super.dispose();
  }

  void _showStopDetailSheet(
    HomeStop stop,
    EventTimeFormat timeFormat, {
    FocusNode? returnFocusTo,
  }) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    unawaited(
      showAppSheet<void>(
        context,
        returnFocusTo: returnFocusTo,
        builder: (sheetContext) {
          return SheetContainer(
            semanticTitle: stop.title,
            onDismiss: () => Navigator.of(sheetContext).pop(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    stop.title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.3,
                      color: palette.foreground,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _DetailRow(
                  icon: AppIcons.clock.regular,
                  text: timeFormat.timeRange(stop.startsAt, stop.endsAt),
                  isTabular: true,
                ),
                const SizedBox(height: 12),
                _DetailRow(icon: AppIcons.place.regular, text: stop.address),
                const SizedBox(height: 12),
                _DetailRow(
                  icon: AppIcons.compass.regular,
                  text: stop.etaMinutes == null
                      ? stop.travelMode.label
                      : l10n.homeDetailModeEta(
                          stop.travelMode.label,
                          stop.etaMinutes!,
                        ),
                  isTabular: true,
                ),
                if (stop.calendarName.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: AppIcons.calendar.regular,
                    text: stop.calendarName,
                  ),
                ],
                const SizedBox(height: 24),
                AppButton(
                  label: l10n.homeStartDirections,
                  leading: AppIcons.navigation,
                  expand: true,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(
                      showStartDirections(
                        context,
                        ref,
                        DirectionsDestination.fromHomeStop(
                          stop,
                          now: DateTime.now(),
                        ),
                        returnFocusTo: returnFocusTo,
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// The permission empty state for [state] (not full access), the same copy
  /// and action as Events (H-R31).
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
      _ => PermissionEmptyState(
        message: l10n.eventsPermissionDenied,
        actionLabel: l10n.eventsPermissionFix,
        onAction: openRecovery,
      ),
    };
  }

  /// Announces a hero that advanced to another stop without user action
  /// (A11Y-HOME-7, V-HOME-14): only for a screen reader user, only while Home
  /// is the visible branch, never on first load, and without moving focus.
  void _onStopsChanged(HomeStopsState? previous, HomeStopsState next) {
    final before = previous?.stops.firstOrNull?.eventId;
    final after = next.stops.firstOrNull;
    if (before == null || after == null || before == after.eventId) return;
    if (!mounted) return;
    if (!(MediaQuery.maybeAccessibleNavigationOf(context) ?? false)) return;
    if (!TickerMode.getValuesNotifier(context).value.enabled) return;
    A11yAnnouncer.announce(
      context,
      AppLocalizations.of(context).homeNextStopAnnouncement(after.title),
    );
  }

  /// At most one banner: offline, then calendar (sign-in needed, else a failed
  /// refresh with Retry), then location off (V-SYS-4, V-HOME-13).
  Widget? _buildBanner(AppLocalizations l10n) {
    // Read after `ref.watch(eventsProvider)`: a refresh republishes it.
    final outcome = ref.read(eventsProvider.notifier).lastOutcome;
    final offline =
        outcome != null &&
        outcome.failures.values.any(
          (f) => f is OfflineFailure || f is TimeoutFailure,
        );
    if (offline) {
      return AppBanner(
        kind: AppStatusKind.warning,
        title: l10n.homeOfflineBannerTitle,
        text: l10n.homeOfflineBanner,
      );
    }
    final needsSignIn =
        ref
            .watch(calendarAccountsProvider)
            .values
            .any((a) => a.connection == CalendarConnection.needsReauth) ||
        ref.read(eventsProvider.notifier).syncStatus ==
            EventsSyncStatus.needsReauth;
    if (needsSignIn) {
      return AppBanner(
        kind: AppStatusKind.error,
        title: l10n.homeCalendarNeedsSignInTitle,
        text: l10n.homeCalendarNeedsSignIn,
        actionLabel: l10n.calendarSignInAgain,
        onAction: () => context.go(AppRoutes.settingsCalendars),
      );
    }
    final syncStatus = ref.read(eventsProvider.notifier).syncStatus;
    // Admin consent has its own banner on Events; Retry would not help.
    if (syncStatus == EventsSyncStatus.denied ||
        syncStatus == EventsSyncStatus.failed) {
      return AppBanner(
        kind: AppStatusKind.error,
        title: l10n.homeCalendarFailedTitle,
        text: l10n.homeCalendarFailed,
        actionLabel: l10n.eventsSyncRetry,
        onAction: () => unawaited(ref.read(eventsProvider.notifier).refresh()),
      );
    }
    final permissions = ref.watch(permissionStatusNotifierProvider).value;
    if (permissions?.location == AppPermissionStatus.denied) {
      return AppBanner(
        kind: AppStatusKind.warning,
        title: l10n.homeLocationOffBannerTitle,
        text: l10n.homeLocationOffBanner,
        actionLabel: l10n.homeOpenSettings,
        // A `false` result (unknown permission service) is ignored: nothing
        // shows and nothing is announced.
        onAction: () => ref
            .read(permissionStatusNotifierProvider.notifier)
            .openAppSettings(),
      );
    }
    return null;
  }

  /// The body under the header: hero (and "Later today"), the empty hero, or
  /// the permission empty state. Empty while loading (the skeleton gate shows
  /// the placeholder).
  Widget _buildBody({
    required HomeStopsState state,
    required CalendarPermissionState? permission,
    required DateTime now,
    required EventTimeFormat timeFormat,
  }) {
    if (!state.isLoading) {
      // Not loading with no permission reading: the read failed, so treat
      // it as no access (V-HOME-12).
      permission ??= CalendarPermissionState.denied;
      _lastLoaded = (state: state, permission: permission);
    } else if (_lastLoaded != null) {
      state = _lastLoaded!.state;
      permission = _lastLoaded!.permission;
    }
    if (state.isLoading || permission == null) return const SizedBox.shrink();
    if (!state.hasCalendarAccess) {
      return AppScrollReveal(child: _buildPermissionEmptyState(permission));
    }
    final stops = state.stops;
    if (stops.isEmpty) return AppScrollReveal(child: _buildEmptyHero());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppScrollReveal(
          child: HomeHero(
            stop: stops.first,
            now: now,
            timeFormat: timeFormat,
            directionsFocusNode: _heroDirectionsFocus,
            onDirections: () => showStartDirections(
              context,
              ref,
              DirectionsDestination.fromHomeStop(
                stops.first,
                now: DateTime.now(),
              ),
              returnFocusTo: _heroDirectionsFocus,
            ),
            onTap: () => _showStopDetailSheet(
              stops.first,
              timeFormat,
              returnFocusTo: _heroDirectionsFocus,
            ),
          ),
        ),
        if (stops.length >= 2) ...[
          const SizedBox(height: AppSpacing.lg),
          HomeLaterToday(
            stops: stops.sublist(1),
            timeFormat: timeFormat,
            focusNodeFor: _rowFocusFor,
            onTap: (stop) => _showStopDetailSheet(
              stop,
              timeFormat,
              returnFocusTo: _rowFocusFor(stop),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyHero() {
    final l10n = AppLocalizations.of(context);
    return HeroNextStop.empty(
      title: l10n.homeEmptyTitle,
      body: l10n.homeEmptyBody,
      primaryLabel: l10n.homeViewEvents,
      onPrimary: () =>
          StatefulNavigationShell.maybeOf(context)
              ?.goBranch(NavPillDestination.events.index),
      secondaryLabel: l10n.homeSavedPlaces,
      onSecondary: () =>
          StatefulNavigationShell.maybeOf(context)
              ?.goBranch(NavPillDestination.places.index),
    );
  }

  /// One traversal node per top-level child, read in [order] regardless of
  /// the visual order (V-HOME-1, A11Y-HOME-1): sort keys are compared as
  /// siblings, so each child is its own container node.
  Widget _ordered(double order, Widget child) =>
      Semantics(container: true, sortKey: OrdinalSortKey(order), child: child);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final settings = ref.watch(settingsNotifierProvider);
    if (_lastSource != settings.activeSource) {
      _lastSource = settings.activeSource;
      _lastLoaded = null;
    }
    // Null until the OS status is read: no body yet, so the "Allow" empty
    // state never flashes before the real one. For Google and Microsoft it
    // follows the account of the active source.
    final calendarPermission = ref.watch(activeCalendarAccessProvider);
    final homeState = ref.watch(homeStopsProvider);
    // The date and the headline follow "now" (midnight, stop end).
    final now = ref.watch(currentNowProvider);
    ref.watch(eventsProvider);
    ref.listen<HomeStopsState>(homeStopsProvider, _onStopsChanged);

    final clearance = NavPillClearance.of(context);
    final timeFormat = EventTimeFormat(use24HourTime: settings.use24HourTime);
    final banner = _buildBanner(l10n);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          clearance > 0 ? clearance : AppSpacing.xxl,
        ),
        // One child: the sort keys below are compared as siblings only
        // inside one parent, and a list's own children are separate nodes.
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _ordered(
                1,
                AppScrollReveal(
                  child: HomeHeader(
                    eyebrow: l10n.homeHeaderEyebrow,
                    date: homeHeaderDate(now, locale),
                    dateSemanticLabel: l10n.homeHeaderDateSemantics(
                      homeHeaderDateSpoken(now, locale),
                    ),
                    settingsLabel: l10n.settingsTitle,
                    onSettings: () => context.go(AppRoutes.settings),
                  ),
                ),
              ),
              if (banner != null)
                _ordered(
                  0,
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: AppScrollReveal(child: banner),
                  ),
                ),
              _ordered(2, const HomePinnedRowSlot()),
              _ordered(
                3,
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: AppLoadingSwitcher(
                    loading: homeState.isLoading,
                    skeleton: const HomeSkeleton(),
                    child: _buildBody(
                      state: homeState,
                      permission: calendarPermission,
                      now: now,
                      timeFormat: timeFormat,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.text,
    this.isTabular = false,
  });

  final IconData icon;
  final String text;
  final bool isTabular;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: palette.foreground,
    );

    return Row(
      children: <Widget>[
        Icon(icon, size: 16, color: palette.mutedForeground),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: isTabular ? AppTextStyles.tabular(style) : style,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
