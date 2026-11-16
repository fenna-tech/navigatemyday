import 'package:freezed_annotation/freezed_annotation.dart';

part 'geo_position.freezed.dart';

/// A device position fix. [timestamp] is UTC.
@freezed
abstract class GeoPosition with _$GeoPosition {
  const factory GeoPosition({
    required double latitude,
    required double longitude,
    required DateTime timestamp,
  }) = _GeoPosition;
}
