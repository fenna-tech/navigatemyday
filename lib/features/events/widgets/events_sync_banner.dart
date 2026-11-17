import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/features/events/models/events_sync_status.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';

/// The Events list banner (V-EV-21, V-SYS-4, V-SYS-5, V-SYS-11): at most one,
/// chosen from `Events.syncStatus`; nothing when the status is `ok`.
///
/// `AppBanner` announces itself when it first shows or its text changes
/// (including the offline warning), so this widget adds only the "Back
/// online" announcement when offline clears (A11Y-SYS-11). Keep it mounted
/// while the list shows so the transition is seen.
class EventsSyncBanner extends ConsumerStatefulWidget {
  const EventsSyncBanner({super.key});

  @override
  ConsumerState<EventsSyncBanner> createState() => _EventsSyncBannerState();
}

class _EventsSyncBannerState extends ConsumerState<EventsSyncBanner> {
  EventsSyncStatus? _last;

  @override
  void initState() {
    super.initState();
    _last = ref.read(eventsProvider.notifier).syncStatus;
  }

  /// "Offline · Last updated <time>" once a sync succeeded, else "Offline ·
  /// Showing saved events". Today's sync shows the time only.
  String _offlineText(Events controller, AppLocalizations l10n) {
    final lastSuccessAt = controller.lastSuccessAt;
    if (lastSuccessAt == null) return l10n.eventsOffline;
    final last = lastSuccessAt.toLocal();
    final today = controller.now.toLocal();
    final sameDay =
        last.year == today.year &&
        last.month == today.month &&
        last.day == today.day;
    final format = controller.timeFormat;
    return l10n.eventsLastUpdated(
      sameDay
          ? format.time(lastSuccessAt)
          : format.editorDateTime(lastSuccessAt),
    );
  }

  void _announceBackOnline() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      A11yAnnouncer.announce(
        context,
        AppLocalizations.of(context).eventsOnlineAnnouncement,
      );
    });
  }

  void _openSettings() {
    unawaited(context.push(AppRoutes.settings));
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds on every publish of the events state, which carries the
    // refresh outcome.
    ref.watch(eventsProvider);
    final controller = ref.read(eventsProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final status = controller.syncStatus;

    final wasOffline = _last == EventsSyncStatus.offline;
    _last = status;
    if (wasOffline && status == EventsSyncStatus.ok) _announceBackOnline();

    final AppBanner? banner = switch (status) {
      EventsSyncStatus.ok => null,
      EventsSyncStatus.offline => AppBanner(
        kind: AppStatusKind.warning,
        text: _offlineText(controller, l10n),
      ),
      EventsSyncStatus.needsReauth => AppBanner(
        kind: AppStatusKind.error,
        text: l10n.eventsSyncNeedsReauth,
        actionLabel: l10n.eventsPermissionFix,
        onAction: _openSettings,
      ),
      EventsSyncStatus.adminConsent => AppBanner(
        kind: AppStatusKind.error,
        text: l10n.eventsSyncAdminConsent,
        actionLabel: l10n.eventsPermissionFix,
        onAction: _openSettings,
      ),
      EventsSyncStatus.denied => AppBanner(
        kind: AppStatusKind.error,
        text: l10n.eventsSyncDenied,
        actionLabel: l10n.eventsSyncRetry,
        onAction: () => unawaited(controller.refresh()),
      ),
      EventsSyncStatus.failed => AppBanner(
        kind: AppStatusKind.error,
        text: l10n.eventsSyncFailed,
        actionLabel: l10n.eventsSyncRetry,
        onAction: () => unawaited(controller.refresh()),
      ),
    };
    if (banner == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.lg,
        end: AppSpacing.lg,
        bottom: AppSpacing.lg,
      ),
      child: banner,
    );
  }
}
