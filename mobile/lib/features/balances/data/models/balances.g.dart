// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'balances.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberBalance _$MemberBalanceFromJson(Map<String, dynamic> json) =>
    MemberBalance(
      userId: json['userId'] as String,
      name: json['name'] as String? ?? 'Former member',
      paid: (json['paid'] as num).toInt(),
      share: (json['share'] as num).toInt(),
      net: (json['net'] as num).toInt(),
    );

Map<String, dynamic> _$MemberBalanceToJson(MemberBalance instance) =>
    <String, dynamic>{
      'userId': instance.userId,
      'name': instance.name,
      'paid': instance.paid,
      'share': instance.share,
      'net': instance.net,
    };

Balances _$BalancesFromJson(Map<String, dynamic> json) => Balances(
  currency: json['currency'] as String,
  totalSpent: (json['totalSpent'] as num).toInt(),
  disputedCount: (json['disputedCount'] as num).toInt(),
  members: (json['members'] as List<dynamic>)
      .map((e) => MemberBalance.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$BalancesToJson(Balances instance) => <String, dynamic>{
  'currency': instance.currency,
  'totalSpent': instance.totalSpent,
  'disputedCount': instance.disputedCount,
  'members': instance.members.map((e) => e.toJson()).toList(),
};

Repayment _$RepaymentFromJson(Map<String, dynamic> json) => Repayment(
  from: PersonRef.fromJson(json['from'] as Map<String, dynamic>),
  to: PersonRef.fromJson(json['to'] as Map<String, dynamic>),
  amount: (json['amount'] as num).toInt(),
);

Map<String, dynamic> _$RepaymentToJson(Repayment instance) => <String, dynamic>{
  'from': instance.from.toJson(),
  'to': instance.to.toJson(),
  'amount': instance.amount,
};

Settlement _$SettlementFromJson(Map<String, dynamic> json) => Settlement(
  id: json['id'] as String,
  from: PersonRef.fromJson(json['from'] as Map<String, dynamic>),
  to: PersonRef.fromJson(json['to'] as Map<String, dynamic>),
  amount: (json['amount'] as num).toInt(),
  paymentMethod: $enumDecode(_$PaymentMethodEnumMap, json['paymentMethod']),
  recordedBy: PersonRef.fromJson(json['recordedBy'] as Map<String, dynamic>),
  status: $enumDecode(_$SettlementStatusEnumMap, json['status']),
  recordedAt: const UtcConverter().fromJson(json['recordedAt'] as String),
  reference: json['reference'] as String?,
  cancelReason: json['cancelReason'] as String?,
);

Map<String, dynamic> _$SettlementToJson(Settlement instance) =>
    <String, dynamic>{
      'id': instance.id,
      'from': instance.from.toJson(),
      'to': instance.to.toJson(),
      'amount': instance.amount,
      'paymentMethod': _$PaymentMethodEnumMap[instance.paymentMethod]!,
      'reference': ?instance.reference,
      'cancelReason': ?instance.cancelReason,
      'recordedBy': instance.recordedBy.toJson(),
      'status': _$SettlementStatusEnumMap[instance.status]!,
      'recordedAt': const UtcConverter().toJson(instance.recordedAt),
    };

const _$PaymentMethodEnumMap = {
  PaymentMethod.upi: 'upi',
  PaymentMethod.cash: 'cash',
  PaymentMethod.card: 'card',
};

const _$SettlementStatusEnumMap = {
  SettlementStatus.recorded: 'recorded',
  SettlementStatus.cancelled: 'cancelled',
};

Map<String, dynamic> _$SettlementInputToJson(SettlementInput instance) =>
    <String, dynamic>{
      'clientId': instance.clientId,
      'from': instance.from,
      'to': instance.to,
      'amount': instance.amount,
      'paymentMethod': _$PaymentMethodEnumMap[instance.paymentMethod]!,
      'reference': ?instance.reference,
    };
