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

  static String titleOf(NotificationType type) => switch (type) {
    NotificationType.expenseAdded => 'Expense added',
    NotificationType.confirmationRequested => 'Your confirmation is needed',
    NotificationType.expenseConfirmed => 'Payment confirmed',
    NotificationType.expenseDisputed => 'Expense disputed',
    NotificationType.expenseEdited => 'Expense edited',
    NotificationType.expenseDeleted => 'Expense deleted',
    NotificationType.expenseCommented => 'New comment',
    NotificationType.settlementRecorded => 'Repayment recorded',
    NotificationType.memberJoined => 'Someone joined',
    NotificationType.unknown => 'Update',
  };
}
