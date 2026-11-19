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

    /// Settings > Announce destination (M12). Always written. When true, Siri
    /// replies with, and CarPlay speaks, the entries' [SiriStop.announcement]
    /// (built by Dart; Swift only speaks it).
    @Default(false) bool announce,

    /// Written as an explicit `null` when there is none.
    required SiriStop? nextStop,

    /// Siri's stops: the first 3 of the chosen stop list that have a `url`
    /// (B12). `nextStop` is `stops.first`, or `null`. Always written, `[]`
    /// when none.
    @Default(<SiriStop>[]) List<SiriStop> stops,
    required List<SiriPlace> places,

    /// CarPlay's "Upcoming" section: at most 3 stops (M10). Always written,
    /// empty when none.
    @Default(<SiriCarStop>[]) List<SiriCarStop> upcomingStops,

    /// CarPlay's "Places" section (M10). Always written, empty when none.
    @Default(<SiriCarPlace>[]) List<SiriCarPlace> carPlaces,
  }) = _SiriSnapshot;

  const SiriSnapshot._();

  static const int currentVersion = 1;

  factory SiriSnapshot.fromJson(Map<String, dynamic> json) =>
      _$SiriSnapshotFromJson(json);

  /// JSON map with `updatedAt` and every stop time forced to UTC (`Z`).
  /// json_serializable writes null fields as explicit `null`, so
  /// `carFallbackUrl` and null times are always present.
  Map<String, dynamic> toContractJson() {
    final json = toJson();
    json['updatedAt'] = updatedAt.toUtc().toIso8601String();
    _utcStopTimes(json, 'nextStop', 'stops', 'upcomingStops');
    return json;
  }
}

/// The next-stop part of the snapshot, published on its own by the background
/// refresh (B12). Swift merges it into the stored snapshot (see
/// `docs/integrations/siri.md`).
@Freezed(makeCollectionsUnmodifiable: false)
abstract class SiriStopsUpdate with _$SiriStopsUpdate {
  @JsonSerializable(explicitToJson: true)
  const factory SiriStopsUpdate({
    @Default(SiriSnapshot.currentVersion) int version,

    /// UTC; serialized as ISO-8601 with `Z`.
    required DateTime updatedAt,

    /// Written as an explicit `null` when there is none.
    required SiriStop? nextStop,
    @Default(<SiriStop>[]) List<SiriStop> stops,
    @Default(<SiriCarStop>[]) List<SiriCarStop> upcomingStops,
  }) = _SiriStopsUpdate;

  const SiriStopsUpdate._();

  factory SiriStopsUpdate.fromJson(Map<String, dynamic> json) =>
      _$SiriStopsUpdateFromJson(json);

  /// Like [SiriSnapshot.toContractJson]: every DateTime as UTC with `Z`.
  Map<String, dynamic> toContractJson() {
    final json = toJson();
    json['updatedAt'] = updatedAt.toUtc().toIso8601String();
    _utcStopTimes(json, 'nextStop', 'stops', 'upcomingStops');
    return json;
  }
}

/// Rewrites `startsAt`/`endsAt` of the stop map under [nextKey] and of every
/// stop map in the lists under [stopsKey] and [carStopsKey] as UTC ISO-8601.
/// The maps come from `toJson()` (explicitToJson), so they are plain maps.
void _utcStopTimes(
  Map<String, dynamic> json,
  String nextKey,
  String stopsKey,
  String carStopsKey,
) {
  void fix(Object? entry) {
    if (entry is! Map<String, dynamic>) return;
    for (final key in const ['startsAt', 'endsAt']) {
      final value = entry[key];
      if (value is String) {
        entry[key] = DateTime.parse(value).toUtc().toIso8601String();
      }
    }
  }

  fix(json[nextKey]);
  for (final key in [stopsKey, carStopsKey]) {
    final list = json[key];
    if (list is List) list.forEach(fix);
  }
}

/// The next stop. [url] is required: the directions URL Swift opens.
@freezed
abstract class SiriStop with _$SiriStop {
  const factory SiriStop({
    required String title,
    String? address,
    required String url,

    /// The sentence to speak (M12). Present only when the snapshot's
    /// `announce` is true and the sentence is non-empty; an explicit `null`
    /// otherwise.
    String? announcement,

    /// The stop's start and end (B12), UTC on the wire; an explicit `null`
    /// when unknown. Swift skips a stop whose end has passed.
    DateTime? startsAt,
    DateTime? endsAt,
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

    /// See [SiriStop.announcement].
    String? announcement,
  }) = _SiriPlace;

  factory SiriPlace.fromJson(Map<String, dynamic> json) =>
      _$SiriPlaceFromJson(json);
}

/// A CarPlay "Upcoming" row (M10). [timeLabel] is preformatted by Dart with
/// the app's 24-hour setting. [carUrl] is required; [carFallbackUrl] is opened
/// when the app behind [carUrl] is not installed.
@freezed
abstract class SiriCarStop with _$SiriCarStop {
  const factory SiriCarStop({
    required String title,
    String? address,
    required String timeLabel,
    required String carUrl,
    String? carFallbackUrl,

    /// See [SiriStop.announcement].
    String? announcement,

    /// The stop's start and end (B12), UTC on the wire; an explicit `null`
    /// when unknown. Swift skips a stop whose end has passed.
    DateTime? startsAt,
    DateTime? endsAt,
  }) = _SiriCarStop;

  factory SiriCarStop.fromJson(Map<String, dynamic> json) =>
      _$SiriCarStopFromJson(json);
}

/// A CarPlay "Places" row (M10); see [SiriCarStop] for the URLs.
@freezed
abstract class SiriCarPlace with _$SiriCarPlace {
  const factory SiriCarPlace({
    required String id,
    required String name,
    String? address,
    required String carUrl,
    String? carFallbackUrl,

    /// See [SiriStop.announcement].
    String? announcement,
  }) = _SiriCarPlace;

  factory SiriCarPlace.fromJson(Map<String, dynamic> json) =>
      _$SiriCarPlaceFromJson(json);
}
