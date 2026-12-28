import 'package:json_annotation/json_annotation.dart';

import '../../../../core/dates/json_dates.dart';
import '../../../../core/models/person_ref.dart';

part 'app_notification.g.dart';

@JsonEnum(fieldRename: FieldRename.snake)
enum NotificationType {
  expenseAdded,
  expenseEdited,
  expenseConfirmed,
  expenseDisputed,
  expenseCommented,
  expenseDeleted,
  settlementRecorded,
  settlementCancelled,
  memberAdded,
  memberJoined,
  memberLeft,
  memberPromoted,
  memberRemoved,
  tripArchived,

  /// A type added to the API after this version of the app.
  unknown,
}

/// What the notification is about, as it was at that moment.
@JsonSerializable()
class NotificationData {
  const NotificationData({
    this.description,
    this.amount,
    this.share,
    this.isPayer = false,
    this.needsConfirmation = false,
    this.reason,
  });
  factory NotificationData.fromJson(Map<String, dynamic> json) =>
      _$NotificationDataFromJson(json);

  final String? description;
  final int? amount;

  /// The reader's own share. Null when they are not in the split.
  final int? share;

  /// The reader paid for this expense.
  final bool isPayer;

  /// The reader is asked to confirm it.
  final bool needsConfirmation;
  final String? reason;

  Map<String, dynamic> toJson() => _$NotificationDataToJson(this);
}

@JsonSerializable()
@UtcConverter()
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.message,
    required this.tripId,
    required this.tripName,
    required this.actor,
    required this.createdAt,
    this.data = const NotificationData(),
    this.expenseId,
    this.settlementId,
    this.readAt,
  });
  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      _$AppNotificationFromJson(json);

  final String id;
  @JsonKey(unknownEnumValue: NotificationType.unknown)
  final NotificationType type;

  /// The server's own sentence, shown only for a type the app does not know.
  final String message;
  final String tripId;
  final String tripName;
  final PersonRef actor;
  final NotificationData data;
  final String? expenseId;
  final String? settlementId;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;

  Map<String, dynamic> toJson() => _$AppNotificationToJson(this);

  AppNotification read(DateTime at) => AppNotification(
    id: id,
    type: type,
    message: message,
    tripId: tripId,
    tripName: tripName,
    actor: actor,
    data: data,
    expenseId: expenseId,
    settlementId: settlementId,
    createdAt: createdAt,
    readAt: readAt ?? at,
  );
}

class NotificationList {
  const NotificationList({required this.items, required this.unreadCount});

  final List<AppNotification> items;
  final int unreadCount;
}
