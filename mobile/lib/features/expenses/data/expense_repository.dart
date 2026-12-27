import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/paged.dart';
import 'models/attachment.dart';
import 'models/expense.dart';
import 'models/expense_input.dart';
import 'models/expense_query.dart';
import 'models/history_entry.dart';

abstract interface class ExpenseRepository {
  Future<Attachment> uploadPhoto(String tripId, LocalPhoto photo);
  Future<PhotoLink> photoLink(String attachmentId);

  /// Safe to repeat: the same `clientId` returns the first expense again.
  Future<Expense> create(String tripId, ExpenseInput input);
  Future<Paged<Expense>> list(
    String tripId,
    ExpenseQuery query, {
    int page = 1,
    int limit = 20,
  });
  Future<Expense> detail(String expenseId);
  Future<Expense> edit(String expenseId, ExpenseEdit edit);
  Future<void> delete(String expenseId, {required String reason});
  Future<List<Expense>> checkDuplicates(String tripId, DuplicateCheck check);
  Future<Expense> confirm(String expenseId, {String? comment});
  Future<Expense> dispute(
    String expenseId,
    DisputeReason reason, {
    String? comment,
  });
  Future<void> comment(String expenseId, String text);
  Future<List<HistoryEntry>> history(String expenseId);
  Future<PlaceName> reverseGeocode(double latitude, double longitude);
}

/// Set in `app/data_source.dart`.
final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => throw UnimplementedError(),
);
