import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/maps/url_maps_launcher.dart';

// Hand-written (not `@riverpod`) on purpose: `UrlMapsLauncher` imports
// `url_launcher`, which pulls in `package:flutter/services.dart`. That library
// uses Dart 3.13 dot shorthands, which crash riverpod_generator's analyzer
// (see build.yaml). Revisit when the generator is upgraded.

/// The [MapsLauncher] shared by Home and Events. Tests override it with
/// `FakeMapsLauncher`.
final mapsLauncherProvider = Provider<MapsLauncher>((ref) => UrlMapsLauncher());
