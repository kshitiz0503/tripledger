import 'dart:typed_data';

import '../../../core/errors/app_exception.dart';
import '../../../core/network/api_client.dart';
import 'models/report.dart';
import 'report_repository.dart';

class ApiReportRepository implements ReportRepository {
  ApiReportRepository(this._api);

  final ApiClient _api;

  @override
  Future<ReportSummary> summary(String tripId) async => ReportSummary.fromJson(
    await _api.getObject('/trips/$tripId/reports/summary'),
  );

  /// Endpoint 46 does not exist yet. The export buttons are hidden by
  /// `FeatureFlags.reportExport`.
  @override
  Future<Uint8List> export(String tripId, ReportFormat format) =>
      throw const AppException(
        ErrorCode.notFound,
        'Export is not available yet.',
      );
}
