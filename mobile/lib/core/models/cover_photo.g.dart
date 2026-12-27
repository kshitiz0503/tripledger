// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cover_photo.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CoverPhoto _$CoverPhotoFromJson(Map<String, dynamic> json) => CoverPhoto(
  id: json['id'] as String,
  url: json['url'] as String,
  expiresAt: const UtcConverter().fromJson(json['expiresAt'] as String),
);

Map<String, dynamic> _$CoverPhotoToJson(CoverPhoto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'url': instance.url,
      'expiresAt': const UtcConverter().toJson(instance.expiresAt),
    };
