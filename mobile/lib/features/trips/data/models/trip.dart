import 'package:json_annotation/json_annotation.dart';

import '../../../../core/dates/json_dates.dart';
import '../../../../core/models/cover_photo.dart';
import '../../../expenses/data/models/expense.dart';
import '../../../members/data/models/member.dart';

part 'trip.g.dart';

enum TripStatus { active, past, archived }

/// A row of `GET /trips`.
@JsonSerializable()
@PlainDateConverter()
class TripSummary {
  const TripSummary({
    required this.id,
    required this.name,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.memberCount,
    required this.expenseCount,
    required this.totalSpent,
    this.cover,
  });
  factory TripSummary.fromJson(Map<String, dynamic> json) =>
      _$TripSummaryFromJson(json);

  final String id;
  final String name;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final TripStatus status;
  final int memberCount;
  final int expenseCount;
  final int totalSpent;

  /// Null when nobody has chosen a photo.
  final CoverPhoto? cover;

  Map<String, dynamic> toJson() => _$TripSummaryToJson(this);
}

/// `GET /trips/:tripId`.
@JsonSerializable()
@PlainDateConverter()
class TripDetail extends TripSummary {
  const TripDetail({
    required super.id,
    required super.name,
    required super.destination,
    required super.startDate,
    required super.endDate,
    required super.status,
    required super.memberCount,
    required super.expenseCount,
    required super.totalSpent,
    required this.currency,
    required this.requirePayerConfirmation,
    required this.myRole,
    required this.myNet,
    required this.members,
    required this.latestExpenses,
    this.muted = false,
    super.cover,
  });
  factory TripDetail.fromJson(Map<String, dynamic> json) =>
      _$TripDetailFromJson(json);

  final String currency;
  final bool requirePayerConfirmation;
  final MemberRole myRole;
  final int myNet;
  final List<Member> members;
  final List<Expense> latestExpenses;

  /// The reader's own setting: only important notifications from this trip.
  final bool muted;

  bool get isAdmin => myRole == MemberRole.admin;
  bool get isArchived => status == TripStatus.archived;
  List<Member> get activeMembers => [
    for (final member in members)
      if (member.isActive) member,
  ];

  @override
  Map<String, dynamic> toJson() => _$TripDetailToJson(this);
}

/// Body of `POST /trips`, and of `PATCH /trips/:tripId`.
@JsonSerializable(createFactory: false)
@PlainDateConverter()
class TripInput {
  const TripInput({
    required this.name,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.requirePayerConfirmation,
    this.currency,
  });

  final String name;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final bool requirePayerConfirmation;

  /// Sent when creating. It cannot change once the trip has expenses.
  final String? currency;

  Map<String, dynamic> toJson() => _$TripInputToJson(this);
}
