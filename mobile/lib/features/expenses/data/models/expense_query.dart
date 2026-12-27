import '../../../../core/dates/json_dates.dart';
import 'expense.dart';

/// Timeline search and filters. Also the key of the timeline's provider, so
/// two queries with the same values must be equal.
class ExpenseQuery {
  const ExpenseQuery({
    this.search = '',
    this.paidBy,
    this.addedBy,
    this.category,
    this.paymentMethod,
    this.status,
    this.from,
    this.to,
    this.editedOnly = false,
    this.includeDeleted = false,
  });

  final String search;
  final String? paidBy;
  final String? addedBy;
  final ExpenseCategory? category;
  final PaymentMethod? paymentMethod;
  final ExpenseStatus? status;
  final DateTime? from;
  final DateTime? to;
  final bool editedOnly;
  final bool includeDeleted;

  Map<String, String> toQueryParameters() => {
    if (search.isNotEmpty) 'search': search,
    'paidBy': ?paidBy,
    'addedBy': ?addedBy,
    'category': ?category?.name,
    'paymentMethod': ?paymentMethod?.name,
    'status': ?status?.name,
    if (from != null) 'from': const PlainDateConverter().toJson(from!),
    if (to != null) 'to': const PlainDateConverter().toJson(to!),
    if (editedOnly) 'edited': 'true',
    if (includeDeleted) 'deleted': 'include',
  };

  /// Filters chosen in the sheet. Search and status have their own controls.
  int get sheetFilterCount => [
    paidBy,
    addedBy,
    category,
    paymentMethod,
    from ?? to,
    if (editedOnly) true,
    if (includeDeleted) true,
  ].nonNulls.length;

  bool get isFiltered =>
      search.isNotEmpty || status != null || sheetFilterCount > 0;

  ExpenseQuery withSearch(String value) => _copy(search: value);
  ExpenseQuery withStatus(ExpenseStatus? value) =>
      _copy(status: value, keepStatus: false);

  ExpenseQuery _copy({
    String? search,
    ExpenseStatus? status,
    bool keepStatus = true,
  }) => ExpenseQuery(
    search: search ?? this.search,
    status: keepStatus ? this.status : status,
    paidBy: paidBy,
    addedBy: addedBy,
    category: category,
    paymentMethod: paymentMethod,
    from: from,
    to: to,
    editedOnly: editedOnly,
    includeDeleted: includeDeleted,
  );

  String get _key => toQueryParameters().toString();

  @override
  bool operator ==(Object other) => other is ExpenseQuery && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}
