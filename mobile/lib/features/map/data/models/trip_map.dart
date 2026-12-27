import 'package:json_annotation/json_annotation.dart';

part 'trip_map.g.dart';

@JsonSerializable()
class MapPlace {
  const MapPlace({
    required this.latitude,
    required this.longitude,
    required this.total,
    required this.expenseIds,
    this.address,
  });
  factory MapPlace.fromJson(Map<String, dynamic> json) =>
      _$MapPlaceFromJson(json);

  final String? address;
  final double latitude;
  final double longitude;
  final int total;
  final List<String> expenseIds;

  Map<String, dynamic> toJson() => _$MapPlaceToJson(this);
}

@JsonSerializable()
class TripMap {
  const TripMap({required this.places, required this.withoutGpsCount});
  factory TripMap.fromJson(Map<String, dynamic> json) =>
      _$TripMapFromJson(json);

  final List<MapPlace> places;
  final int withoutGpsCount;

  Map<String, dynamic> toJson() => _$TripMapToJson(this);
}
