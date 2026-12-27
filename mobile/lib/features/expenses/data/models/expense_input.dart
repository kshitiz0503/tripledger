import 'package:json_annotation/json_annotation.dart';

import '../../../../core/dates/json_dates.dart';
import 'expense.dart';

part 'expense_input.g.dart';

/// One person in a split that is being sent.
class SplitEntry {
  const SplitEntry(this.userId, {this.amount, this.basisPoints});

  factory SplitEntry.fromJson(Map<String, dynamic> json) => SplitEntry(
    json['userId'] as String,
    amount: json['amount'] as int?,
    basisPoints: json['percent'] == null
        ? null
        : ((json['percent'] as num) * 100).round(),
  );

  final String userId;

  /// Paise, for [SplitMethod.amount].
  final int? amount;

  /// Hundredths of a percent, for [SplitMethod.percent]: 33.33% is 3333.
  /// Kept whole so that money is never multiplied by a decimal.
  final int? basisPoints;

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'amount': ?amount,
    if (basisPoints != null) 'percent': basisPoints! / 100,
  };
}

class SplitInput {
  const SplitInput({required this.method, required this.participants});

  factory SplitInput.fromJson(Map<String, dynamic> json) => SplitInput(
    method: SplitMethod.values.byName(json['method'] as String),
    participants: [
      for (final entry in json['participants'] as List)
        SplitEntry.fromJson(entry as Map<String, dynamic>),
    ],
  );

  final SplitMethod method;
  final List<SplitEntry> participants;

  Map<String, dynamic> toJson() => {
    'method': method.name,
    'participants': [for (final entry in participants) entry.toJson()],
  };
}

/// Body of `POST /trips/:tripId/expenses`.
@JsonSerializable()
@UtcConverter()
class ExpenseInput {
  const ExpenseInput({
    required this.clientId,
    required this.description,
    required this.amount,
    required this.category,
    required this.paymentMethod,
    required this.paidBy,
    required this.attachmentIds,
    required this.recordedAt,
    required this.location,
    required this.split,
    this.currency = 'INR',
  });
  factory ExpenseInput.fromJson(Map<String, dynamic> json) =>
      _$ExpenseInputFromJson(json);

  final String clientId;
  final String description;
  final int amount;
  final String currency;
  final ExpenseCategory category;
  final PaymentMethod paymentMethod;
  final String paidBy;
  final List<String> attachmentIds;
  final DateTime recordedAt;
  final ExpenseLocation location;
  final SplitInput split;

  Map<String, dynamic> toJson() => _$ExpenseInputToJson(this);

  ExpenseInput withAttachments(List<String> ids) => ExpenseInput(
    clientId: clientId,
    description: description,
    amount: amount,
    currency: currency,
    category: category,
    paymentMethod: paymentMethod,
    paidBy: paidBy,
    attachmentIds: ids,
    recordedAt: recordedAt,
    location: location,
    split: split,
  );
}

/// Body of `PATCH /expenses/:expenseId`. Null means unchanged.
@JsonSerializable()
class ExpenseEdit {
  const ExpenseEdit({
    required this.version,
    this.description,
    this.amount,
    this.category,
    this.paymentMethod,
    this.paidBy,
    this.attachmentIds,
    this.split,
    this.reason,
  });
  factory ExpenseEdit.fromJson(Map<String, dynamic> json) =>
      _$ExpenseEditFromJson(json);

  final int version;
  final String? description;
  final int? amount;
  final ExpenseCategory? category;
  final PaymentMethod? paymentMethod;
  final String? paidBy;
  final List<String>? attachmentIds;
  final SplitInput? split;
  final String? reason;

  bool get isEmpty =>
      description == null &&
      amount == null &&
      category == null &&
      paymentMethod == null &&
      paidBy == null &&
      attachmentIds == null &&
      split == null;

  Map<String, dynamic> toJson() => _$ExpenseEditToJson(this);

  ExpenseEdit copyWith({int? version, List<String>? attachmentIds}) =>
      ExpenseEdit(
        version: version ?? this.version,
        description: description,
        amount: amount,
        category: category,
        paymentMethod: paymentMethod,
        paidBy: paidBy,
        attachmentIds: attachmentIds ?? this.attachmentIds,
        split: split,
        reason: reason,
      );
}

/// Body of the duplicate check.
@JsonSerializable(createFactory: false)
@UtcConverter()
class DuplicateCheck {
  const DuplicateCheck({
    required this.amount,
    required this.category,
    required this.recordedAt,
    this.latitude,
    this.longitude,
  });

  final int amount;
  final ExpenseCategory category;
  final DateTime recordedAt;
  final double? latitude;
  final double? longitude;

  Map<String, dynamic> toJson() => _$DuplicateCheckToJson(this);
}
