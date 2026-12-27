// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'person_ref.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PersonRef _$PersonRefFromJson(Map<String, dynamic> json) => PersonRef(
  id: json['id'] as String,
  name: json['name'] as String? ?? 'Former member',
);

Map<String, dynamic> _$PersonRefToJson(PersonRef instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
};
