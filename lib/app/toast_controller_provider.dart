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
final toastBottomClearanceProvider = Provider<ValueNotifier<double>>((ref) {
  final notifier = ValueNotifier<double>(0);
  ref.onDispose(notifier.dispose);
  return notifier;
});
