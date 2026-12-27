import '../../../core/network/api_client.dart';
import 'models/app_notification.dart';
import 'notification_repository.dart';

/// Endpoints 48 to 50 do not exist yet. The screens are hidden by
/// `FeatureFlags.notifications`, so nothing calls this until they do.
class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this._api);

  final ApiClient _api;

  @override
  Future<NotificationList> list({bool unreadOnly = false}) async {
    final answer = await _api.getPage(
      '/notifications',
      query: {if (unreadOnly) 'unread': true, 'limit': 100},
    );
    return NotificationList(
      items: ApiClient.readList(answer, AppNotification.fromJson),
      unreadCount: (answer['meta'] as Json)['unreadCount'] as int,
    );
  }

  @override
  Future<void> markRead(String notificationId) =>
      _api.patch('/notifications/$notificationId/read');

  @override
  Future<void> markAllRead() => _api.patch('/notifications/read-all');
}
