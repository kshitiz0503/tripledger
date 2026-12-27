import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_version.dart';
import '../data/expense_repository.dart';
import '../data/models/attachment.dart';
import '../data/models/expense.dart';
import '../data/models/expense_input.dart';
import '../data/models/history_entry.dart';

/// Photos already uploaded, by their path on this phone. Kept between tries so
/// that a retry does not upload the same photo again.
typedef UploadedPhotos = Map<String, String>;

/// Everything that changes an expense.
class ExpenseActions {
  ExpenseActions(this._ref);

  final Ref _ref;

  ExpenseRepository get _repository => _ref.read(expenseRepositoryProvider);
  void _changed() => _ref.read(dataVersionProvider.notifier).changed();

  Future<List<Expense>> findDuplicates(String tripId, DuplicateCheck check) =>
      _repository.checkDuplicates(tripId, check);

  Future<List<String>> upload(
    String tripId,
    List<LocalPhoto> photos,
    UploadedPhotos uploaded, {
    void Function(int done)? onProgress,
  }) async {
    for (final (i, photo) in photos.indexed) {
      onProgress?.call(i);
      uploaded[photo.path] ??= (await _repository.uploadPhoto(
        tripId,
        photo,
      )).id;
    }
    return [for (final photo in photos) uploaded[photo.path]!];
  }

  Future<Expense> create(String tripId, ExpenseInput input) async {
    final expense = await _repository.create(tripId, input);
    _changed();
    return expense;
  }

  Future<Expense> edit(String expenseId, ExpenseEdit edit) async {
    final expense = await _repository.edit(expenseId, edit);
    _changed();
    return expense;
  }

  Future<void> delete(String expenseId, String reason) async {
    await _repository.delete(expenseId, reason: reason);
    _changed();
  }

  Future<void> confirm(String expenseId) async {
    await _repository.confirm(expenseId);
    _changed();
  }

  Future<void> dispute(
    String expenseId,
    DisputeReason reason,
    String comment,
  ) async {
    final text = comment.trim();
    await _repository.dispute(
      expenseId,
      reason,
      comment: text.isEmpty ? null : text,
    );
    _changed();
  }

  Future<void> comment(String expenseId, String text) async {
    await _repository.comment(expenseId, text);
    _changed();
  }
}

final expenseActionsProvider = Provider<ExpenseActions>(ExpenseActions.new);
