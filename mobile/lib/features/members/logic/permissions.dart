import '../../balances/data/models/balances.dart';
import '../../expenses/data/models/expense.dart';

/// The permissions table in API.md. Screens hide what these do not allow.
class TripPermissions {
  const TripPermissions({
    required this.userId,
    required this.isAdmin,
    this.isActive = true,
    this.isArchived = false,
  });

  final String userId;
  final bool isAdmin;

  /// People who left, and archived trips, are read only.
  final bool isActive;
  final bool isArchived;

  bool get canWrite => isActive && !isArchived;
  bool get canAddExpense => canWrite;
  bool get canComment => canWrite;
  bool get canManageTrip => canWrite && isAdmin;

  bool _open(Expense e) => canWrite && !e.isDeleted;

  /// The recorder, the payer or an admin.
  bool canEdit(Expense e) =>
      _open(e) && (isAdmin || e.addedBy.id == userId || e.paidBy.id == userId);

  bool canDelete(Expense e) => canEdit(e);

  /// Only the payer, and only while there is something to confirm.
  bool canConfirm(Expense e) =>
      _open(e) &&
      e.paidBy.id == userId &&
      (e.status == ExpenseStatus.pending || e.status == ExpenseStatus.disputed);

  /// The payer, anyone in the split, or an admin.
  bool canDispute(Expense e) =>
      _open(e) &&
      e.status != ExpenseStatus.disputed &&
      (isAdmin ||
          e.paidBy.id == userId ||
          e.split.participants.any((p) => p.userId == userId));

  /// The person paying, the person receiving, or an admin.
  bool canRecordRepayment({required String from, required String to}) =>
      canWrite && (isAdmin || from == userId || to == userId);

  bool canCancelRepayment(Settlement s) =>
      canWrite && !s.isCancelled && (isAdmin || s.recordedBy.id == userId);
}
