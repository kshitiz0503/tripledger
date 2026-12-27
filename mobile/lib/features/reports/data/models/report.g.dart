// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CategoryTotal _$CategoryTotalFromJson(Map<String, dynamic> json) =>
    CategoryTotal(
      category: $enumDecode(_$ExpenseCategoryEnumMap, json['category']),
      amount: (json['amount'] as num).toInt(),
      count: (json['count'] as num).toInt(),
    );

Map<String, dynamic> _$CategoryTotalToJson(CategoryTotal instance) =>
    <String, dynamic>{
      'category': _$ExpenseCategoryEnumMap[instance.category]!,
      'amount': instance.amount,
      'count': instance.count,
    };

const _$ExpenseCategoryEnumMap = {
  ExpenseCategory.food: 'food',
  ExpenseCategory.stay: 'stay',
  ExpenseCategory.travel: 'travel',
  ExpenseCategory.activities: 'activities',
  ExpenseCategory.other: 'other',
};

PersonTotal _$PersonTotalFromJson(Map<String, dynamic> json) => PersonTotal(
  userId: json['userId'] as String,
  name: json['name'] as String? ?? 'Former member',
  paid: (json['paid'] as num).toInt(),
  share: (json['share'] as num).toInt(),
);

Map<String, dynamic> _$PersonTotalToJson(PersonTotal instance) =>
    <String, dynamic>{
      'userId': instance.userId,
      'name': instance.name,
      'paid': instance.paid,
      'share': instance.share,
    };

ReportSummary _$ReportSummaryFromJson(Map<String, dynamic> json) =>
    ReportSummary(
      totalSpent: (json['totalSpent'] as num).toInt(),
      byCategory: (json['byCategory'] as List<dynamic>)
          .map((e) => CategoryTotal.fromJson(e as Map<String, dynamic>))
          .toList(),
      byPerson: (json['byPerson'] as List<dynamic>)
          .map((e) => PersonTotal.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$ReportSummaryToJson(ReportSummary instance) =>
    <String, dynamic>{
      'totalSpent': instance.totalSpent,
      'byCategory': instance.byCategory.map((e) => e.toJson()).toList(),
      'byPerson': instance.byPerson.map((e) => e.toJson()).toList(),
    };
