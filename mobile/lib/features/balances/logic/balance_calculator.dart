import 'dart:math';

import '../../../core/models/person_ref.dart';
import '../../expenses/data/models/expense.dart';
import '../data/models/balances.dart';

/// `net = paid - share + repayments sent - repayments received`.
///
/// Deleted expenses and cancelled repayments do not count.
List<MemberBalance> calculateBalances({
  required List<PersonRef> people,
  required Iterable<Expense> expenses,
  required Iterable<Settlement> settlements,
}) {
  final paid = <String, int>{};
  final share = <String, int>{};
  final repaid = <String, int>{};
  void add(Map<String, int> totals, String id, int amount) =>
      totals[id] = (totals[id] ?? 0) + amount;

  for (final expense in expenses.where((e) => !e.isDeleted)) {
    add(paid, expense.paidBy.id, expense.amount);
    for (final person in expense.split.participants) {
      add(share, person.userId, person.share);
    }
  }
  for (final settlement in settlements.where((s) => !s.isCancelled)) {
    add(repaid, settlement.from.id, settlement.amount);
    add(repaid, settlement.to.id, -settlement.amount);
  }
  return [
    for (final person in people)
      MemberBalance(
        userId: person.id,
        name: person.name,
        paid: paid[person.id] ?? 0,
        share: share[person.id] ?? 0,
        net:
            (paid[person.id] ?? 0) -
            (share[person.id] ?? 0) +
            (repaid[person.id] ?? 0),
      ),
  ];
}

/// Suggested repayments: the largest debt pays the largest credit first.
///
/// Both lists are sorted once. Sorting again after each repayment would give a
/// different plan from the server's.
List<Repayment> planRepayments(List<MemberBalance> balances) {
  int bySize(MemberBalance a, MemberBalance b) {
    final size = b.net.abs().compareTo(a.net.abs());
    return size != 0 ? size : a.userId.compareTo(b.userId);
  }

  final creditors = balances.where((b) => b.net > 0).toList()..sort(bySize);
  final debtors = balances.where((b) => b.net < 0).toList()..sort(bySize);
  final credit = [for (final c in creditors) c.net];
  final debt = [for (final d in debtors) -d.net];

  final plan = <Repayment>[];
  var c = 0;
  var d = 0;
  while (c < creditors.length && d < debtors.length) {
    final amount = min(credit[c], debt[d]);
    plan.add(
      Repayment(
        from: PersonRef(id: debtors[d].userId, name: debtors[d].name),
        to: PersonRef(id: creditors[c].userId, name: creditors[c].name),
        amount: amount,
      ),
    );
    credit[c] -= amount;
    debt[d] -= amount;
    if (credit[c] == 0) c++;
    if (debt[d] == 0) d++;
  }
  return plan;
}
