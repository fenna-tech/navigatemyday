import 'dart:async';

import 'package:riverpod/riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;

import 'package:navigatemyday/app/app_router.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/event_restore_focus.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';

/// The Undo toast of the pending delete and the id it belongs to (V-EV-19/20).
/// Hand-written (no codegen).
final eventUndoToastProvider =
    StateProvider<({String eventId, ToastRequest toast})?>((ref) => null);

/// Starts a delayed delete of [event] (V-EV-19/20, A11Y-EV-12, A11Y-SYS-5).
///
/// An earlier pending delete is committed first. The event is hidden at once
/// and an Undo toast is shown; when the toast closes for any reason but its
/// action, the delete is committed. The toast host announces
/// `eventDeletedAnnouncement` (with the Undo hint) once; nothing else is.
void startEventDelete(
  ProviderContainer container,
  AppLocalizations l10n,
  CalendarEvent event,
) {
  final events = container.read(eventsProvider.notifier);
  final toast = container.read(toastControllerProvider);

  if (events.pendingDeleteId != null) {
    final previous = container.read(eventUndoToastProvider);
    final result = events.commitPendingDelete();
    if (previous != null) toast.dismiss(previous.toast);
    container.read(eventUndoToastProvider.notifier).state = null;
    _reportFailure(container, l10n, result);
  }

  final begun = events.beginPendingDelete(event.id);
  if (!begun.isOk) {
    _showError(container, l10n);
    return;
  }

  late final ToastRequest request;
  request = toast.show(
    kind: AppStatusKind.info,
    text: l10n.eventDeletedToast,
    announcement: l10n.eventDeletedAnnouncement,
    actionLabel: l10n.eventUndoAction,
    // Bound to this event: a stale toast never undoes a later delete.
    onAction: () => undoEventDelete(container, l10n, expectedId: event.id),
    onClosed: (reason) {
      final stored = container.read(eventUndoToastProvider);
      if (stored != null && identical(stored.toast, request)) {
        container.read(eventUndoToastProvider.notifier).state = null;
      }
      if (reason == ToastCloseReason.action) return;
      final current = container.read(eventsProvider.notifier);
      if (current.pendingDeleteId != event.id) return;
      _reportFailure(container, l10n, current.commitPendingDelete());
    },
  );
  container.read(eventUndoToastProvider.notifier).state = (
    eventId: event.id,
    toast: request,
  );
}

/// Undo of the pending delete (toast action or the list's "Undo delete" custom
/// action; V-EV-20, A11Y-EV-12, A11Y-SYS-5). Announces the restore, asks the
/// list to focus the restored row and closes the Undo toast if still shown.
///
/// With [expectedId] (the Undo toast's own event) it does nothing unless that
/// event is still the pending delete, so a stale toast cannot restore another.
void undoEventDelete(
  ProviderContainer container,
  AppLocalizations l10n, {
  String? expectedId,
}) {
  final events = container.read(eventsProvider.notifier);
  final id = events.pendingDeleteId;
  final event = events.pendingDeleteEvent;
  if (id == null || event == null) return;
  if (expectedId != null && id != expectedId) return;
  if (!events.undoPendingDelete(id)) return;

  _announce(l10n.eventRestoredAnnouncement(event.title));
  container.read(eventsRestoredFocusProvider.notifier).state = id;

  final stored = container.read(eventUndoToastProvider);
  if (stored != null && stored.eventId == id) {
    container.read(eventUndoToastProvider.notifier).state = null;
    container.read(toastControllerProvider).dismiss(stored.toast);
  }
}

/// Commits the pending delete now (app paused/hidden, Events branch left;
/// V-EV-20, A11Y-SYS-5) and dismisses its Undo toast.
Future<void> commitEventDeleteNow(
  ProviderContainer container,
  AppLocalizations l10n,
) async {
  final events = container.read(eventsProvider.notifier);
  if (events.pendingDeleteId == null) return;
  final result = events.commitPendingDelete();
  final stored = container.read(eventUndoToastProvider);
  container.read(eventUndoToastProvider.notifier).state = null;
  if (stored != null) {
    container.read(toastControllerProvider).dismiss(stored.toast);
  }
  if (!(await result).isOk) _showError(container, l10n);
}

void _reportFailure(
  ProviderContainer container,
  AppLocalizations l10n,
  Future<Result<void, AppFailure>> pending,
) {
  unawaited(
    pending.then((result) {
      if (!result.isOk) _showError(container, l10n);
    }),
  );
}

void _showError(ProviderContainer container, AppLocalizations l10n) {
  container
      .read(toastControllerProvider)
      .show(kind: AppStatusKind.error, text: l10n.eventDeleteFailed);
}

void _announce(String message) {
  final context = rootNavigatorKey.currentContext;
  if (context == null || !context.mounted) return;
  A11yAnnouncer.announce(context, message, afterRoutePop: true);
}
