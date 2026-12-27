// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ExpenseLocation _$ExpenseLocationFromJson(Map<String, dynamic> json) =>
    ExpenseLocation(
      source: $enumDecode(_$LocationSourceEnumMap, json['source']),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      accuracyM: (json['accuracyM'] as num?)?.toDouble(),
      address: json['address'] as String?,
    );

Map<String, dynamic> _$ExpenseLocationToJson(ExpenseLocation instance) =>
    <String, dynamic>{
      'source': _$LocationSourceEnumMap[instance.source]!,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'accuracyM': ?instance.accuracyM,
      'address': ?instance.address,
    };

const _$LocationSourceEnumMap = {
  LocationSource.gps: 'gps',
  LocationSource.manual: 'manual',
  LocationSource.none: 'none',
};

AttachmentRef _$AttachmentRefFromJson(Map<String, dynamic> json) =>
    AttachmentRef(
      id: json['id'] as String,
      source: $enumDecode(_$PhotoSourceEnumMap, json['source']),
    );

Map<String, dynamic> _$AttachmentRefToJson(AttachmentRef instance) =>
    <String, dynamic>{
      'id': instance.id,
      'source': _$PhotoSourceEnumMap[instance.source]!,
    };

const _$PhotoSourceEnumMap = {
  PhotoSource.camera: 'camera',
  PhotoSource.gallery: 'gallery',
};

SplitShare _$SplitShareFromJson(Map<String, dynamic> json) => SplitShare(
  userId: json['userId'] as String,
  name: json['name'] as String? ?? 'Former member',
  share: (json['share'] as num).toInt(),
);

Map<String, dynamic> _$SplitShareToJson(SplitShare instance) =>
    <String, dynamic>{
      'userId': instance.userId,
      'name': instance.name,
      'share': instance.share,
    };

ExpenseSplit _$ExpenseSplitFromJson(Map<String, dynamic> json) => ExpenseSplit(
  method: $enumDecode(_$SplitMethodEnumMap, json['method']),
  participants: (json['participants'] as List<dynamic>)
      .map((e) => SplitShare.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$ExpenseSplitToJson(ExpenseSplit instance) =>
    <String, dynamic>{
      'method': _$SplitMethodEnumMap[instance.method]!,
      'participants': instance.participants.map((e) => e.toJson()).toList(),
    };

const _$SplitMethodEnumMap = {
  SplitMethod.equal: 'equal',
  SplitMethod.amount: 'amount',
  SplitMethod.percent: 'percent',
};

Expense _$ExpenseFromJson(Map<String, dynamic> json) => Expense(
  id: json['id'] as String,
  tripId: json['tripId'] as String,
  clientId: json['clientId'] as String,
  description: json['description'] as String,
  amount: (json['amount'] as num).toInt(),
  currency: json['currency'] as String,
  category: $enumDecode(_$ExpenseCategoryEnumMap, json['category']),
  paymentMethod: $enumDecode(_$PaymentMethodEnumMap, json['paymentMethod']),
  paidBy: PersonRef.fromJson(json['paidBy'] as Map<String, dynamic>),
  addedBy: PersonRef.fromJson(json['addedBy'] as Map<String, dynamic>),
  status: $enumDecode(_$ExpenseStatusEnumMap, json['status']),
  isEdited: json['isEdited'] as bool,
  version: (json['version'] as num).toInt(),
  attachments: (json['attachments'] as List<dynamic>)
      .map((e) => AttachmentRef.fromJson(e as Map<String, dynamic>))
      .toList(),
  location: ExpenseLocation.fromJson(json['location'] as Map<String, dynamic>),
  split: ExpenseSplit.fromJson(json['split'] as Map<String, dynamic>),
  recordedAt: const UtcConverter().fromJson(json['recordedAt'] as String),
  serverCreatedAt: const UtcConverter().fromJson(
    json['serverCreatedAt'] as String,
  ),
  deletedAt: _$JsonConverterFromJson<String, DateTime>(
    json['deletedAt'],
    const UtcConverter().fromJson,
  ),
);

Map<String, dynamic> _$ExpenseToJson(Expense instance) => <String, dynamic>{
  'id': instance.id,
  'tripId': instance.tripId,
  'clientId': instance.clientId,
  'description': instance.description,
  'amount': instance.amount,
  'currency': instance.currency,
  'category': _$ExpenseCategoryEnumMap[instance.category]!,
  'paymentMethod': _$PaymentMethodEnumMap[instance.paymentMethod]!,
  'paidBy': instance.paidBy.toJson(),
  'addedBy': instance.addedBy.toJson(),
  'status': _$ExpenseStatusEnumMap[instance.status]!,
  'isEdited': instance.isEdited,
  'version': instance.version,
  'attachments': instance.attachments.map((e) => e.toJson()).toList(),
  'location': instance.location.toJson(),
  'split': instance.split.toJson(),
  'recordedAt': const UtcConverter().toJson(instance.recordedAt),
  'serverCreatedAt': const UtcConverter().toJson(instance.serverCreatedAt),
  'deletedAt': ?_$JsonConverterToJson<String, DateTime>(
    instance.deletedAt,
    const UtcConverter().toJson,
  ),
};

const _$ExpenseCategoryEnumMap = {
  ExpenseCategory.food: 'food',
  ExpenseCategory.stay: 'stay',
  ExpenseCategory.travel: 'travel',
  ExpenseCategory.activities: 'activities',
  ExpenseCategory.other: 'other',
};

const _$PaymentMethodEnumMap = {
  PaymentMethod.upi: 'upi',
  PaymentMethod.cash: 'cash',
  PaymentMethod.card: 'card',
};

const _$ExpenseStatusEnumMap = {
  ExpenseStatus.pending: 'pending',
  ExpenseStatus.confirmed: 'confirmed',
  ExpenseStatus.disputed: 'disputed',
  ExpenseStatus.recorded: 'recorded',
};

Value? _$JsonConverterFromJson<Json, Value>(
  Object? json,
  Value? Function(Json json) fromJson,
) => json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(
  Value? value,
  Json? Function(Value value) toJson,
) => value == null ? null : toJson(value);
