// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_notification.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AppNotification _$AppNotificationFromJson(Map<String, dynamic> json) =>
    AppNotification(
      id: json['id'] as String,
      type: $enumDecode(
        _$NotificationTypeEnumMap,
        json['type'],
        unknownValue: NotificationType.unknown,
      ),
      message: json['message'] as String,
      tripId: json['tripId'] as String,
      createdAt: const UtcConverter().fromJson(json['createdAt'] as String),
      expenseId: json['expenseId'] as String?,
      readAt: _$JsonConverterFromJson<String, DateTime>(
        json['readAt'],
        const UtcConverter().fromJson,
      ),
    );

Map<String, dynamic> _$AppNotificationToJson(AppNotification instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': _$NotificationTypeEnumMap[instance.type]!,
      'message': instance.message,
      'tripId': instance.tripId,
      'expenseId': ?instance.expenseId,
      'readAt': ?_$JsonConverterToJson<String, DateTime>(
        instance.readAt,
        const UtcConverter().toJson,
      ),
      'createdAt': const UtcConverter().toJson(instance.createdAt),
    };

const _$NotificationTypeEnumMap = {
  NotificationType.expenseAdded: 'expense_added',
  NotificationType.confirmationRequested: 'confirmation_requested',
  NotificationType.expenseConfirmed: 'expense_confirmed',
  NotificationType.expenseDisputed: 'expense_disputed',
  NotificationType.expenseEdited: 'expense_edited',
  NotificationType.expenseDeleted: 'expense_deleted',
  NotificationType.expenseCommented: 'expense_commented',
  NotificationType.settlementRecorded: 'settlement_recorded',
  NotificationType.memberJoined: 'member_joined',
  NotificationType.unknown: 'unknown',
};

Value? _$JsonConverterFromJson<Json, Value>(
  Object? json,
  Value? Function(Json json) fromJson,
) => json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(
  Value? value,
  Json? Function(Value value) toJson,
) => value == null ? null : toJson(value);
