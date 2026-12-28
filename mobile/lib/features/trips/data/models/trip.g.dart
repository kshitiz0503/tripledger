// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trip.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TripSummary _$TripSummaryFromJson(Map<String, dynamic> json) => TripSummary(
  id: json['id'] as String,
  name: json['name'] as String,
  destination: json['destination'] as String,
  startDate: const PlainDateConverter().fromJson(json['startDate'] as String),
  endDate: const PlainDateConverter().fromJson(json['endDate'] as String),
  status: $enumDecode(_$TripStatusEnumMap, json['status']),
  memberCount: (json['memberCount'] as num).toInt(),
  expenseCount: (json['expenseCount'] as num).toInt(),
  totalSpent: (json['totalSpent'] as num).toInt(),
  cover: json['cover'] == null
      ? null
      : CoverPhoto.fromJson(json['cover'] as Map<String, dynamic>),
);

Map<String, dynamic> _$TripSummaryToJson(TripSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'destination': instance.destination,
      'startDate': const PlainDateConverter().toJson(instance.startDate),
      'endDate': const PlainDateConverter().toJson(instance.endDate),
      'status': _$TripStatusEnumMap[instance.status]!,
      'memberCount': instance.memberCount,
      'expenseCount': instance.expenseCount,
      'totalSpent': instance.totalSpent,
      'cover': ?instance.cover?.toJson(),
    };

const _$TripStatusEnumMap = {
  TripStatus.active: 'active',
  TripStatus.past: 'past',
  TripStatus.archived: 'archived',
};

TripDetail _$TripDetailFromJson(Map<String, dynamic> json) => TripDetail(
  id: json['id'] as String,
  name: json['name'] as String,
  destination: json['destination'] as String,
  startDate: const PlainDateConverter().fromJson(json['startDate'] as String),
  endDate: const PlainDateConverter().fromJson(json['endDate'] as String),
  status: $enumDecode(_$TripStatusEnumMap, json['status']),
  memberCount: (json['memberCount'] as num).toInt(),
  expenseCount: (json['expenseCount'] as num).toInt(),
  totalSpent: (json['totalSpent'] as num).toInt(),
  currency: json['currency'] as String,
  requirePayerConfirmation: json['requirePayerConfirmation'] as bool,
  myRole: $enumDecode(_$MemberRoleEnumMap, json['myRole']),
  myNet: (json['myNet'] as num).toInt(),
  members: (json['members'] as List<dynamic>)
      .map((e) => Member.fromJson(e as Map<String, dynamic>))
      .toList(),
  latestExpenses: (json['latestExpenses'] as List<dynamic>)
      .map((e) => Expense.fromJson(e as Map<String, dynamic>))
      .toList(),
  muted: json['muted'] as bool? ?? false,
  cover: json['cover'] == null
      ? null
      : CoverPhoto.fromJson(json['cover'] as Map<String, dynamic>),
);

Map<String, dynamic> _$TripDetailToJson(TripDetail instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'destination': instance.destination,
      'startDate': const PlainDateConverter().toJson(instance.startDate),
      'endDate': const PlainDateConverter().toJson(instance.endDate),
      'status': _$TripStatusEnumMap[instance.status]!,
      'memberCount': instance.memberCount,
      'expenseCount': instance.expenseCount,
      'totalSpent': instance.totalSpent,
      'cover': ?instance.cover?.toJson(),
      'currency': instance.currency,
      'requirePayerConfirmation': instance.requirePayerConfirmation,
      'myRole': _$MemberRoleEnumMap[instance.myRole]!,
      'myNet': instance.myNet,
      'members': instance.members.map((e) => e.toJson()).toList(),
      'latestExpenses': instance.latestExpenses.map((e) => e.toJson()).toList(),
      'muted': instance.muted,
    };

const _$MemberRoleEnumMap = {
  MemberRole.admin: 'admin',
  MemberRole.member: 'member',
};

Map<String, dynamic> _$TripInputToJson(TripInput instance) => <String, dynamic>{
  'name': instance.name,
  'destination': instance.destination,
  'startDate': const PlainDateConverter().toJson(instance.startDate),
  'endDate': const PlainDateConverter().toJson(instance.endDate),
  'requirePayerConfirmation': instance.requirePayerConfirmation,
  'currency': ?instance.currency,
};
