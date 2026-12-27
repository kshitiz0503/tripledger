// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invite.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Invite _$InviteFromJson(Map<String, dynamic> json) => Invite(
  id: json['id'] as String,
  code: json['code'] as String,
  url: json['url'] as String,
  expiresAt: const UtcConverter().fromJson(json['expiresAt'] as String),
  uses: (json['uses'] as num?)?.toInt(),
  maxUses: (json['maxUses'] as num?)?.toInt(),
);

Map<String, dynamic> _$InviteToJson(Invite instance) => <String, dynamic>{
  'id': instance.id,
  'code': instance.code,
  'url': instance.url,
  'expiresAt': const UtcConverter().toJson(instance.expiresAt),
  'uses': ?instance.uses,
  'maxUses': ?instance.maxUses,
};

InvitePreview _$InvitePreviewFromJson(Map<String, dynamic> json) =>
    InvitePreview(
      tripName: json['tripName'] as String,
      destination: json['destination'] as String,
      startDate: const PlainDateConverter().fromJson(
        json['startDate'] as String,
      ),
      endDate: const PlainDateConverter().fromJson(json['endDate'] as String),
      invitedBy: json['invitedBy'] as String,
      memberCount: (json['memberCount'] as num).toInt(),
      cover: json['cover'] == null
          ? null
          : CoverPhoto.fromJson(json['cover'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$InvitePreviewToJson(InvitePreview instance) =>
    <String, dynamic>{
      'tripName': instance.tripName,
      'destination': instance.destination,
      'startDate': const PlainDateConverter().toJson(instance.startDate),
      'endDate': const PlainDateConverter().toJson(instance.endDate),
      'invitedBy': instance.invitedBy,
      'memberCount': instance.memberCount,
      'cover': ?instance.cover?.toJson(),
    };
