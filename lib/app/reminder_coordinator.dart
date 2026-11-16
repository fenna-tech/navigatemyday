import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/reminders/reminder_copy.dart';
import 'package:navigatemyday/data/reminders/reminder_sync_provider.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

/// How long changes are collected before the reminders are synced.
const Duration kReminderSyncDebounce = Duration(seconds: 1);

/// Keeps the scheduled leave-by reminders in line with the events, the
/// reminder settings and the notification permission while the app runs.
///
/// Started once by `AppShell`. Hand-written (not generated): it reaches
/// Flutter and the localizations.
class ReminderCoordinator with WidgetsBindingObserver {
  ReminderCoordinator(this._ref);

  final Ref _ref;
  AppLocalizations? _l10n;
  Timer? _debounce;
  bool _started = false;
  final List<ProviderSubscription<Object?>> _subscriptions = [];

  /// Starts listening and syncs once, right away (later changes go through
  /// the [kReminderSyncDebounce]). Later calls only refresh the copy.
  void start(AppLocalizations l10n) {
    _l10n = l10n;
    if (_started) return;
    _started = true;

    _subscriptions.addAll([
      _ref.listen(eventsProvider, (_, _) => _schedule()),
      _ref.listen(
        settingsNotifierProvider.select(
          (s) =>
              (s.leaveByReminders, s.leaveByLeadMinutes, s.defaultTravelMode),
        ),
        (_, _) => _schedule(),
      ),
      _ref.listen(
        permissionStatusNotifierProvider.select(
          (s) => s.valueOrNull?.notifications,
        ),
        (_, _) => _schedule(),
      ),
    ]);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_sync());
  }

  /// Stops listening and cancels a pending debounced sync. Called when the
  /// shell that started it is disposed, and when the provider is disposed;
  /// [start] may run again afterwards.
  void stop() {
    _debounce?.cancel();
    _debounce = null;
    for (final subscription in _subscriptions) {
      subscription.close();
    }
    _subscriptions.clear();
    if (_started) WidgetsBinding.instance.removeObserver(this);
    _started = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(
      _ref.read(permissionStatusNotifierProvider.notifier).onAppResumed(),
    );
    _schedule();
  }

  void _schedule() {
    if (!_started) return;
    _debounce?.cancel();
    _debounce = Timer(kReminderSyncDebounce, () => unawaited(_sync()));
  }

  Future<void> _sync() async {
    final l10n = _l10n;
    if (l10n == null || !_started) return; // stopped: never read _ref
    await _ref
        .read(reminderSyncProvider)
        .sync(
          events: _ref.read(eventsProvider),
          settings: _ref.read(settingsNotifierProvider),
          copy: AppLocalizationsReminderCopy(l10n),
        );
  }

  void dispose() => stop();
}

/// The app's [ReminderCoordinator]. Kept alive for the session.
final reminderCoordinatorProvider = Provider<ReminderCoordinator>((ref) {
  final coordinator = ReminderCoordinator(ref);
  ref.onDispose(coordinator.dispose);
  return coordinator;
});
