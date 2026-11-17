import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';

/// Why a toast closed (see [ToastRequest.onClosed]).
enum ToastCloseReason {
  /// Its countdown ended.
  expired,

  /// [ToastController.dismissCurrent], [ToastController.dismiss] or the
  /// Dismiss button of a persistent toast.
  dismissed,

  /// Its action button was tapped.
  action,

  /// [ToastController.clear] dropped it (current or queued).
  cleared,
}

/// One queued toast (V-SYS-6).
class ToastRequest {
  const ToastRequest({
    required this.kind,
    required this.text,
    this.actionLabel,
    this.onAction,
    this.onClosed,
    this.announcement,
  });

  final AppStatusKind kind;
  final String text;

  /// What [ToastHost] announces when the toast shows, instead of [text] (for
  /// example text plus an Undo hint, A11Y-SYS-5). Null announces [text].
  final String? announcement;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Called exactly once, when the close is decided (not after the exit
  /// animation), with the [ToastCloseReason]. Events commits a pending delete
  /// when its Undo toast ends (V-EV-20, A11Y-SYS-5). [ToastController.dispose]
  /// does not call it.
  final void Function(ToastCloseReason reason)? onClosed;

  /// Display time before scaling: error 5 s, with an action 5 s, otherwise
  /// 3 s. [ToastController] multiplies it by `clamp(timeScale, 1, 2)`.
  Duration get duration => kind == AppStatusKind.error
      ? AppMotion.toastError
      : (actionLabel != null ? AppMotion.toastAction : AppMotion.toast);

  /// True for toasts the user may need to act on: errors and toasts with an
  /// action (Undo, Retry, ...). Only these become persistent when
  /// [ToastController.persistTasks] is set (a11y D-3.3).
  bool get isTaskRelevant => kind == AppStatusKind.error || actionLabel != null;
}

/// FIFO toast queue (V-SYS-6). One toast at a time, each shown for its
/// duration (see [timeScale]), then hidden over [AppMotion.fast], then the next.
/// Uses [Timer] only, so it can be driven with `fakeAsync`.
///
/// [current] stays non-null while the toast fades out; [visible] is false
/// during that exit.
///
/// The countdown advances in steps of at most 100 ms and reads no clock: a
/// [pause] drops the partial step in progress, so the toast shows at most
/// 100 ms longer than the time left.
class ToastController extends ChangeNotifier {
  static const Duration _tick = Duration(milliseconds: 100);
  static const Object _manualReason = 'manual';

  final Queue<ToastRequest> _queue = Queue<ToastRequest>();
  final Set<Object> _pauseReasons = <Object>{};
  // Requests whose close reason is already decided (onClosed fired).
  final Set<ToastRequest> _decided = HashSet<ToastRequest>.identity();
  ToastRequest? _current;
  bool _visible = false;
  Timer? _tickTimer;
  Timer? _exitTimer;
  Duration _remaining = Duration.zero;
  bool _persistTasks = false;
  bool _disposed = false;

  /// Text scale factor applied to toast durations, clamped to 1.0 to 2.0 when
  /// used (a11y D-3.1: 3 s becomes up to 6 s, 5 s up to 10 s). Read when a
  /// toast starts showing. [ToastHost] sets it from the ambient text scaler.
  double timeScale = 1;

  /// When true, a task-relevant toast ([ToastRequest.isTaskRelevant]) has no
  /// timer: it stays until its action runs, [dismissCurrent] or [clear] is
  /// called, and later toasts queue behind it (a11y D-3.3, A11Y-SYS-5).
  /// [ToastHost] sets it from `persistentTasks || accessibleNavigation`.
  /// Changing it re-evaluates the toast being shown at once.
  bool get persistTasks => _persistTasks;
  set persistTasks(bool value) {
    if (_persistTasks == value) return;
    _persistTasks = value;
    if (_disposed || _current == null) return;
    _syncCountdown();
    notifyListeners();
  }

  /// The toast being shown or fading out, or null.
  ToastRequest? get current => _current;

  /// True while [current] is displayed; false while it fades out.
  bool get visible => _visible;

  /// Height of the toast card now on screen, measured by [ToastHost] after
  /// layout; 0 when no toast is shown, while it fades out, or before its first
  /// layout. Changes do not notify listeners. Read by `AppScrollReveal` so a
  /// focused control is revealed above the toast (A11Y-GLB-12).
  double get visibleHeight =>
      _current != null && _visible ? _measuredHeight : 0;

  /// Distance from the host's bottom edge to the bottom of the toast card
  /// ([ToastHost.bottomClearance] + bottom view padding + [AppSpacing.lg]);
  /// 0 when no toast is shown. The top of the toast is therefore
  /// `visibleBottomOffset + visibleHeight` above the host's bottom edge.
  double get visibleBottomOffset =>
      _current != null && _visible ? _hostBottom : 0;

  double _measuredHeight = 0;
  double _hostBottom = 0;

  // Called by the host's size reporter after layout; deliberately silent so the
  // host is not rebuilt in a loop.
  void _reportHeight(double height) => _measuredHeight = height;

  /// Enqueues a toast and returns its request; it shows now when none is
  /// active. [onClosed] fires once with the close reason (V-EV-20,
  /// A11Y-SYS-5); keep the result to [dismiss] this toast later.
  ToastRequest show({
    required AppStatusKind kind,
    required String text,
    String? actionLabel,
    VoidCallback? onAction,
    void Function(ToastCloseReason reason)? onClosed,
    String? announcement,
  }) {
    final request = ToastRequest(
      kind: kind,
      text: text,
      announcement: announcement,
      actionLabel: actionLabel,
      onAction: onAction,
      onClosed: onClosed,
    );
    if (_disposed) return request;
    _queue.add(request);
    if (_current == null) _showNext();
    return request;
  }

  /// Hides the current toast now (exit animation), then shows the next.
  /// Its [ToastRequest.onClosed] gets [ToastCloseReason.dismissed].
  void dismissCurrent() {
    final current = _current;
    if (_disposed || current == null || !_visible) return;
    _beginExit(current, ToastCloseReason.dismissed);
  }

  /// Dismisses [request] (V-EV-20, A11Y-SYS-5): when it is the current,
  /// visible toast it exits like [dismissCurrent]; when it is still queued it
  /// is removed and its onClosed fires at once with
  /// [ToastCloseReason.dismissed]; otherwise nothing happens.
  void dismiss(ToastRequest request) {
    if (_disposed) return;
    if (identical(request, _current)) {
      dismissCurrent();
    } else if (_queue.remove(request)) {
      _fireClosed(request, ToastCloseReason.dismissed);
      // It never shows, so _finishExit will not forget it.
      _decided.remove(request);
    }
  }

  /// Drops the queue and the current toast at once, without an exit
  /// animation. Call it when the screen branch the toasts belong to is left,
  /// so a persistent toast does not outlive its screen. The current and every
  /// queued request get onClosed with [ToastCloseReason.cleared].
  void clear() {
    if (_disposed) return;
    final dropped = <ToastRequest>[?_current, ..._queue];
    _queue.clear();
    _cancelTimers();
    final hadCurrent = _current != null;
    _current = null;
    _visible = false;
    _measuredHeight = 0;
    if (hadCurrent) notifyListeners();
    for (final request in dropped) {
      _fireClosed(request, ToastCloseReason.cleared);
    }
    _decided.clear();
  }

  /// Records [reason] for [request] and calls its onClosed, once only. Call
  /// after controller state is updated; a throwing callback is reported
  /// through [FlutterError] and does not affect the queue.
  void _fireClosed(ToastRequest request, ToastCloseReason reason) {
    if (!_decided.add(request)) return;
    final onClosed = request.onClosed;
    if (onClosed == null) return;
    try {
      onClosed(reason);
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'app_toast',
          context: ErrorDescription('while calling ToastRequest.onClosed'),
        ),
      );
    }
  }

  /// Pauses the countdown of the current toast. Resumes only when every
  /// reason that paused it has been released with [resume]; [reason] defaults
  /// to a shared "manual" reason, so a plain [pause] / [resume] pair works.
  /// [ToastHost] and [AppToast] use their own reasons for pointer, keyboard
  /// focus, accessibility focus and app lifecycle.
  void pause([Object reason = _manualReason]) {
    if (_disposed) return;
    if (_pauseReasons.add(reason)) _syncCountdown();
  }

  /// Releases [reason] (see [pause]); the countdown restarts with the
  /// remaining time once no reason is left.
  void resume([Object reason = _manualReason]) {
    if (_disposed) return;
    if (_pauseReasons.remove(reason)) _syncCountdown();
  }

  bool _isPersistent(ToastRequest request) =>
      _persistTasks && request.isTaskRelevant;

  Duration _scaled(Duration base) =>
      base * timeScale.clamp(1.0, 2.0).toDouble();

  void _cancelTimers() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _exitTimer?.cancel();
    _exitTimer = null;
  }

  /// Runs or stops the countdown to match the current state.
  void _syncCountdown() {
    final current = _current;
    final shouldRun =
        current != null &&
        _visible &&
        !_isPersistent(current) &&
        _pauseReasons.isEmpty;
    if (!shouldRun) {
      _tickTimer?.cancel();
      _tickTimer = null;
      return;
    }
    if (_tickTimer == null) _scheduleTick();
  }

  void _scheduleTick() {
    final step = _remaining < _tick ? _remaining : _tick;
    _tickTimer = Timer(step, () {
      _tickTimer = null;
      _remaining -= step;
      if (_remaining <= Duration.zero) {
        _beginExit(_current!, ToastCloseReason.expired);
      } else {
        _scheduleTick();
      }
    });
  }

  void _showNext() {
    if (_queue.isEmpty) return;
    final next = _queue.removeFirst();
    _current = next;
    _visible = true;
    _measuredHeight = 0;
    _remaining = _scaled(next.duration);
    _cancelTimers();
    _syncCountdown();
    notifyListeners();
  }

  void _beginExit(ToastRequest request, ToastCloseReason reason) {
    _visible = false;
    _cancelTimers();
    _exitTimer = Timer(AppMotion.fast, _finishExit);
    notifyListeners();
    _fireClosed(request, reason);
  }

  /// The action button of [request] was tapped: records
  /// [ToastCloseReason.action] first (so a dismissal inside the action or
  /// below still reports `action`, and onClosed fires even if the action
  /// throws), then runs its action and exits.
  void _runAction(ToastRequest request) {
    _fireClosed(request, ToastCloseReason.action);
    try {
      request.onAction?.call();
    } finally {
      if (identical(request, _current)) dismissCurrent();
    }
  }

  void _finishExit() {
    _exitTimer = null;
    final finished = _current;
    if (finished != null) _decided.remove(finished);
    _current = null;
    _visible = false;
    _measuredHeight = 0;
    notifyListeners();
    _showNext();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimers();
    _queue.clear();
    _decided.clear();
    _pauseReasons.clear();
    super.dispose();
  }

  /// The controller provided by the nearest [ToastHost]; throws when absent.
  static ToastController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'No ToastHost found in the widget tree.');
    return controller!;
  }

  /// Like [of], but returns null when no [ToastHost] is above [context].
  static ToastController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_ToastScope>()?.notifier;
}

class _ToastScope extends InheritedNotifier<ToastController> {
  const _ToastScope({required ToastController controller, required super.child})
    : super(notifier: controller);
}

/// Hosts the toast layer above [child] and provides [controller] to
/// descendants through [ToastController.of] (V-SYS-6, V-SYS-7).
///
/// Place it below `MaterialApp` (for example in `MaterialApp.builder`) so
/// localizations, theme and `MediaQuery` are available. The toast floats
/// centered, shrink-wrapped to its content, at most the host width minus
/// 2 x [AppSpacing.lg], with its bottom edge at
/// `bottomClearance + viewPadding.bottom + AppSpacing.lg`.
///
/// [bottomClearance] is the height the toast must stay above; R3 passes
/// `NavPillClearance` (also while the nav pill is hidden).
///
/// Each toast is announced when shown through `A11yAnnouncer`: assertive for
/// errors, polite otherwise. Enter: opacity 0 to 1 plus a [AppSpacing.md] rise
/// over [AppMotion.medium]; exit: opacity over [AppMotion.fast]. Reduce
/// Motion: opacity only.
///
/// The host sets [ToastController.timeScale] from the ambient text scaler and
/// [ToastController.persistTasks] from [persistentTasks] or the platform's
/// accessible-navigation flag, and pauses the countdown while the app is not
/// resumed (a11y D-3).
class ToastHost extends StatefulWidget {
  const ToastHost({
    super.key,
    required this.controller,
    required this.child,
    this.bottomClearance = 0,
    this.persistentTasks = false,
  });

  final ToastController controller;
  final Widget child;
  final double bottomClearance;

  /// Keeps task-relevant toasts (errors and toasts with an action) open until
  /// dismissed, with a Dismiss button. R3 passes the "Always show navigation"
  /// setting. Also on whenever `MediaQuery.accessibleNavigationOf` is true.
  final bool persistentTasks;

  @override
  State<ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<ToastHost> with WidgetsBindingObserver {
  static const Object _lifecycleReason = 'lifecycle';

  ToastRequest? _announced;
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _appActive = state == null || state == AppLifecycleState.resumed;
    widget.controller.addListener(_onChanged);
    if (!_appActive) widget.controller.pause(_lifecycleReason);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void didUpdateWidget(ToastHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      oldWidget.controller.resume(_lifecycleReason);
      widget.controller.addListener(_onChanged);
      if (!_appActive) widget.controller.pause(_lifecycleReason);
      _announced = null;
    }
    _syncController();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_onChanged);
    // The controller outlives the host; don't leave it paused for a lifecycle
    // state this host no longer tracks.
    widget.controller.resume(_lifecycleReason);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == _appActive) return;
    _appActive = active;
    if (active) {
      widget.controller.resume(_lifecycleReason);
    } else {
      widget.controller.pause(_lifecycleReason);
    }
  }

  void _syncController() {
    widget.controller
      ..timeScale = MediaQuery.textScalerOf(context).scale(1)
      ..persistTasks =
          widget.persistentTasks || MediaQuery.accessibleNavigationOf(context);
  }

  void _onChanged() {
    if (!mounted) return;
    final current = widget.controller.current;
    if (current != null &&
        widget.controller.visible &&
        !identical(current, _announced)) {
      _announced = current;
      announceStatus(
        context,
        current.kind,
        current.announcement ?? current.text,
      );
    }
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      // Notified from inside a build (e.g. [_syncController]).
      binding.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final current = controller.current;
    final bottom =
        widget.bottomClearance +
        MediaQuery.viewPaddingOf(context).bottom +
        AppSpacing.lg;
    controller._hostBottom = bottom;
    final persistent =
        current != null && controller.persistTasks && current.isTaskRelevant;
    return _ToastScope(
      controller: controller,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (current != null)
            PositionedDirectional(
              start: AppSpacing.lg,
              end: AppSpacing.lg,
              bottom: bottom,
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: 1,
                child: _ToastEntry(
                  key: ObjectKey(current),
                  visible: controller.visible,
                  child: _ToastHeightReporter(
                    onHeight: controller._reportHeight,
                    child: Material(
                      type: MaterialType.transparency,
                      child: AppToast(
                        kind: current.kind,
                        text: current.text,
                        actionLabel: current.actionLabel,
                        onAction: current.actionLabel == null
                            ? null
                            : () => controller._runAction(current),
                        onDismiss: persistent
                            ? controller.dismissCurrent
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Reports its child's laid-out height to [onHeight] without changing layout,
/// painting or semantics.
class _ToastHeightReporter extends SingleChildRenderObjectWidget {
  const _ToastHeightReporter({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderToastHeightReporter(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderToastHeightReporter renderObject,
  ) {
    renderObject.onHeight = onHeight;
  }
}

class _RenderToastHeightReporter extends RenderProxyBox {
  _RenderToastHeightReporter(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}

/// Enter/exit animation for one toast; [visible] false starts the exit.
class _ToastEntry extends StatefulWidget {
  const _ToastEntry({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  State<_ToastEntry> createState() => _ToastEntryState();
}

class _ToastEntryState extends State<_ToastEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
    reverseDuration: AppMotion.fast,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _animation,
    curve: AppMotion.standard,
    reverseCurve: AppMotion.exit,
  );

  @override
  void initState() {
    super.initState();
    _animation.forward();
  }

  @override
  void didUpdateWidget(_ToastEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible && !widget.visible) _animation.reverse();
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: reduceMotion
                ? Offset.zero
                : Offset(0, (1 - t) * AppSpacing.md),
            child: child,
          ),
        );
      },
    );
  }
}

/// v2 `toast` (Figma 119:202). The floating status card: icon, wrapping text,
/// an optional text-button action and an optional Dismiss button. Use
/// [ToastController.show] rather than building it directly; [ToastHost] places
/// and animates it.
///
/// Inside a [ToastHost] it pauses the controller's countdown while a pointer
/// is down on it, keyboard focus is inside it, or accessibility focus is on
/// its message or buttons (a11y D-3.2). It shrink-wraps to its content.
class AppToast extends StatefulWidget {
  const AppToast({
    super.key,
    required this.kind,
    required this.text,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final AppStatusKind kind;
  final String text;

  /// Text-button label; shown only when [onAction] is also given.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// When given, a 48 dp text-kind "Dismiss" button (`uiDismiss`) is shown
  /// after the action. [ToastHost] passes it for persistent toasts (a11y
  /// D-3.3).
  final VoidCallback? onDismiss;

  @override
  State<AppToast> createState() => _AppToastState();
}

class _AppToastState extends State<AppToast> {
  static const Object _pointerReason = 'toast-pointer';
  static const Object _focusReason = 'toast-focus';
  static const Object _a11yFocusReason = 'toast-a11y-focus';

  final Set<int> _pointers = <int>{};
  final Set<Object> _a11yFocused = <Object>{};
  bool _hasFocus = false;
  ToastController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller = ToastController.maybeOf(context);
  }

  @override
  void dispose() {
    // Release every hold so a following toast is not left paused.
    final controller = _controller;
    if (controller != null) {
      controller
        ..resume(_pointerReason)
        ..resume(_focusReason)
        ..resume(_a11yFocusReason);
    }
    super.dispose();
  }

  void _setHold(Object reason, bool hold) {
    final controller = _controller;
    if (controller == null) return;
    if (hold) {
      controller.pause(reason);
    } else {
      controller.resume(reason);
    }
  }

  void _pointerDown(PointerDownEvent event) {
    _pointers.add(event.pointer);
    _setHold(_pointerReason, true);
  }

  void _pointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty) _setHold(_pointerReason, false);
  }

  void _focusChanged(bool hasFocus) {
    _hasFocus = hasFocus;
    _setHold(_focusReason, _hasFocus);
  }

  void _a11yFocusChanged(Object node, bool focused) {
    if (focused) {
      _a11yFocused.add(node);
    } else {
      _a11yFocused.remove(node);
    }
    _setHold(_a11yFocusReason, _a11yFocused.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    final style = AppStatusStyle.of(context, widget.kind);
    final outline = style.outline;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _pointerDown,
      onPointerUp: _pointerEnd,
      onPointerCancel: _pointerEnd,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: _focusChanged,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: style.background,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: outline == null
                ? null
                : Border.all(color: outline, width: AppStroke.hairline),
            boxShadow: [
              BoxShadow(
                // No dedicated shadow-opacity token exists yet; reuses the
                // pressed-light alpha.
                color: context.palette.shadow.withValues(
                  alpha: AppOpacity.pressedLight,
                ),
                blurRadius: AppSpacing.lg,
                offset: const Offset(0, AppSpacing.xs),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.md),
            child: AppStatusContent(
              kind: widget.kind,
              text: widget.text,
              actionLabel: widget.actionLabel,
              onAction: widget.onAction,
              onDismiss: widget.onDismiss,
              shrinkWrap: true,
              onAccessibilityFocus: _a11yFocusChanged,
            ),
          ),
        ),
      ),
    );
  }
}
