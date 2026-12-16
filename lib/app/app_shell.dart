import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateController;
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/app/pending_reminder_event.dart';
import 'package:navigatemyday/app/pill_visibility_controller.dart';
import 'package:navigatemyday/app/reminder_coordinator.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_delete_lifecycle.dart';
import 'package:navigatemyday/features/events/widgets/event_detail_sheet.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/features/home/widgets/home_refresher.dart';
import 'package:navigatemyday/features/onboarding/coach_mark_host.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/nav_pill.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';

/// The v2 shell: the three branches (Places, Home, Events) from
/// `StatefulShellRoute.indexedStack` plus the floating, auto-hiding [NavPill]
/// (V-NAV-1..V-NAV-28).
///
/// Mounted once for every mode, including Assisted Care without the pill, so
/// the shell-level services outlive every branch (V-NAV-24): the events
/// listener, the reminder coordinator, the reminder-tap handling,
/// `NowRefresher`, `HomeRefresher` and `EventDeleteLifecycle`.
///
/// Must sit below a `ProviderScope`.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final PillVisibilityController _pill;
  late final ToastController _toasts;
  late final StateController<String?> _pendingReminder;
  late final ToastClearanceNotifier _toastClearance;
  AppLifecycleListener? _lifecycle;

  /// The coordinator this shell started; stopped in [dispose] so no debounce
  /// timer or listener outlives the shell.
  ReminderCoordinator? _reminders;

  double _pillHeight = AppSizes.navPillHeight;
  double _publishedClearance = 0;
  bool _covered = false;
  bool _openingReminder = false;

  @override
  void initState() {
    super.initState();
    _toasts = ref.read(toastControllerProvider);
    _pendingReminder = ref.read(pendingReminderEventProvider.notifier);
    _toastClearance = ref.read(toastBottomClearanceProvider);
    _pill = PillVisibilityController(
      holdVisible: ref.read(pillHoldVisibleProvider),
    );

    // Keeps the Events state (and its "now", R28) alive for the shell's
    // lifetime, even while the Events branch is not shown (assisted care
    // without the pill).
    ref.listenManual(eventsProvider, (_, _) {});
    ref.listenManual(
      settingsNotifierProvider.select((s) => s.alwaysShowNavigation),
      (_, on) => _pill.setHold(PillHold.alwaysShow, on),
      fireImmediately: true,
    );
    ref.listenManual(pendingReminderEventProvider, (_, id) {
      if (id != null) _scheduleReminderOpen();
    }, fireImmediately: true);

    _toasts.addListener(_onToastChanged);
    _onToastChanged();
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycleChanged);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null) _onLifecycleChanged(lifecycle);

    WidgetsBinding.instance.addPostFrameCallback((_) => _startReminders());
  }

  /// Starts the foreground reminder sync and the reminder tap handling.
  Future<void> _startReminders() async {
    if (!mounted) return;
    final reminders = ref.read(reminderCoordinatorProvider);
    _reminders = reminders;
    reminders.start(AppLocalizations.of(context));
    final scheduler = ref.read(notificationSchedulerProvider);
    await scheduler.initialize(onTap: _openEventFromReminder);
    final launchPayload = await scheduler.takeLaunchPayload();
    if (launchPayload != null) _openEventFromReminder(launchPayload);
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A persistent task toast ends when its branch is left (V-SYS-6).
    if (oldWidget.navigationShell.currentIndex !=
        widget.navigationShell.currentIndex) {
      final current = _toasts.current;
      if (current != null && _toasts.persistTasks && current.isTaskRelevant) {
        // Clearing notifies listeners, which is illegal during build.
        final request = current;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final now = _toasts.current;
          if (identical(now, request) &&
              _toasts.persistTasks &&
              now!.isTaskRelevant) {
            _toasts.clear();
          }
        });
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A locale change refreshes the reminder text (start only swaps the copy
    // once the coordinator runs).
    _reminders?.start(AppLocalizations.of(context));

    // Stop conditions of the idle timer that come from the framework.
    _pill.setHold(
      PillHold.accessibility,
      MediaQuery.accessibleNavigationOf(context),
    );
    _pill.setHold(
      PillHold.keyboard,
      MediaQuery.viewInsetsOf(context).bottom > 0,
    );
    // Anything above the shell page (sheet, dialog, pushed page) makes it not
    // current; returning to it restores the pill (V-NAV-9, V-NAV-11).
    final route = ModalRoute.of(context);
    _covered = route != null && !route.isCurrent;
    _pill.setHold(PillHold.covered, _covered);
  }

  @override
  void dispose() {
    // A request still waiting for its refresh is dropped (V-NAV-18), so a later
    // shell does not replay it.
    // `ref` is gone here and Riverpod forbids provider writes in `dispose`, so
    // the notifier captured in `initState` is cleared in a microtask. It may
    // be disposed with its scope by then.
    if (_openingReminder) {
      final pending = _pendingReminder;
      Future<void>.microtask(() {
        try {
          pending.state = null;
        } on Object catch (e) {
          debugPrint('Dropping the pending reminder failed: ${e.runtimeType}');
        }
      });
    }
    _reminders?.stop();
    _toasts.removeListener(_onToastChanged);
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    _lifecycle?.dispose();
    _pill.dispose();
    if (_publishedClearance != 0) {
      final clearance = _toastClearance;
      // Not during unmount: the toast host above listens to it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // The provider may be gone with the scope by then.
        if (!clearance.isDisposed) clearance.value = 0;
      });
    }
    super.dispose();
  }

  /// Switches branch and keeps focus on the pill item that was used
  /// (A11Y-NAV-10). A branch shown for the first time pushes its first route,
  /// and that route takes focus; the item gets it back afterwards.
  void _selectBranch(NavPillDestination destination) {
    final focused = FocusManager.instance.primaryFocus;
    final onPill =
        focused?.context?.findAncestorWidgetOfExactType<NavPill>() != null;
    widget.navigationShell.goBranch(destination.index);
    if (onPill) _restoreFocus(focused!, 2);
  }

  /// Gives [node] focus back after [frames] frames when something else took
  /// it. Two frames: the new branch builds in the first, its route requests
  /// focus in or after it.
  void _restoreFocus(FocusNode node, int frames) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || node.context == null || !node.canRequestFocus) return;
        if (frames > 1) {
          _restoreFocus(node, frames - 1);
        } else if (!node.hasFocus) {
          node.requestFocus();
        }
      })
      ..ensureVisualUpdate();
  }

  bool _onKeyEvent(KeyEvent event) {
    _pill.activity();
    return false;
  }

  void _onLifecycleChanged(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    _pill.setHold(PillHold.inactive, !resumed);
    if (resumed) _pill.activity();
  }

  void _onToastChanged() {
    final current = _toasts.current;
    _pill.setHold(
      PillHold.toast,
      current != null && _toasts.persistTasks && current.isTaskRelevant,
    );
  }

  /// A reminder tap (cold start payload or warm tap, V-NAV-18, V-AC-3):
  /// dismisses sheets and pushed pages, then goes to the Events list (or Home
  /// in Assisted Care without the pill); the redirect stores the event id.
  void _openEventFromReminder(String eventId) {
    if (!mounted) return;
    final settings = ref.read(settingsNotifierProvider);
    final acNoPill = settings.assistedCareEnabled && !settings.showPageBar;
    final id = Uri.encodeComponent(eventId);
    goDismissingOverlays(
      ref.read(appRouterProvider),
      acNoPill ? AppRoutes.homeEventReminder(id) : AppRoutes.eventReminder(id),
    );
  }

  void _scheduleReminderOpen() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) unawaited(_openPendingReminder());
      })
      ..ensureVisualUpdate();
  }

  bool _hasEvent(String id) => ref.read(eventsProvider).any((e) => e.id == id);

  /// Opens the detail sheet of the pending reminder event once it is in the
  /// list. When it is not there, refreshes once and checks again; then the
  /// request is dropped and the user stays where they are (V-NAV-18).
  Future<void> _openPendingReminder() async {
    if (_openingReminder) return;
    _openingReminder = true;
    try {
      final pending = _pendingReminder;
      final requested = pending.state;
      if (requested == null) return;
      if (!_hasEvent(requested)) {
        try {
          await ref.read(eventsProvider.notifier).refresh();
        } on Object catch (e) {
          debugPrint('Event refresh for a reminder failed: ${e.runtimeType}');
        }
        // Disposed meanwhile: `dispose` already dropped the request.
        if (!mounted) return;
      }
      final id = pending.state;
      if (id == null) return;
      pending.state = null;
      final navigatorContext = rootNavigatorKey.currentContext;
      if (navigatorContext == null || !navigatorContext.mounted) return;
      if (!_hasEvent(id)) return;
      unawaited(
        showModalBottomSheet<void>(
          context: navigatorContext,
          useRootNavigator: true,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => EventDetailSheet(eventId: id),
        ),
      );
    } finally {
      _openingReminder = false;
    }
  }

  /// Publishes the toast clearance after the frame: the toast host sits above
  /// the navigator and must not rebuild while the shell builds.
  void _publishToastClearance(double value) {
    if (_publishedClearance == value) return;
    _publishedClearance = value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_toastClearance.isDisposed) {
        _toastClearance.value = _publishedClearance;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final (assistedCareEnabled, showPageBar) = ref.watch(
      settingsNotifierProvider.select(
        (s) => (s.assistedCareEnabled, s.showPageBar),
      ),
    );
    final acNoPill = assistedCareEnabled && !showPageBar;
    // The pill is gone: a focus hold it reported must not outlive it.
    if (acNoPill) _pill.setHold(PillHold.focus, false);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final clearance = acNoPill
        ? 0.0
        : NavPillClearance.compute(
            pillHeight: _pillHeight,
            bottomInset: bottomInset,
          );
    // ToastHost adds the safe inset and its own margin, so toasts get only the
    // pill part: its height plus the gap above the inset.
    _publishToastClearance(
      acNoPill || _covered ? 0 : _pillHeight + AppSizes.navPillBottomGap,
    );

    final home = NavPillDestination.home.index;
    // Refreshers are mounted once here so "now" stays current (resume,
    // midnight, and when a stop starts or ends, H-R12, H-R13) on every branch.
    // The pending delete is committed on pause and on a branch change
    // wherever it was started (V-EV-20).
    return EventDeleteLifecycle(
      branchIndex: navigationShell.currentIndex,
      child: NowRefresher(
        child: HomeRefresher(
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _pill.activity(),
            onPointerUp: (_) => _pill.activity(),
            child: PopScope(
              // Android back (V-NAV-16): Places and Events go to Home first;
              // pushed pages, sheets and the keyboard pop before this runs.
              canPop: navigationShell.currentIndex == home || acNoPill,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) navigationShell.goBranch(home);
              },
              child: DefaultTextStyle(
                // The pill and coach mark sit beside the Scaffold, outside its
                // Material, so give the whole layer the theme's body style (B8).
                style:
                    Theme.of(context).textTheme.bodyMedium ?? const TextStyle(),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Scaffold(
                      body: NavPillClearance(
                        extent: clearance,
                        child: navigationShell,
                      ),
                    ),
                    // Before the pill, so it is in traversal just before it
                    // (V-ONB-9). `clearance` also holds the content gap, so the
                    // offset to the pill top is computed here.
                    if (!acNoPill)
                      CoachMarkHost(
                        onHome: navigationShell.currentIndex == home,
                        covered: _covered,
                        bottomOffset:
                            _pillHeight +
                            AppSizes.navPillBottomGap +
                            bottomInset,
                      ),
                    if (!acNoPill)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.only(
                            bottom: AppSizes.navPillBottomGap + bottomInset,
                          ),
                          child: ListenableBuilder(
                            listenable: _pill,
                            builder: (context, _) => NavPill(
                              selected: NavPillDestination
                                  .values[navigationShell.currentIndex],
                              visible: _pill.visible,
                              onSelect: _selectBranch,
                              onReveal: _pill.activity,
                              onFocusChange: (focused) =>
                                  _pill.setHold(PillHold.focus, focused),
                              onHeightChanged: (height) {
                                if (mounted && height != _pillHeight) {
                                  setState(() => _pillHeight = height);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
