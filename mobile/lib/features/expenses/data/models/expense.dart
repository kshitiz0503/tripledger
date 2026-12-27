import 'package:json_annotation/json_annotation.dart';

import '../../../../core/models/name.dart';
import '../../../../core/dates/json_dates.dart';
import '../../../../core/models/person_ref.dart';

part 'expense.g.dart';

enum ExpenseCategory { food, stay, travel, activities, other }

enum PaymentMethod { upi, cash, card }

enum SplitMethod { equal, amount, percent }

enum ExpenseStatus { pending, confirmed, disputed, recorded }

enum PhotoSource { camera, gallery }

enum LocationSource { gps, manual, none }

@JsonSerializable()
class ExpenseLocation {
  const ExpenseLocation({
    required this.source,
    this.latitude,
    this.longitude,
    this.accuracyM,
    this.address,
  });
  const ExpenseLocation.none() : this(source: LocationSource.none);
  factory ExpenseLocation.fromJson(Map<String, dynamic> json) =>
      _$ExpenseLocationFromJson(json);

  final LocationSource source;
  final double? latitude;
  final double? longitude;
  final double? accuracyM;
  final String? address;

  bool get hasGps => latitude != null && longitude != null;

  Map<String, dynamic> toJson() => _$ExpenseLocationToJson(this);
}

@JsonSerializable()
class AttachmentRef {
  const AttachmentRef({required this.id, required this.source});
  factory AttachmentRef.fromJson(Map<String, dynamic> json) =>
      _$AttachmentRefFromJson(json);

  final String id;
  final PhotoSource source;

  Map<String, dynamic> toJson() => _$AttachmentRefToJson(this);
}

@JsonSerializable()
class SplitShare {
  const SplitShare({
    required this.userId,
    required this.name,
    required this.share,
  });
  factory SplitShare.fromJson(Map<String, dynamic> json) =>
      _$SplitShareFromJson(json);

  final String userId;
  @JsonKey(defaultValue: formerMember)
  final String name;
  final int share;

  Map<String, dynamic> toJson() => _$SplitShareToJson(this);
}

@JsonSerializable()
class ExpenseSplit {
  const ExpenseSplit({required this.method, required this.participants});
  factory ExpenseSplit.fromJson(Map<String, dynamic> json) =>
      _$ExpenseSplitFromJson(json);

  final SplitMethod method;
  final List<SplitShare> participants;

  Map<String, dynamic> toJson() => _$ExpenseSplitToJson(this);
}

@JsonSerializable()
@UtcConverter()
class Expense {
  const Expense({
    required this.id,
    required this.tripId,
    required this.clientId,
    required this.description,
    required this.amount,
    required this.currency,
    required this.category,
    required this.paymentMethod,
    required this.paidBy,
    required this.addedBy,
    required this.status,
    required this.isEdited,
    required this.version,
    required this.attachments,
    required this.location,
    required this.split,
    required this.recordedAt,
    required this.serverCreatedAt,
    this.deletedAt,
  });
  factory Expense.fromJson(Map<String, dynamic> json) =>
      _$ExpenseFromJson(json);

  final String id;
  final String tripId;
  final String clientId;
  final String description;

  /// Paise.
  final int amount;
  final String currency;
  final ExpenseCategory category;
  final PaymentMethod paymentMethod;
  final PersonRef paidBy;
  final PersonRef addedBy;
  final ExpenseStatus status;
  final bool isEdited;
  final int version;
  final List<AttachmentRef> attachments;
  final ExpenseLocation location;
  final ExpenseSplit split;
  final DateTime recordedAt;
  final DateTime serverCreatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  Map<String, dynamic> toJson() => _$ExpenseToJson(this);

  Expense copyWith({
    String? description,
    int? amount,
    ExpenseCategory? category,
    PaymentMethod? paymentMethod,
    PersonRef? paidBy,
    ExpenseStatus? status,
    bool? isEdited,
    int? version,
    List<AttachmentRef>? attachments,
    ExpenseLocation? location,
    ExpenseSplit? split,
    DateTime? deletedAt,
  }) => Expense(
    id: id,
    tripId: tripId,
    clientId: clientId,
    description: description ?? this.description,
    amount: amount ?? this.amount,
    currency: currency,
    category: category ?? this.category,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    paidBy: paidBy ?? this.paidBy,
    addedBy: addedBy,
    status: status ?? this.status,
    isEdited: isEdited ?? this.isEdited,
    version: version ?? this.version,
    attachments: attachments ?? this.attachments,
    location: location ?? this.location,
    split: split ?? this.split,
    recordedAt: recordedAt,
    serverCreatedAt: serverCreatedAt,
    deletedAt: deletedAt ?? this.deletedAt,
  );
}
