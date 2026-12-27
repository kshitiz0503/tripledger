import 'package:json_annotation/json_annotation.dart';

import '../../../../core/models/name.dart';
import '../../../../core/dates/json_dates.dart';

part 'member.g.dart';

enum MemberRole { admin, member }

enum MemberStatus { active, left }

@JsonSerializable()
@UtcConverter()
class Member {
  const Member({
    required this.userId,
    required this.name,
    required this.role,
    required this.status,
    required this.joinedAt,
  });
  factory Member.fromJson(Map<String, dynamic> json) => _$MemberFromJson(json);

  final String userId;
  @JsonKey(defaultValue: formerMember)
  final String name;
  final MemberRole role;
  final MemberStatus status;
  final DateTime joinedAt;

  bool get isActive => status == MemberStatus.active;
  bool get isAdmin => role == MemberRole.admin;

  Map<String, dynamic> toJson() => _$MemberToJson(this);
}
