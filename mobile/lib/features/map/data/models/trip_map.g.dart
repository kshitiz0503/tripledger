// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trip_map.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MapPlace _$MapPlaceFromJson(Map<String, dynamic> json) => MapPlace(
  latitude: (json['latitude'] as num).toDouble(),
  longitude: (json['longitude'] as num).toDouble(),
  total: (json['total'] as num).toInt(),
  expenseIds: (json['expenseIds'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  address: json['address'] as String?,
);

Map<String, dynamic> _$MapPlaceToJson(MapPlace instance) => <String, dynamic>{
  'address': ?instance.address,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'total': instance.total,
  'expenseIds': instance.expenseIds,
};

TripMap _$TripMapFromJson(Map<String, dynamic> json) => TripMap(
  places: (json['places'] as List<dynamic>)
      .map((e) => MapPlace.fromJson(e as Map<String, dynamic>))
      .toList(),
  withoutGpsCount: (json['withoutGpsCount'] as num).toInt(),
);

Map<String, dynamic> _$TripMapToJson(TripMap instance) => <String, dynamic>{
  'places': instance.places.map((e) => e.toJson()).toList(),
  'withoutGpsCount': instance.withoutGpsCount,
};
