import 'package:flutter/foundation.dart' show TargetPlatform;

/// Which maps app opens directions (Settings S-R30, S-R31, Q1).
///
/// Stored by [name]. The labels shown to the user are localized in the UI
/// layer; this type carries no text.
enum MapsAppPreference {
  appleMaps,
  googleMaps;

  /// The app the platform uses when the user has not chosen: Apple Maps on
  /// iOS, Google Maps everywhere else.
  static MapsAppPreference platformDefault(TargetPlatform platform) =>
      platform == TargetPlatform.iOS ? appleMaps : googleMaps;

  /// The options the picker may offer on [platform]: both on iOS, Google Maps
  /// only elsewhere (there is no Apple Maps app on Android). One option is not
  /// a choice, so the UI hides the picker when this has a single entry.
  static List<MapsAppPreference> availableOn(TargetPlatform platform) =>
      platform == TargetPlatform.iOS
      ? const [appleMaps, googleMaps]
      : const [googleMaps];

  /// The app that actually opens: [preference] when [platform] offers it,
  /// otherwise the platform default (a stored impossible value, or none).
  static MapsAppPreference resolve(
    TargetPlatform platform,
    MapsAppPreference? preference,
  ) {
    if (preference != null && availableOn(platform).contains(preference)) {
      return preference;
    }
    return platformDefault(platform);
  }

  /// The value stored as [name], or `null` for an unknown name.
  static MapsAppPreference? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
