import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_version.dart';
import '../../../core/services/share_service.dart';
import '../../trips/data/trip_repository.dart';
import '../data/models/report.dart';
import '../data/report_repository.dart';

final reportProvider = FutureProvider.autoDispose.family<ReportSummary, String>(
  (ref, tripId) {
    ref.watch(dataVersionProvider);
    return ref.watch(reportRepositoryProvider).summary(tripId);
  },
);

/// Fetches a report file and opens the phone's share sheet, where it can be
/// saved or sent.
class ReportExporter {
  ReportExporter(this._ref);

  final Ref _ref;

  Future<void> export(String tripId, ReportFormat format) async {
    final trip = await _ref.read(tripRepositoryProvider).detail(tripId);
    final bytes = await _ref
        .read(reportRepositoryProvider)
        .export(tripId, format);
    await _ref
        .read(shareServiceProvider)
        .shareFile(
          bytes,
          name: '${fileName(trip.name)}.${format.name}',
          mimeType: format.mimeType,
        );
  }

  /// Letters, digits and dashes only.
  static String fileName(String tripName) {
    final safe = tripName
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return safe.isEmpty ? 'trip-report' : safe;
  }
}

final reportExporterProvider = Provider<ReportExporter>(ReportExporter.new);
