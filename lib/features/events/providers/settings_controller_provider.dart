import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/features/settings/models/app_settings.dart';

part 'settings_controller_provider.g.dart';

/// Bridge to the app's [SettingsController], which stays a `ChangeNotifier`
/// until Settings migrates.
///
/// The app root overrides this with its own instance. Without an override
/// the scope owns a fresh controller and disposes it with the scope.
///
/// Watching this provider does not rebuild on settings changes; the events
/// notifier listens to the controller itself and notifies on every change.
@Riverpod(keepAlive: true)
SettingsController settingsController(Ref ref) {
  final controller = SettingsController();
  ref.onDispose(controller.dispose);
  return controller;
}
