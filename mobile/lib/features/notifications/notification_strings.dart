import '../../core/money/money_format.dart';
import 'data/models/app_notification.dart';

abstract final class NotificationStrings {
  static const title = 'Notifications';
  static const loading = 'Loading notifications';
  static const error = 'Could not load the notifications';
  static const emptyTitle = 'You are up to date';
  static const emptyMessage =
      'New expenses, confirmations and repayments will be listed here.';
  static const markAllRead = 'Mark all as read';
  static const unread = 'New';

  static String titleOf(AppNotification item) => switch (item.type) {
    _ when item.data.needsConfirmation => 'Your confirmation is needed',
    NotificationType.expenseAdded => 'Expense added',
    NotificationType.expenseEdited => 'Expense changed',
    NotificationType.expenseConfirmed => 'Payment confirmed',
    NotificationType.expenseDisputed => 'Expense disputed',
    NotificationType.expenseCommented => 'New comment',
    NotificationType.expenseDeleted => 'Expense deleted',
    NotificationType.settlementRecorded => 'Repayment recorded',
    NotificationType.settlementCancelled => 'Repayment cancelled',
    NotificationType.memberAdded => 'Added to a trip',
    NotificationType.memberJoined => 'Someone joined',
    NotificationType.memberLeft => 'Someone left',
    NotificationType.memberPromoted => 'You are now an admin',
    NotificationType.memberRemoved => 'Removed from a trip',
    NotificationType.tripArchived => 'Trip archived',
    NotificationType.unknown => 'Update',
  };

  static String messageOf(AppNotification item) {
    final who = item.actor.name;
    final trip = item.tripName;
    final data = item.data;
    final what = data.description ?? 'an expense';
    final money = data.amount == null ? null : formatPaise(data.amount!);
    final priced = money == null ? what : '$what, $money';
    final repayment = money == null ? 'a repayment' : 'a $money repayment';
    return switch (item.type) {
      NotificationType.expenseAdded when data.needsConfirmation =>
        '$who recorded $priced, as paid by you. Is this right?',
      NotificationType.expenseAdded =>
        '$who added $priced.${data.isPayer ? ' You are down as the payer.' : ''}'
            ' ${_share(data.share)}',
      NotificationType.expenseEdited when data.needsConfirmation =>
        '$who changed $priced. It is now down as paid by you. Is this right?',
      NotificationType.expenseEdited =>
        '$who changed $priced. ${_share(data.share)}',
      NotificationType.expenseConfirmed => '$who confirmed $priced.',
      NotificationType.expenseDisputed =>
        '$who disputed $priced${_dispute(data.reason)}.',
      NotificationType.expenseCommented => '$who commented on $what.',
      NotificationType.expenseDeleted => '$who deleted $priced.',
      NotificationType.settlementRecorded => '$who recorded $repayment.',
      NotificationType.settlementCancelled => '$who cancelled $repayment.',
      NotificationType.memberAdded => '$who added you to $trip.',
      NotificationType.memberJoined => '$who joined $trip.',
      NotificationType.memberLeft => '$who left $trip.',
      NotificationType.memberPromoted => '$who made you an admin of $trip.',
      NotificationType.memberRemoved => '$who removed you from $trip.',
      NotificationType.tripArchived =>
        '$who archived $trip. It is now read only.',
      NotificationType.unknown => item.message,
    };
  }

  static String _share(int? share) => share == null
      ? 'You are not in this split.'
      : 'Your share is ${formatPaise(share)}.';

  static String _dispute(String? reason) => switch (reason) {
    'wrong_amount' => ': wrong amount',
    'not_payer' => ': wrong payer',
    'duplicate' => ': added twice',
    _ => '',
  };
}
