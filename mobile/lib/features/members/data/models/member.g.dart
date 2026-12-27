// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Member _$MemberFromJson(Map<String, dynamic> json) => Member(
  userId: json['userId'] as String,
  name: json['name'] as String? ?? 'Former member',
  role: $enumDecode(_$MemberRoleEnumMap, json['role']),
  status: $enumDecode(_$MemberStatusEnumMap, json['status']),
  joinedAt: const UtcConverter().fromJson(json['joinedAt'] as String),
);

Map<String, dynamic> _$MemberToJson(Member instance) => <String, dynamic>{
  'userId': instance.userId,
  'name': instance.name,
  'role': _$MemberRoleEnumMap[instance.role]!,
  'status': _$MemberStatusEnumMap[instance.status]!,
  'joinedAt': const UtcConverter().toJson(instance.joinedAt),
};

const _$MemberRoleEnumMap = {
  MemberRole.admin: 'admin',
  MemberRole.member: 'member',
};

const _$MemberStatusEnumMap = {
  MemberStatus.active: 'active',
  MemberStatus.left: 'left',
};
