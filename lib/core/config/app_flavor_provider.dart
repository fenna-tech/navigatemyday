import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/core/config/app_env.dart';

/// The runtime profile (`APP_FLAVOR`). Tests override it to pump a screen as
/// `prod` or `demo` (Settings S-R38).
final appFlavorProvider = Provider<AppFlavor>((ref) => AppEnv.flavor);

/// Debug and preview controls are built only in `dev` and `demo` (S-R38).
bool showDebugControlsFor(AppFlavor flavor) =>
    flavor == AppFlavor.dev || flavor == AppFlavor.demo;
