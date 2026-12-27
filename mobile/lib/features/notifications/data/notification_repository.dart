import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/app_notification.dart';

abstract interface class NotificationRepository {
  Future<NotificationList> list({bool unreadOnly = false});
  Future<void> markRead(String notificationId);
  Future<void> markAllRead();
}

/// Set in `app/data_source.dart`.
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => throw UnimplementedError(),
);
