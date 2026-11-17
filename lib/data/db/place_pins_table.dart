import 'package:drift/drift.dart';

/// Pins to the Home row, one sequence for private and shared (group) places
/// (V-PL-4, V-PL-5).
///
/// `place_id` is a private place id or a shared place id. There is no foreign
/// key: shared places are not stored in drift, and a private place that moves
/// to a group keeps its id, so its pin carries over (V-PL-18). `pin_order` is
/// `MAX(pin_order) + 1` at the time of pinning; there is no reorder UI.
///
/// `group_id` is the group of a shared place's pin and null for a private
/// one, so a shared pin is removed only on positive evidence about its group
/// or place (a tombstone, leaving the group, or a complete sync), never
/// because the in-memory Groups state is empty. `missing_since` marks a
/// shared pin whose place or group was missing from a complete sync; it is
/// removed only by a later complete sync that still misses it at least
/// `kPinMissingGrace` (24 h) after the mark.
@DataClassName('PlacePinRow')
class PlacePins extends Table {
  @override
  String get tableName => 'place_pins';

  /// Id of the pinned private or shared place.
  TextColumn get placeId => text()();

  /// Position in the Home row, ascending.
  IntColumn get pinOrder => integer()();

  /// Group of a shared place's pin; null for a private place's pin.
  TextColumn get groupId => text().nullable()();

  /// When a complete sync first found this shared pin's place or group
  /// missing (UTC); null when it was not missing.
  DateTimeColumn get missingSince => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {placeId};
}
