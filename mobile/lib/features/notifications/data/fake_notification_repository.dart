import '../../../dev/fake_store.dart';
import 'models/app_notification.dart';
import 'notification_repository.dart';

class FakeNotificationRepository implements NotificationRepository {
  FakeNotificationRepository(this._store);

  final FakeStore _store;

  List<AppNotification> get _mine => _store.notifications[_store.me] ?? [];

  @override
  Future<NotificationList> list({bool unreadOnly = false}) => _store.run(
    () => NotificationList(
      items: [
        for (final item in _mine)
          if (!unreadOnly || item.isUnread) item,
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      unreadCount: _mine.where((item) => item.isUnread).length,
    ),
  );

  @override
  Future<int> unreadCount() =>
      _store.run(() => _mine.where((item) => item.isUnread).length);

  void _read(bool Function(AppNotification item) which) {
    final list = _mine;
    for (var i = 0; i < list.length; i++) {
      if (which(list[i])) list[i] = list[i].read(_store.now().toUtc());
    }
  }

  @override
  Future<void> markRead(String notificationId) =>
      _store.run(() => _read((item) => item.id == notificationId));

  @override
  Future<void> markAllRead() => _store.run(() => _read((_) => true));
}
