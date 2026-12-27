import 'package:json_annotation/json_annotation.dart';

import '../../../../core/dates/json_dates.dart';

part 'app_notification.g.dart';

@JsonEnum(fieldRename: FieldRename.snake)
enum NotificationType {
  expenseAdded,
  confirmationRequested,
  expenseConfirmed,
  expenseDisputed,
  expenseEdited,
  expenseDeleted,
  expenseCommented,
  settlementRecorded,
  memberJoined,

  /// A type added to the API after this version of the app.
  unknown,
}

@JsonSerializable()
@UtcConverter()
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.message,
    required this.tripId,
    required this.createdAt,
    this.expenseId,
    this.readAt,
  });
  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      _$AppNotificationFromJson(json);

  final String id;
  @JsonKey(unknownEnumValue: NotificationType.unknown)
  final NotificationType type;
  final String message;
  final String tripId;
  final String? expenseId;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;

  Map<String, dynamic> toJson() => _$AppNotificationToJson(this);

  AppNotification read(DateTime at) => AppNotification(
    id: id,
    type: type,
    message: message,
    tripId: tripId,
    expenseId: expenseId,
    createdAt: createdAt,
    readAt: readAt ?? at,
  );
}

class NotificationList {
  const NotificationList({required this.items, required this.unreadCount});

  final List<AppNotification> items;
  final int unreadCount;
}
