/// Opacity tokens (v2 tokens.md section 5, spec V-SYS-10).
abstract final class AppOpacity {
  /// Disabled controls.
  static const double disabled = 0.4;

  /// Pressed overlay of `scrim` in light mode.
  static const double pressedLight = 0.10;

  /// Pressed overlay of `onAccent` in dark mode.
  static const double pressedDark = 0.12;

  /// Sheet scrim (`color/alpha/scrim-54`).
  static const double scrim = 0.54;
}
