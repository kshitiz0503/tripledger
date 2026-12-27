// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attachment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Attachment _$AttachmentFromJson(Map<String, dynamic> json) => Attachment(
  id: json['id'] as String,
  source: $enumDecode(_$PhotoSourceEnumMap, json['source']),
  mimeType: json['mimeType'] as String,
  size: (json['size'] as num).toInt(),
  uploadedAt: const UtcConverter().fromJson(json['uploadedAt'] as String),
);

Map<String, dynamic> _$AttachmentToJson(Attachment instance) =>
    <String, dynamic>{
      'id': instance.id,
      'source': _$PhotoSourceEnumMap[instance.source]!,
      'mimeType': instance.mimeType,
      'size': instance.size,
      'uploadedAt': const UtcConverter().toJson(instance.uploadedAt),
    };

const _$PhotoSourceEnumMap = {
  PhotoSource.camera: 'camera',
  PhotoSource.gallery: 'gallery',
};

PhotoLink _$PhotoLinkFromJson(Map<String, dynamic> json) => PhotoLink(
  url: json['url'] as String,
  expiresAt: const UtcConverter().fromJson(json['expiresAt'] as String),
);

Map<String, dynamic> _$PhotoLinkToJson(PhotoLink instance) => <String, dynamic>{
  'url': instance.url,
  'expiresAt': const UtcConverter().toJson(instance.expiresAt),
};

PlaceName _$PlaceNameFromJson(Map<String, dynamic> json) => PlaceName(
  address: json['address'] as String?,
  attribution: json['attribution'] as String?,
);

Map<String, dynamic> _$PlaceNameToJson(PlaceName instance) => <String, dynamic>{
  'address': ?instance.address,
  'attribution': ?instance.attribution,
};
