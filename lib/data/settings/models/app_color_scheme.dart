/// Colour scheme selection (v2 redesign: Earth default; Forest, Coast, Dusk
/// selectable). Stored by [name]; labels are localized in the UI layer.
enum AppColorScheme {
  earth,
  forest,
  coast,
  dusk;

  /// The value stored as [name], or `null` for an unknown name.
  static AppColorScheme? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
