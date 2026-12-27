import 'package:json_annotation/json_annotation.dart';

import '../../../../core/models/name.dart';
import '../../../../core/dates/json_dates.dart';
import '../../../../core/models/person_ref.dart';
import '../../../expenses/data/models/expense.dart';

part 'balances.g.dart';

@JsonSerializable()
class MemberBalance {
  const MemberBalance({
    required this.userId,
    required this.name,
    required this.paid,
    required this.share,
    required this.net,
  });
  factory MemberBalance.fromJson(Map<String, dynamic> json) =>
      _$MemberBalanceFromJson(json);

  final String userId;
  @JsonKey(defaultValue: formerMember)
  final String name;
  final int paid;
  final int share;

  /// Above 0: this person gets money back.
  final int net;

  Map<String, dynamic> toJson() => _$MemberBalanceToJson(this);
}

@JsonSerializable()
class Balances {
  const Balances({
    required this.currency,
    required this.totalSpent,
    required this.disputedCount,
    required this.members,
  });
  factory Balances.fromJson(Map<String, dynamic> json) =>
      _$BalancesFromJson(json);

  final String currency;
  final int totalSpent;
  final int disputedCount;
  final List<MemberBalance> members;

  Map<String, dynamic> toJson() => _$BalancesToJson(this);
}

/// One suggested repayment.
@JsonSerializable()
class Repayment {
  const Repayment({required this.from, required this.to, required this.amount});
  factory Repayment.fromJson(Map<String, dynamic> json) =>
      _$RepaymentFromJson(json);

  final PersonRef from;
  final PersonRef to;
  final int amount;

  Map<String, dynamic> toJson() => _$RepaymentToJson(this);
}

enum SettlementStatus { recorded, cancelled }

/// A repayment made outside the app.
@JsonSerializable()
@UtcConverter()
class Settlement {
  const Settlement({
    required this.id,
    required this.from,
    required this.to,
    required this.amount,
    required this.paymentMethod,
    required this.recordedBy,
    required this.status,
    required this.recordedAt,
    this.reference,
    this.cancelReason,
  });
  factory Settlement.fromJson(Map<String, dynamic> json) =>
      _$SettlementFromJson(json);

  final String id;
  final PersonRef from;
  final PersonRef to;
  final int amount;
  final PaymentMethod paymentMethod;
  final String? reference;

  /// Why it was cancelled. The server keeps this but does not send it yet: see
  /// docs/API_GAPS.md.
  final String? cancelReason;
  final PersonRef recordedBy;
  final SettlementStatus status;
  final DateTime recordedAt;

  bool get isCancelled => status == SettlementStatus.cancelled;

  Map<String, dynamic> toJson() => _$SettlementToJson(this);

  Settlement cancelled(String reason) => Settlement(
    id: id,
    from: from,
    to: to,
    amount: amount,
    paymentMethod: paymentMethod,
    reference: reference,
    recordedBy: recordedBy,
    cancelReason: reason,
    status: SettlementStatus.cancelled,
    recordedAt: recordedAt,
  );
}

/// Body of `POST /trips/:tripId/settlements`.
@JsonSerializable(createFactory: false)
class SettlementInput {
  const SettlementInput({
    required this.clientId,
    required this.from,
    required this.to,
    required this.amount,
    required this.paymentMethod,
    this.reference,
  });

  final String clientId;
  final String from;
  final String to;
  final int amount;
  final PaymentMethod paymentMethod;
  final String? reference;

  Map<String, dynamic> toJson() => _$SettlementInputToJson(this);
}
