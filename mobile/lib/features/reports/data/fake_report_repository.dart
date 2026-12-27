import 'dart:typed_data';

import '../../../dev/fake_report_files.dart';
import '../../../dev/fake_store.dart';
import '../../expenses/data/models/expense.dart';
import 'models/report.dart';
import 'report_repository.dart';

class FakeReportRepository implements ReportRepository {
  FakeReportRepository(this._store);

  final FakeStore _store;

  ReportSummary _summary(String tripId) {
    _store.access(tripId);
    final expenses = _store.expensesOf(tripId);
    final byCategory = <ExpenseCategory, List<Expense>>{};
    for (final expense in expenses) {
      byCategory.putIfAbsent(expense.category, () => []).add(expense);
    }
    int total(List<Expense> list) => list.fold(0, (sum, e) => sum + e.amount);
    return ReportSummary(
      totalSpent: total(expenses),
      byCategory: [
        for (final MapEntry(key: category, value: list) in byCategory.entries)
          CategoryTotal(
            category: category,
            amount: total(list),
            count: list.length,
          ),
      ]..sort((a, b) => b.amount.compareTo(a.amount)),
      byPerson: [
        for (final balance in _store.balancesOf(tripId))
          PersonTotal(
            userId: balance.userId,
            name: balance.name,
            paid: balance.paid,
            share: balance.share,
          ),
      ],
    );
  }

  @override
  Future<ReportSummary> summary(String tripId) =>
      _store.run(() => _summary(tripId));

  @override
  Future<Uint8List> export(String tripId, ReportFormat format) =>
      _store.run(() {
        final summary = _summary(tripId);
        final rows = reportRows(
          _store.trip(tripId).input.name,
          summary,
          _store.expensesOf(tripId),
        );
        return format == ReportFormat.pdf ? buildPdf(rows) : buildXlsx(rows);
      });
}
