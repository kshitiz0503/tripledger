import 'package:json_annotation/json_annotation.dart';

import '../../../../core/dates/json_dates.dart';
import 'expense.dart';

part 'attachment.g.dart';

@JsonSerializable()
@UtcConverter()
class Attachment {
  const Attachment({
    required this.id,
    required this.source,
    required this.mimeType,
    required this.size,
    required this.uploadedAt,
  });
  factory Attachment.fromJson(Map<String, dynamic> json) =>
      _$AttachmentFromJson(json);

  final String id;
  final PhotoSource source;
  final String mimeType;
  final int size;
  final DateTime uploadedAt;

  Map<String, dynamic> toJson() => _$AttachmentToJson(this);
}

/// A short-lived link to view a photo.
@JsonSerializable()
@UtcConverter()
class PhotoLink {
  const PhotoLink({required this.url, required this.expiresAt});
  factory PhotoLink.fromJson(Map<String, dynamic> json) =>
      _$PhotoLinkFromJson(json);

  final String url;
  final DateTime expiresAt;

  Map<String, dynamic> toJson() => _$PhotoLinkToJson(this);
}

@JsonSerializable()
class PlaceName {
  const PlaceName({this.address, this.attribution});
  factory PlaceName.fromJson(Map<String, dynamic> json) =>
      _$PlaceNameFromJson(json);

  final String? address;
  final String? attribution;

  Map<String, dynamic> toJson() => _$PlaceNameToJson(this);
}

/// A photo on this phone that has not been uploaded yet.
class LocalPhoto {
  const LocalPhoto({
    required this.path,
    required this.source,
    required this.size,
    this.capturedAt,
  });

  final String path;
  final PhotoSource source;
  final int size;
  final DateTime? capturedAt;
}
