import '../../../core/money/money_format.dart';
import '../data/models/expense.dart';
import '../data/models/history_entry.dart';
import '../timeline_strings.dart';
import 'expense_labels.dart';

extension DisputeReasonLabel on DisputeReason {
  String get label => switch (this) {
    DisputeReason.wrongAmount => TimelineStrings.wrongAmount,
    DisputeReason.notPayer => TimelineStrings.notPayer,
    DisputeReason.duplicate => TimelineStrings.duplicate,
    DisputeReason.other => TimelineStrings.other,
  };
}

extension HistoryLabels on HistoryEntry {
  /// A dispute's reason is a code. Other reasons were typed by a person.
  String? get reasonLabel => action == HistoryAction.disputed
      ? DisputeReason.values
                .where((r) => r.wire == reason)
                .firstOrNull
                ?.label ??
            reason
      : reason;

  String get sentence => switch (action) {
    HistoryAction.created => TimelineStrings.created,
    HistoryAction.edited => TimelineStrings.didEdit,
    HistoryAction.confirmed => TimelineStrings.didConfirm,
    HistoryAction.disputed => TimelineStrings.didDispute,
    HistoryAction.commented => TimelineStrings.didComment,
    HistoryAction.deleted => TimelineStrings.didDelete,
  };
}

extension FieldChangeLabels on FieldChange {
  static const _names = {
    'amount': 'Amount',
    'paidBy': 'Paid by',
    'description': 'Description',
    'category': 'Category',
    'paymentMethod': 'Paid with',
    'split': 'Split',
    'attachmentIds': 'Photos',
    'status': 'Status',
  };

  String get fieldLabel => _names[field] ?? field;

  /// [people] turns the user ids in a payer change into names.
  String show(Object? value, Map<String, String> people) {
    if (value == null) return '–';
    T? named<T extends Enum>(List<T> values) =>
        values.where((v) => v.name == value).firstOrNull;
    return switch (field) {
      // The server sends the list of photo ids.
      'attachmentIds' when value is List => '${value.length}',
      'amount' when value is int => formatPaise(value),
      'paidBy' => people[value] ?? '$value',
      'category' => named(ExpenseCategory.values)?.label ?? '$value',
      'paymentMethod' => named(PaymentMethod.values)?.label ?? '$value',
      'status' => named(ExpenseStatus.values)?.kind.label ?? '$value',
      'split' => switch (named(SplitMethod.values)) {
        SplitMethod.equal => 'Equal',
        SplitMethod.amount => 'By amount',
        SplitMethod.percent => 'By percent',
        null => '$value',
      },
      _ => '$value',
    };
  }
}
