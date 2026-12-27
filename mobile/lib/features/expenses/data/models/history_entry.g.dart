// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FieldChange _$FieldChangeFromJson(Map<String, dynamic> json) => FieldChange(
  field: json['field'] as String,
  from: json['from'],
  to: json['to'],
);

Map<String, dynamic> _$FieldChangeToJson(FieldChange instance) =>
    <String, dynamic>{
      'field': instance.field,
      'from': ?instance.from,
      'to': ?instance.to,
    };

HistoryEntry _$HistoryEntryFromJson(Map<String, dynamic> json) => HistoryEntry(
  id: json['id'] as String,
  action: $enumDecode(_$HistoryActionEnumMap, json['action']),
  actor: PersonRef.fromJson(json['actor'] as Map<String, dynamic>),
  createdAt: const UtcConverter().fromJson(json['createdAt'] as String),
  changes:
      (json['changes'] as List<dynamic>?)
          ?.map((e) => FieldChange.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  reason: json['reason'] as String?,
  comment: json['comment'] as String?,
);

Map<String, dynamic> _$HistoryEntryToJson(HistoryEntry instance) =>
    <String, dynamic>{
      'id': instance.id,
      'action': _$HistoryActionEnumMap[instance.action]!,
      'actor': instance.actor.toJson(),
      'changes': instance.changes.map((e) => e.toJson()).toList(),
      'reason': ?instance.reason,
      'comment': ?instance.comment,
      'createdAt': const UtcConverter().toJson(instance.createdAt),
    };

const _$HistoryActionEnumMap = {
  HistoryAction.created: 'created',
  HistoryAction.edited: 'edited',
  HistoryAction.confirmed: 'confirmed',
  HistoryAction.disputed: 'disputed',
  HistoryAction.commented: 'commented',
  HistoryAction.deleted: 'deleted',
};
