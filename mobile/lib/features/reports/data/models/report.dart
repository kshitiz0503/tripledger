import 'package:json_annotation/json_annotation.dart';

import '../../../../core/models/name.dart';
import '../../../expenses/data/models/expense.dart';

part 'report.g.dart';

@JsonSerializable()
class CategoryTotal {
  const CategoryTotal({
    required this.category,
    required this.amount,
    required this.count,
  });
  factory CategoryTotal.fromJson(Map<String, dynamic> json) =>
      _$CategoryTotalFromJson(json);

  final ExpenseCategory category;
  final int amount;
  final int count;

  Map<String, dynamic> toJson() => _$CategoryTotalToJson(this);
}

@JsonSerializable()
class PersonTotal {
  const PersonTotal({
    required this.userId,
    required this.name,
    required this.paid,
    required this.share,
  });
  factory PersonTotal.fromJson(Map<String, dynamic> json) =>
      _$PersonTotalFromJson(json);

  final String userId;
  @JsonKey(defaultValue: formerMember)
  final String name;
  final int paid;
  final int share;

  Map<String, dynamic> toJson() => _$PersonTotalToJson(this);
}

@JsonSerializable()
class ReportSummary {
  const ReportSummary({
    required this.totalSpent,
    required this.byCategory,
    required this.byPerson,
  });
  factory ReportSummary.fromJson(Map<String, dynamic> json) =>
      _$ReportSummaryFromJson(json);

  final int totalSpent;
  final List<CategoryTotal> byCategory;
  final List<PersonTotal> byPerson;

  Map<String, dynamic> toJson() => _$ReportSummaryToJson(this);
}

enum ReportFormat {
  pdf('PDF', 'application/pdf'),
  xlsx(
    'Excel',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );

  const ReportFormat(this.label, this.mimeType);
  final String label;
  final String mimeType;
}
