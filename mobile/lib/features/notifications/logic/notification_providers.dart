import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/data/data_version.dart';
import '../../auth/logic/session_controller.dart';
import '../data/models/app_notification.dart';
import '../data/notification_repository.dart';

class NotificationsController extends AsyncNotifier<NotificationList> {
  @override
  Future<NotificationList> build() {
    ref
      ..watch(dataVersionProvider)
      ..watch(myIdProvider);
    return ref.watch(notificationRepositoryProvider).list();
  }

  NotificationRepository get _repository =>
      ref.read(notificationRepositoryProvider);

  Future<void> markRead(String id) async {
    await _repository.markRead(id);
    await _reload();
  }

  Future<void> markAllRead() async {
    await _repository.markAllRead();
    await _reload();
  }

  Future<void> _reload() async {
    final list = await _repository.list();
    if (ref.mounted) state = AsyncData(list);
  }
}

final notificationsProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationsController,
      NotificationList
    >(NotificationsController.new);

final unreadCountProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(featureFlagsProvider).notifications
      ? ref.watch(notificationsProvider).value?.unreadCount ?? 0
      : 0,
);
