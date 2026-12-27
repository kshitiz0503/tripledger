import 'package:json_annotation/json_annotation.dart';

import '../../../../core/dates/json_dates.dart';
import '../../../../core/models/cover_photo.dart';

part 'invite.g.dart';

@JsonSerializable()
@UtcConverter()
class Invite {
  const Invite({
    required this.id,
    required this.code,
    required this.url,
    required this.expiresAt,
    this.uses,
    this.maxUses,
  });
  factory Invite.fromJson(Map<String, dynamic> json) => _$InviteFromJson(json);

  final String id;
  final String code;
  final String url;
  final DateTime expiresAt;
  final int? uses;
  final int? maxUses;

  Map<String, dynamic> toJson() => _$InviteToJson(this);
}

/// What anyone with the link can see before joining.
@JsonSerializable()
@PlainDateConverter()
class InvitePreview {
  const InvitePreview({
    required this.tripName,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.invitedBy,
    required this.memberCount,
    this.cover,
  });
  factory InvitePreview.fromJson(Map<String, dynamic> json) =>
      _$InvitePreviewFromJson(json);

  final String tripName;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final String invitedBy;
  final int memberCount;
  final CoverPhoto? cover;

  Map<String, dynamic> toJson() => _$InvitePreviewToJson(this);
}
