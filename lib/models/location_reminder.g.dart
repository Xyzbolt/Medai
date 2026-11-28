// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'location_reminder.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetLocationReminderCollection on Isar {
  IsarCollection<LocationReminder> get locationReminders => this.collection();
}

const LocationReminderSchema = CollectionSchema(
  name: r'LocationReminder',
  id: -1417971068071663090,
  properties: {
    r'dwellMinutes': PropertySchema(
      id: 0,
      name: r'dwellMinutes',
      type: IsarType.long,
    ),
    r'enabled': PropertySchema(id: 1, name: r'enabled', type: IsarType.bool),
    r'lat': PropertySchema(id: 2, name: r'lat', type: IsarType.double),
    r'lng': PropertySchema(id: 3, name: r'lng', type: IsarType.double),
    r'name': PropertySchema(id: 4, name: r'name', type: IsarType.string),
    r'radiusMeters': PropertySchema(
      id: 5,
      name: r'radiusMeters',
      type: IsarType.double,
    ),
  },
  estimateSize: _locationReminderEstimateSize,
  serialize: _locationReminderSerialize,
  deserialize: _locationReminderDeserialize,
  deserializeProp: _locationReminderDeserializeProp,
  idName: r'id',
  indexes: {},
  links: {},
  embeddedSchemas: {},
  getId: _locationReminderGetId,
  getLinks: _locationReminderGetLinks,
  attach: _locationReminderAttach,
  version: '3.1.0+1',
);

int _locationReminderEstimateSize(
  LocationReminder object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.name.length * 3;
  return bytesCount;
}

void _locationReminderSerialize(
  LocationReminder object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeLong(offsets[0], object.dwellMinutes);
  writer.writeBool(offsets[1], object.enabled);
  writer.writeDouble(offsets[2], object.lat);
  writer.writeDouble(offsets[3], object.lng);
  writer.writeString(offsets[4], object.name);
  writer.writeDouble(offsets[5], object.radiusMeters);
}

LocationReminder _locationReminderDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = LocationReminder();
  object.dwellMinutes = reader.readLong(offsets[0]);
  object.enabled = reader.readBool(offsets[1]);
  object.id = id;
  object.lat = reader.readDouble(offsets[2]);
  object.lng = reader.readDouble(offsets[3]);
  object.name = reader.readString(offsets[4]);
  object.radiusMeters = reader.readDouble(offsets[5]);
  return object;
}

P _locationReminderDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readLong(offset)) as P;
    case 1:
      return (reader.readBool(offset)) as P;
    case 2:
      return (reader.readDouble(offset)) as P;
    case 3:
      return (reader.readDouble(offset)) as P;
    case 4:
      return (reader.readString(offset)) as P;
    case 5:
      return (reader.readDouble(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _locationReminderGetId(LocationReminder object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _locationReminderGetLinks(LocationReminder object) {
  return [];
}

void _locationReminderAttach(
  IsarCollection<dynamic> col,
  Id id,
  LocationReminder object,
) {
  object.id = id;
}

extension LocationReminderQueryWhereSort
    on QueryBuilder<LocationReminder, LocationReminder, QWhere> {
  QueryBuilder<LocationReminder, LocationReminder, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension LocationReminderQueryWhere
    on QueryBuilder<LocationReminder, LocationReminder, QWhereClause> {
  QueryBuilder<LocationReminder, LocationReminder, QAfterWhereClause> idEqualTo(
    Id id,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterWhereClause>
  idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterWhereClause>
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.between(
          lower: lowerId,
          includeLower: includeLower,
          upper: upperId,
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension LocationReminderQueryFilter
    on QueryBuilder<LocationReminder, LocationReminder, QFilterCondition> {
  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  dwellMinutesEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'dwellMinutes', value: value),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  dwellMinutesGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'dwellMinutes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  dwellMinutesLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'dwellMinutes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  dwellMinutesBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'dwellMinutes',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  enabledEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'enabled', value: value),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  idGreaterThan(Id value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  idLessThan(Id value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'id',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  latEqualTo(double value, {double epsilon = Query.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'lat',
          value: value,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  latGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lat',
          value: value,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  latLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lat',
          value: value,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  latBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lat',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  lngEqualTo(double value, {double epsilon = Query.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'lng',
          value: value,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  lngGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lng',
          value: value,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  lngLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lng',
          value: value,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  lngBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lng',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'name',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'name',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'name', value: ''),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  nameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'name', value: ''),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  radiusMetersEqualTo(double value, {double epsilon = Query.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'radiusMeters',
          value: value,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  radiusMetersGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'radiusMeters',
          value: value,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  radiusMetersLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'radiusMeters',
          value: value,
          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterFilterCondition>
  radiusMetersBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'radiusMeters',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          epsilon: epsilon,
        ),
      );
    });
  }
}

extension LocationReminderQueryObject
    on QueryBuilder<LocationReminder, LocationReminder, QFilterCondition> {}

extension LocationReminderQueryLinks
    on QueryBuilder<LocationReminder, LocationReminder, QFilterCondition> {}

extension LocationReminderQuerySortBy
    on QueryBuilder<LocationReminder, LocationReminder, QSortBy> {
  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  sortByDwellMinutes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dwellMinutes', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  sortByDwellMinutesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dwellMinutes', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  sortByEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'enabled', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  sortByEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'enabled', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy> sortByLat() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lat', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  sortByLatDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lat', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy> sortByLng() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lng', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  sortByLngDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lng', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy> sortByName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  sortByNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  sortByRadiusMeters() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'radiusMeters', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  sortByRadiusMetersDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'radiusMeters', Sort.desc);
    });
  }
}

extension LocationReminderQuerySortThenBy
    on QueryBuilder<LocationReminder, LocationReminder, QSortThenBy> {
  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByDwellMinutes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dwellMinutes', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByDwellMinutesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dwellMinutes', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'enabled', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'enabled', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy> thenByLat() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lat', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByLatDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lat', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy> thenByLng() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lng', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByLngDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lng', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy> thenByName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.desc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByRadiusMeters() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'radiusMeters', Sort.asc);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QAfterSortBy>
  thenByRadiusMetersDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'radiusMeters', Sort.desc);
    });
  }
}

extension LocationReminderQueryWhereDistinct
    on QueryBuilder<LocationReminder, LocationReminder, QDistinct> {
  QueryBuilder<LocationReminder, LocationReminder, QDistinct>
  distinctByDwellMinutes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'dwellMinutes');
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QDistinct>
  distinctByEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'enabled');
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QDistinct> distinctByLat() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lat');
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QDistinct> distinctByLng() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lng');
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QDistinct> distinctByName({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'name', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<LocationReminder, LocationReminder, QDistinct>
  distinctByRadiusMeters() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'radiusMeters');
    });
  }
}

extension LocationReminderQueryProperty
    on QueryBuilder<LocationReminder, LocationReminder, QQueryProperty> {
  QueryBuilder<LocationReminder, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<LocationReminder, int, QQueryOperations> dwellMinutesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'dwellMinutes');
    });
  }

  QueryBuilder<LocationReminder, bool, QQueryOperations> enabledProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'enabled');
    });
  }

  QueryBuilder<LocationReminder, double, QQueryOperations> latProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lat');
    });
  }

  QueryBuilder<LocationReminder, double, QQueryOperations> lngProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lng');
    });
  }

  QueryBuilder<LocationReminder, String, QQueryOperations> nameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'name');
    });
  }

  QueryBuilder<LocationReminder, double, QQueryOperations>
  radiusMetersProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'radiusMeters');
    });
  }
}
