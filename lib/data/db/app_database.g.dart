// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SavedPlacesTable extends SavedPlaces
    with TableInfo<$SavedPlacesTable, SavedPlaceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedPlacesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 120)',
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (length(trim(address)) BETWEEN 1 AND 400)',
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lngMeta = const VerificationMeta('lng');
  @override
  late final GeneratedColumn<double> lng = GeneratedColumn<double>(
    'lng',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _googlePlaceIdMeta = const VerificationMeta(
    'googlePlaceId',
  );
  @override
  late final GeneratedColumn<String> googlePlaceId = GeneratedColumn<String>(
    'google_place_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int>
  coordinatesFetchedAt = GeneratedColumn<int>(
    'coordinates_fetched_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  ).withConverter<DateTime?>($SavedPlacesTable.$convertercoordinatesFetchedAtn);
  @override
  late final GeneratedColumnWithTypeConverter<PlaceCategory, String> category =
      GeneratedColumn<String>(
        'category',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('other'),
      ).withConverter<PlaceCategory>($SavedPlacesTable.$convertercategory);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _siriPhraseMeta = const VerificationMeta(
    'siriPhrase',
  );
  @override
  late final GeneratedColumn<String> siriPhrase = GeneratedColumn<String>(
    'siri_phrase',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SavedPlacesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SavedPlacesTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    address,
    lat,
    lng,
    googlePlaceId,
    coordinatesFetchedAt,
    category,
    icon,
    siriPhrase,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_places';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedPlaceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    }
    if (data.containsKey('lng')) {
      context.handle(
        _lngMeta,
        lng.isAcceptableOrUnknown(data['lng']!, _lngMeta),
      );
    }
    if (data.containsKey('google_place_id')) {
      context.handle(
        _googlePlaceIdMeta,
        googlePlaceId.isAcceptableOrUnknown(
          data['google_place_id']!,
          _googlePlaceIdMeta,
        ),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('siri_phrase')) {
      context.handle(
        _siriPhraseMeta,
        siriPhrase.isAcceptableOrUnknown(data['siri_phrase']!, _siriPhraseMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedPlaceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedPlaceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      ),
      lng: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lng'],
      ),
      googlePlaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}google_place_id'],
      ),
      coordinatesFetchedAt: $SavedPlacesTable.$convertercoordinatesFetchedAtn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}coordinates_fetched_at'],
            ),
          ),
      category: $SavedPlacesTable.$convertercategory.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}category'],
        )!,
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      siriPhrase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}siri_phrase'],
      ),
      createdAt: $SavedPlacesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $SavedPlacesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
    );
  }

  @override
  $SavedPlacesTable createAlias(String alias) {
    return $SavedPlacesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercoordinatesFetchedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime?, int?> $convertercoordinatesFetchedAtn =
      NullAwareTypeConverter.wrap($convertercoordinatesFetchedAt);
  static TypeConverter<PlaceCategory, String> $convertercategory =
      const PlaceCategoryConverter();
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcMillisConverter();
}

class SavedPlaceRow extends DataClass implements Insertable<SavedPlaceRow> {
  /// UUID v4 string.
  final String id;
  final String name;
  final String address;
  final double? lat;
  final double? lng;
  final String? googlePlaceId;

  /// UTC instant lat/lng came from Google Place Details (30-day policy).
  final DateTime? coordinatesFetchedAt;
  final PlaceCategory category;

  /// One of `AppIcons.placeIconKeys`; null means the default map pin
  /// (V-PL-21). Pins live in `place_pins`, not here.
  final String? icon;
  final String? siriPhrase;
  final DateTime createdAt;
  final DateTime updatedAt;
  const SavedPlaceRow({
    required this.id,
    required this.name,
    required this.address,
    this.lat,
    this.lng,
    this.googlePlaceId,
    this.coordinatesFetchedAt,
    required this.category,
    this.icon,
    this.siriPhrase,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['address'] = Variable<String>(address);
    if (!nullToAbsent || lat != null) {
      map['lat'] = Variable<double>(lat);
    }
    if (!nullToAbsent || lng != null) {
      map['lng'] = Variable<double>(lng);
    }
    if (!nullToAbsent || googlePlaceId != null) {
      map['google_place_id'] = Variable<String>(googlePlaceId);
    }
    if (!nullToAbsent || coordinatesFetchedAt != null) {
      map['coordinates_fetched_at'] = Variable<int>(
        $SavedPlacesTable.$convertercoordinatesFetchedAtn.toSql(
          coordinatesFetchedAt,
        ),
      );
    }
    {
      map['category'] = Variable<String>(
        $SavedPlacesTable.$convertercategory.toSql(category),
      );
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || siriPhrase != null) {
      map['siri_phrase'] = Variable<String>(siriPhrase);
    }
    {
      map['created_at'] = Variable<int>(
        $SavedPlacesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $SavedPlacesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    return map;
  }

  SavedPlacesCompanion toCompanion(bool nullToAbsent) {
    return SavedPlacesCompanion(
      id: Value(id),
      name: Value(name),
      address: Value(address),
      lat: lat == null && nullToAbsent ? const Value.absent() : Value(lat),
      lng: lng == null && nullToAbsent ? const Value.absent() : Value(lng),
      googlePlaceId: googlePlaceId == null && nullToAbsent
          ? const Value.absent()
          : Value(googlePlaceId),
      coordinatesFetchedAt: coordinatesFetchedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(coordinatesFetchedAt),
      category: Value(category),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      siriPhrase: siriPhrase == null && nullToAbsent
          ? const Value.absent()
          : Value(siriPhrase),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SavedPlaceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedPlaceRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      address: serializer.fromJson<String>(json['address']),
      lat: serializer.fromJson<double?>(json['lat']),
      lng: serializer.fromJson<double?>(json['lng']),
      googlePlaceId: serializer.fromJson<String?>(json['googlePlaceId']),
      coordinatesFetchedAt: serializer.fromJson<DateTime?>(
        json['coordinatesFetchedAt'],
      ),
      category: serializer.fromJson<PlaceCategory>(json['category']),
      icon: serializer.fromJson<String?>(json['icon']),
      siriPhrase: serializer.fromJson<String?>(json['siriPhrase']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'address': serializer.toJson<String>(address),
      'lat': serializer.toJson<double?>(lat),
      'lng': serializer.toJson<double?>(lng),
      'googlePlaceId': serializer.toJson<String?>(googlePlaceId),
      'coordinatesFetchedAt': serializer.toJson<DateTime?>(
        coordinatesFetchedAt,
      ),
      'category': serializer.toJson<PlaceCategory>(category),
      'icon': serializer.toJson<String?>(icon),
      'siriPhrase': serializer.toJson<String?>(siriPhrase),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SavedPlaceRow copyWith({
    String? id,
    String? name,
    String? address,
    Value<double?> lat = const Value.absent(),
    Value<double?> lng = const Value.absent(),
    Value<String?> googlePlaceId = const Value.absent(),
    Value<DateTime?> coordinatesFetchedAt = const Value.absent(),
    PlaceCategory? category,
    Value<String?> icon = const Value.absent(),
    Value<String?> siriPhrase = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => SavedPlaceRow(
    id: id ?? this.id,
    name: name ?? this.name,
    address: address ?? this.address,
    lat: lat.present ? lat.value : this.lat,
    lng: lng.present ? lng.value : this.lng,
    googlePlaceId: googlePlaceId.present
        ? googlePlaceId.value
        : this.googlePlaceId,
    coordinatesFetchedAt: coordinatesFetchedAt.present
        ? coordinatesFetchedAt.value
        : this.coordinatesFetchedAt,
    category: category ?? this.category,
    icon: icon.present ? icon.value : this.icon,
    siriPhrase: siriPhrase.present ? siriPhrase.value : this.siriPhrase,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SavedPlaceRow copyWithCompanion(SavedPlacesCompanion data) {
    return SavedPlaceRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      address: data.address.present ? data.address.value : this.address,
      lat: data.lat.present ? data.lat.value : this.lat,
      lng: data.lng.present ? data.lng.value : this.lng,
      googlePlaceId: data.googlePlaceId.present
          ? data.googlePlaceId.value
          : this.googlePlaceId,
      coordinatesFetchedAt: data.coordinatesFetchedAt.present
          ? data.coordinatesFetchedAt.value
          : this.coordinatesFetchedAt,
      category: data.category.present ? data.category.value : this.category,
      icon: data.icon.present ? data.icon.value : this.icon,
      siriPhrase: data.siriPhrase.present
          ? data.siriPhrase.value
          : this.siriPhrase,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedPlaceRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('googlePlaceId: $googlePlaceId, ')
          ..write('coordinatesFetchedAt: $coordinatesFetchedAt, ')
          ..write('category: $category, ')
          ..write('icon: $icon, ')
          ..write('siriPhrase: $siriPhrase, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    address,
    lat,
    lng,
    googlePlaceId,
    coordinatesFetchedAt,
    category,
    icon,
    siriPhrase,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedPlaceRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.address == this.address &&
          other.lat == this.lat &&
          other.lng == this.lng &&
          other.googlePlaceId == this.googlePlaceId &&
          other.coordinatesFetchedAt == this.coordinatesFetchedAt &&
          other.category == this.category &&
          other.icon == this.icon &&
          other.siriPhrase == this.siriPhrase &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SavedPlacesCompanion extends UpdateCompanion<SavedPlaceRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> address;
  final Value<double?> lat;
  final Value<double?> lng;
  final Value<String?> googlePlaceId;
  final Value<DateTime?> coordinatesFetchedAt;
  final Value<PlaceCategory> category;
  final Value<String?> icon;
  final Value<String?> siriPhrase;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SavedPlacesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.lat = const Value.absent(),
    this.lng = const Value.absent(),
    this.googlePlaceId = const Value.absent(),
    this.coordinatesFetchedAt = const Value.absent(),
    this.category = const Value.absent(),
    this.icon = const Value.absent(),
    this.siriPhrase = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedPlacesCompanion.insert({
    required String id,
    required String name,
    required String address,
    this.lat = const Value.absent(),
    this.lng = const Value.absent(),
    this.googlePlaceId = const Value.absent(),
    this.coordinatesFetchedAt = const Value.absent(),
    this.category = const Value.absent(),
    this.icon = const Value.absent(),
    this.siriPhrase = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       address = Value(address),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SavedPlaceRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? address,
    Expression<double>? lat,
    Expression<double>? lng,
    Expression<String>? googlePlaceId,
    Expression<int>? coordinatesFetchedAt,
    Expression<String>? category,
    Expression<String>? icon,
    Expression<String>? siriPhrase,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (googlePlaceId != null) 'google_place_id': googlePlaceId,
      if (coordinatesFetchedAt != null)
        'coordinates_fetched_at': coordinatesFetchedAt,
      if (category != null) 'category': category,
      if (icon != null) 'icon': icon,
      if (siriPhrase != null) 'siri_phrase': siriPhrase,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedPlacesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? address,
    Value<double?>? lat,
    Value<double?>? lng,
    Value<String?>? googlePlaceId,
    Value<DateTime?>? coordinatesFetchedAt,
    Value<PlaceCategory>? category,
    Value<String?>? icon,
    Value<String?>? siriPhrase,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SavedPlacesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      googlePlaceId: googlePlaceId ?? this.googlePlaceId,
      coordinatesFetchedAt: coordinatesFetchedAt ?? this.coordinatesFetchedAt,
      category: category ?? this.category,
      icon: icon ?? this.icon,
      siriPhrase: siriPhrase ?? this.siriPhrase,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lng.present) {
      map['lng'] = Variable<double>(lng.value);
    }
    if (googlePlaceId.present) {
      map['google_place_id'] = Variable<String>(googlePlaceId.value);
    }
    if (coordinatesFetchedAt.present) {
      map['coordinates_fetched_at'] = Variable<int>(
        $SavedPlacesTable.$convertercoordinatesFetchedAtn.toSql(
          coordinatesFetchedAt.value,
        ),
      );
    }
    if (category.present) {
      map['category'] = Variable<String>(
        $SavedPlacesTable.$convertercategory.toSql(category.value),
      );
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (siriPhrase.present) {
      map['siri_phrase'] = Variable<String>(siriPhrase.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $SavedPlacesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SavedPlacesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedPlacesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('googlePlaceId: $googlePlaceId, ')
          ..write('coordinatesFetchedAt: $coordinatesFetchedAt, ')
          ..write('category: $category, ')
          ..write('icon: $icon, ')
          ..write('siriPhrase: $siriPhrase, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StoredSettingsTable extends StoredSettings
    with TableInfo<$StoredSettingsTable, StoredSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoredSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _defaultTravelModeMeta = const VerificationMeta(
    'defaultTravelMode',
  );
  @override
  late final GeneratedColumn<String> defaultTravelMode =
      GeneratedColumn<String>(
        'default_travel_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('driving'),
      );
  static const VerificationMeta _mapsAppMeta = const VerificationMeta(
    'mapsApp',
  );
  @override
  late final GeneratedColumn<String> mapsApp = GeneratedColumn<String>(
    'maps_app',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _announceDestinationMeta =
      const VerificationMeta('announceDestination');
  @override
  late final GeneratedColumn<bool> announceDestination = GeneratedColumn<bool>(
    'announce_destination',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("announce_destination" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _autoStartNavigationMeta =
      const VerificationMeta('autoStartNavigation');
  @override
  late final GeneratedColumn<bool> autoStartNavigation = GeneratedColumn<bool>(
    'auto_start_navigation',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_start_navigation" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _leaveByRemindersMeta = const VerificationMeta(
    'leaveByReminders',
  );
  @override
  late final GeneratedColumn<bool> leaveByReminders = GeneratedColumn<bool>(
    'leave_by_reminders',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("leave_by_reminders" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _leaveByLeadMinutesMeta =
      const VerificationMeta('leaveByLeadMinutes');
  @override
  late final GeneratedColumn<int> leaveByLeadMinutes = GeneratedColumn<int>(
    'leave_by_lead_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(10),
  );
  static const VerificationMeta _activeSourceMeta = const VerificationMeta(
    'activeSource',
  );
  @override
  late final GeneratedColumn<String> activeSource = GeneratedColumn<String>(
    'active_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _calendarChoicesMeta = const VerificationMeta(
    'calendarChoices',
  );
  @override
  late final GeneratedColumn<String> calendarChoices = GeneratedColumn<String>(
    'calendar_choices',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _defaultCalendarIdsMeta =
      const VerificationMeta('defaultCalendarIds');
  @override
  late final GeneratedColumn<String> defaultCalendarIds =
      GeneratedColumn<String>(
        'default_calendar_ids',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('{}'),
      );
  static const VerificationMeta _assistedCareEnabledMeta =
      const VerificationMeta('assistedCareEnabled');
  @override
  late final GeneratedColumn<bool> assistedCareEnabled = GeneratedColumn<bool>(
    'assisted_care_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("assisted_care_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _simpleDisplayMeta = const VerificationMeta(
    'simpleDisplay',
  );
  @override
  late final GeneratedColumn<bool> simpleDisplay = GeneratedColumn<bool>(
    'simple_display',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("simple_display" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _showLaterTodayMeta = const VerificationMeta(
    'showLaterToday',
  );
  @override
  late final GeneratedColumn<bool> showLaterToday = GeneratedColumn<bool>(
    'show_later_today',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_later_today" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _assistedGroupIdMeta = const VerificationMeta(
    'assistedGroupId',
  );
  @override
  late final GeneratedColumn<String> assistedGroupId = GeneratedColumn<String>(
    'assisted_group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _themePreferenceMeta = const VerificationMeta(
    'themePreference',
  );
  @override
  late final GeneratedColumn<String> themePreference = GeneratedColumn<String>(
    'theme_preference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('system'),
  );
  static const VerificationMeta _colorSchemeMeta = const VerificationMeta(
    'colorScheme',
  );
  @override
  late final GeneratedColumn<String> colorScheme = GeneratedColumn<String>(
    'color_scheme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('earth'),
  );
  static const VerificationMeta _use24HourTimeMeta = const VerificationMeta(
    'use24HourTime',
  );
  @override
  late final GeneratedColumn<bool> use24HourTime = GeneratedColumn<bool>(
    'use24_hour_time',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("use24_hour_time" IN (0, 1))',
    ),
  );
  static const VerificationMeta _showPageBarMeta = const VerificationMeta(
    'showPageBar',
  );
  @override
  late final GeneratedColumn<bool> showPageBar = GeneratedColumn<bool>(
    'show_page_bar',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_page_bar" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _alwaysShowNavigationMeta =
      const VerificationMeta('alwaysShowNavigation');
  @override
  late final GeneratedColumn<bool> alwaysShowNavigation = GeneratedColumn<bool>(
    'always_show_navigation',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("always_show_navigation" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasOnboardedMeta = const VerificationMeta(
    'hasOnboarded',
  );
  @override
  late final GeneratedColumn<bool> hasOnboarded = GeneratedColumn<bool>(
    'has_onboarded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_onboarded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _coachMarkSeenMeta = const VerificationMeta(
    'coachMarkSeen',
  );
  @override
  late final GeneratedColumn<bool> coachMarkSeen = GeneratedColumn<bool>(
    'coach_mark_seen',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("coach_mark_seen" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    defaultTravelMode,
    mapsApp,
    announceDestination,
    autoStartNavigation,
    leaveByReminders,
    leaveByLeadMinutes,
    activeSource,
    calendarChoices,
    defaultCalendarIds,
    assistedCareEnabled,
    simpleDisplay,
    showLaterToday,
    assistedGroupId,
    themePreference,
    colorScheme,
    use24HourTime,
    showPageBar,
    alwaysShowNavigation,
    hasOnboarded,
    coachMarkSeen,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('default_travel_mode')) {
      context.handle(
        _defaultTravelModeMeta,
        defaultTravelMode.isAcceptableOrUnknown(
          data['default_travel_mode']!,
          _defaultTravelModeMeta,
        ),
      );
    }
    if (data.containsKey('maps_app')) {
      context.handle(
        _mapsAppMeta,
        mapsApp.isAcceptableOrUnknown(data['maps_app']!, _mapsAppMeta),
      );
    } else if (isInserting) {
      context.missing(_mapsAppMeta);
    }
    if (data.containsKey('announce_destination')) {
      context.handle(
        _announceDestinationMeta,
        announceDestination.isAcceptableOrUnknown(
          data['announce_destination']!,
          _announceDestinationMeta,
        ),
      );
    }
    if (data.containsKey('auto_start_navigation')) {
      context.handle(
        _autoStartNavigationMeta,
        autoStartNavigation.isAcceptableOrUnknown(
          data['auto_start_navigation']!,
          _autoStartNavigationMeta,
        ),
      );
    }
    if (data.containsKey('leave_by_reminders')) {
      context.handle(
        _leaveByRemindersMeta,
        leaveByReminders.isAcceptableOrUnknown(
          data['leave_by_reminders']!,
          _leaveByRemindersMeta,
        ),
      );
    }
    if (data.containsKey('leave_by_lead_minutes')) {
      context.handle(
        _leaveByLeadMinutesMeta,
        leaveByLeadMinutes.isAcceptableOrUnknown(
          data['leave_by_lead_minutes']!,
          _leaveByLeadMinutesMeta,
        ),
      );
    }
    if (data.containsKey('active_source')) {
      context.handle(
        _activeSourceMeta,
        activeSource.isAcceptableOrUnknown(
          data['active_source']!,
          _activeSourceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_activeSourceMeta);
    }
    if (data.containsKey('calendar_choices')) {
      context.handle(
        _calendarChoicesMeta,
        calendarChoices.isAcceptableOrUnknown(
          data['calendar_choices']!,
          _calendarChoicesMeta,
        ),
      );
    }
    if (data.containsKey('default_calendar_ids')) {
      context.handle(
        _defaultCalendarIdsMeta,
        defaultCalendarIds.isAcceptableOrUnknown(
          data['default_calendar_ids']!,
          _defaultCalendarIdsMeta,
        ),
      );
    }
    if (data.containsKey('assisted_care_enabled')) {
      context.handle(
        _assistedCareEnabledMeta,
        assistedCareEnabled.isAcceptableOrUnknown(
          data['assisted_care_enabled']!,
          _assistedCareEnabledMeta,
        ),
      );
    }
    if (data.containsKey('simple_display')) {
      context.handle(
        _simpleDisplayMeta,
        simpleDisplay.isAcceptableOrUnknown(
          data['simple_display']!,
          _simpleDisplayMeta,
        ),
      );
    }
    if (data.containsKey('show_later_today')) {
      context.handle(
        _showLaterTodayMeta,
        showLaterToday.isAcceptableOrUnknown(
          data['show_later_today']!,
          _showLaterTodayMeta,
        ),
      );
    }
    if (data.containsKey('assisted_group_id')) {
      context.handle(
        _assistedGroupIdMeta,
        assistedGroupId.isAcceptableOrUnknown(
          data['assisted_group_id']!,
          _assistedGroupIdMeta,
        ),
      );
    }
    if (data.containsKey('theme_preference')) {
      context.handle(
        _themePreferenceMeta,
        themePreference.isAcceptableOrUnknown(
          data['theme_preference']!,
          _themePreferenceMeta,
        ),
      );
    }
    if (data.containsKey('color_scheme')) {
      context.handle(
        _colorSchemeMeta,
        colorScheme.isAcceptableOrUnknown(
          data['color_scheme']!,
          _colorSchemeMeta,
        ),
      );
    }
    if (data.containsKey('use24_hour_time')) {
      context.handle(
        _use24HourTimeMeta,
        use24HourTime.isAcceptableOrUnknown(
          data['use24_hour_time']!,
          _use24HourTimeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_use24HourTimeMeta);
    }
    if (data.containsKey('show_page_bar')) {
      context.handle(
        _showPageBarMeta,
        showPageBar.isAcceptableOrUnknown(
          data['show_page_bar']!,
          _showPageBarMeta,
        ),
      );
    }
    if (data.containsKey('always_show_navigation')) {
      context.handle(
        _alwaysShowNavigationMeta,
        alwaysShowNavigation.isAcceptableOrUnknown(
          data['always_show_navigation']!,
          _alwaysShowNavigationMeta,
        ),
      );
    }
    if (data.containsKey('has_onboarded')) {
      context.handle(
        _hasOnboardedMeta,
        hasOnboarded.isAcceptableOrUnknown(
          data['has_onboarded']!,
          _hasOnboardedMeta,
        ),
      );
    }
    if (data.containsKey('coach_mark_seen')) {
      context.handle(
        _coachMarkSeenMeta,
        coachMarkSeen.isAcceptableOrUnknown(
          data['coach_mark_seen']!,
          _coachMarkSeenMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredSettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      defaultTravelMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_travel_mode'],
      )!,
      mapsApp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}maps_app'],
      )!,
      announceDestination: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}announce_destination'],
      )!,
      autoStartNavigation: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_start_navigation'],
      )!,
      leaveByReminders: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}leave_by_reminders'],
      )!,
      leaveByLeadMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}leave_by_lead_minutes'],
      )!,
      activeSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_source'],
      )!,
      calendarChoices: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calendar_choices'],
      )!,
      defaultCalendarIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_calendar_ids'],
      )!,
      assistedCareEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}assisted_care_enabled'],
      )!,
      simpleDisplay: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}simple_display'],
      )!,
      showLaterToday: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_later_today'],
      )!,
      assistedGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assisted_group_id'],
      ),
      themePreference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_preference'],
      )!,
      colorScheme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_scheme'],
      )!,
      use24HourTime: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}use24_hour_time'],
      )!,
      showPageBar: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_page_bar'],
      )!,
      alwaysShowNavigation: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}always_show_navigation'],
      )!,
      hasOnboarded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_onboarded'],
      )!,
      coachMarkSeen: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}coach_mark_seen'],
      )!,
    );
  }

  @override
  $StoredSettingsTable createAlias(String alias) {
    return $StoredSettingsTable(attachedDatabase, alias);
  }
}

class StoredSettingsRow extends DataClass
    implements Insertable<StoredSettingsRow> {
  /// Always [kStoredSettingsRowId]. No SQL default: SQLite ignores a DEFAULT
  /// on an `INTEGER PRIMARY KEY` and assigns the next rowid instead, which the
  /// CHECK would reject, so the repository always writes it.
  final int id;
  final String defaultTravelMode;

  /// Platform dependent, so the repository always writes it.
  final String mapsApp;

  /// Speak the destination when navigation starts. Off by default, also for
  /// existing databases (added in schema v4).
  final bool announceDestination;

  /// Open Maps straight into guidance. Off by default, also for existing
  /// databases (added in schema v11).
  final bool autoStartNavigation;
  final bool leaveByReminders;

  /// Minutes before the leave-by time that the reminder fires. Default 10, also
  /// for existing databases (added in schema v5).
  final int leaveByLeadMinutes;

  /// Platform dependent, so the repository always writes it.
  final String activeSource;

  /// JSON, see the class comment.
  final String calendarChoices;

  /// JSON object `{ "<CalendarSource.name>": "<calendarId>" }`: the calendar
  /// a new event is created in (V-SET-10, added in schema v9). Read through
  /// `resolveDefaultCalendarId`, so a stale id is harmless. Backfilled from
  /// each source's `primaryId` in the v8 -> v9 migration.
  final String defaultCalendarIds;
  final bool assistedCareEnabled;
  final bool simpleDisplay;
  final bool showLaterToday;
  final String? assistedGroupId;
  final String themePreference;

  /// v2 colour scheme by name. Default `earth`, also for existing databases
  /// (added in schema v6).
  final String colorScheme;

  /// Taken from the OS clock format on first launch, so the repository always
  /// writes it.
  final bool use24HourTime;
  final bool showPageBar;
  final bool alwaysShowNavigation;
  final bool hasOnboarded;

  /// The one-time Home coach mark has been shown or skipped (V-ONB-9, added
  /// in schema v10). Backfilled true for installs that had already onboarded.
  final bool coachMarkSeen;
  const StoredSettingsRow({
    required this.id,
    required this.defaultTravelMode,
    required this.mapsApp,
    required this.announceDestination,
    required this.autoStartNavigation,
    required this.leaveByReminders,
    required this.leaveByLeadMinutes,
    required this.activeSource,
    required this.calendarChoices,
    required this.defaultCalendarIds,
    required this.assistedCareEnabled,
    required this.simpleDisplay,
    required this.showLaterToday,
    this.assistedGroupId,
    required this.themePreference,
    required this.colorScheme,
    required this.use24HourTime,
    required this.showPageBar,
    required this.alwaysShowNavigation,
    required this.hasOnboarded,
    required this.coachMarkSeen,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['default_travel_mode'] = Variable<String>(defaultTravelMode);
    map['maps_app'] = Variable<String>(mapsApp);
    map['announce_destination'] = Variable<bool>(announceDestination);
    map['auto_start_navigation'] = Variable<bool>(autoStartNavigation);
    map['leave_by_reminders'] = Variable<bool>(leaveByReminders);
    map['leave_by_lead_minutes'] = Variable<int>(leaveByLeadMinutes);
    map['active_source'] = Variable<String>(activeSource);
    map['calendar_choices'] = Variable<String>(calendarChoices);
    map['default_calendar_ids'] = Variable<String>(defaultCalendarIds);
    map['assisted_care_enabled'] = Variable<bool>(assistedCareEnabled);
    map['simple_display'] = Variable<bool>(simpleDisplay);
    map['show_later_today'] = Variable<bool>(showLaterToday);
    if (!nullToAbsent || assistedGroupId != null) {
      map['assisted_group_id'] = Variable<String>(assistedGroupId);
    }
    map['theme_preference'] = Variable<String>(themePreference);
    map['color_scheme'] = Variable<String>(colorScheme);
    map['use24_hour_time'] = Variable<bool>(use24HourTime);
    map['show_page_bar'] = Variable<bool>(showPageBar);
    map['always_show_navigation'] = Variable<bool>(alwaysShowNavigation);
    map['has_onboarded'] = Variable<bool>(hasOnboarded);
    map['coach_mark_seen'] = Variable<bool>(coachMarkSeen);
    return map;
  }

  StoredSettingsCompanion toCompanion(bool nullToAbsent) {
    return StoredSettingsCompanion(
      id: Value(id),
      defaultTravelMode: Value(defaultTravelMode),
      mapsApp: Value(mapsApp),
      announceDestination: Value(announceDestination),
      autoStartNavigation: Value(autoStartNavigation),
      leaveByReminders: Value(leaveByReminders),
      leaveByLeadMinutes: Value(leaveByLeadMinutes),
      activeSource: Value(activeSource),
      calendarChoices: Value(calendarChoices),
      defaultCalendarIds: Value(defaultCalendarIds),
      assistedCareEnabled: Value(assistedCareEnabled),
      simpleDisplay: Value(simpleDisplay),
      showLaterToday: Value(showLaterToday),
      assistedGroupId: assistedGroupId == null && nullToAbsent
          ? const Value.absent()
          : Value(assistedGroupId),
      themePreference: Value(themePreference),
      colorScheme: Value(colorScheme),
      use24HourTime: Value(use24HourTime),
      showPageBar: Value(showPageBar),
      alwaysShowNavigation: Value(alwaysShowNavigation),
      hasOnboarded: Value(hasOnboarded),
      coachMarkSeen: Value(coachMarkSeen),
    );
  }

  factory StoredSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredSettingsRow(
      id: serializer.fromJson<int>(json['id']),
      defaultTravelMode: serializer.fromJson<String>(json['defaultTravelMode']),
      mapsApp: serializer.fromJson<String>(json['mapsApp']),
      announceDestination: serializer.fromJson<bool>(
        json['announceDestination'],
      ),
      autoStartNavigation: serializer.fromJson<bool>(
        json['autoStartNavigation'],
      ),
      leaveByReminders: serializer.fromJson<bool>(json['leaveByReminders']),
      leaveByLeadMinutes: serializer.fromJson<int>(json['leaveByLeadMinutes']),
      activeSource: serializer.fromJson<String>(json['activeSource']),
      calendarChoices: serializer.fromJson<String>(json['calendarChoices']),
      defaultCalendarIds: serializer.fromJson<String>(
        json['defaultCalendarIds'],
      ),
      assistedCareEnabled: serializer.fromJson<bool>(
        json['assistedCareEnabled'],
      ),
      simpleDisplay: serializer.fromJson<bool>(json['simpleDisplay']),
      showLaterToday: serializer.fromJson<bool>(json['showLaterToday']),
      assistedGroupId: serializer.fromJson<String?>(json['assistedGroupId']),
      themePreference: serializer.fromJson<String>(json['themePreference']),
      colorScheme: serializer.fromJson<String>(json['colorScheme']),
      use24HourTime: serializer.fromJson<bool>(json['use24HourTime']),
      showPageBar: serializer.fromJson<bool>(json['showPageBar']),
      alwaysShowNavigation: serializer.fromJson<bool>(
        json['alwaysShowNavigation'],
      ),
      hasOnboarded: serializer.fromJson<bool>(json['hasOnboarded']),
      coachMarkSeen: serializer.fromJson<bool>(json['coachMarkSeen']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'defaultTravelMode': serializer.toJson<String>(defaultTravelMode),
      'mapsApp': serializer.toJson<String>(mapsApp),
      'announceDestination': serializer.toJson<bool>(announceDestination),
      'autoStartNavigation': serializer.toJson<bool>(autoStartNavigation),
      'leaveByReminders': serializer.toJson<bool>(leaveByReminders),
      'leaveByLeadMinutes': serializer.toJson<int>(leaveByLeadMinutes),
      'activeSource': serializer.toJson<String>(activeSource),
      'calendarChoices': serializer.toJson<String>(calendarChoices),
      'defaultCalendarIds': serializer.toJson<String>(defaultCalendarIds),
      'assistedCareEnabled': serializer.toJson<bool>(assistedCareEnabled),
      'simpleDisplay': serializer.toJson<bool>(simpleDisplay),
      'showLaterToday': serializer.toJson<bool>(showLaterToday),
      'assistedGroupId': serializer.toJson<String?>(assistedGroupId),
      'themePreference': serializer.toJson<String>(themePreference),
      'colorScheme': serializer.toJson<String>(colorScheme),
      'use24HourTime': serializer.toJson<bool>(use24HourTime),
      'showPageBar': serializer.toJson<bool>(showPageBar),
      'alwaysShowNavigation': serializer.toJson<bool>(alwaysShowNavigation),
      'hasOnboarded': serializer.toJson<bool>(hasOnboarded),
      'coachMarkSeen': serializer.toJson<bool>(coachMarkSeen),
    };
  }

  StoredSettingsRow copyWith({
    int? id,
    String? defaultTravelMode,
    String? mapsApp,
    bool? announceDestination,
    bool? autoStartNavigation,
    bool? leaveByReminders,
    int? leaveByLeadMinutes,
    String? activeSource,
    String? calendarChoices,
    String? defaultCalendarIds,
    bool? assistedCareEnabled,
    bool? simpleDisplay,
    bool? showLaterToday,
    Value<String?> assistedGroupId = const Value.absent(),
    String? themePreference,
    String? colorScheme,
    bool? use24HourTime,
    bool? showPageBar,
    bool? alwaysShowNavigation,
    bool? hasOnboarded,
    bool? coachMarkSeen,
  }) => StoredSettingsRow(
    id: id ?? this.id,
    defaultTravelMode: defaultTravelMode ?? this.defaultTravelMode,
    mapsApp: mapsApp ?? this.mapsApp,
    announceDestination: announceDestination ?? this.announceDestination,
    autoStartNavigation: autoStartNavigation ?? this.autoStartNavigation,
    leaveByReminders: leaveByReminders ?? this.leaveByReminders,
    leaveByLeadMinutes: leaveByLeadMinutes ?? this.leaveByLeadMinutes,
    activeSource: activeSource ?? this.activeSource,
    calendarChoices: calendarChoices ?? this.calendarChoices,
    defaultCalendarIds: defaultCalendarIds ?? this.defaultCalendarIds,
    assistedCareEnabled: assistedCareEnabled ?? this.assistedCareEnabled,
    simpleDisplay: simpleDisplay ?? this.simpleDisplay,
    showLaterToday: showLaterToday ?? this.showLaterToday,
    assistedGroupId: assistedGroupId.present
        ? assistedGroupId.value
        : this.assistedGroupId,
    themePreference: themePreference ?? this.themePreference,
    colorScheme: colorScheme ?? this.colorScheme,
    use24HourTime: use24HourTime ?? this.use24HourTime,
    showPageBar: showPageBar ?? this.showPageBar,
    alwaysShowNavigation: alwaysShowNavigation ?? this.alwaysShowNavigation,
    hasOnboarded: hasOnboarded ?? this.hasOnboarded,
    coachMarkSeen: coachMarkSeen ?? this.coachMarkSeen,
  );
  StoredSettingsRow copyWithCompanion(StoredSettingsCompanion data) {
    return StoredSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      defaultTravelMode: data.defaultTravelMode.present
          ? data.defaultTravelMode.value
          : this.defaultTravelMode,
      mapsApp: data.mapsApp.present ? data.mapsApp.value : this.mapsApp,
      announceDestination: data.announceDestination.present
          ? data.announceDestination.value
          : this.announceDestination,
      autoStartNavigation: data.autoStartNavigation.present
          ? data.autoStartNavigation.value
          : this.autoStartNavigation,
      leaveByReminders: data.leaveByReminders.present
          ? data.leaveByReminders.value
          : this.leaveByReminders,
      leaveByLeadMinutes: data.leaveByLeadMinutes.present
          ? data.leaveByLeadMinutes.value
          : this.leaveByLeadMinutes,
      activeSource: data.activeSource.present
          ? data.activeSource.value
          : this.activeSource,
      calendarChoices: data.calendarChoices.present
          ? data.calendarChoices.value
          : this.calendarChoices,
      defaultCalendarIds: data.defaultCalendarIds.present
          ? data.defaultCalendarIds.value
          : this.defaultCalendarIds,
      assistedCareEnabled: data.assistedCareEnabled.present
          ? data.assistedCareEnabled.value
          : this.assistedCareEnabled,
      simpleDisplay: data.simpleDisplay.present
          ? data.simpleDisplay.value
          : this.simpleDisplay,
      showLaterToday: data.showLaterToday.present
          ? data.showLaterToday.value
          : this.showLaterToday,
      assistedGroupId: data.assistedGroupId.present
          ? data.assistedGroupId.value
          : this.assistedGroupId,
      themePreference: data.themePreference.present
          ? data.themePreference.value
          : this.themePreference,
      colorScheme: data.colorScheme.present
          ? data.colorScheme.value
          : this.colorScheme,
      use24HourTime: data.use24HourTime.present
          ? data.use24HourTime.value
          : this.use24HourTime,
      showPageBar: data.showPageBar.present
          ? data.showPageBar.value
          : this.showPageBar,
      alwaysShowNavigation: data.alwaysShowNavigation.present
          ? data.alwaysShowNavigation.value
          : this.alwaysShowNavigation,
      hasOnboarded: data.hasOnboarded.present
          ? data.hasOnboarded.value
          : this.hasOnboarded,
      coachMarkSeen: data.coachMarkSeen.present
          ? data.coachMarkSeen.value
          : this.coachMarkSeen,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredSettingsRow(')
          ..write('id: $id, ')
          ..write('defaultTravelMode: $defaultTravelMode, ')
          ..write('mapsApp: $mapsApp, ')
          ..write('announceDestination: $announceDestination, ')
          ..write('autoStartNavigation: $autoStartNavigation, ')
          ..write('leaveByReminders: $leaveByReminders, ')
          ..write('leaveByLeadMinutes: $leaveByLeadMinutes, ')
          ..write('activeSource: $activeSource, ')
          ..write('calendarChoices: $calendarChoices, ')
          ..write('defaultCalendarIds: $defaultCalendarIds, ')
          ..write('assistedCareEnabled: $assistedCareEnabled, ')
          ..write('simpleDisplay: $simpleDisplay, ')
          ..write('showLaterToday: $showLaterToday, ')
          ..write('assistedGroupId: $assistedGroupId, ')
          ..write('themePreference: $themePreference, ')
          ..write('colorScheme: $colorScheme, ')
          ..write('use24HourTime: $use24HourTime, ')
          ..write('showPageBar: $showPageBar, ')
          ..write('alwaysShowNavigation: $alwaysShowNavigation, ')
          ..write('hasOnboarded: $hasOnboarded, ')
          ..write('coachMarkSeen: $coachMarkSeen')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    defaultTravelMode,
    mapsApp,
    announceDestination,
    autoStartNavigation,
    leaveByReminders,
    leaveByLeadMinutes,
    activeSource,
    calendarChoices,
    defaultCalendarIds,
    assistedCareEnabled,
    simpleDisplay,
    showLaterToday,
    assistedGroupId,
    themePreference,
    colorScheme,
    use24HourTime,
    showPageBar,
    alwaysShowNavigation,
    hasOnboarded,
    coachMarkSeen,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredSettingsRow &&
          other.id == this.id &&
          other.defaultTravelMode == this.defaultTravelMode &&
          other.mapsApp == this.mapsApp &&
          other.announceDestination == this.announceDestination &&
          other.autoStartNavigation == this.autoStartNavigation &&
          other.leaveByReminders == this.leaveByReminders &&
          other.leaveByLeadMinutes == this.leaveByLeadMinutes &&
          other.activeSource == this.activeSource &&
          other.calendarChoices == this.calendarChoices &&
          other.defaultCalendarIds == this.defaultCalendarIds &&
          other.assistedCareEnabled == this.assistedCareEnabled &&
          other.simpleDisplay == this.simpleDisplay &&
          other.showLaterToday == this.showLaterToday &&
          other.assistedGroupId == this.assistedGroupId &&
          other.themePreference == this.themePreference &&
          other.colorScheme == this.colorScheme &&
          other.use24HourTime == this.use24HourTime &&
          other.showPageBar == this.showPageBar &&
          other.alwaysShowNavigation == this.alwaysShowNavigation &&
          other.hasOnboarded == this.hasOnboarded &&
          other.coachMarkSeen == this.coachMarkSeen);
}

class StoredSettingsCompanion extends UpdateCompanion<StoredSettingsRow> {
  final Value<int> id;
  final Value<String> defaultTravelMode;
  final Value<String> mapsApp;
  final Value<bool> announceDestination;
  final Value<bool> autoStartNavigation;
  final Value<bool> leaveByReminders;
  final Value<int> leaveByLeadMinutes;
  final Value<String> activeSource;
  final Value<String> calendarChoices;
  final Value<String> defaultCalendarIds;
  final Value<bool> assistedCareEnabled;
  final Value<bool> simpleDisplay;
  final Value<bool> showLaterToday;
  final Value<String?> assistedGroupId;
  final Value<String> themePreference;
  final Value<String> colorScheme;
  final Value<bool> use24HourTime;
  final Value<bool> showPageBar;
  final Value<bool> alwaysShowNavigation;
  final Value<bool> hasOnboarded;
  final Value<bool> coachMarkSeen;
  const StoredSettingsCompanion({
    this.id = const Value.absent(),
    this.defaultTravelMode = const Value.absent(),
    this.mapsApp = const Value.absent(),
    this.announceDestination = const Value.absent(),
    this.autoStartNavigation = const Value.absent(),
    this.leaveByReminders = const Value.absent(),
    this.leaveByLeadMinutes = const Value.absent(),
    this.activeSource = const Value.absent(),
    this.calendarChoices = const Value.absent(),
    this.defaultCalendarIds = const Value.absent(),
    this.assistedCareEnabled = const Value.absent(),
    this.simpleDisplay = const Value.absent(),
    this.showLaterToday = const Value.absent(),
    this.assistedGroupId = const Value.absent(),
    this.themePreference = const Value.absent(),
    this.colorScheme = const Value.absent(),
    this.use24HourTime = const Value.absent(),
    this.showPageBar = const Value.absent(),
    this.alwaysShowNavigation = const Value.absent(),
    this.hasOnboarded = const Value.absent(),
    this.coachMarkSeen = const Value.absent(),
  });
  StoredSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.defaultTravelMode = const Value.absent(),
    required String mapsApp,
    this.announceDestination = const Value.absent(),
    this.autoStartNavigation = const Value.absent(),
    this.leaveByReminders = const Value.absent(),
    this.leaveByLeadMinutes = const Value.absent(),
    required String activeSource,
    this.calendarChoices = const Value.absent(),
    this.defaultCalendarIds = const Value.absent(),
    this.assistedCareEnabled = const Value.absent(),
    this.simpleDisplay = const Value.absent(),
    this.showLaterToday = const Value.absent(),
    this.assistedGroupId = const Value.absent(),
    this.themePreference = const Value.absent(),
    this.colorScheme = const Value.absent(),
    required bool use24HourTime,
    this.showPageBar = const Value.absent(),
    this.alwaysShowNavigation = const Value.absent(),
    this.hasOnboarded = const Value.absent(),
    this.coachMarkSeen = const Value.absent(),
  }) : mapsApp = Value(mapsApp),
       activeSource = Value(activeSource),
       use24HourTime = Value(use24HourTime);
  static Insertable<StoredSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? defaultTravelMode,
    Expression<String>? mapsApp,
    Expression<bool>? announceDestination,
    Expression<bool>? autoStartNavigation,
    Expression<bool>? leaveByReminders,
    Expression<int>? leaveByLeadMinutes,
    Expression<String>? activeSource,
    Expression<String>? calendarChoices,
    Expression<String>? defaultCalendarIds,
    Expression<bool>? assistedCareEnabled,
    Expression<bool>? simpleDisplay,
    Expression<bool>? showLaterToday,
    Expression<String>? assistedGroupId,
    Expression<String>? themePreference,
    Expression<String>? colorScheme,
    Expression<bool>? use24HourTime,
    Expression<bool>? showPageBar,
    Expression<bool>? alwaysShowNavigation,
    Expression<bool>? hasOnboarded,
    Expression<bool>? coachMarkSeen,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (defaultTravelMode != null) 'default_travel_mode': defaultTravelMode,
      if (mapsApp != null) 'maps_app': mapsApp,
      if (announceDestination != null)
        'announce_destination': announceDestination,
      if (autoStartNavigation != null)
        'auto_start_navigation': autoStartNavigation,
      if (leaveByReminders != null) 'leave_by_reminders': leaveByReminders,
      if (leaveByLeadMinutes != null)
        'leave_by_lead_minutes': leaveByLeadMinutes,
      if (activeSource != null) 'active_source': activeSource,
      if (calendarChoices != null) 'calendar_choices': calendarChoices,
      if (defaultCalendarIds != null)
        'default_calendar_ids': defaultCalendarIds,
      if (assistedCareEnabled != null)
        'assisted_care_enabled': assistedCareEnabled,
      if (simpleDisplay != null) 'simple_display': simpleDisplay,
      if (showLaterToday != null) 'show_later_today': showLaterToday,
      if (assistedGroupId != null) 'assisted_group_id': assistedGroupId,
      if (themePreference != null) 'theme_preference': themePreference,
      if (colorScheme != null) 'color_scheme': colorScheme,
      if (use24HourTime != null) 'use24_hour_time': use24HourTime,
      if (showPageBar != null) 'show_page_bar': showPageBar,
      if (alwaysShowNavigation != null)
        'always_show_navigation': alwaysShowNavigation,
      if (hasOnboarded != null) 'has_onboarded': hasOnboarded,
      if (coachMarkSeen != null) 'coach_mark_seen': coachMarkSeen,
    });
  }

  StoredSettingsCompanion copyWith({
    Value<int>? id,
    Value<String>? defaultTravelMode,
    Value<String>? mapsApp,
    Value<bool>? announceDestination,
    Value<bool>? autoStartNavigation,
    Value<bool>? leaveByReminders,
    Value<int>? leaveByLeadMinutes,
    Value<String>? activeSource,
    Value<String>? calendarChoices,
    Value<String>? defaultCalendarIds,
    Value<bool>? assistedCareEnabled,
    Value<bool>? simpleDisplay,
    Value<bool>? showLaterToday,
    Value<String?>? assistedGroupId,
    Value<String>? themePreference,
    Value<String>? colorScheme,
    Value<bool>? use24HourTime,
    Value<bool>? showPageBar,
    Value<bool>? alwaysShowNavigation,
    Value<bool>? hasOnboarded,
    Value<bool>? coachMarkSeen,
  }) {
    return StoredSettingsCompanion(
      id: id ?? this.id,
      defaultTravelMode: defaultTravelMode ?? this.defaultTravelMode,
      mapsApp: mapsApp ?? this.mapsApp,
      announceDestination: announceDestination ?? this.announceDestination,
      autoStartNavigation: autoStartNavigation ?? this.autoStartNavigation,
      leaveByReminders: leaveByReminders ?? this.leaveByReminders,
      leaveByLeadMinutes: leaveByLeadMinutes ?? this.leaveByLeadMinutes,
      activeSource: activeSource ?? this.activeSource,
      calendarChoices: calendarChoices ?? this.calendarChoices,
      defaultCalendarIds: defaultCalendarIds ?? this.defaultCalendarIds,
      assistedCareEnabled: assistedCareEnabled ?? this.assistedCareEnabled,
      simpleDisplay: simpleDisplay ?? this.simpleDisplay,
      showLaterToday: showLaterToday ?? this.showLaterToday,
      assistedGroupId: assistedGroupId ?? this.assistedGroupId,
      themePreference: themePreference ?? this.themePreference,
      colorScheme: colorScheme ?? this.colorScheme,
      use24HourTime: use24HourTime ?? this.use24HourTime,
      showPageBar: showPageBar ?? this.showPageBar,
      alwaysShowNavigation: alwaysShowNavigation ?? this.alwaysShowNavigation,
      hasOnboarded: hasOnboarded ?? this.hasOnboarded,
      coachMarkSeen: coachMarkSeen ?? this.coachMarkSeen,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (defaultTravelMode.present) {
      map['default_travel_mode'] = Variable<String>(defaultTravelMode.value);
    }
    if (mapsApp.present) {
      map['maps_app'] = Variable<String>(mapsApp.value);
    }
    if (announceDestination.present) {
      map['announce_destination'] = Variable<bool>(announceDestination.value);
    }
    if (autoStartNavigation.present) {
      map['auto_start_navigation'] = Variable<bool>(autoStartNavigation.value);
    }
    if (leaveByReminders.present) {
      map['leave_by_reminders'] = Variable<bool>(leaveByReminders.value);
    }
    if (leaveByLeadMinutes.present) {
      map['leave_by_lead_minutes'] = Variable<int>(leaveByLeadMinutes.value);
    }
    if (activeSource.present) {
      map['active_source'] = Variable<String>(activeSource.value);
    }
    if (calendarChoices.present) {
      map['calendar_choices'] = Variable<String>(calendarChoices.value);
    }
    if (defaultCalendarIds.present) {
      map['default_calendar_ids'] = Variable<String>(defaultCalendarIds.value);
    }
    if (assistedCareEnabled.present) {
      map['assisted_care_enabled'] = Variable<bool>(assistedCareEnabled.value);
    }
    if (simpleDisplay.present) {
      map['simple_display'] = Variable<bool>(simpleDisplay.value);
    }
    if (showLaterToday.present) {
      map['show_later_today'] = Variable<bool>(showLaterToday.value);
    }
    if (assistedGroupId.present) {
      map['assisted_group_id'] = Variable<String>(assistedGroupId.value);
    }
    if (themePreference.present) {
      map['theme_preference'] = Variable<String>(themePreference.value);
    }
    if (colorScheme.present) {
      map['color_scheme'] = Variable<String>(colorScheme.value);
    }
    if (use24HourTime.present) {
      map['use24_hour_time'] = Variable<bool>(use24HourTime.value);
    }
    if (showPageBar.present) {
      map['show_page_bar'] = Variable<bool>(showPageBar.value);
    }
    if (alwaysShowNavigation.present) {
      map['always_show_navigation'] = Variable<bool>(
        alwaysShowNavigation.value,
      );
    }
    if (hasOnboarded.present) {
      map['has_onboarded'] = Variable<bool>(hasOnboarded.value);
    }
    if (coachMarkSeen.present) {
      map['coach_mark_seen'] = Variable<bool>(coachMarkSeen.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoredSettingsCompanion(')
          ..write('id: $id, ')
          ..write('defaultTravelMode: $defaultTravelMode, ')
          ..write('mapsApp: $mapsApp, ')
          ..write('announceDestination: $announceDestination, ')
          ..write('autoStartNavigation: $autoStartNavigation, ')
          ..write('leaveByReminders: $leaveByReminders, ')
          ..write('leaveByLeadMinutes: $leaveByLeadMinutes, ')
          ..write('activeSource: $activeSource, ')
          ..write('calendarChoices: $calendarChoices, ')
          ..write('defaultCalendarIds: $defaultCalendarIds, ')
          ..write('assistedCareEnabled: $assistedCareEnabled, ')
          ..write('simpleDisplay: $simpleDisplay, ')
          ..write('showLaterToday: $showLaterToday, ')
          ..write('assistedGroupId: $assistedGroupId, ')
          ..write('themePreference: $themePreference, ')
          ..write('colorScheme: $colorScheme, ')
          ..write('use24HourTime: $use24HourTime, ')
          ..write('showPageBar: $showPageBar, ')
          ..write('alwaysShowNavigation: $alwaysShowNavigation, ')
          ..write('hasOnboarded: $hasOnboarded, ')
          ..write('coachMarkSeen: $coachMarkSeen')
          ..write(')'))
        .toString();
  }
}

class $CachedEventsTable extends CachedEvents
    with TableInfo<$CachedEventsTable, CachedEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _calendarIdMeta = const VerificationMeta(
    'calendarId',
  );
  @override
  late final GeneratedColumn<String> calendarId = GeneratedColumn<String>(
    'calendar_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationMeta = const VerificationMeta(
    'location',
  );
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
    'location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startsAtMsMeta = const VerificationMeta(
    'startsAtMs',
  );
  @override
  late final GeneratedColumn<int> startsAtMs = GeneratedColumn<int>(
    'starts_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endsAtMsMeta = const VerificationMeta(
    'endsAtMs',
  );
  @override
  late final GeneratedColumn<int> endsAtMs = GeneratedColumn<int>(
    'ends_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isAllDayMeta = const VerificationMeta(
    'isAllDay',
  );
  @override
  late final GeneratedColumn<bool> isAllDay = GeneratedColumn<bool>(
    'is_all_day',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_all_day" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _calendarNameMeta = const VerificationMeta(
    'calendarName',
  );
  @override
  late final GeneratedColumn<String> calendarName = GeneratedColumn<String>(
    'calendar_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorValueMeta = const VerificationMeta(
    'colorValue',
  );
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
    'color_value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isWritableMeta = const VerificationMeta(
    'isWritable',
  );
  @override
  late final GeneratedColumn<bool> isWritable = GeneratedColumn<bool>(
    'is_writable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_writable" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _groupNameMeta = const VerificationMeta(
    'groupName',
  );
  @override
  late final GeneratedColumn<String> groupName = GeneratedColumn<String>(
    'group_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _travelModeOverrideMeta =
      const VerificationMeta('travelModeOverride');
  @override
  late final GeneratedColumn<String> travelModeOverride =
      GeneratedColumn<String>(
        'travel_mode_override',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> fetchedAt =
      GeneratedColumn<int>(
        'fetched_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CachedEventsTable.$converterfetchedAt);
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    source,
    calendarId,
    title,
    location,
    startsAtMs,
    endsAtMs,
    isAllDay,
    calendarName,
    colorValue,
    isWritable,
    groupName,
    travelModeOverride,
    fetchedAt,
    latitude,
    longitude,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('calendar_id')) {
      context.handle(
        _calendarIdMeta,
        calendarId.isAcceptableOrUnknown(data['calendar_id']!, _calendarIdMeta),
      );
    } else if (isInserting) {
      context.missing(_calendarIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('location')) {
      context.handle(
        _locationMeta,
        location.isAcceptableOrUnknown(data['location']!, _locationMeta),
      );
    }
    if (data.containsKey('starts_at_ms')) {
      context.handle(
        _startsAtMsMeta,
        startsAtMs.isAcceptableOrUnknown(
          data['starts_at_ms']!,
          _startsAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startsAtMsMeta);
    }
    if (data.containsKey('ends_at_ms')) {
      context.handle(
        _endsAtMsMeta,
        endsAtMs.isAcceptableOrUnknown(data['ends_at_ms']!, _endsAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endsAtMsMeta);
    }
    if (data.containsKey('is_all_day')) {
      context.handle(
        _isAllDayMeta,
        isAllDay.isAcceptableOrUnknown(data['is_all_day']!, _isAllDayMeta),
      );
    }
    if (data.containsKey('calendar_name')) {
      context.handle(
        _calendarNameMeta,
        calendarName.isAcceptableOrUnknown(
          data['calendar_name']!,
          _calendarNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_calendarNameMeta);
    }
    if (data.containsKey('color_value')) {
      context.handle(
        _colorValueMeta,
        colorValue.isAcceptableOrUnknown(data['color_value']!, _colorValueMeta),
      );
    } else if (isInserting) {
      context.missing(_colorValueMeta);
    }
    if (data.containsKey('is_writable')) {
      context.handle(
        _isWritableMeta,
        isWritable.isAcceptableOrUnknown(data['is_writable']!, _isWritableMeta),
      );
    }
    if (data.containsKey('group_name')) {
      context.handle(
        _groupNameMeta,
        groupName.isAcceptableOrUnknown(data['group_name']!, _groupNameMeta),
      );
    }
    if (data.containsKey('travel_mode_override')) {
      context.handle(
        _travelModeOverrideMeta,
        travelModeOverride.isAcceptableOrUnknown(
          data['travel_mode_override']!,
          _travelModeOverrideMeta,
        ),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedEventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      calendarId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calendar_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      location: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location'],
      ),
      startsAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}starts_at_ms'],
      )!,
      endsAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ends_at_ms'],
      )!,
      isAllDay: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_all_day'],
      )!,
      calendarName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calendar_name'],
      )!,
      colorValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color_value'],
      )!,
      isWritable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_writable'],
      )!,
      groupName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_name'],
      ),
      travelModeOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}travel_mode_override'],
      ),
      fetchedAt: $CachedEventsTable.$converterfetchedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fetched_at'],
        )!,
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
    );
  }

  @override
  $CachedEventsTable createAlias(String alias) {
    return $CachedEventsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterfetchedAt =
      const UtcMillisConverter();
}

class CachedEventRow extends DataClass implements Insertable<CachedEventRow> {
  /// The provider-prefixed `CalendarEvent.id` (`google:<cal>:<id>`,
  /// `ms:<id>`, `apple:<id>`).
  final String id;

  /// `CalendarSource.name`.
  final String source;

  /// The calendar the row is filed under (`CalendarEvent.calendarId`).
  final String calendarId;
  final String title;
  final String? location;

  /// See the class comment.
  final int startsAtMs;

  /// See the class comment.
  final int endsAtMs;
  final bool isAllDay;
  final String calendarName;

  /// ARGB, as `CalendarEvent.colorValue`.
  final int colorValue;
  final bool isWritable;
  final String? groupName;

  /// `TravelMode.name`; app-local, never sent to a provider. Kept when a
  /// provider page updates the event.
  final String? travelModeOverride;

  /// UTC instant the row was last written from a provider.
  final DateTime fetchedAt;

  /// Coordinates of the event's place when the source supplied them (Apple
  /// Maps-picked places), else null. Declared last so an upgraded table (columns
  /// appended by `addColumn`) matches a new one.
  final double? latitude;
  final double? longitude;
  const CachedEventRow({
    required this.id,
    required this.source,
    required this.calendarId,
    required this.title,
    this.location,
    required this.startsAtMs,
    required this.endsAtMs,
    required this.isAllDay,
    required this.calendarName,
    required this.colorValue,
    required this.isWritable,
    this.groupName,
    this.travelModeOverride,
    required this.fetchedAt,
    this.latitude,
    this.longitude,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source'] = Variable<String>(source);
    map['calendar_id'] = Variable<String>(calendarId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || location != null) {
      map['location'] = Variable<String>(location);
    }
    map['starts_at_ms'] = Variable<int>(startsAtMs);
    map['ends_at_ms'] = Variable<int>(endsAtMs);
    map['is_all_day'] = Variable<bool>(isAllDay);
    map['calendar_name'] = Variable<String>(calendarName);
    map['color_value'] = Variable<int>(colorValue);
    map['is_writable'] = Variable<bool>(isWritable);
    if (!nullToAbsent || groupName != null) {
      map['group_name'] = Variable<String>(groupName);
    }
    if (!nullToAbsent || travelModeOverride != null) {
      map['travel_mode_override'] = Variable<String>(travelModeOverride);
    }
    {
      map['fetched_at'] = Variable<int>(
        $CachedEventsTable.$converterfetchedAt.toSql(fetchedAt),
      );
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    return map;
  }

  CachedEventsCompanion toCompanion(bool nullToAbsent) {
    return CachedEventsCompanion(
      id: Value(id),
      source: Value(source),
      calendarId: Value(calendarId),
      title: Value(title),
      location: location == null && nullToAbsent
          ? const Value.absent()
          : Value(location),
      startsAtMs: Value(startsAtMs),
      endsAtMs: Value(endsAtMs),
      isAllDay: Value(isAllDay),
      calendarName: Value(calendarName),
      colorValue: Value(colorValue),
      isWritable: Value(isWritable),
      groupName: groupName == null && nullToAbsent
          ? const Value.absent()
          : Value(groupName),
      travelModeOverride: travelModeOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(travelModeOverride),
      fetchedAt: Value(fetchedAt),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
    );
  }

  factory CachedEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedEventRow(
      id: serializer.fromJson<String>(json['id']),
      source: serializer.fromJson<String>(json['source']),
      calendarId: serializer.fromJson<String>(json['calendarId']),
      title: serializer.fromJson<String>(json['title']),
      location: serializer.fromJson<String?>(json['location']),
      startsAtMs: serializer.fromJson<int>(json['startsAtMs']),
      endsAtMs: serializer.fromJson<int>(json['endsAtMs']),
      isAllDay: serializer.fromJson<bool>(json['isAllDay']),
      calendarName: serializer.fromJson<String>(json['calendarName']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      isWritable: serializer.fromJson<bool>(json['isWritable']),
      groupName: serializer.fromJson<String?>(json['groupName']),
      travelModeOverride: serializer.fromJson<String?>(
        json['travelModeOverride'],
      ),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'source': serializer.toJson<String>(source),
      'calendarId': serializer.toJson<String>(calendarId),
      'title': serializer.toJson<String>(title),
      'location': serializer.toJson<String?>(location),
      'startsAtMs': serializer.toJson<int>(startsAtMs),
      'endsAtMs': serializer.toJson<int>(endsAtMs),
      'isAllDay': serializer.toJson<bool>(isAllDay),
      'calendarName': serializer.toJson<String>(calendarName),
      'colorValue': serializer.toJson<int>(colorValue),
      'isWritable': serializer.toJson<bool>(isWritable),
      'groupName': serializer.toJson<String?>(groupName),
      'travelModeOverride': serializer.toJson<String?>(travelModeOverride),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
    };
  }

  CachedEventRow copyWith({
    String? id,
    String? source,
    String? calendarId,
    String? title,
    Value<String?> location = const Value.absent(),
    int? startsAtMs,
    int? endsAtMs,
    bool? isAllDay,
    String? calendarName,
    int? colorValue,
    bool? isWritable,
    Value<String?> groupName = const Value.absent(),
    Value<String?> travelModeOverride = const Value.absent(),
    DateTime? fetchedAt,
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
  }) => CachedEventRow(
    id: id ?? this.id,
    source: source ?? this.source,
    calendarId: calendarId ?? this.calendarId,
    title: title ?? this.title,
    location: location.present ? location.value : this.location,
    startsAtMs: startsAtMs ?? this.startsAtMs,
    endsAtMs: endsAtMs ?? this.endsAtMs,
    isAllDay: isAllDay ?? this.isAllDay,
    calendarName: calendarName ?? this.calendarName,
    colorValue: colorValue ?? this.colorValue,
    isWritable: isWritable ?? this.isWritable,
    groupName: groupName.present ? groupName.value : this.groupName,
    travelModeOverride: travelModeOverride.present
        ? travelModeOverride.value
        : this.travelModeOverride,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
  );
  CachedEventRow copyWithCompanion(CachedEventsCompanion data) {
    return CachedEventRow(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      calendarId: data.calendarId.present
          ? data.calendarId.value
          : this.calendarId,
      title: data.title.present ? data.title.value : this.title,
      location: data.location.present ? data.location.value : this.location,
      startsAtMs: data.startsAtMs.present
          ? data.startsAtMs.value
          : this.startsAtMs,
      endsAtMs: data.endsAtMs.present ? data.endsAtMs.value : this.endsAtMs,
      isAllDay: data.isAllDay.present ? data.isAllDay.value : this.isAllDay,
      calendarName: data.calendarName.present
          ? data.calendarName.value
          : this.calendarName,
      colorValue: data.colorValue.present
          ? data.colorValue.value
          : this.colorValue,
      isWritable: data.isWritable.present
          ? data.isWritable.value
          : this.isWritable,
      groupName: data.groupName.present ? data.groupName.value : this.groupName,
      travelModeOverride: data.travelModeOverride.present
          ? data.travelModeOverride.value
          : this.travelModeOverride,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedEventRow(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('calendarId: $calendarId, ')
          ..write('title: $title, ')
          ..write('location: $location, ')
          ..write('startsAtMs: $startsAtMs, ')
          ..write('endsAtMs: $endsAtMs, ')
          ..write('isAllDay: $isAllDay, ')
          ..write('calendarName: $calendarName, ')
          ..write('colorValue: $colorValue, ')
          ..write('isWritable: $isWritable, ')
          ..write('groupName: $groupName, ')
          ..write('travelModeOverride: $travelModeOverride, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    source,
    calendarId,
    title,
    location,
    startsAtMs,
    endsAtMs,
    isAllDay,
    calendarName,
    colorValue,
    isWritable,
    groupName,
    travelModeOverride,
    fetchedAt,
    latitude,
    longitude,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedEventRow &&
          other.id == this.id &&
          other.source == this.source &&
          other.calendarId == this.calendarId &&
          other.title == this.title &&
          other.location == this.location &&
          other.startsAtMs == this.startsAtMs &&
          other.endsAtMs == this.endsAtMs &&
          other.isAllDay == this.isAllDay &&
          other.calendarName == this.calendarName &&
          other.colorValue == this.colorValue &&
          other.isWritable == this.isWritable &&
          other.groupName == this.groupName &&
          other.travelModeOverride == this.travelModeOverride &&
          other.fetchedAt == this.fetchedAt &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude);
}

class CachedEventsCompanion extends UpdateCompanion<CachedEventRow> {
  final Value<String> id;
  final Value<String> source;
  final Value<String> calendarId;
  final Value<String> title;
  final Value<String?> location;
  final Value<int> startsAtMs;
  final Value<int> endsAtMs;
  final Value<bool> isAllDay;
  final Value<String> calendarName;
  final Value<int> colorValue;
  final Value<bool> isWritable;
  final Value<String?> groupName;
  final Value<String?> travelModeOverride;
  final Value<DateTime> fetchedAt;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<int> rowid;
  const CachedEventsCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.calendarId = const Value.absent(),
    this.title = const Value.absent(),
    this.location = const Value.absent(),
    this.startsAtMs = const Value.absent(),
    this.endsAtMs = const Value.absent(),
    this.isAllDay = const Value.absent(),
    this.calendarName = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.isWritable = const Value.absent(),
    this.groupName = const Value.absent(),
    this.travelModeOverride = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedEventsCompanion.insert({
    required String id,
    required String source,
    required String calendarId,
    required String title,
    this.location = const Value.absent(),
    required int startsAtMs,
    required int endsAtMs,
    this.isAllDay = const Value.absent(),
    required String calendarName,
    required int colorValue,
    this.isWritable = const Value.absent(),
    this.groupName = const Value.absent(),
    this.travelModeOverride = const Value.absent(),
    required DateTime fetchedAt,
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       source = Value(source),
       calendarId = Value(calendarId),
       title = Value(title),
       startsAtMs = Value(startsAtMs),
       endsAtMs = Value(endsAtMs),
       calendarName = Value(calendarName),
       colorValue = Value(colorValue),
       fetchedAt = Value(fetchedAt);
  static Insertable<CachedEventRow> custom({
    Expression<String>? id,
    Expression<String>? source,
    Expression<String>? calendarId,
    Expression<String>? title,
    Expression<String>? location,
    Expression<int>? startsAtMs,
    Expression<int>? endsAtMs,
    Expression<bool>? isAllDay,
    Expression<String>? calendarName,
    Expression<int>? colorValue,
    Expression<bool>? isWritable,
    Expression<String>? groupName,
    Expression<String>? travelModeOverride,
    Expression<int>? fetchedAt,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (calendarId != null) 'calendar_id': calendarId,
      if (title != null) 'title': title,
      if (location != null) 'location': location,
      if (startsAtMs != null) 'starts_at_ms': startsAtMs,
      if (endsAtMs != null) 'ends_at_ms': endsAtMs,
      if (isAllDay != null) 'is_all_day': isAllDay,
      if (calendarName != null) 'calendar_name': calendarName,
      if (colorValue != null) 'color_value': colorValue,
      if (isWritable != null) 'is_writable': isWritable,
      if (groupName != null) 'group_name': groupName,
      if (travelModeOverride != null)
        'travel_mode_override': travelModeOverride,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? source,
    Value<String>? calendarId,
    Value<String>? title,
    Value<String?>? location,
    Value<int>? startsAtMs,
    Value<int>? endsAtMs,
    Value<bool>? isAllDay,
    Value<String>? calendarName,
    Value<int>? colorValue,
    Value<bool>? isWritable,
    Value<String?>? groupName,
    Value<String?>? travelModeOverride,
    Value<DateTime>? fetchedAt,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<int>? rowid,
  }) {
    return CachedEventsCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      calendarId: calendarId ?? this.calendarId,
      title: title ?? this.title,
      location: location ?? this.location,
      startsAtMs: startsAtMs ?? this.startsAtMs,
      endsAtMs: endsAtMs ?? this.endsAtMs,
      isAllDay: isAllDay ?? this.isAllDay,
      calendarName: calendarName ?? this.calendarName,
      colorValue: colorValue ?? this.colorValue,
      isWritable: isWritable ?? this.isWritable,
      groupName: groupName ?? this.groupName,
      travelModeOverride: travelModeOverride ?? this.travelModeOverride,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (calendarId.present) {
      map['calendar_id'] = Variable<String>(calendarId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (startsAtMs.present) {
      map['starts_at_ms'] = Variable<int>(startsAtMs.value);
    }
    if (endsAtMs.present) {
      map['ends_at_ms'] = Variable<int>(endsAtMs.value);
    }
    if (isAllDay.present) {
      map['is_all_day'] = Variable<bool>(isAllDay.value);
    }
    if (calendarName.present) {
      map['calendar_name'] = Variable<String>(calendarName.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (isWritable.present) {
      map['is_writable'] = Variable<bool>(isWritable.value);
    }
    if (groupName.present) {
      map['group_name'] = Variable<String>(groupName.value);
    }
    if (travelModeOverride.present) {
      map['travel_mode_override'] = Variable<String>(travelModeOverride.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<int>(
        $CachedEventsTable.$converterfetchedAt.toSql(fetchedAt.value),
      );
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedEventsCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('calendarId: $calendarId, ')
          ..write('title: $title, ')
          ..write('location: $location, ')
          ..write('startsAtMs: $startsAtMs, ')
          ..write('endsAtMs: $endsAtMs, ')
          ..write('isAllDay: $isAllDay, ')
          ..write('calendarName: $calendarName, ')
          ..write('colorValue: $colorValue, ')
          ..write('isWritable: $isWritable, ')
          ..write('groupName: $groupName, ')
          ..write('travelModeOverride: $travelModeOverride, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CalendarSyncStatesTable extends CalendarSyncStates
    with TableInfo<$CalendarSyncStatesTable, CalendarSyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalendarSyncStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _calendarIdMeta = const VerificationMeta(
    'calendarId',
  );
  @override
  late final GeneratedColumn<String> calendarId = GeneratedColumn<String>(
    'calendar_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncTokenMeta = const VerificationMeta(
    'syncToken',
  );
  @override
  late final GeneratedColumn<String> syncToken = GeneratedColumn<String>(
    'sync_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> windowStart =
      GeneratedColumn<int>(
        'window_start',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CalendarSyncStatesTable.$converterwindowStart);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> windowEnd =
      GeneratedColumn<int>(
        'window_end',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CalendarSyncStatesTable.$converterwindowEnd);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> lastFullSyncAt =
      GeneratedColumn<int>(
        'last_full_sync_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $CalendarSyncStatesTable.$converterlastFullSyncAt,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> lastSuccessAt =
      GeneratedColumn<int>(
        'last_success_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $CalendarSyncStatesTable.$converterlastSuccessAt,
      );
  @override
  List<GeneratedColumn> get $columns => [
    source,
    calendarId,
    syncToken,
    windowStart,
    windowEnd,
    lastFullSyncAt,
    lastSuccessAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calendar_sync_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<CalendarSyncStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('calendar_id')) {
      context.handle(
        _calendarIdMeta,
        calendarId.isAcceptableOrUnknown(data['calendar_id']!, _calendarIdMeta),
      );
    } else if (isInserting) {
      context.missing(_calendarIdMeta);
    }
    if (data.containsKey('sync_token')) {
      context.handle(
        _syncTokenMeta,
        syncToken.isAcceptableOrUnknown(data['sync_token']!, _syncTokenMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {source, calendarId};
  @override
  CalendarSyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CalendarSyncStateRow(
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      calendarId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calendar_id'],
      )!,
      syncToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_token'],
      ),
      windowStart: $CalendarSyncStatesTable.$converterwindowStart.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}window_start'],
        )!,
      ),
      windowEnd: $CalendarSyncStatesTable.$converterwindowEnd.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}window_end'],
        )!,
      ),
      lastFullSyncAt: $CalendarSyncStatesTable.$converterlastFullSyncAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_full_sync_at'],
        )!,
      ),
      lastSuccessAt: $CalendarSyncStatesTable.$converterlastSuccessAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_success_at'],
        )!,
      ),
    );
  }

  @override
  $CalendarSyncStatesTable createAlias(String alias) {
    return $CalendarSyncStatesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterwindowStart =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterwindowEnd =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterlastFullSyncAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterlastSuccessAt =
      const UtcMillisConverter();
}

class CalendarSyncStateRow extends DataClass
    implements Insertable<CalendarSyncStateRow> {
  /// `CalendarSource.name`.
  final String source;
  final String calendarId;

  /// Google `nextSyncToken` or the Graph `@odata.deltaLink`. Null: the next
  /// call is a full fetch.
  final String? syncToken;

  /// UTC window of the last full fetch.
  final DateTime windowStart;
  final DateTime windowEnd;
  final DateTime lastFullSyncAt;
  final DateTime lastSuccessAt;
  const CalendarSyncStateRow({
    required this.source,
    required this.calendarId,
    this.syncToken,
    required this.windowStart,
    required this.windowEnd,
    required this.lastFullSyncAt,
    required this.lastSuccessAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source'] = Variable<String>(source);
    map['calendar_id'] = Variable<String>(calendarId);
    if (!nullToAbsent || syncToken != null) {
      map['sync_token'] = Variable<String>(syncToken);
    }
    {
      map['window_start'] = Variable<int>(
        $CalendarSyncStatesTable.$converterwindowStart.toSql(windowStart),
      );
    }
    {
      map['window_end'] = Variable<int>(
        $CalendarSyncStatesTable.$converterwindowEnd.toSql(windowEnd),
      );
    }
    {
      map['last_full_sync_at'] = Variable<int>(
        $CalendarSyncStatesTable.$converterlastFullSyncAt.toSql(lastFullSyncAt),
      );
    }
    {
      map['last_success_at'] = Variable<int>(
        $CalendarSyncStatesTable.$converterlastSuccessAt.toSql(lastSuccessAt),
      );
    }
    return map;
  }

  CalendarSyncStatesCompanion toCompanion(bool nullToAbsent) {
    return CalendarSyncStatesCompanion(
      source: Value(source),
      calendarId: Value(calendarId),
      syncToken: syncToken == null && nullToAbsent
          ? const Value.absent()
          : Value(syncToken),
      windowStart: Value(windowStart),
      windowEnd: Value(windowEnd),
      lastFullSyncAt: Value(lastFullSyncAt),
      lastSuccessAt: Value(lastSuccessAt),
    );
  }

  factory CalendarSyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CalendarSyncStateRow(
      source: serializer.fromJson<String>(json['source']),
      calendarId: serializer.fromJson<String>(json['calendarId']),
      syncToken: serializer.fromJson<String?>(json['syncToken']),
      windowStart: serializer.fromJson<DateTime>(json['windowStart']),
      windowEnd: serializer.fromJson<DateTime>(json['windowEnd']),
      lastFullSyncAt: serializer.fromJson<DateTime>(json['lastFullSyncAt']),
      lastSuccessAt: serializer.fromJson<DateTime>(json['lastSuccessAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'source': serializer.toJson<String>(source),
      'calendarId': serializer.toJson<String>(calendarId),
      'syncToken': serializer.toJson<String?>(syncToken),
      'windowStart': serializer.toJson<DateTime>(windowStart),
      'windowEnd': serializer.toJson<DateTime>(windowEnd),
      'lastFullSyncAt': serializer.toJson<DateTime>(lastFullSyncAt),
      'lastSuccessAt': serializer.toJson<DateTime>(lastSuccessAt),
    };
  }

  CalendarSyncStateRow copyWith({
    String? source,
    String? calendarId,
    Value<String?> syncToken = const Value.absent(),
    DateTime? windowStart,
    DateTime? windowEnd,
    DateTime? lastFullSyncAt,
    DateTime? lastSuccessAt,
  }) => CalendarSyncStateRow(
    source: source ?? this.source,
    calendarId: calendarId ?? this.calendarId,
    syncToken: syncToken.present ? syncToken.value : this.syncToken,
    windowStart: windowStart ?? this.windowStart,
    windowEnd: windowEnd ?? this.windowEnd,
    lastFullSyncAt: lastFullSyncAt ?? this.lastFullSyncAt,
    lastSuccessAt: lastSuccessAt ?? this.lastSuccessAt,
  );
  CalendarSyncStateRow copyWithCompanion(CalendarSyncStatesCompanion data) {
    return CalendarSyncStateRow(
      source: data.source.present ? data.source.value : this.source,
      calendarId: data.calendarId.present
          ? data.calendarId.value
          : this.calendarId,
      syncToken: data.syncToken.present ? data.syncToken.value : this.syncToken,
      windowStart: data.windowStart.present
          ? data.windowStart.value
          : this.windowStart,
      windowEnd: data.windowEnd.present ? data.windowEnd.value : this.windowEnd,
      lastFullSyncAt: data.lastFullSyncAt.present
          ? data.lastFullSyncAt.value
          : this.lastFullSyncAt,
      lastSuccessAt: data.lastSuccessAt.present
          ? data.lastSuccessAt.value
          : this.lastSuccessAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CalendarSyncStateRow(')
          ..write('source: $source, ')
          ..write('calendarId: $calendarId, ')
          ..write('syncToken: $syncToken, ')
          ..write('windowStart: $windowStart, ')
          ..write('windowEnd: $windowEnd, ')
          ..write('lastFullSyncAt: $lastFullSyncAt, ')
          ..write('lastSuccessAt: $lastSuccessAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    source,
    calendarId,
    syncToken,
    windowStart,
    windowEnd,
    lastFullSyncAt,
    lastSuccessAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CalendarSyncStateRow &&
          other.source == this.source &&
          other.calendarId == this.calendarId &&
          other.syncToken == this.syncToken &&
          other.windowStart == this.windowStart &&
          other.windowEnd == this.windowEnd &&
          other.lastFullSyncAt == this.lastFullSyncAt &&
          other.lastSuccessAt == this.lastSuccessAt);
}

class CalendarSyncStatesCompanion
    extends UpdateCompanion<CalendarSyncStateRow> {
  final Value<String> source;
  final Value<String> calendarId;
  final Value<String?> syncToken;
  final Value<DateTime> windowStart;
  final Value<DateTime> windowEnd;
  final Value<DateTime> lastFullSyncAt;
  final Value<DateTime> lastSuccessAt;
  final Value<int> rowid;
  const CalendarSyncStatesCompanion({
    this.source = const Value.absent(),
    this.calendarId = const Value.absent(),
    this.syncToken = const Value.absent(),
    this.windowStart = const Value.absent(),
    this.windowEnd = const Value.absent(),
    this.lastFullSyncAt = const Value.absent(),
    this.lastSuccessAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CalendarSyncStatesCompanion.insert({
    required String source,
    required String calendarId,
    this.syncToken = const Value.absent(),
    required DateTime windowStart,
    required DateTime windowEnd,
    required DateTime lastFullSyncAt,
    required DateTime lastSuccessAt,
    this.rowid = const Value.absent(),
  }) : source = Value(source),
       calendarId = Value(calendarId),
       windowStart = Value(windowStart),
       windowEnd = Value(windowEnd),
       lastFullSyncAt = Value(lastFullSyncAt),
       lastSuccessAt = Value(lastSuccessAt);
  static Insertable<CalendarSyncStateRow> custom({
    Expression<String>? source,
    Expression<String>? calendarId,
    Expression<String>? syncToken,
    Expression<int>? windowStart,
    Expression<int>? windowEnd,
    Expression<int>? lastFullSyncAt,
    Expression<int>? lastSuccessAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (source != null) 'source': source,
      if (calendarId != null) 'calendar_id': calendarId,
      if (syncToken != null) 'sync_token': syncToken,
      if (windowStart != null) 'window_start': windowStart,
      if (windowEnd != null) 'window_end': windowEnd,
      if (lastFullSyncAt != null) 'last_full_sync_at': lastFullSyncAt,
      if (lastSuccessAt != null) 'last_success_at': lastSuccessAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CalendarSyncStatesCompanion copyWith({
    Value<String>? source,
    Value<String>? calendarId,
    Value<String?>? syncToken,
    Value<DateTime>? windowStart,
    Value<DateTime>? windowEnd,
    Value<DateTime>? lastFullSyncAt,
    Value<DateTime>? lastSuccessAt,
    Value<int>? rowid,
  }) {
    return CalendarSyncStatesCompanion(
      source: source ?? this.source,
      calendarId: calendarId ?? this.calendarId,
      syncToken: syncToken ?? this.syncToken,
      windowStart: windowStart ?? this.windowStart,
      windowEnd: windowEnd ?? this.windowEnd,
      lastFullSyncAt: lastFullSyncAt ?? this.lastFullSyncAt,
      lastSuccessAt: lastSuccessAt ?? this.lastSuccessAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (calendarId.present) {
      map['calendar_id'] = Variable<String>(calendarId.value);
    }
    if (syncToken.present) {
      map['sync_token'] = Variable<String>(syncToken.value);
    }
    if (windowStart.present) {
      map['window_start'] = Variable<int>(
        $CalendarSyncStatesTable.$converterwindowStart.toSql(windowStart.value),
      );
    }
    if (windowEnd.present) {
      map['window_end'] = Variable<int>(
        $CalendarSyncStatesTable.$converterwindowEnd.toSql(windowEnd.value),
      );
    }
    if (lastFullSyncAt.present) {
      map['last_full_sync_at'] = Variable<int>(
        $CalendarSyncStatesTable.$converterlastFullSyncAt.toSql(
          lastFullSyncAt.value,
        ),
      );
    }
    if (lastSuccessAt.present) {
      map['last_success_at'] = Variable<int>(
        $CalendarSyncStatesTable.$converterlastSuccessAt.toSql(
          lastSuccessAt.value,
        ),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalendarSyncStatesCompanion(')
          ..write('source: $source, ')
          ..write('calendarId: $calendarId, ')
          ..write('syncToken: $syncToken, ')
          ..write('windowStart: $windowStart, ')
          ..write('windowEnd: $windowEnd, ')
          ..write('lastFullSyncAt: $lastFullSyncAt, ')
          ..write('lastSuccessAt: $lastSuccessAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CalendarCacheOwnersTable extends CalendarCacheOwners
    with TableInfo<$CalendarCacheOwnersTable, CalendarCacheOwnerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalendarCacheOwnersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [source, accountId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calendar_cache_owners';
  @override
  VerificationContext validateIntegrity(
    Insertable<CalendarCacheOwnerRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {source};
  @override
  CalendarCacheOwnerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CalendarCacheOwnerRow(
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
    );
  }

  @override
  $CalendarCacheOwnersTable createAlias(String alias) {
    return $CalendarCacheOwnersTable(attachedDatabase, alias);
  }
}

class CalendarCacheOwnerRow extends DataClass
    implements Insertable<CalendarCacheOwnerRow> {
  /// `CalendarSource.name`.
  final String source;

  /// `ProviderAccount.accountId`.
  final String accountId;
  const CalendarCacheOwnerRow({required this.source, required this.accountId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source'] = Variable<String>(source);
    map['account_id'] = Variable<String>(accountId);
    return map;
  }

  CalendarCacheOwnersCompanion toCompanion(bool nullToAbsent) {
    return CalendarCacheOwnersCompanion(
      source: Value(source),
      accountId: Value(accountId),
    );
  }

  factory CalendarCacheOwnerRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CalendarCacheOwnerRow(
      source: serializer.fromJson<String>(json['source']),
      accountId: serializer.fromJson<String>(json['accountId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'source': serializer.toJson<String>(source),
      'accountId': serializer.toJson<String>(accountId),
    };
  }

  CalendarCacheOwnerRow copyWith({String? source, String? accountId}) =>
      CalendarCacheOwnerRow(
        source: source ?? this.source,
        accountId: accountId ?? this.accountId,
      );
  CalendarCacheOwnerRow copyWithCompanion(CalendarCacheOwnersCompanion data) {
    return CalendarCacheOwnerRow(
      source: data.source.present ? data.source.value : this.source,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CalendarCacheOwnerRow(')
          ..write('source: $source, ')
          ..write('accountId: $accountId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(source, accountId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CalendarCacheOwnerRow &&
          other.source == this.source &&
          other.accountId == this.accountId);
}

class CalendarCacheOwnersCompanion
    extends UpdateCompanion<CalendarCacheOwnerRow> {
  final Value<String> source;
  final Value<String> accountId;
  final Value<int> rowid;
  const CalendarCacheOwnersCompanion({
    this.source = const Value.absent(),
    this.accountId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CalendarCacheOwnersCompanion.insert({
    required String source,
    required String accountId,
    this.rowid = const Value.absent(),
  }) : source = Value(source),
       accountId = Value(accountId);
  static Insertable<CalendarCacheOwnerRow> custom({
    Expression<String>? source,
    Expression<String>? accountId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (source != null) 'source': source,
      if (accountId != null) 'account_id': accountId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CalendarCacheOwnersCompanion copyWith({
    Value<String>? source,
    Value<String>? accountId,
    Value<int>? rowid,
  }) {
    return CalendarCacheOwnersCompanion(
      source: source ?? this.source,
      accountId: accountId ?? this.accountId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalendarCacheOwnersCompanion(')
          ..write('source: $source, ')
          ..write('accountId: $accountId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlacePinsTable extends PlacePins
    with TableInfo<$PlacePinsTable, PlacePinRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlacePinsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _placeIdMeta = const VerificationMeta(
    'placeId',
  );
  @override
  late final GeneratedColumn<String> placeId = GeneratedColumn<String>(
    'place_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pinOrderMeta = const VerificationMeta(
    'pinOrder',
  );
  @override
  late final GeneratedColumn<int> pinOrder = GeneratedColumn<int>(
    'pin_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _missingSinceMeta = const VerificationMeta(
    'missingSince',
  );
  @override
  late final GeneratedColumn<DateTime> missingSince = GeneratedColumn<DateTime>(
    'missing_since',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    placeId,
    pinOrder,
    groupId,
    missingSince,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'place_pins';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlacePinRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('place_id')) {
      context.handle(
        _placeIdMeta,
        placeId.isAcceptableOrUnknown(data['place_id']!, _placeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_placeIdMeta);
    }
    if (data.containsKey('pin_order')) {
      context.handle(
        _pinOrderMeta,
        pinOrder.isAcceptableOrUnknown(data['pin_order']!, _pinOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_pinOrderMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    }
    if (data.containsKey('missing_since')) {
      context.handle(
        _missingSinceMeta,
        missingSince.isAcceptableOrUnknown(
          data['missing_since']!,
          _missingSinceMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {placeId};
  @override
  PlacePinRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlacePinRow(
      placeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place_id'],
      )!,
      pinOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pin_order'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      ),
      missingSince: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}missing_since'],
      ),
    );
  }

  @override
  $PlacePinsTable createAlias(String alias) {
    return $PlacePinsTable(attachedDatabase, alias);
  }
}

class PlacePinRow extends DataClass implements Insertable<PlacePinRow> {
  /// Id of the pinned private or shared place.
  final String placeId;

  /// Position in the Home row, ascending.
  final int pinOrder;

  /// Group of a shared place's pin; null for a private place's pin.
  final String? groupId;

  /// When a complete sync first found this shared pin's place or group
  /// missing (UTC); null when it was not missing.
  final DateTime? missingSince;
  const PlacePinRow({
    required this.placeId,
    required this.pinOrder,
    this.groupId,
    this.missingSince,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['place_id'] = Variable<String>(placeId);
    map['pin_order'] = Variable<int>(pinOrder);
    if (!nullToAbsent || groupId != null) {
      map['group_id'] = Variable<String>(groupId);
    }
    if (!nullToAbsent || missingSince != null) {
      map['missing_since'] = Variable<DateTime>(missingSince);
    }
    return map;
  }

  PlacePinsCompanion toCompanion(bool nullToAbsent) {
    return PlacePinsCompanion(
      placeId: Value(placeId),
      pinOrder: Value(pinOrder),
      groupId: groupId == null && nullToAbsent
          ? const Value.absent()
          : Value(groupId),
      missingSince: missingSince == null && nullToAbsent
          ? const Value.absent()
          : Value(missingSince),
    );
  }

  factory PlacePinRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlacePinRow(
      placeId: serializer.fromJson<String>(json['placeId']),
      pinOrder: serializer.fromJson<int>(json['pinOrder']),
      groupId: serializer.fromJson<String?>(json['groupId']),
      missingSince: serializer.fromJson<DateTime?>(json['missingSince']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'placeId': serializer.toJson<String>(placeId),
      'pinOrder': serializer.toJson<int>(pinOrder),
      'groupId': serializer.toJson<String?>(groupId),
      'missingSince': serializer.toJson<DateTime?>(missingSince),
    };
  }

  PlacePinRow copyWith({
    String? placeId,
    int? pinOrder,
    Value<String?> groupId = const Value.absent(),
    Value<DateTime?> missingSince = const Value.absent(),
  }) => PlacePinRow(
    placeId: placeId ?? this.placeId,
    pinOrder: pinOrder ?? this.pinOrder,
    groupId: groupId.present ? groupId.value : this.groupId,
    missingSince: missingSince.present ? missingSince.value : this.missingSince,
  );
  PlacePinRow copyWithCompanion(PlacePinsCompanion data) {
    return PlacePinRow(
      placeId: data.placeId.present ? data.placeId.value : this.placeId,
      pinOrder: data.pinOrder.present ? data.pinOrder.value : this.pinOrder,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      missingSince: data.missingSince.present
          ? data.missingSince.value
          : this.missingSince,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlacePinRow(')
          ..write('placeId: $placeId, ')
          ..write('pinOrder: $pinOrder, ')
          ..write('groupId: $groupId, ')
          ..write('missingSince: $missingSince')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(placeId, pinOrder, groupId, missingSince);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlacePinRow &&
          other.placeId == this.placeId &&
          other.pinOrder == this.pinOrder &&
          other.groupId == this.groupId &&
          other.missingSince == this.missingSince);
}

class PlacePinsCompanion extends UpdateCompanion<PlacePinRow> {
  final Value<String> placeId;
  final Value<int> pinOrder;
  final Value<String?> groupId;
  final Value<DateTime?> missingSince;
  final Value<int> rowid;
  const PlacePinsCompanion({
    this.placeId = const Value.absent(),
    this.pinOrder = const Value.absent(),
    this.groupId = const Value.absent(),
    this.missingSince = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlacePinsCompanion.insert({
    required String placeId,
    required int pinOrder,
    this.groupId = const Value.absent(),
    this.missingSince = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : placeId = Value(placeId),
       pinOrder = Value(pinOrder);
  static Insertable<PlacePinRow> custom({
    Expression<String>? placeId,
    Expression<int>? pinOrder,
    Expression<String>? groupId,
    Expression<DateTime>? missingSince,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (placeId != null) 'place_id': placeId,
      if (pinOrder != null) 'pin_order': pinOrder,
      if (groupId != null) 'group_id': groupId,
      if (missingSince != null) 'missing_since': missingSince,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlacePinsCompanion copyWith({
    Value<String>? placeId,
    Value<int>? pinOrder,
    Value<String?>? groupId,
    Value<DateTime?>? missingSince,
    Value<int>? rowid,
  }) {
    return PlacePinsCompanion(
      placeId: placeId ?? this.placeId,
      pinOrder: pinOrder ?? this.pinOrder,
      groupId: groupId ?? this.groupId,
      missingSince: missingSince ?? this.missingSince,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (placeId.present) {
      map['place_id'] = Variable<String>(placeId.value);
    }
    if (pinOrder.present) {
      map['pin_order'] = Variable<int>(pinOrder.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (missingSince.present) {
      map['missing_since'] = Variable<DateTime>(missingSince.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlacePinsCompanion(')
          ..write('placeId: $placeId, ')
          ..write('pinOrder: $pinOrder, ')
          ..write('groupId: $groupId, ')
          ..write('missingSince: $missingSince, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SavedPlacesTable savedPlaces = $SavedPlacesTable(this);
  late final $StoredSettingsTable storedSettings = $StoredSettingsTable(this);
  late final $CachedEventsTable cachedEvents = $CachedEventsTable(this);
  late final $CalendarSyncStatesTable calendarSyncStates =
      $CalendarSyncStatesTable(this);
  late final $CalendarCacheOwnersTable calendarCacheOwners =
      $CalendarCacheOwnersTable(this);
  late final $PlacePinsTable placePins = $PlacePinsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    savedPlaces,
    storedSettings,
    cachedEvents,
    calendarSyncStates,
    calendarCacheOwners,
    placePins,
  ];
}

typedef $$SavedPlacesTableCreateCompanionBuilder =
    SavedPlacesCompanion Function({
      required String id,
      required String name,
      required String address,
      Value<double?> lat,
      Value<double?> lng,
      Value<String?> googlePlaceId,
      Value<DateTime?> coordinatesFetchedAt,
      Value<PlaceCategory> category,
      Value<String?> icon,
      Value<String?> siriPhrase,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SavedPlacesTableUpdateCompanionBuilder =
    SavedPlacesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> address,
      Value<double?> lat,
      Value<double?> lng,
      Value<String?> googlePlaceId,
      Value<DateTime?> coordinatesFetchedAt,
      Value<PlaceCategory> category,
      Value<String?> icon,
      Value<String?> siriPhrase,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SavedPlacesTableFilterComposer
    extends Composer<_$AppDatabase, $SavedPlacesTable> {
  $$SavedPlacesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get googlePlaceId => $composableBuilder(
    column: $table.googlePlaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int>
  get coordinatesFetchedAt => $composableBuilder(
    column: $table.coordinatesFetchedAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<PlaceCategory, PlaceCategory, String>
  get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get siriPhrase => $composableBuilder(
    column: $table.siriPhrase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$SavedPlacesTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedPlacesTable> {
  $$SavedPlacesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get googlePlaceId => $composableBuilder(
    column: $table.googlePlaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get coordinatesFetchedAt => $composableBuilder(
    column: $table.coordinatesFetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get siriPhrase => $composableBuilder(
    column: $table.siriPhrase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedPlacesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedPlacesTable> {
  $$SavedPlacesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lng =>
      $composableBuilder(column: $table.lng, builder: (column) => column);

  GeneratedColumn<String> get googlePlaceId => $composableBuilder(
    column: $table.googlePlaceId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime?, int> get coordinatesFetchedAt =>
      $composableBuilder(
        column: $table.coordinatesFetchedAt,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<PlaceCategory, String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get siriPhrase => $composableBuilder(
    column: $table.siriPhrase,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SavedPlacesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedPlacesTable,
          SavedPlaceRow,
          $$SavedPlacesTableFilterComposer,
          $$SavedPlacesTableOrderingComposer,
          $$SavedPlacesTableAnnotationComposer,
          $$SavedPlacesTableCreateCompanionBuilder,
          $$SavedPlacesTableUpdateCompanionBuilder,
          (
            SavedPlaceRow,
            BaseReferences<_$AppDatabase, $SavedPlacesTable, SavedPlaceRow>,
          ),
          SavedPlaceRow,
          PrefetchHooks Function()
        > {
  $$SavedPlacesTableTableManager(_$AppDatabase db, $SavedPlacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedPlacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedPlacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedPlacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<double?> lat = const Value.absent(),
                Value<double?> lng = const Value.absent(),
                Value<String?> googlePlaceId = const Value.absent(),
                Value<DateTime?> coordinatesFetchedAt = const Value.absent(),
                Value<PlaceCategory> category = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> siriPhrase = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedPlacesCompanion(
                id: id,
                name: name,
                address: address,
                lat: lat,
                lng: lng,
                googlePlaceId: googlePlaceId,
                coordinatesFetchedAt: coordinatesFetchedAt,
                category: category,
                icon: icon,
                siriPhrase: siriPhrase,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String address,
                Value<double?> lat = const Value.absent(),
                Value<double?> lng = const Value.absent(),
                Value<String?> googlePlaceId = const Value.absent(),
                Value<DateTime?> coordinatesFetchedAt = const Value.absent(),
                Value<PlaceCategory> category = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> siriPhrase = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SavedPlacesCompanion.insert(
                id: id,
                name: name,
                address: address,
                lat: lat,
                lng: lng,
                googlePlaceId: googlePlaceId,
                coordinatesFetchedAt: coordinatesFetchedAt,
                category: category,
                icon: icon,
                siriPhrase: siriPhrase,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedPlacesTable, SavedPlaceRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SavedPlacesTable,
                    SavedPlaceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedPlacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedPlacesTable,
      SavedPlaceRow,
      $$SavedPlacesTableFilterComposer,
      $$SavedPlacesTableOrderingComposer,
      $$SavedPlacesTableAnnotationComposer,
      $$SavedPlacesTableCreateCompanionBuilder,
      $$SavedPlacesTableUpdateCompanionBuilder,
      (
        SavedPlaceRow,
        BaseReferences<_$AppDatabase, $SavedPlacesTable, SavedPlaceRow>,
      ),
      SavedPlaceRow,
      PrefetchHooks Function()
    >;
typedef $$StoredSettingsTableCreateCompanionBuilder =
    StoredSettingsCompanion Function({
      Value<int> id,
      Value<String> defaultTravelMode,
      required String mapsApp,
      Value<bool> announceDestination,
      Value<bool> autoStartNavigation,
      Value<bool> leaveByReminders,
      Value<int> leaveByLeadMinutes,
      required String activeSource,
      Value<String> calendarChoices,
      Value<String> defaultCalendarIds,
      Value<bool> assistedCareEnabled,
      Value<bool> simpleDisplay,
      Value<bool> showLaterToday,
      Value<String?> assistedGroupId,
      Value<String> themePreference,
      Value<String> colorScheme,
      required bool use24HourTime,
      Value<bool> showPageBar,
      Value<bool> alwaysShowNavigation,
      Value<bool> hasOnboarded,
      Value<bool> coachMarkSeen,
    });
typedef $$StoredSettingsTableUpdateCompanionBuilder =
    StoredSettingsCompanion Function({
      Value<int> id,
      Value<String> defaultTravelMode,
      Value<String> mapsApp,
      Value<bool> announceDestination,
      Value<bool> autoStartNavigation,
      Value<bool> leaveByReminders,
      Value<int> leaveByLeadMinutes,
      Value<String> activeSource,
      Value<String> calendarChoices,
      Value<String> defaultCalendarIds,
      Value<bool> assistedCareEnabled,
      Value<bool> simpleDisplay,
      Value<bool> showLaterToday,
      Value<String?> assistedGroupId,
      Value<String> themePreference,
      Value<String> colorScheme,
      Value<bool> use24HourTime,
      Value<bool> showPageBar,
      Value<bool> alwaysShowNavigation,
      Value<bool> hasOnboarded,
      Value<bool> coachMarkSeen,
    });

class $$StoredSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $StoredSettingsTable> {
  $$StoredSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultTravelMode => $composableBuilder(
    column: $table.defaultTravelMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mapsApp => $composableBuilder(
    column: $table.mapsApp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get announceDestination => $composableBuilder(
    column: $table.announceDestination,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoStartNavigation => $composableBuilder(
    column: $table.autoStartNavigation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get leaveByReminders => $composableBuilder(
    column: $table.leaveByReminders,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get leaveByLeadMinutes => $composableBuilder(
    column: $table.leaveByLeadMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activeSource => $composableBuilder(
    column: $table.activeSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calendarChoices => $composableBuilder(
    column: $table.calendarChoices,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultCalendarIds => $composableBuilder(
    column: $table.defaultCalendarIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get assistedCareEnabled => $composableBuilder(
    column: $table.assistedCareEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get simpleDisplay => $composableBuilder(
    column: $table.simpleDisplay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showLaterToday => $composableBuilder(
    column: $table.showLaterToday,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assistedGroupId => $composableBuilder(
    column: $table.assistedGroupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themePreference => $composableBuilder(
    column: $table.themePreference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorScheme => $composableBuilder(
    column: $table.colorScheme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get use24HourTime => $composableBuilder(
    column: $table.use24HourTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showPageBar => $composableBuilder(
    column: $table.showPageBar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get alwaysShowNavigation => $composableBuilder(
    column: $table.alwaysShowNavigation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasOnboarded => $composableBuilder(
    column: $table.hasOnboarded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get coachMarkSeen => $composableBuilder(
    column: $table.coachMarkSeen,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StoredSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $StoredSettingsTable> {
  $$StoredSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultTravelMode => $composableBuilder(
    column: $table.defaultTravelMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mapsApp => $composableBuilder(
    column: $table.mapsApp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get announceDestination => $composableBuilder(
    column: $table.announceDestination,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoStartNavigation => $composableBuilder(
    column: $table.autoStartNavigation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get leaveByReminders => $composableBuilder(
    column: $table.leaveByReminders,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get leaveByLeadMinutes => $composableBuilder(
    column: $table.leaveByLeadMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activeSource => $composableBuilder(
    column: $table.activeSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calendarChoices => $composableBuilder(
    column: $table.calendarChoices,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultCalendarIds => $composableBuilder(
    column: $table.defaultCalendarIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get assistedCareEnabled => $composableBuilder(
    column: $table.assistedCareEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get simpleDisplay => $composableBuilder(
    column: $table.simpleDisplay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showLaterToday => $composableBuilder(
    column: $table.showLaterToday,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assistedGroupId => $composableBuilder(
    column: $table.assistedGroupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themePreference => $composableBuilder(
    column: $table.themePreference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorScheme => $composableBuilder(
    column: $table.colorScheme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get use24HourTime => $composableBuilder(
    column: $table.use24HourTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showPageBar => $composableBuilder(
    column: $table.showPageBar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get alwaysShowNavigation => $composableBuilder(
    column: $table.alwaysShowNavigation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasOnboarded => $composableBuilder(
    column: $table.hasOnboarded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get coachMarkSeen => $composableBuilder(
    column: $table.coachMarkSeen,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StoredSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoredSettingsTable> {
  $$StoredSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get defaultTravelMode => $composableBuilder(
    column: $table.defaultTravelMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mapsApp =>
      $composableBuilder(column: $table.mapsApp, builder: (column) => column);

  GeneratedColumn<bool> get announceDestination => $composableBuilder(
    column: $table.announceDestination,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get autoStartNavigation => $composableBuilder(
    column: $table.autoStartNavigation,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get leaveByReminders => $composableBuilder(
    column: $table.leaveByReminders,
    builder: (column) => column,
  );

  GeneratedColumn<int> get leaveByLeadMinutes => $composableBuilder(
    column: $table.leaveByLeadMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activeSource => $composableBuilder(
    column: $table.activeSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get calendarChoices => $composableBuilder(
    column: $table.calendarChoices,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultCalendarIds => $composableBuilder(
    column: $table.defaultCalendarIds,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get assistedCareEnabled => $composableBuilder(
    column: $table.assistedCareEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get simpleDisplay => $composableBuilder(
    column: $table.simpleDisplay,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showLaterToday => $composableBuilder(
    column: $table.showLaterToday,
    builder: (column) => column,
  );

  GeneratedColumn<String> get assistedGroupId => $composableBuilder(
    column: $table.assistedGroupId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get themePreference => $composableBuilder(
    column: $table.themePreference,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorScheme => $composableBuilder(
    column: $table.colorScheme,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get use24HourTime => $composableBuilder(
    column: $table.use24HourTime,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showPageBar => $composableBuilder(
    column: $table.showPageBar,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get alwaysShowNavigation => $composableBuilder(
    column: $table.alwaysShowNavigation,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasOnboarded => $composableBuilder(
    column: $table.hasOnboarded,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get coachMarkSeen => $composableBuilder(
    column: $table.coachMarkSeen,
    builder: (column) => column,
  );
}

class $$StoredSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StoredSettingsTable,
          StoredSettingsRow,
          $$StoredSettingsTableFilterComposer,
          $$StoredSettingsTableOrderingComposer,
          $$StoredSettingsTableAnnotationComposer,
          $$StoredSettingsTableCreateCompanionBuilder,
          $$StoredSettingsTableUpdateCompanionBuilder,
          (
            StoredSettingsRow,
            BaseReferences<
              _$AppDatabase,
              $StoredSettingsTable,
              StoredSettingsRow
            >,
          ),
          StoredSettingsRow,
          PrefetchHooks Function()
        > {
  $$StoredSettingsTableTableManager(
    _$AppDatabase db,
    $StoredSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoredSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StoredSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StoredSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> defaultTravelMode = const Value.absent(),
                Value<String> mapsApp = const Value.absent(),
                Value<bool> announceDestination = const Value.absent(),
                Value<bool> autoStartNavigation = const Value.absent(),
                Value<bool> leaveByReminders = const Value.absent(),
                Value<int> leaveByLeadMinutes = const Value.absent(),
                Value<String> activeSource = const Value.absent(),
                Value<String> calendarChoices = const Value.absent(),
                Value<String> defaultCalendarIds = const Value.absent(),
                Value<bool> assistedCareEnabled = const Value.absent(),
                Value<bool> simpleDisplay = const Value.absent(),
                Value<bool> showLaterToday = const Value.absent(),
                Value<String?> assistedGroupId = const Value.absent(),
                Value<String> themePreference = const Value.absent(),
                Value<String> colorScheme = const Value.absent(),
                Value<bool> use24HourTime = const Value.absent(),
                Value<bool> showPageBar = const Value.absent(),
                Value<bool> alwaysShowNavigation = const Value.absent(),
                Value<bool> hasOnboarded = const Value.absent(),
                Value<bool> coachMarkSeen = const Value.absent(),
              }) => StoredSettingsCompanion(
                id: id,
                defaultTravelMode: defaultTravelMode,
                mapsApp: mapsApp,
                announceDestination: announceDestination,
                autoStartNavigation: autoStartNavigation,
                leaveByReminders: leaveByReminders,
                leaveByLeadMinutes: leaveByLeadMinutes,
                activeSource: activeSource,
                calendarChoices: calendarChoices,
                defaultCalendarIds: defaultCalendarIds,
                assistedCareEnabled: assistedCareEnabled,
                simpleDisplay: simpleDisplay,
                showLaterToday: showLaterToday,
                assistedGroupId: assistedGroupId,
                themePreference: themePreference,
                colorScheme: colorScheme,
                use24HourTime: use24HourTime,
                showPageBar: showPageBar,
                alwaysShowNavigation: alwaysShowNavigation,
                hasOnboarded: hasOnboarded,
                coachMarkSeen: coachMarkSeen,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> defaultTravelMode = const Value.absent(),
                required String mapsApp,
                Value<bool> announceDestination = const Value.absent(),
                Value<bool> autoStartNavigation = const Value.absent(),
                Value<bool> leaveByReminders = const Value.absent(),
                Value<int> leaveByLeadMinutes = const Value.absent(),
                required String activeSource,
                Value<String> calendarChoices = const Value.absent(),
                Value<String> defaultCalendarIds = const Value.absent(),
                Value<bool> assistedCareEnabled = const Value.absent(),
                Value<bool> simpleDisplay = const Value.absent(),
                Value<bool> showLaterToday = const Value.absent(),
                Value<String?> assistedGroupId = const Value.absent(),
                Value<String> themePreference = const Value.absent(),
                Value<String> colorScheme = const Value.absent(),
                required bool use24HourTime,
                Value<bool> showPageBar = const Value.absent(),
                Value<bool> alwaysShowNavigation = const Value.absent(),
                Value<bool> hasOnboarded = const Value.absent(),
                Value<bool> coachMarkSeen = const Value.absent(),
              }) => StoredSettingsCompanion.insert(
                id: id,
                defaultTravelMode: defaultTravelMode,
                mapsApp: mapsApp,
                announceDestination: announceDestination,
                autoStartNavigation: autoStartNavigation,
                leaveByReminders: leaveByReminders,
                leaveByLeadMinutes: leaveByLeadMinutes,
                activeSource: activeSource,
                calendarChoices: calendarChoices,
                defaultCalendarIds: defaultCalendarIds,
                assistedCareEnabled: assistedCareEnabled,
                simpleDisplay: simpleDisplay,
                showLaterToday: showLaterToday,
                assistedGroupId: assistedGroupId,
                themePreference: themePreference,
                colorScheme: colorScheme,
                use24HourTime: use24HourTime,
                showPageBar: showPageBar,
                alwaysShowNavigation: alwaysShowNavigation,
                hasOnboarded: hasOnboarded,
                coachMarkSeen: coachMarkSeen,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StoredSettingsTable, StoredSettingsRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StoredSettingsTable,
                    StoredSettingsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StoredSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StoredSettingsTable,
      StoredSettingsRow,
      $$StoredSettingsTableFilterComposer,
      $$StoredSettingsTableOrderingComposer,
      $$StoredSettingsTableAnnotationComposer,
      $$StoredSettingsTableCreateCompanionBuilder,
      $$StoredSettingsTableUpdateCompanionBuilder,
      (
        StoredSettingsRow,
        BaseReferences<_$AppDatabase, $StoredSettingsTable, StoredSettingsRow>,
      ),
      StoredSettingsRow,
      PrefetchHooks Function()
    >;
typedef $$CachedEventsTableCreateCompanionBuilder =
    CachedEventsCompanion Function({
      required String id,
      required String source,
      required String calendarId,
      required String title,
      Value<String?> location,
      required int startsAtMs,
      required int endsAtMs,
      Value<bool> isAllDay,
      required String calendarName,
      required int colorValue,
      Value<bool> isWritable,
      Value<String?> groupName,
      Value<String?> travelModeOverride,
      required DateTime fetchedAt,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<int> rowid,
    });
typedef $$CachedEventsTableUpdateCompanionBuilder =
    CachedEventsCompanion Function({
      Value<String> id,
      Value<String> source,
      Value<String> calendarId,
      Value<String> title,
      Value<String?> location,
      Value<int> startsAtMs,
      Value<int> endsAtMs,
      Value<bool> isAllDay,
      Value<String> calendarName,
      Value<int> colorValue,
      Value<bool> isWritable,
      Value<String?> groupName,
      Value<String?> travelModeOverride,
      Value<DateTime> fetchedAt,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<int> rowid,
    });

class $$CachedEventsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedEventsTable> {
  $$CachedEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calendarId => $composableBuilder(
    column: $table.calendarId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startsAtMs => $composableBuilder(
    column: $table.startsAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endsAtMs => $composableBuilder(
    column: $table.endsAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAllDay => $composableBuilder(
    column: $table.isAllDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calendarName => $composableBuilder(
    column: $table.calendarName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isWritable => $composableBuilder(
    column: $table.isWritable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupName => $composableBuilder(
    column: $table.groupName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get travelModeOverride => $composableBuilder(
    column: $table.travelModeOverride,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get fetchedAt =>
      $composableBuilder(
        column: $table.fetchedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedEventsTable> {
  $$CachedEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calendarId => $composableBuilder(
    column: $table.calendarId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startsAtMs => $composableBuilder(
    column: $table.startsAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endsAtMs => $composableBuilder(
    column: $table.endsAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAllDay => $composableBuilder(
    column: $table.isAllDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calendarName => $composableBuilder(
    column: $table.calendarName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isWritable => $composableBuilder(
    column: $table.isWritable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupName => $composableBuilder(
    column: $table.groupName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get travelModeOverride => $composableBuilder(
    column: $table.travelModeOverride,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedEventsTable> {
  $$CachedEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get calendarId => $composableBuilder(
    column: $table.calendarId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<int> get startsAtMs => $composableBuilder(
    column: $table.startsAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endsAtMs =>
      $composableBuilder(column: $table.endsAtMs, builder: (column) => column);

  GeneratedColumn<bool> get isAllDay =>
      $composableBuilder(column: $table.isAllDay, builder: (column) => column);

  GeneratedColumn<String> get calendarName => $composableBuilder(
    column: $table.calendarName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get colorValue => $composableBuilder(
    column: $table.colorValue,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isWritable => $composableBuilder(
    column: $table.isWritable,
    builder: (column) => column,
  );

  GeneratedColumn<String> get groupName =>
      $composableBuilder(column: $table.groupName, builder: (column) => column);

  GeneratedColumn<String> get travelModeOverride => $composableBuilder(
    column: $table.travelModeOverride,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);
}

class $$CachedEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedEventsTable,
          CachedEventRow,
          $$CachedEventsTableFilterComposer,
          $$CachedEventsTableOrderingComposer,
          $$CachedEventsTableAnnotationComposer,
          $$CachedEventsTableCreateCompanionBuilder,
          $$CachedEventsTableUpdateCompanionBuilder,
          (
            CachedEventRow,
            BaseReferences<_$AppDatabase, $CachedEventsTable, CachedEventRow>,
          ),
          CachedEventRow,
          PrefetchHooks Function()
        > {
  $$CachedEventsTableTableManager(_$AppDatabase db, $CachedEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> calendarId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> location = const Value.absent(),
                Value<int> startsAtMs = const Value.absent(),
                Value<int> endsAtMs = const Value.absent(),
                Value<bool> isAllDay = const Value.absent(),
                Value<String> calendarName = const Value.absent(),
                Value<int> colorValue = const Value.absent(),
                Value<bool> isWritable = const Value.absent(),
                Value<String?> groupName = const Value.absent(),
                Value<String?> travelModeOverride = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedEventsCompanion(
                id: id,
                source: source,
                calendarId: calendarId,
                title: title,
                location: location,
                startsAtMs: startsAtMs,
                endsAtMs: endsAtMs,
                isAllDay: isAllDay,
                calendarName: calendarName,
                colorValue: colorValue,
                isWritable: isWritable,
                groupName: groupName,
                travelModeOverride: travelModeOverride,
                fetchedAt: fetchedAt,
                latitude: latitude,
                longitude: longitude,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String source,
                required String calendarId,
                required String title,
                Value<String?> location = const Value.absent(),
                required int startsAtMs,
                required int endsAtMs,
                Value<bool> isAllDay = const Value.absent(),
                required String calendarName,
                required int colorValue,
                Value<bool> isWritable = const Value.absent(),
                Value<String?> groupName = const Value.absent(),
                Value<String?> travelModeOverride = const Value.absent(),
                required DateTime fetchedAt,
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedEventsCompanion.insert(
                id: id,
                source: source,
                calendarId: calendarId,
                title: title,
                location: location,
                startsAtMs: startsAtMs,
                endsAtMs: endsAtMs,
                isAllDay: isAllDay,
                calendarName: calendarName,
                colorValue: colorValue,
                isWritable: isWritable,
                groupName: groupName,
                travelModeOverride: travelModeOverride,
                fetchedAt: fetchedAt,
                latitude: latitude,
                longitude: longitude,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedEventsTable, CachedEventRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedEventsTable,
                    CachedEventRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedEventsTable,
      CachedEventRow,
      $$CachedEventsTableFilterComposer,
      $$CachedEventsTableOrderingComposer,
      $$CachedEventsTableAnnotationComposer,
      $$CachedEventsTableCreateCompanionBuilder,
      $$CachedEventsTableUpdateCompanionBuilder,
      (
        CachedEventRow,
        BaseReferences<_$AppDatabase, $CachedEventsTable, CachedEventRow>,
      ),
      CachedEventRow,
      PrefetchHooks Function()
    >;
typedef $$CalendarSyncStatesTableCreateCompanionBuilder =
    CalendarSyncStatesCompanion Function({
      required String source,
      required String calendarId,
      Value<String?> syncToken,
      required DateTime windowStart,
      required DateTime windowEnd,
      required DateTime lastFullSyncAt,
      required DateTime lastSuccessAt,
      Value<int> rowid,
    });
typedef $$CalendarSyncStatesTableUpdateCompanionBuilder =
    CalendarSyncStatesCompanion Function({
      Value<String> source,
      Value<String> calendarId,
      Value<String?> syncToken,
      Value<DateTime> windowStart,
      Value<DateTime> windowEnd,
      Value<DateTime> lastFullSyncAt,
      Value<DateTime> lastSuccessAt,
      Value<int> rowid,
    });

class $$CalendarSyncStatesTableFilterComposer
    extends Composer<_$AppDatabase, $CalendarSyncStatesTable> {
  $$CalendarSyncStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calendarId => $composableBuilder(
    column: $table.calendarId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncToken => $composableBuilder(
    column: $table.syncToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get windowStart =>
      $composableBuilder(
        column: $table.windowStart,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get windowEnd =>
      $composableBuilder(
        column: $table.windowEnd,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get lastFullSyncAt =>
      $composableBuilder(
        column: $table.lastFullSyncAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get lastSuccessAt =>
      $composableBuilder(
        column: $table.lastSuccessAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$CalendarSyncStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $CalendarSyncStatesTable> {
  $$CalendarSyncStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calendarId => $composableBuilder(
    column: $table.calendarId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncToken => $composableBuilder(
    column: $table.syncToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get windowStart => $composableBuilder(
    column: $table.windowStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get windowEnd => $composableBuilder(
    column: $table.windowEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastFullSyncAt => $composableBuilder(
    column: $table.lastFullSyncAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSuccessAt => $composableBuilder(
    column: $table.lastSuccessAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CalendarSyncStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CalendarSyncStatesTable> {
  $$CalendarSyncStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get calendarId => $composableBuilder(
    column: $table.calendarId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncToken =>
      $composableBuilder(column: $table.syncToken, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get windowStart =>
      $composableBuilder(
        column: $table.windowStart,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime, int> get windowEnd =>
      $composableBuilder(column: $table.windowEnd, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get lastFullSyncAt =>
      $composableBuilder(
        column: $table.lastFullSyncAt,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime, int> get lastSuccessAt =>
      $composableBuilder(
        column: $table.lastSuccessAt,
        builder: (column) => column,
      );
}

class $$CalendarSyncStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CalendarSyncStatesTable,
          CalendarSyncStateRow,
          $$CalendarSyncStatesTableFilterComposer,
          $$CalendarSyncStatesTableOrderingComposer,
          $$CalendarSyncStatesTableAnnotationComposer,
          $$CalendarSyncStatesTableCreateCompanionBuilder,
          $$CalendarSyncStatesTableUpdateCompanionBuilder,
          (
            CalendarSyncStateRow,
            BaseReferences<
              _$AppDatabase,
              $CalendarSyncStatesTable,
              CalendarSyncStateRow
            >,
          ),
          CalendarSyncStateRow,
          PrefetchHooks Function()
        > {
  $$CalendarSyncStatesTableTableManager(
    _$AppDatabase db,
    $CalendarSyncStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalendarSyncStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalendarSyncStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CalendarSyncStatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> source = const Value.absent(),
                Value<String> calendarId = const Value.absent(),
                Value<String?> syncToken = const Value.absent(),
                Value<DateTime> windowStart = const Value.absent(),
                Value<DateTime> windowEnd = const Value.absent(),
                Value<DateTime> lastFullSyncAt = const Value.absent(),
                Value<DateTime> lastSuccessAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CalendarSyncStatesCompanion(
                source: source,
                calendarId: calendarId,
                syncToken: syncToken,
                windowStart: windowStart,
                windowEnd: windowEnd,
                lastFullSyncAt: lastFullSyncAt,
                lastSuccessAt: lastSuccessAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String source,
                required String calendarId,
                Value<String?> syncToken = const Value.absent(),
                required DateTime windowStart,
                required DateTime windowEnd,
                required DateTime lastFullSyncAt,
                required DateTime lastSuccessAt,
                Value<int> rowid = const Value.absent(),
              }) => CalendarSyncStatesCompanion.insert(
                source: source,
                calendarId: calendarId,
                syncToken: syncToken,
                windowStart: windowStart,
                windowEnd: windowEnd,
                lastFullSyncAt: lastFullSyncAt,
                lastSuccessAt: lastSuccessAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CalendarSyncStatesTable, CalendarSyncStateRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CalendarSyncStatesTable,
                    CalendarSyncStateRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CalendarSyncStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CalendarSyncStatesTable,
      CalendarSyncStateRow,
      $$CalendarSyncStatesTableFilterComposer,
      $$CalendarSyncStatesTableOrderingComposer,
      $$CalendarSyncStatesTableAnnotationComposer,
      $$CalendarSyncStatesTableCreateCompanionBuilder,
      $$CalendarSyncStatesTableUpdateCompanionBuilder,
      (
        CalendarSyncStateRow,
        BaseReferences<
          _$AppDatabase,
          $CalendarSyncStatesTable,
          CalendarSyncStateRow
        >,
      ),
      CalendarSyncStateRow,
      PrefetchHooks Function()
    >;
typedef $$CalendarCacheOwnersTableCreateCompanionBuilder =
    CalendarCacheOwnersCompanion Function({
      required String source,
      required String accountId,
      Value<int> rowid,
    });
typedef $$CalendarCacheOwnersTableUpdateCompanionBuilder =
    CalendarCacheOwnersCompanion Function({
      Value<String> source,
      Value<String> accountId,
      Value<int> rowid,
    });

class $$CalendarCacheOwnersTableFilterComposer
    extends Composer<_$AppDatabase, $CalendarCacheOwnersTable> {
  $$CalendarCacheOwnersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CalendarCacheOwnersTableOrderingComposer
    extends Composer<_$AppDatabase, $CalendarCacheOwnersTable> {
  $$CalendarCacheOwnersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CalendarCacheOwnersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CalendarCacheOwnersTable> {
  $$CalendarCacheOwnersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);
}

class $$CalendarCacheOwnersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CalendarCacheOwnersTable,
          CalendarCacheOwnerRow,
          $$CalendarCacheOwnersTableFilterComposer,
          $$CalendarCacheOwnersTableOrderingComposer,
          $$CalendarCacheOwnersTableAnnotationComposer,
          $$CalendarCacheOwnersTableCreateCompanionBuilder,
          $$CalendarCacheOwnersTableUpdateCompanionBuilder,
          (
            CalendarCacheOwnerRow,
            BaseReferences<
              _$AppDatabase,
              $CalendarCacheOwnersTable,
              CalendarCacheOwnerRow
            >,
          ),
          CalendarCacheOwnerRow,
          PrefetchHooks Function()
        > {
  $$CalendarCacheOwnersTableTableManager(
    _$AppDatabase db,
    $CalendarCacheOwnersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalendarCacheOwnersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalendarCacheOwnersTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CalendarCacheOwnersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> source = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CalendarCacheOwnersCompanion(
                source: source,
                accountId: accountId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String source,
                required String accountId,
                Value<int> rowid = const Value.absent(),
              }) => CalendarCacheOwnersCompanion.insert(
                source: source,
                accountId: accountId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CalendarCacheOwnersTable, CalendarCacheOwnerRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CalendarCacheOwnersTable,
                    CalendarCacheOwnerRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CalendarCacheOwnersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CalendarCacheOwnersTable,
      CalendarCacheOwnerRow,
      $$CalendarCacheOwnersTableFilterComposer,
      $$CalendarCacheOwnersTableOrderingComposer,
      $$CalendarCacheOwnersTableAnnotationComposer,
      $$CalendarCacheOwnersTableCreateCompanionBuilder,
      $$CalendarCacheOwnersTableUpdateCompanionBuilder,
      (
        CalendarCacheOwnerRow,
        BaseReferences<
          _$AppDatabase,
          $CalendarCacheOwnersTable,
          CalendarCacheOwnerRow
        >,
      ),
      CalendarCacheOwnerRow,
      PrefetchHooks Function()
    >;
typedef $$PlacePinsTableCreateCompanionBuilder = PlacePinsCompanion Function({
  required String placeId,
  required int pinOrder,
  Value<String?> groupId,
  Value<DateTime?> missingSince,
  Value<int> rowid,
});
typedef $$PlacePinsTableUpdateCompanionBuilder = PlacePinsCompanion Function({
  Value<String> placeId,
  Value<int> pinOrder,
  Value<String?> groupId,
  Value<DateTime?> missingSince,
  Value<int> rowid,
});

class $$PlacePinsTableFilterComposer
    extends Composer<_$AppDatabase, $PlacePinsTable> {
  $$PlacePinsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get placeId => $composableBuilder(
    column: $table.placeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pinOrder => $composableBuilder(
    column: $table.pinOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get missingSince => $composableBuilder(
    column: $table.missingSince,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlacePinsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlacePinsTable> {
  $$PlacePinsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get placeId => $composableBuilder(
    column: $table.placeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pinOrder => $composableBuilder(
    column: $table.pinOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get missingSince => $composableBuilder(
    column: $table.missingSince,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlacePinsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlacePinsTable> {
  $$PlacePinsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get placeId =>
      $composableBuilder(column: $table.placeId, builder: (column) => column);

  GeneratedColumn<int> get pinOrder =>
      $composableBuilder(column: $table.pinOrder, builder: (column) => column);

  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<DateTime> get missingSince => $composableBuilder(
    column: $table.missingSince,
    builder: (column) => column,
  );
}

class $$PlacePinsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlacePinsTable,
          PlacePinRow,
          $$PlacePinsTableFilterComposer,
          $$PlacePinsTableOrderingComposer,
          $$PlacePinsTableAnnotationComposer,
          $$PlacePinsTableCreateCompanionBuilder,
          $$PlacePinsTableUpdateCompanionBuilder,
          (
            PlacePinRow,
            BaseReferences<_$AppDatabase, $PlacePinsTable, PlacePinRow>,
          ),
          PlacePinRow,
          PrefetchHooks Function()
        > {
  $$PlacePinsTableTableManager(_$AppDatabase db, $PlacePinsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlacePinsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlacePinsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlacePinsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> placeId = const Value.absent(),
                Value<int> pinOrder = const Value.absent(),
                Value<String?> groupId = const Value.absent(),
                Value<DateTime?> missingSince = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlacePinsCompanion(
                placeId: placeId,
                pinOrder: pinOrder,
                groupId: groupId,
                missingSince: missingSince,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String placeId,
                required int pinOrder,
                Value<String?> groupId = const Value.absent(),
                Value<DateTime?> missingSince = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlacePinsCompanion.insert(
                placeId: placeId,
                pinOrder: pinOrder,
                groupId: groupId,
                missingSince: missingSince,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlacePinsTable, PlacePinRow>(table),
                  BaseReferences<_$AppDatabase, $PlacePinsTable, PlacePinRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlacePinsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlacePinsTable,
      PlacePinRow,
      $$PlacePinsTableFilterComposer,
      $$PlacePinsTableOrderingComposer,
      $$PlacePinsTableAnnotationComposer,
      $$PlacePinsTableCreateCompanionBuilder,
      $$PlacePinsTableUpdateCompanionBuilder,
      (
        PlacePinRow,
        BaseReferences<_$AppDatabase, $PlacePinsTable, PlacePinRow>,
      ),
      PlacePinRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SavedPlacesTableTableManager get savedPlaces =>
      $$SavedPlacesTableTableManager(_db, _db.savedPlaces);
  $$StoredSettingsTableTableManager get storedSettings =>
      $$StoredSettingsTableTableManager(_db, _db.storedSettings);
  $$CachedEventsTableTableManager get cachedEvents =>
      $$CachedEventsTableTableManager(_db, _db.cachedEvents);
  $$CalendarSyncStatesTableTableManager get calendarSyncStates =>
      $$CalendarSyncStatesTableTableManager(_db, _db.calendarSyncStates);
  $$CalendarCacheOwnersTableTableManager get calendarCacheOwners =>
      $$CalendarCacheOwnersTableTableManager(_db, _db.calendarCacheOwners);
  $$PlacePinsTableTableManager get placePins =>
      $$PlacePinsTableTableManager(_db, _db.placePins);
}
