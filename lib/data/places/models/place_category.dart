/// What kind of place a saved place is. Drives the row icon only.
///
/// Stored by [name] in the database. Names that no longer exist read back as
/// [other] (see [PlaceCategory.fromName]), so a category can be removed later
/// without a migration.
enum PlaceCategory {
  home,
  clinic,
  fitness,
  work,
  other;

  /// The category called [name], or [other] when [name] is null or unknown.
  static PlaceCategory fromName(String? name) {
    for (final category in PlaceCategory.values) {
      if (category.name == name) return category;
    }
    return PlaceCategory.other;
  }
}
