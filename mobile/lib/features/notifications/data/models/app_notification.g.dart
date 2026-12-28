// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_notification.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationData _$NotificationDataFromJson(Map<String, dynamic> json) =>
    NotificationData(
      description: json['description'] as String?,
      amount: (json['amount'] as num?)?.toInt(),
      share: (json['share'] as num?)?.toInt(),
      isPayer: json['isPayer'] as bool? ?? false,
      needsConfirmation: json['needsConfirmation'] as bool? ?? false,
      reason: json['reason'] as String?,
    );

Map<String, dynamic> _$NotificationDataToJson(NotificationData instance) =>
    <String, dynamic>{
      'description': ?instance.description,
      'amount': ?instance.amount,
      'share': ?instance.share,
      'isPayer': instance.isPayer,
      'needsConfirmation': instance.needsConfirmation,
      'reason': ?instance.reason,
    };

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
      tripName: json['tripName'] as String,
      actor: PersonRef.fromJson(json['actor'] as Map<String, dynamic>),
      createdAt: const UtcConverter().fromJson(json['createdAt'] as String),
      data: json['data'] == null
          ? const NotificationData()
          : NotificationData.fromJson(json['data'] as Map<String, dynamic>),
      expenseId: json['expenseId'] as String?,
      settlementId: json['settlementId'] as String?,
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
      'tripName': instance.tripName,
      'actor': instance.actor.toJson(),
      'data': instance.data.toJson(),
      'expenseId': ?instance.expenseId,
      'settlementId': ?instance.settlementId,
      'readAt': ?_$JsonConverterToJson<String, DateTime>(
        instance.readAt,
        const UtcConverter().toJson,
      ),
      'createdAt': const UtcConverter().toJson(instance.createdAt),
    };

const _$NotificationTypeEnumMap = {
  NotificationType.expenseAdded: 'expense_added',
  NotificationType.expenseEdited: 'expense_edited',
  NotificationType.expenseConfirmed: 'expense_confirmed',
  NotificationType.expenseDisputed: 'expense_disputed',
  NotificationType.expenseCommented: 'expense_commented',
  NotificationType.expenseDeleted: 'expense_deleted',
  NotificationType.settlementRecorded: 'settlement_recorded',
  NotificationType.settlementCancelled: 'settlement_cancelled',
  NotificationType.memberAdded: 'member_added',
  NotificationType.memberJoined: 'member_joined',
  NotificationType.memberLeft: 'member_left',
  NotificationType.memberPromoted: 'member_promoted',
  NotificationType.memberRemoved: 'member_removed',
  NotificationType.tripArchived: 'trip_archived',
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
