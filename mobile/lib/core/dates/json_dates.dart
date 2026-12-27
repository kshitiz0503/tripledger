import 'package:json_annotation/json_annotation.dart';

/// Trip start and end: a plain date such as `2026-12-26`, with no time zone.
class PlainDateConverter implements JsonConverter<DateTime, String> {
  const PlainDateConverter();

  @override
  DateTime fromJson(String json) {
    final parts = json.split('-').map(int.parse).toList();
    return DateTime(parts[0], parts[1], parts[2]);
  }

  @override
  String toJson(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

/// A moment in time: ISO 8601 in UTC.
class UtcConverter implements JsonConverter<DateTime, String> {
  const UtcConverter();

  @override
  DateTime fromJson(String json) => DateTime.parse(json).toUtc();

  @override
  String toJson(DateTime date) => date.toUtc().toIso8601String();
}
