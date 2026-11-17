import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart';
import 'package:navigatemyday/theme/app_motion.dart';

/// Why the nav pill must stay visible and its idle timer must not run
/// (V-NAV-12, V-NAV-28, A11Y-NAV-6).
enum PillHold {
  /// `MediaQuery.accessibleNavigation` is true.
  accessibility,

  /// "Always show navigation" is on.
  alwaysShow,

  /// The app is not resumed.
  inactive,

  /// A sheet, dialog or pushed page is above the shell.
  covered,

  /// The keyboard is open.
  keyboard,

  /// A pill item has focus.
  focus,

  /// The toast host shows a persistent toast.
  toast,

  /// The first-run coach mark is shown (R9), through [PillVisibilityController]'s
  /// `holdVisible`.
  coachMark,
}

/// Hook for the R9 coach mark: set `.value` to true to keep the pill visible
/// (V-ONB-9). Defaults to false; nothing in R3 sets it.
final pillHoldVisibleProvider = Provider<ValueNotifier<bool>>((ref) {
  final notifier = ValueNotifier<bool>(false);
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// The idle state machine of the nav pill (V-NAV-10, V-NAV-11, V-NAV-12).
///
/// [visible] starts true. After [idle] without [activity] it turns false. While
/// any [PillHold] is set the pill is visible and no timer runs; when the last
/// hold clears the pill is visible and a fresh [idle] starts.
class PillVisibilityController extends ChangeNotifier {
  PillVisibilityController({
    this.idle = AppMotion.pillIdle,
    this._holdVisible,
  }) {
    _holdVisible?.addListener(_syncCoachMark);
    if (_holdVisible?.value ?? false) _holds.add(PillHold.coachMark);
    if (_holds.isEmpty) _restartTimer();
  }

  /// Idle time before the pill hides.
  final Duration idle;

  final ValueListenable<bool>? _holdVisible;

  final Set<PillHold> _holds = <PillHold>{};
  Timer? _timer;
  bool _visible = true;
  bool _disposed = false;

  /// False while auto-hidden.
  bool get visible => _visible;

  /// True while any [PillHold] is set.
  bool get held => _holds.isNotEmpty;

  /// Sets or clears [hold]. Setting one shows the pill and stops the timer;
  /// clearing the last one shows the pill and starts a fresh [idle].
  void setHold(PillHold hold, bool on) {
    if (_disposed) return;
    final changed = on ? _holds.add(hold) : _holds.remove(hold);
    if (!changed) return;
    _show();
    if (_holds.isEmpty) {
      _restartTimer();
    } else {
      _cancelTimer();
    }
  }

  /// User activity (pointer, key, focus, resume, branch switch): shows the
  /// pill and restarts the idle timer unless a hold is set.
  void activity() {
    if (_disposed) return;
    _show();
    if (_holds.isEmpty) _restartTimer();
  }

  void _syncCoachMark() => setHold(PillHold.coachMark, _holdVisible!.value);

  void _show() {
    if (_visible) return;
    _visible = true;
    notifyListeners();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer(idle, _hide);
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _hide() {
    _timer = null;
    if (_disposed || _holds.isNotEmpty || !_visible) return;
    _visible = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimer();
    _holdVisible?.removeListener(_syncCoachMark);
    super.dispose();
  }
}
