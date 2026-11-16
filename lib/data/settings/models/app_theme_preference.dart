/// Theme appearance selection. Stored by [name]; labels are localized in the
/// UI layer.
enum AppThemePreference {
  system,
  light,
  dark;

  /// The value stored as [name], or `null` for an unknown name.
  static AppThemePreference? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
