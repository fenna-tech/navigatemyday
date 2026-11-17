import 'package:drift/drift.dart';

/// Pins to the Home row, one sequence for private and shared (group) places
/// (V-PL-4, V-PL-5).
///
/// `place_id` is a private place id or a shared place id. There is no foreign
/// key: shared places are not stored in drift, and a private place that moves
/// to a group keeps its id, so its pin carries over (V-PL-18). `pin_order` is
/// `MAX(pin_order) + 1` at the time of pinning; there is no reorder UI.
@DataClassName('PlacePinRow')
class PlacePins extends Table {
  @override
  String get tableName => 'place_pins';

  /// Id of the pinned private or shared place.
  TextColumn get placeId => text()();

  /// Position in the Home row, ascending.
  IntColumn get pinOrder => integer()();

  @override
  Set<Column> get primaryKey => {placeId};
}
