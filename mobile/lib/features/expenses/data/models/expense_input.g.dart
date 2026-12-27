// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense_input.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ExpenseInput _$ExpenseInputFromJson(Map<String, dynamic> json) => ExpenseInput(
  clientId: json['clientId'] as String,
  description: json['description'] as String,
  amount: (json['amount'] as num).toInt(),
  category: $enumDecode(_$ExpenseCategoryEnumMap, json['category']),
  paymentMethod: $enumDecode(_$PaymentMethodEnumMap, json['paymentMethod']),
  paidBy: json['paidBy'] as String,
  attachmentIds: (json['attachmentIds'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  recordedAt: const UtcConverter().fromJson(json['recordedAt'] as String),
  location: ExpenseLocation.fromJson(json['location'] as Map<String, dynamic>),
  split: SplitInput.fromJson(json['split'] as Map<String, dynamic>),
  currency: json['currency'] as String? ?? 'INR',
);

Map<String, dynamic> _$ExpenseInputToJson(ExpenseInput instance) =>
    <String, dynamic>{
      'clientId': instance.clientId,
      'description': instance.description,
      'amount': instance.amount,
      'currency': instance.currency,
      'category': _$ExpenseCategoryEnumMap[instance.category]!,
      'paymentMethod': _$PaymentMethodEnumMap[instance.paymentMethod]!,
      'paidBy': instance.paidBy,
      'attachmentIds': instance.attachmentIds,
      'recordedAt': const UtcConverter().toJson(instance.recordedAt),
      'location': instance.location.toJson(),
      'split': instance.split.toJson(),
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

ExpenseEdit _$ExpenseEditFromJson(Map<String, dynamic> json) => ExpenseEdit(
  version: (json['version'] as num).toInt(),
  description: json['description'] as String?,
  amount: (json['amount'] as num?)?.toInt(),
  category: $enumDecodeNullable(_$ExpenseCategoryEnumMap, json['category']),
  paymentMethod: $enumDecodeNullable(
    _$PaymentMethodEnumMap,
    json['paymentMethod'],
  ),
  paidBy: json['paidBy'] as String?,
  attachmentIds: (json['attachmentIds'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  split: json['split'] == null
      ? null
      : SplitInput.fromJson(json['split'] as Map<String, dynamic>),
  reason: json['reason'] as String?,
);

Map<String, dynamic> _$ExpenseEditToJson(ExpenseEdit instance) =>
    <String, dynamic>{
      'version': instance.version,
      'description': ?instance.description,
      'amount': ?instance.amount,
      'category': ?_$ExpenseCategoryEnumMap[instance.category],
      'paymentMethod': ?_$PaymentMethodEnumMap[instance.paymentMethod],
      'paidBy': ?instance.paidBy,
      'attachmentIds': ?instance.attachmentIds,
      'split': ?instance.split?.toJson(),
      'reason': ?instance.reason,
    };

Map<String, dynamic> _$DuplicateCheckToJson(DuplicateCheck instance) =>
    <String, dynamic>{
      'amount': instance.amount,
      'category': _$ExpenseCategoryEnumMap[instance.category]!,
      'recordedAt': const UtcConverter().toJson(instance.recordedAt),
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
    };
