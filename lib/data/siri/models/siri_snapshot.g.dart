// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'siri_snapshot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SiriSnapshot _$SiriSnapshotFromJson(Map<String, dynamic> json) =>
    _SiriSnapshot(
      version:
          (json['version'] as num?)?.toInt() ?? SiriSnapshot.currentVersion,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      mapsApp: json['mapsApp'] as String,
      announce: json['announce'] as bool? ?? false,
      nextStop: json['nextStop'] == null
          ? null
          : SiriStop.fromJson(json['nextStop'] as Map<String, dynamic>),
      stops:
          (json['stops'] as List<dynamic>?)
              ?.map((e) => SiriStop.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <SiriStop>[],
      places: (json['places'] as List<dynamic>)
          .map((e) => SiriPlace.fromJson(e as Map<String, dynamic>))
          .toList(),
      upcomingStops:
          (json['upcomingStops'] as List<dynamic>?)
              ?.map((e) => SiriCarStop.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <SiriCarStop>[],
      carPlaces:
          (json['carPlaces'] as List<dynamic>?)
              ?.map((e) => SiriCarPlace.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <SiriCarPlace>[],
    );

Map<String, dynamic> _$SiriSnapshotToJson(_SiriSnapshot instance) =>
    <String, dynamic>{
      'version': instance.version,
      'updatedAt': instance.updatedAt.toIso8601String(),
      'mapsApp': instance.mapsApp,
      'announce': instance.announce,
      'nextStop': instance.nextStop?.toJson(),
      'stops': instance.stops.map((e) => e.toJson()).toList(),
      'places': instance.places.map((e) => e.toJson()).toList(),
      'upcomingStops': instance.upcomingStops.map((e) => e.toJson()).toList(),
      'carPlaces': instance.carPlaces.map((e) => e.toJson()).toList(),
    };

_SiriStopsUpdate _$SiriStopsUpdateFromJson(Map<String, dynamic> json) =>
    _SiriStopsUpdate(
      version:
          (json['version'] as num?)?.toInt() ?? SiriSnapshot.currentVersion,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      nextStop: json['nextStop'] == null
          ? null
          : SiriStop.fromJson(json['nextStop'] as Map<String, dynamic>),
      stops:
          (json['stops'] as List<dynamic>?)
              ?.map((e) => SiriStop.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <SiriStop>[],
      upcomingStops:
          (json['upcomingStops'] as List<dynamic>?)
              ?.map((e) => SiriCarStop.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <SiriCarStop>[],
    );

Map<String, dynamic> _$SiriStopsUpdateToJson(_SiriStopsUpdate instance) =>
    <String, dynamic>{
      'version': instance.version,
      'updatedAt': instance.updatedAt.toIso8601String(),
      'nextStop': instance.nextStop?.toJson(),
      'stops': instance.stops.map((e) => e.toJson()).toList(),
      'upcomingStops': instance.upcomingStops.map((e) => e.toJson()).toList(),
    };

_SiriStop _$SiriStopFromJson(Map<String, dynamic> json) => _SiriStop(
  title: json['title'] as String,
  address: json['address'] as String?,
  url: json['url'] as String,
  announcement: json['announcement'] as String?,
  startsAt: json['startsAt'] == null
      ? null
      : DateTime.parse(json['startsAt'] as String),
  endsAt: json['endsAt'] == null
      ? null
      : DateTime.parse(json['endsAt'] as String),
);

Map<String, dynamic> _$SiriStopToJson(_SiriStop instance) => <String, dynamic>{
  'title': instance.title,
  'address': instance.address,
  'url': instance.url,
  'announcement': instance.announcement,
  'startsAt': instance.startsAt?.toIso8601String(),
  'endsAt': instance.endsAt?.toIso8601String(),
};

_SiriPlace _$SiriPlaceFromJson(Map<String, dynamic> json) => _SiriPlace(
  id: json['id'] as String,
  name: json['name'] as String,
  address: json['address'] as String?,
  url: json['url'] as String,
  announcement: json['announcement'] as String?,
);

Map<String, dynamic> _$SiriPlaceToJson(_SiriPlace instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'address': instance.address,
      'url': instance.url,
      'announcement': instance.announcement,
    };

_SiriCarStop _$SiriCarStopFromJson(Map<String, dynamic> json) => _SiriCarStop(
  title: json['title'] as String,
  address: json['address'] as String?,
  timeLabel: json['timeLabel'] as String,
  carUrl: json['carUrl'] as String,
  carFallbackUrl: json['carFallbackUrl'] as String?,
  announcement: json['announcement'] as String?,
  startsAt: json['startsAt'] == null
      ? null
      : DateTime.parse(json['startsAt'] as String),
  endsAt: json['endsAt'] == null
      ? null
      : DateTime.parse(json['endsAt'] as String),
);

Map<String, dynamic> _$SiriCarStopToJson(_SiriCarStop instance) =>
    <String, dynamic>{
      'title': instance.title,
      'address': instance.address,
      'timeLabel': instance.timeLabel,
      'carUrl': instance.carUrl,
      'carFallbackUrl': instance.carFallbackUrl,
      'announcement': instance.announcement,
      'startsAt': instance.startsAt?.toIso8601String(),
      'endsAt': instance.endsAt?.toIso8601String(),
    };

_SiriCarPlace _$SiriCarPlaceFromJson(Map<String, dynamic> json) =>
    _SiriCarPlace(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String?,
      carUrl: json['carUrl'] as String,
      carFallbackUrl: json['carFallbackUrl'] as String?,
      announcement: json['announcement'] as String?,
    );

Map<String, dynamic> _$SiriCarPlaceToJson(_SiriCarPlace instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'address': instance.address,
      'carUrl': instance.carUrl,
      'carFallbackUrl': instance.carFallbackUrl,
      'announcement': instance.announcement,
    };
