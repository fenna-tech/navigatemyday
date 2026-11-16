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
  static const VerificationMeta _isPinnedMeta = const VerificationMeta(
    'isPinned',
  );
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
    'is_pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
    isPinned,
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
    if (data.containsKey('is_pinned')) {
      context.handle(
        _isPinnedMeta,
        isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta),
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
      isPinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned'],
      )!,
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
  final bool isPinned;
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
    required this.isPinned,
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
    map['is_pinned'] = Variable<bool>(isPinned);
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
      isPinned: Value(isPinned),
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
      isPinned: serializer.fromJson<bool>(json['isPinned']),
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
      'isPinned': serializer.toJson<bool>(isPinned),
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
    bool? isPinned,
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
    isPinned: isPinned ?? this.isPinned,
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
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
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
          ..write('isPinned: $isPinned, ')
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
    isPinned,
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
          other.isPinned == this.isPinned &&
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
  final Value<bool> isPinned;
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
    this.isPinned = const Value.absent(),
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
    this.isPinned = const Value.absent(),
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
    Expression<bool>? isPinned,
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
      if (isPinned != null) 'is_pinned': isPinned,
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
    Value<bool>? isPinned,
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
      isPinned: isPinned ?? this.isPinned,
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
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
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
          ..write('isPinned: $isPinned, ')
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    defaultTravelMode,
    mapsApp,
    leaveByReminders,
    activeSource,
    calendarChoices,
    assistedCareEnabled,
    simpleDisplay,
    showLaterToday,
    assistedGroupId,
    themePreference,
    use24HourTime,
    showPageBar,
    hasOnboarded,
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
    if (data.containsKey('leave_by_reminders')) {
      context.handle(
        _leaveByRemindersMeta,
        leaveByReminders.isAcceptableOrUnknown(
          data['leave_by_reminders']!,
          _leaveByRemindersMeta,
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
    if (data.containsKey('has_onboarded')) {
      context.handle(
        _hasOnboardedMeta,
        hasOnboarded.isAcceptableOrUnknown(
          data['has_onboarded']!,
          _hasOnboardedMeta,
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
      leaveByReminders: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}leave_by_reminders'],
      )!,
      activeSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_source'],
      )!,
      calendarChoices: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calendar_choices'],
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
      use24HourTime: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}use24_hour_time'],
      )!,
      showPageBar: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_page_bar'],
      )!,
      hasOnboarded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_onboarded'],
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
  final bool leaveByReminders;

  /// Platform dependent, so the repository always writes it.
  final String activeSource;

  /// JSON, see the class comment.
  final String calendarChoices;
  final bool assistedCareEnabled;
  final bool simpleDisplay;
  final bool showLaterToday;
  final String? assistedGroupId;
  final String themePreference;

  /// Taken from the OS clock format on first launch, so the repository always
  /// writes it.
  final bool use24HourTime;
  final bool showPageBar;
  final bool hasOnboarded;
  const StoredSettingsRow({
    required this.id,
    required this.defaultTravelMode,
    required this.mapsApp,
    required this.leaveByReminders,
    required this.activeSource,
    required this.calendarChoices,
    required this.assistedCareEnabled,
    required this.simpleDisplay,
    required this.showLaterToday,
    this.assistedGroupId,
    required this.themePreference,
    required this.use24HourTime,
    required this.showPageBar,
    required this.hasOnboarded,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['default_travel_mode'] = Variable<String>(defaultTravelMode);
    map['maps_app'] = Variable<String>(mapsApp);
    map['leave_by_reminders'] = Variable<bool>(leaveByReminders);
    map['active_source'] = Variable<String>(activeSource);
    map['calendar_choices'] = Variable<String>(calendarChoices);
    map['assisted_care_enabled'] = Variable<bool>(assistedCareEnabled);
    map['simple_display'] = Variable<bool>(simpleDisplay);
    map['show_later_today'] = Variable<bool>(showLaterToday);
    if (!nullToAbsent || assistedGroupId != null) {
      map['assisted_group_id'] = Variable<String>(assistedGroupId);
    }
    map['theme_preference'] = Variable<String>(themePreference);
    map['use24_hour_time'] = Variable<bool>(use24HourTime);
    map['show_page_bar'] = Variable<bool>(showPageBar);
    map['has_onboarded'] = Variable<bool>(hasOnboarded);
    return map;
  }

  StoredSettingsCompanion toCompanion(bool nullToAbsent) {
    return StoredSettingsCompanion(
      id: Value(id),
      defaultTravelMode: Value(defaultTravelMode),
      mapsApp: Value(mapsApp),
      leaveByReminders: Value(leaveByReminders),
      activeSource: Value(activeSource),
      calendarChoices: Value(calendarChoices),
      assistedCareEnabled: Value(assistedCareEnabled),
      simpleDisplay: Value(simpleDisplay),
      showLaterToday: Value(showLaterToday),
      assistedGroupId: assistedGroupId == null && nullToAbsent
          ? const Value.absent()
          : Value(assistedGroupId),
      themePreference: Value(themePreference),
      use24HourTime: Value(use24HourTime),
      showPageBar: Value(showPageBar),
      hasOnboarded: Value(hasOnboarded),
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
      leaveByReminders: serializer.fromJson<bool>(json['leaveByReminders']),
      activeSource: serializer.fromJson<String>(json['activeSource']),
      calendarChoices: serializer.fromJson<String>(json['calendarChoices']),
      assistedCareEnabled: serializer.fromJson<bool>(
        json['assistedCareEnabled'],
      ),
      simpleDisplay: serializer.fromJson<bool>(json['simpleDisplay']),
      showLaterToday: serializer.fromJson<bool>(json['showLaterToday']),
      assistedGroupId: serializer.fromJson<String?>(json['assistedGroupId']),
      themePreference: serializer.fromJson<String>(json['themePreference']),
      use24HourTime: serializer.fromJson<bool>(json['use24HourTime']),
      showPageBar: serializer.fromJson<bool>(json['showPageBar']),
      hasOnboarded: serializer.fromJson<bool>(json['hasOnboarded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'defaultTravelMode': serializer.toJson<String>(defaultTravelMode),
      'mapsApp': serializer.toJson<String>(mapsApp),
      'leaveByReminders': serializer.toJson<bool>(leaveByReminders),
      'activeSource': serializer.toJson<String>(activeSource),
      'calendarChoices': serializer.toJson<String>(calendarChoices),
      'assistedCareEnabled': serializer.toJson<bool>(assistedCareEnabled),
      'simpleDisplay': serializer.toJson<bool>(simpleDisplay),
      'showLaterToday': serializer.toJson<bool>(showLaterToday),
      'assistedGroupId': serializer.toJson<String?>(assistedGroupId),
      'themePreference': serializer.toJson<String>(themePreference),
      'use24HourTime': serializer.toJson<bool>(use24HourTime),
      'showPageBar': serializer.toJson<bool>(showPageBar),
      'hasOnboarded': serializer.toJson<bool>(hasOnboarded),
    };
  }

  StoredSettingsRow copyWith({
    int? id,
    String? defaultTravelMode,
    String? mapsApp,
    bool? leaveByReminders,
    String? activeSource,
    String? calendarChoices,
    bool? assistedCareEnabled,
    bool? simpleDisplay,
    bool? showLaterToday,
    Value<String?> assistedGroupId = const Value.absent(),
    String? themePreference,
    bool? use24HourTime,
    bool? showPageBar,
    bool? hasOnboarded,
  }) => StoredSettingsRow(
    id: id ?? this.id,
    defaultTravelMode: defaultTravelMode ?? this.defaultTravelMode,
    mapsApp: mapsApp ?? this.mapsApp,
    leaveByReminders: leaveByReminders ?? this.leaveByReminders,
    activeSource: activeSource ?? this.activeSource,
    calendarChoices: calendarChoices ?? this.calendarChoices,
    assistedCareEnabled: assistedCareEnabled ?? this.assistedCareEnabled,
    simpleDisplay: simpleDisplay ?? this.simpleDisplay,
    showLaterToday: showLaterToday ?? this.showLaterToday,
    assistedGroupId: assistedGroupId.present
        ? assistedGroupId.value
        : this.assistedGroupId,
    themePreference: themePreference ?? this.themePreference,
    use24HourTime: use24HourTime ?? this.use24HourTime,
    showPageBar: showPageBar ?? this.showPageBar,
    hasOnboarded: hasOnboarded ?? this.hasOnboarded,
  );
  StoredSettingsRow copyWithCompanion(StoredSettingsCompanion data) {
    return StoredSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      defaultTravelMode: data.defaultTravelMode.present
          ? data.defaultTravelMode.value
          : this.defaultTravelMode,
      mapsApp: data.mapsApp.present ? data.mapsApp.value : this.mapsApp,
      leaveByReminders: data.leaveByReminders.present
          ? data.leaveByReminders.value
          : this.leaveByReminders,
      activeSource: data.activeSource.present
          ? data.activeSource.value
          : this.activeSource,
      calendarChoices: data.calendarChoices.present
          ? data.calendarChoices.value
          : this.calendarChoices,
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
      use24HourTime: data.use24HourTime.present
          ? data.use24HourTime.value
          : this.use24HourTime,
      showPageBar: data.showPageBar.present
          ? data.showPageBar.value
          : this.showPageBar,
      hasOnboarded: data.hasOnboarded.present
          ? data.hasOnboarded.value
          : this.hasOnboarded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredSettingsRow(')
          ..write('id: $id, ')
          ..write('defaultTravelMode: $defaultTravelMode, ')
          ..write('mapsApp: $mapsApp, ')
          ..write('leaveByReminders: $leaveByReminders, ')
          ..write('activeSource: $activeSource, ')
          ..write('calendarChoices: $calendarChoices, ')
          ..write('assistedCareEnabled: $assistedCareEnabled, ')
          ..write('simpleDisplay: $simpleDisplay, ')
          ..write('showLaterToday: $showLaterToday, ')
          ..write('assistedGroupId: $assistedGroupId, ')
          ..write('themePreference: $themePreference, ')
          ..write('use24HourTime: $use24HourTime, ')
          ..write('showPageBar: $showPageBar, ')
          ..write('hasOnboarded: $hasOnboarded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    defaultTravelMode,
    mapsApp,
    leaveByReminders,
    activeSource,
    calendarChoices,
    assistedCareEnabled,
    simpleDisplay,
    showLaterToday,
    assistedGroupId,
    themePreference,
    use24HourTime,
    showPageBar,
    hasOnboarded,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredSettingsRow &&
          other.id == this.id &&
          other.defaultTravelMode == this.defaultTravelMode &&
          other.mapsApp == this.mapsApp &&
          other.leaveByReminders == this.leaveByReminders &&
          other.activeSource == this.activeSource &&
          other.calendarChoices == this.calendarChoices &&
          other.assistedCareEnabled == this.assistedCareEnabled &&
          other.simpleDisplay == this.simpleDisplay &&
          other.showLaterToday == this.showLaterToday &&
          other.assistedGroupId == this.assistedGroupId &&
          other.themePreference == this.themePreference &&
          other.use24HourTime == this.use24HourTime &&
          other.showPageBar == this.showPageBar &&
          other.hasOnboarded == this.hasOnboarded);
}

class StoredSettingsCompanion extends UpdateCompanion<StoredSettingsRow> {
  final Value<int> id;
  final Value<String> defaultTravelMode;
  final Value<String> mapsApp;
  final Value<bool> leaveByReminders;
  final Value<String> activeSource;
  final Value<String> calendarChoices;
  final Value<bool> assistedCareEnabled;
  final Value<bool> simpleDisplay;
  final Value<bool> showLaterToday;
  final Value<String?> assistedGroupId;
  final Value<String> themePreference;
  final Value<bool> use24HourTime;
  final Value<bool> showPageBar;
  final Value<bool> hasOnboarded;
  const StoredSettingsCompanion({
    this.id = const Value.absent(),
    this.defaultTravelMode = const Value.absent(),
    this.mapsApp = const Value.absent(),
    this.leaveByReminders = const Value.absent(),
    this.activeSource = const Value.absent(),
    this.calendarChoices = const Value.absent(),
    this.assistedCareEnabled = const Value.absent(),
    this.simpleDisplay = const Value.absent(),
    this.showLaterToday = const Value.absent(),
    this.assistedGroupId = const Value.absent(),
    this.themePreference = const Value.absent(),
    this.use24HourTime = const Value.absent(),
    this.showPageBar = const Value.absent(),
    this.hasOnboarded = const Value.absent(),
  });
  StoredSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.defaultTravelMode = const Value.absent(),
    required String mapsApp,
    this.leaveByReminders = const Value.absent(),
    required String activeSource,
    this.calendarChoices = const Value.absent(),
    this.assistedCareEnabled = const Value.absent(),
    this.simpleDisplay = const Value.absent(),
    this.showLaterToday = const Value.absent(),
    this.assistedGroupId = const Value.absent(),
    this.themePreference = const Value.absent(),
    required bool use24HourTime,
    this.showPageBar = const Value.absent(),
    this.hasOnboarded = const Value.absent(),
  }) : mapsApp = Value(mapsApp),
       activeSource = Value(activeSource),
       use24HourTime = Value(use24HourTime);
  static Insertable<StoredSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? defaultTravelMode,
    Expression<String>? mapsApp,
    Expression<bool>? leaveByReminders,
    Expression<String>? activeSource,
    Expression<String>? calendarChoices,
    Expression<bool>? assistedCareEnabled,
    Expression<bool>? simpleDisplay,
    Expression<bool>? showLaterToday,
    Expression<String>? assistedGroupId,
    Expression<String>? themePreference,
    Expression<bool>? use24HourTime,
    Expression<bool>? showPageBar,
    Expression<bool>? hasOnboarded,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (defaultTravelMode != null) 'default_travel_mode': defaultTravelMode,
      if (mapsApp != null) 'maps_app': mapsApp,
      if (leaveByReminders != null) 'leave_by_reminders': leaveByReminders,
      if (activeSource != null) 'active_source': activeSource,
      if (calendarChoices != null) 'calendar_choices': calendarChoices,
      if (assistedCareEnabled != null)
        'assisted_care_enabled': assistedCareEnabled,
      if (simpleDisplay != null) 'simple_display': simpleDisplay,
      if (showLaterToday != null) 'show_later_today': showLaterToday,
      if (assistedGroupId != null) 'assisted_group_id': assistedGroupId,
      if (themePreference != null) 'theme_preference': themePreference,
      if (use24HourTime != null) 'use24_hour_time': use24HourTime,
      if (showPageBar != null) 'show_page_bar': showPageBar,
      if (hasOnboarded != null) 'has_onboarded': hasOnboarded,
    });
  }

  StoredSettingsCompanion copyWith({
    Value<int>? id,
    Value<String>? defaultTravelMode,
    Value<String>? mapsApp,
    Value<bool>? leaveByReminders,
    Value<String>? activeSource,
    Value<String>? calendarChoices,
    Value<bool>? assistedCareEnabled,
    Value<bool>? simpleDisplay,
    Value<bool>? showLaterToday,
    Value<String?>? assistedGroupId,
    Value<String>? themePreference,
    Value<bool>? use24HourTime,
    Value<bool>? showPageBar,
    Value<bool>? hasOnboarded,
  }) {
    return StoredSettingsCompanion(
      id: id ?? this.id,
      defaultTravelMode: defaultTravelMode ?? this.defaultTravelMode,
      mapsApp: mapsApp ?? this.mapsApp,
      leaveByReminders: leaveByReminders ?? this.leaveByReminders,
      activeSource: activeSource ?? this.activeSource,
      calendarChoices: calendarChoices ?? this.calendarChoices,
      assistedCareEnabled: assistedCareEnabled ?? this.assistedCareEnabled,
      simpleDisplay: simpleDisplay ?? this.simpleDisplay,
      showLaterToday: showLaterToday ?? this.showLaterToday,
      assistedGroupId: assistedGroupId ?? this.assistedGroupId,
      themePreference: themePreference ?? this.themePreference,
      use24HourTime: use24HourTime ?? this.use24HourTime,
      showPageBar: showPageBar ?? this.showPageBar,
      hasOnboarded: hasOnboarded ?? this.hasOnboarded,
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
    if (leaveByReminders.present) {
      map['leave_by_reminders'] = Variable<bool>(leaveByReminders.value);
    }
    if (activeSource.present) {
      map['active_source'] = Variable<String>(activeSource.value);
    }
    if (calendarChoices.present) {
      map['calendar_choices'] = Variable<String>(calendarChoices.value);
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
    if (use24HourTime.present) {
      map['use24_hour_time'] = Variable<bool>(use24HourTime.value);
    }
    if (showPageBar.present) {
      map['show_page_bar'] = Variable<bool>(showPageBar.value);
    }
    if (hasOnboarded.present) {
      map['has_onboarded'] = Variable<bool>(hasOnboarded.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoredSettingsCompanion(')
          ..write('id: $id, ')
          ..write('defaultTravelMode: $defaultTravelMode, ')
          ..write('mapsApp: $mapsApp, ')
          ..write('leaveByReminders: $leaveByReminders, ')
          ..write('activeSource: $activeSource, ')
          ..write('calendarChoices: $calendarChoices, ')
          ..write('assistedCareEnabled: $assistedCareEnabled, ')
          ..write('simpleDisplay: $simpleDisplay, ')
          ..write('showLaterToday: $showLaterToday, ')
          ..write('assistedGroupId: $assistedGroupId, ')
          ..write('themePreference: $themePreference, ')
          ..write('use24HourTime: $use24HourTime, ')
          ..write('showPageBar: $showPageBar, ')
          ..write('hasOnboarded: $hasOnboarded')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SavedPlacesTable savedPlaces = $SavedPlacesTable(this);
  late final $StoredSettingsTable storedSettings = $StoredSettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    savedPlaces,
    storedSettings,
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
      Value<bool> isPinned,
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
      Value<bool> isPinned,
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

  ColumnFilters<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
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

  ColumnOrderings<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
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

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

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
                Value<bool> isPinned = const Value.absent(),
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
                isPinned: isPinned,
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
                Value<bool> isPinned = const Value.absent(),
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
                isPinned: isPinned,
                siriPhrase: siriPhrase,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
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
      Value<bool> leaveByReminders,
      required String activeSource,
      Value<String> calendarChoices,
      Value<bool> assistedCareEnabled,
      Value<bool> simpleDisplay,
      Value<bool> showLaterToday,
      Value<String?> assistedGroupId,
      Value<String> themePreference,
      required bool use24HourTime,
      Value<bool> showPageBar,
      Value<bool> hasOnboarded,
    });
typedef $$StoredSettingsTableUpdateCompanionBuilder =
    StoredSettingsCompanion Function({
      Value<int> id,
      Value<String> defaultTravelMode,
      Value<String> mapsApp,
      Value<bool> leaveByReminders,
      Value<String> activeSource,
      Value<String> calendarChoices,
      Value<bool> assistedCareEnabled,
      Value<bool> simpleDisplay,
      Value<bool> showLaterToday,
      Value<String?> assistedGroupId,
      Value<String> themePreference,
      Value<bool> use24HourTime,
      Value<bool> showPageBar,
      Value<bool> hasOnboarded,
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

  ColumnFilters<bool> get leaveByReminders => $composableBuilder(
    column: $table.leaveByReminders,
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

  ColumnFilters<bool> get use24HourTime => $composableBuilder(
    column: $table.use24HourTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showPageBar => $composableBuilder(
    column: $table.showPageBar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasOnboarded => $composableBuilder(
    column: $table.hasOnboarded,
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

  ColumnOrderings<bool> get leaveByReminders => $composableBuilder(
    column: $table.leaveByReminders,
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

  ColumnOrderings<bool> get use24HourTime => $composableBuilder(
    column: $table.use24HourTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showPageBar => $composableBuilder(
    column: $table.showPageBar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasOnboarded => $composableBuilder(
    column: $table.hasOnboarded,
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

  GeneratedColumn<bool> get leaveByReminders => $composableBuilder(
    column: $table.leaveByReminders,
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

  GeneratedColumn<bool> get use24HourTime => $composableBuilder(
    column: $table.use24HourTime,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showPageBar => $composableBuilder(
    column: $table.showPageBar,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasOnboarded => $composableBuilder(
    column: $table.hasOnboarded,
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
                Value<bool> leaveByReminders = const Value.absent(),
                Value<String> activeSource = const Value.absent(),
                Value<String> calendarChoices = const Value.absent(),
                Value<bool> assistedCareEnabled = const Value.absent(),
                Value<bool> simpleDisplay = const Value.absent(),
                Value<bool> showLaterToday = const Value.absent(),
                Value<String?> assistedGroupId = const Value.absent(),
                Value<String> themePreference = const Value.absent(),
                Value<bool> use24HourTime = const Value.absent(),
                Value<bool> showPageBar = const Value.absent(),
                Value<bool> hasOnboarded = const Value.absent(),
              }) => StoredSettingsCompanion(
                id: id,
                defaultTravelMode: defaultTravelMode,
                mapsApp: mapsApp,
                leaveByReminders: leaveByReminders,
                activeSource: activeSource,
                calendarChoices: calendarChoices,
                assistedCareEnabled: assistedCareEnabled,
                simpleDisplay: simpleDisplay,
                showLaterToday: showLaterToday,
                assistedGroupId: assistedGroupId,
                themePreference: themePreference,
                use24HourTime: use24HourTime,
                showPageBar: showPageBar,
                hasOnboarded: hasOnboarded,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> defaultTravelMode = const Value.absent(),
                required String mapsApp,
                Value<bool> leaveByReminders = const Value.absent(),
                required String activeSource,
                Value<String> calendarChoices = const Value.absent(),
                Value<bool> assistedCareEnabled = const Value.absent(),
                Value<bool> simpleDisplay = const Value.absent(),
                Value<bool> showLaterToday = const Value.absent(),
                Value<String?> assistedGroupId = const Value.absent(),
                Value<String> themePreference = const Value.absent(),
                required bool use24HourTime,
                Value<bool> showPageBar = const Value.absent(),
                Value<bool> hasOnboarded = const Value.absent(),
              }) => StoredSettingsCompanion.insert(
                id: id,
                defaultTravelMode: defaultTravelMode,
                mapsApp: mapsApp,
                leaveByReminders: leaveByReminders,
                activeSource: activeSource,
                calendarChoices: calendarChoices,
                assistedCareEnabled: assistedCareEnabled,
                simpleDisplay: simpleDisplay,
                showLaterToday: showLaterToday,
                assistedGroupId: assistedGroupId,
                themePreference: themePreference,
                use24HourTime: use24HourTime,
                showPageBar: showPageBar,
                hasOnboarded: hasOnboarded,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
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

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SavedPlacesTableTableManager get savedPlaces =>
      $$SavedPlacesTableTableManager(_db, _db.savedPlaces);
  $$StoredSettingsTableTableManager get storedSettings =>
      $$StoredSettingsTableTableManager(_db, _db.storedSettings);
}
