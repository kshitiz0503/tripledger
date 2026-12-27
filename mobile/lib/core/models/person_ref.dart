import 'package:json_annotation/json_annotation.dart';

import 'name.dart';
part 'person_ref.g.dart';

@JsonSerializable()
class PersonRef {
  const PersonRef({required this.id, required this.name});
  factory PersonRef.fromJson(Map<String, dynamic> json) =>
      _$PersonRefFromJson(json);

  final String id;
  @JsonKey(defaultValue: formerMember)
  final String name;

  Map<String, dynamic> toJson() => _$PersonRefToJson(this);

  @override
  bool operator ==(Object other) => other is PersonRef && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
