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

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SavedPlacesTable savedPlaces = $SavedPlacesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [savedPlaces];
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

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SavedPlacesTableTableManager get savedPlaces =>
      $$SavedPlacesTableTableManager(_db, _db.savedPlaces);
}
