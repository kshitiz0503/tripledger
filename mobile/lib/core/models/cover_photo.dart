import 'package:json_annotation/json_annotation.dart';

import '../dates/json_dates.dart';

part 'cover_photo.g.dart';

/// The photo an admin chose for a trip, with a link that works for a while.
@JsonSerializable()
@UtcConverter()
class CoverPhoto {
  const CoverPhoto({
    required this.id,
    required this.url,
    required this.expiresAt,
  });
  factory CoverPhoto.fromJson(Map<String, dynamic> json) =>
      _$CoverPhotoFromJson(json);

  final String id;
  final String url;
  final DateTime expiresAt;

  Map<String, dynamic> toJson() => _$CoverPhotoToJson(this);
}
