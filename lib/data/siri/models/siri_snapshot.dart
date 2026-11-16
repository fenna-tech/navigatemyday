// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

part 'siri_snapshot.freezed.dart';
part 'siri_snapshot.g.dart';

/// Snapshot the Dart side writes for the iOS App Intents (M9). Contract:
/// `docs/integrations/siri.md`. Swift decodes exactly this shape, and fails
/// on the whole snapshot if any entry lacks a `url`.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class SiriSnapshot with _$SiriSnapshot {
  @JsonSerializable(explicitToJson: true)
  const factory SiriSnapshot({
    @Default(SiriSnapshot.currentVersion) int version,

    /// UTC; serialized as ISO-8601 with `Z`.
    required DateTime updatedAt,

    /// A `MapsAppPreference` enum name (`appleMaps`, `googleMaps`).
    required String mapsApp,

    /// Written as an explicit `null` when there is none.
    required SiriStop? nextStop,
    required List<SiriPlace> places,
  }) = _SiriSnapshot;

  const SiriSnapshot._();

  static const int currentVersion = 1;

  factory SiriSnapshot.fromJson(Map<String, dynamic> json) =>
      _$SiriSnapshotFromJson(json);

  /// JSON map with `updatedAt` forced to UTC (`Z`).
  Map<String, dynamic> toContractJson() {
    final json = toJson();
    json['updatedAt'] = updatedAt.toUtc().toIso8601String();
    return json;
  }
}

/// The next stop. [url] is required: the directions URL Swift opens.
@freezed
abstract class SiriStop with _$SiriStop {
  const factory SiriStop({
    required String title,
    String? address,
    required String url,
  }) = _SiriStop;

  factory SiriStop.fromJson(Map<String, dynamic> json) =>
      _$SiriStopFromJson(json);
}

/// A saved place. [url] is required (see [SiriStop]).
@freezed
abstract class SiriPlace with _$SiriPlace {
  const factory SiriPlace({
    required String id,
    required String name,
    String? address,
    required String url,
  }) = _SiriPlace;

  factory SiriPlace.fromJson(Map<String, dynamic> json) =>
      _$SiriPlaceFromJson(json);
}
