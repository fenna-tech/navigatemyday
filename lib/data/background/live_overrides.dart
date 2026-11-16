import 'package:riverpod/riverpod.dart' show Override;

import 'package:navigatemyday/data/calendars/calendar_live_overrides.dart';
import 'package:navigatemyday/data/eta/eta_live_overrides.dart';
import 'package:navigatemyday/data/location/location_live_overrides.dart';
import 'package:navigatemyday/data/notifications/notifications_live_overrides.dart';
import 'package:navigatemyday/data/storage/flutter_secure_store.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';

// Wires plugins into providers, so it must not be imported by a file a
// Riverpod generator input reaches (see `build.yaml`): only `main()`, the
// background dispatcher and tests import it.

/// The overrides that connect the data layer to the real platform plugins,
/// without anything that needs the UI: the secure store, the calendar
/// providers, location, ETA and local notifications.
///
/// One list for the foreground `ProviderContainer` (`main()`) and the
/// background refresh container (`backgroundCallbackDispatcher`), so the two
/// cannot drift. `main()` adds what only the UI needs (the startup settings
/// and the deep link source) on top.
List<Override> liveOverrides() => [
  // Keychain / Keystore for the device id and group tokens. Wired here
  // because the plugin cannot be imported from provider files (build.yaml).
  secureStoreProvider.overrideWithValue(const FlutterSecureStore()),
  // The real calendar providers and, on iOS, the EventKit permission
  // service: their plugins cannot be imported from provider files either.
  ...calendarLiveOverrides(),
  ...locationLiveOverrides(),
  ...etaLiveOverrides(),
  ...notificationsLiveOverrides(),
];
