import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/features/events/event_delete_flow.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

/// Commits or drops the pending delete wherever it was started (V-EV-20,
/// A11Y-SYS-5): the Events list or a detail sheet opened over another branch.
///
/// - The app being paused or hidden commits it.
/// - A change of [branchIndex] (leaving a branch) commits it. Navigation
///   within a branch, such as closing a sheet, does not.
/// - A pending delete dropped without Undo or commit (source or calendar
///   switch) takes its Undo toast with it.
///
/// Mounted once by `AppShell`, below the `ProviderScope` and the toast host.
/// Renders only [child].
class EventDeleteLifecycle extends ConsumerStatefulWidget {
  const EventDeleteLifecycle({
    super.key,
    required this.branchIndex,
    required this.child,
  });

  /// The shell's current branch.
  final int branchIndex;

  final Widget child;

  @override
  ConsumerState<EventDeleteLifecycle> createState() =>
      _EventDeleteLifecycleState();
}

class _EventDeleteLifecycleState extends ConsumerState<EventDeleteLifecycle> {
  late final AppLifecycleListener _lifecycle;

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
  void didUpdateWidget(EventDeleteLifecycle oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Leaving a branch commits a pending delete (V-EV-20). After the frame:
    // providers must not change while the tree builds.
    if (oldWidget.branchIndex != widget.branchIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _commitDelete());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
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

    return widget.child;
  }
}
