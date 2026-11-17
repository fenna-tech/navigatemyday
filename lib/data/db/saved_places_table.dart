import 'package:drift/drift.dart';

import 'package:navigatemyday/data/places/models/place_category.dart';

/// Stores a [PlaceCategory] by name; an unknown name reads back as
/// [PlaceCategory.other] (a removed category must not break old rows).
class PlaceCategoryConverter extends TypeConverter<PlaceCategory, String> {
  const PlaceCategoryConverter();

  @override
  PlaceCategory fromSql(String fromDb) => PlaceCategory.fromName(fromDb);

  @override
  String toSql(PlaceCategory value) => value.name;
}

/// Stores an instant as UTC epoch milliseconds and reads it back as UTC.
///
/// drift's own `dateTime()` type keeps whole seconds and returns local time.
class UtcMillisConverter extends TypeConverter<DateTime, int> {
  const UtcMillisConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}

/// Private saved places (spec section 4.3). No order, group or soft-delete
/// column: order is derived, shared places live in Groups.
///
/// The row class is `SavedPlaceRow` so it does not clash with the domain
/// model `SavedPlace`.
@DataClassName('SavedPlaceRow')
class SavedPlaces extends Table {
  @override
  String get tableName => 'saved_places';

  /// UUID v4 string.
  TextColumn get id => text()();

  TextColumn get name => text().customConstraint(
    'NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 120)',
  )();

  TextColumn get address => text().customConstraint(
    'NOT NULL CHECK (length(trim(address)) BETWEEN 1 AND 400)',
  )();

  RealColumn get lat => real().nullable()();

  RealColumn get lng => real().nullable()();

  TextColumn get googlePlaceId => text().nullable()();

  /// UTC instant lat/lng came from Google Place Details (30-day policy).
  IntColumn get coordinatesFetchedAt =>
      integer().map(const UtcMillisConverter()).nullable()();

  TextColumn get category => text()
      .withDefault(const Constant('other'))
      .map(const PlaceCategoryConverter())();

  /// One of `AppIcons.placeIconKeys`; null means the default map pin
  /// (V-PL-21). Pins live in `place_pins`, not here.
  TextColumn get icon => text().nullable()();

  TextColumn get siriPhrase => text().nullable()();

  IntColumn get createdAt => integer().map(const UtcMillisConverter())();

  IntColumn get updatedAt => integer().map(const UtcMillisConverter())();

  @override
  Set<Column> get primaryKey => {id};
}
