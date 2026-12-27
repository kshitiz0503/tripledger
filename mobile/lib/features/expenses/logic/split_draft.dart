import '../../../core/errors/app_exception.dart';
import '../data/models/expense.dart';
import '../data/models/expense_input.dart';
import 'split_calculator.dart';

/// The split being edited. Everyone keeps their order in the trip, so spare
/// paise go to the same people as on the server.
class SplitDraft {
  const SplitDraft({
    required this.people,
    required this.included,
    this.method = SplitMethod.equal,
    this.amounts = const {},
    this.basisPoints = const {},
  });

  SplitDraft.everyone(List<String> people)
    : this(people: people, included: people.toSet());

  /// The split of a saved expense. The API returns shares but not percents, so
  /// percents are worked out from the shares.
  factory SplitDraft.fromExpense(Expense expense, List<String> people) {
    final saved = expense.split.participants;
    final ids = [for (final p in saved) p.userId];
    final points = scaleShares(totalBasisPoints, [
      for (final p in saved) p.share,
    ], expense.amount);
    return SplitDraft(
      people: {...ids, ...people}.toList(),
      included: ids.toSet(),
      method: expense.split.method,
      amounts: {for (final p in saved) p.userId: p.share},
      basisPoints: {for (final (i, id) in ids.indexed) id: points[i]},
    );
  }

  final List<String> people;
  final Set<String> included;
  final SplitMethod method;

  /// Paise by user id, for [SplitMethod.amount].
  final Map<String, int> amounts;

  /// Hundredths of a percent by user id, for [SplitMethod.percent].
  final Map<String, int> basisPoints;

  List<String> get order => [
    for (final id in people)
      if (included.contains(id)) id,
  ];

  SplitDraft copyWith({
    Set<String>? included,
    SplitMethod? method,
    Map<String, int>? amounts,
    Map<String, int>? basisPoints,
  }) => SplitDraft(
    people: people,
    included: included ?? this.included,
    method: method ?? this.method,
    amounts: amounts ?? this.amounts,
    basisPoints: basisPoints ?? this.basisPoints,
  );

  /// Changes the method. Amounts and percents start from an equal split.
  SplitDraft withMethod(SplitMethod method, int total) {
    final count = order.length;
    if (count == 0 || method == SplitMethod.equal) {
      return copyWith(method: method);
    }
    Map<String, int> equal(int whole) {
      final shares = calculateShares(
        whole,
        SplitInput(
          method: SplitMethod.equal,
          participants: [for (final id in order) SplitEntry(id)],
        ),
      );
      return {for (final (i, id) in order.indexed) id: shares[i]};
    }

    return method == SplitMethod.amount
        ? copyWith(method: method, amounts: equal(total))
        : copyWith(method: method, basisPoints: equal(totalBasisPoints));
  }

  SplitDraft toggle(String userId) => copyWith(
    included: included.contains(userId)
        ? included.difference({userId})
        : {...included, userId},
  );

  SplitInput toInput() => SplitInput(
    method: method,
    participants: [
      for (final id in order)
        switch (method) {
          SplitMethod.equal => SplitEntry(id),
          SplitMethod.amount => SplitEntry(id, amount: amounts[id] ?? 0),
          SplitMethod.percent => SplitEntry(
            id,
            basisPoints: basisPoints[id] ?? 0,
          ),
        },
    ],
  );

  /// Total paise or hundredths of a percent given out so far.
  int get allocated {
    final values = method == SplitMethod.percent ? basisPoints : amounts;
    return order.fold(0, (sum, id) => sum + (values[id] ?? 0));
  }

  /// Shares by user id, or null while they do not add up.
  Map<String, int>? shares(int total) {
    try {
      final shares = calculateShares(total, toInput());
      return {for (final (i, id) in order.indexed) id: shares[i]};
    } on AppException {
      return null;
    }
  }

  /// What is wrong with the split, or null.
  String? problem(int total) {
    try {
      calculateShares(total, toInput());
      return null;
    } on AppException catch (error) {
      return error.message;
    }
  }
}
