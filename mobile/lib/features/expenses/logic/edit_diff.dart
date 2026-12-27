import 'package:flutter/foundation.dart';

import '../data/models/expense.dart';
import '../data/models/expense_input.dart';
import 'expense_form_data.dart';
import 'split_draft.dart';

/// The amount or payer changed, so the API wants a reason.
bool needsReason(Expense old, ExpenseFormData form) =>
    form.amount != old.amount || form.payerId != old.paidBy.id;

/// Only what changed. New photos are added to `attachmentIds` once uploaded.
ExpenseEdit buildEdit(Expense old, ExpenseFormData form, {String? reason}) {
  T? changed<T>(T before, T? after) => after == before ? null : after;

  final saved = [
    for (final photo in form.photos)
      if (photo.attachment != null) photo.attachment!.id,
  ];
  final photosChanged =
      form.photos.any((photo) => photo.local != null) ||
      !listEquals(saved, [for (final a in old.attachments) a.id]);

  return ExpenseEdit(
    version: old.version,
    description: changed(old.description, form.description.trim()),
    amount: changed(old.amount, form.amount),
    category: changed(old.category, form.category),
    paymentMethod: changed(old.paymentMethod, form.paymentMethod),
    paidBy: changed(old.paidBy.id, form.payerId),
    attachmentIds: photosChanged ? saved : null,
    split: _splitChanged(old, form) ? form.split.toInput() : null,
    reason: needsReason(old, form) ? reason?.trim() : null,
  );
}

bool _splitChanged(Expense old, ExpenseFormData form) {
  final before = SplitDraft.fromExpense(old, form.split.people);
  final after = form.split;
  if (before.method != after.method || !listEquals(before.order, after.order)) {
    return true;
  }
  return switch (after.method) {
    // The server works out an equal split again by itself.
    SplitMethod.equal => false,
    SplitMethod.amount => !mapEquals(
      before.shares(old.amount),
      after.shares(form.amount!),
    ),
    // Sent with a new amount too, so that the exact percents are used.
    SplitMethod.percent =>
      form.amount != old.amount ||
          !mapEquals(before.basisPoints, after.basisPoints),
  };
}
