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
      nextStop: json['nextStop'] == null
          ? null
          : SiriStop.fromJson(json['nextStop'] as Map<String, dynamic>),
      places: (json['places'] as List<dynamic>)
          .map((e) => SiriPlace.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$SiriSnapshotToJson(_SiriSnapshot instance) =>
    <String, dynamic>{
      'version': instance.version,
      'updatedAt': instance.updatedAt.toIso8601String(),
      'mapsApp': instance.mapsApp,
      'nextStop': instance.nextStop?.toJson(),
      'places': instance.places.map((e) => e.toJson()).toList(),
    };

_SiriStop _$SiriStopFromJson(Map<String, dynamic> json) => _SiriStop(
  title: json['title'] as String,
  address: json['address'] as String?,
  url: json['url'] as String,
);

Map<String, dynamic> _$SiriStopToJson(_SiriStop instance) => <String, dynamic>{
  'title': instance.title,
  'address': instance.address,
  'url': instance.url,
};

_SiriPlace _$SiriPlaceFromJson(Map<String, dynamic> json) => _SiriPlace(
  id: json['id'] as String,
  name: json['name'] as String,
  address: json['address'] as String?,
  url: json['url'] as String,
);

Map<String, dynamic> _$SiriPlaceToJson(_SiriPlace instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'address': instance.address,
      'url': instance.url,
    };
