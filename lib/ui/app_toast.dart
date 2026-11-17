import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';

/// One queued toast (V-SYS-6).
class ToastRequest {
  const ToastRequest({
    required this.kind,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final AppStatusKind kind;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Display time: error 5 s, with an action 5 s, otherwise 3 s.
  Duration get duration => kind == AppStatusKind.error
      ? AppMotion.toastError
      : (actionLabel != null ? AppMotion.toastAction : AppMotion.toast);
}

/// FIFO toast queue (V-SYS-6). One toast at a time, each shown for its full
/// [ToastRequest.duration], then hidden over [AppMotion.fast], then the next.
/// Uses [Timer] only, so it can be driven with `fakeAsync`.
///
/// [current] stays non-null while the toast fades out; [visible] is false
/// during that exit.
class ToastController extends ChangeNotifier {
  final Queue<ToastRequest> _queue = Queue<ToastRequest>();
  ToastRequest? _current;
  bool _visible = false;
  Timer? _timer;
  bool _disposed = false;

  /// The toast being shown or fading out, or null.
  ToastRequest? get current => _current;

  /// True while [current] is displayed; false while it fades out.
  bool get visible => _visible;

  /// Enqueues a toast; it shows now when none is active.
  void show({
    required AppStatusKind kind,
    required String text,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (_disposed) return;
    _queue.add(
      ToastRequest(
        kind: kind,
        text: text,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
    if (_current == null) _showNext();
  }

  /// Hides the current toast now (exit animation), then shows the next.
  void dismissCurrent() {
    if (_disposed || _current == null || !_visible) return;
    _timer?.cancel();
    _beginExit();
  }

  void _showNext() {
    if (_queue.isEmpty) return;
    final next = _queue.removeFirst();
    _current = next;
    _visible = true;
    _timer?.cancel();
    _timer = Timer(next.duration, _beginExit);
    notifyListeners();
  }

  void _beginExit() {
    _visible = false;
    _timer?.cancel();
    _timer = Timer(AppMotion.fast, _finishExit);
    notifyListeners();
  }

  void _finishExit() {
    _current = null;
    _visible = false;
    notifyListeners();
    _showNext();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _queue.clear();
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
/// centered, at most the host width minus 2 x [AppSpacing.lg], with its bottom
/// edge at `bottomClearance + viewPadding.bottom + AppSpacing.lg`.
///
/// [bottomClearance] is the height the toast must stay above; R3 passes
/// `NavPillClearance` (also while the nav pill is hidden).
///
/// Each toast is announced when shown: assertive for errors, polite otherwise.
/// Enter: opacity 0 to 1 plus a [AppSpacing.md] rise over [AppMotion.medium];
/// exit: opacity over [AppMotion.fast]. Reduce Motion: opacity only.
class ToastHost extends StatefulWidget {
  const ToastHost({
    super.key,
    required this.controller,
    required this.child,
    this.bottomClearance = 0,
  });

  final ToastController controller;
  final Widget child;
  final double bottomClearance;

  @override
  State<ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<ToastHost> {
  ToastRequest? _announced;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(ToastHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final current = widget.controller.current;
    if (current != null &&
        widget.controller.visible &&
        !identical(current, _announced)) {
      _announced = current;
      announceStatus(context, current.kind, current.text);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final current = controller.current;
    final bottom =
        widget.bottomClearance +
        MediaQuery.viewPaddingOf(context).bottom +
        AppSpacing.lg;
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
                child: _ToastEntry(
                  key: ObjectKey(current),
                  visible: controller.visible,
                  child: AppToast(
                    kind: current.kind,
                    text: current.text,
                    actionLabel: current.actionLabel,
                    onAction: current.actionLabel == null
                        ? null
                        : () {
                            current.onAction?.call();
                            controller.dismissCurrent();
                          },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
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

/// v2 `toast` (Figma 119:202). The floating status card: icon, wrapping text
/// and an optional text-button action. Use [ToastController.show] rather than
/// building it directly; [ToastHost] places and animates it.
class AppToast extends StatelessWidget {
  const AppToast({
    super.key,
    required this.kind,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final AppStatusKind kind;
  final String text;

  /// Text-button label; shown only when [onAction] is also given.
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final style = AppStatusStyle.of(context, kind);
    final outline = style.outline;
    return DecoratedBox(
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
          kind: kind,
          text: text,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      ),
    );
  }
}
