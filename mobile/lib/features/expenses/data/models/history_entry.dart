import 'package:json_annotation/json_annotation.dart';

import '../../../../core/dates/json_dates.dart';
import '../../../../core/models/person_ref.dart';

part 'history_entry.g.dart';

enum HistoryAction { created, edited, confirmed, disputed, commented, deleted }

enum DisputeReason {
  wrongAmount('wrong_amount'),
  notPayer('not_payer'),
  duplicate('duplicate'),
  other('other');

  const DisputeReason(this.wire);

  /// The code the API uses.
  final String wire;
}

@JsonSerializable()
class FieldChange {
  const FieldChange({required this.field, this.from, this.to});
  factory FieldChange.fromJson(Map<String, dynamic> json) =>
      _$FieldChangeFromJson(json);

  final String field;
  final Object? from;
  final Object? to;

  Map<String, dynamic> toJson() => _$FieldChangeToJson(this);
}

@JsonSerializable()
@UtcConverter()
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.action,
    required this.actor,
    required this.createdAt,
    this.changes = const [],
    this.reason,
    this.comment,
  });
  factory HistoryEntry.fromJson(Map<String, dynamic> json) =>
      _$HistoryEntryFromJson(json);

  final String id;
  final HistoryAction action;
  final PersonRef actor;
  final List<FieldChange> changes;

  /// The reason for an edit or deletion, or a dispute's reason code.
  final String? reason;

  /// Text of a comment, confirmation or dispute. API.md does not define where
  /// this text is returned: see docs/API_GAPS.md.
  final String? comment;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => _$HistoryEntryToJson(this);
}
