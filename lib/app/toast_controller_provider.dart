import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart';
import 'package:navigatemyday/ui/app_toast.dart';

/// The app-wide toast queue; the `ToastHost` in `MaterialApp.router`'s
/// builder shows it (V-SYS-6). Hand-written, not generated (see `build.yaml`).
final toastControllerProvider = Provider<ToastController>((ref) {
  final controller = ToastController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// The space toasts keep free above the nav pill (V-NAV-14, V-NAV-27).
///
/// The shell publishes `NavPillClearance` while a branch root is on top and 0
/// otherwise (pushed page, no pill); the toast host reads it.
final toastBottomClearanceProvider = Provider<ToastClearanceNotifier>((ref) {
  final notifier = ToastClearanceNotifier();
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// The toast clearance value; it knows when its provider disposed it, so a
/// late write from the shell never reaches a disposed notifier.
class ToastClearanceNotifier extends ValueNotifier<double> {
  ToastClearanceNotifier() : super(0);

  bool _disposed = false;

  /// True after the owning provider disposed it.
  bool get isDisposed => _disposed;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
