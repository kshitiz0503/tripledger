import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/report.dart';

abstract interface class ReportRepository {
  Future<ReportSummary> summary(String tripId);

  /// The file itself, ready to save or share.
  Future<Uint8List> export(String tripId, ReportFormat format);
}

/// Set in `app/data_source.dart`.
final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => throw UnimplementedError(),
);
