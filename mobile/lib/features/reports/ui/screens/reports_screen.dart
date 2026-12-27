import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/feature_flags.dart';
import '../../../../core/money/money_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../../../shared/widgets/net_panel.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../expenses/ui/expense_labels.dart';
import '../../../trips/data/models/trip.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../data/models/report.dart';
import '../../logic/report_providers.dart';
import '../../report_strings.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(tripDetailProvider(tripId)).value;
    return AppScreen(
      onRefresh: () => ref.refresh(reportProvider(tripId).future),
      header: ScreenHeader(
        title: ReportStrings.title,
        subtitle: trip?.name,
        leading: const HeaderBackButton(),
      ),
      children: [
        AsyncView(
          value: ref.watch(reportProvider(tripId)),
          loadingLabel: ReportStrings.loading,
          errorTitle: ReportStrings.error,
          onRetry: () => ref.invalidate(reportProvider(tripId)),
          builder: (report) => report.byCategory.isEmpty
              ? const [
                  EmptyState(
                    icon: Icons.bar_chart,
                    title: ReportStrings.emptyTitle,
                    message: ReportStrings.emptyMessage,
                  ),
                ]
              : [
                  _total(report, trip),
                  _Categories(report),
                  const SectionHeader(ReportStrings.people),
                  _people(report),
                  if (ref.watch(featureFlagsProvider).reportExport)
                    _Export(tripId),
                ],
        ),
      ],
    );
  }

  Widget _total(ReportSummary report, TripDetail? trip) {
    final count = report.byCategory.fold(0, (sum, c) => sum + c.count);
    return NetPanel(
      label: ReportStrings.total,
      paise: report.totalSpent,
      facts: [
        (ReportStrings.expenses, '$count'),
        if (trip != null) (ReportStrings.perDay, _perDay(report, trip)),
      ],
    );
  }

  /// Rounded down to whole rupees: it is only a guide.
  String _perDay(ReportSummary report, TripDetail trip) {
    // Calendar days in UTC, so a clock change cannot shorten the trip.
    final start = trip.startDate;
    final end = trip.endDate;
    final days =
        DateTime.utc(
          end.year,
          end.month,
          end.day,
        ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
        1;
    return formatPaise(report.totalSpent ~/ days ~/ 100 * 100);
  }

  Widget _people(ReportSummary report) => RowGroup(
    children: [
      for (final person in report.byPerson)
        AppRow(
          title: person.name,
          subtitle: ReportStrings.share(formatPaise(person.share)),
          trailing: Text(
            ReportStrings.paid(formatPaise(person.paid)),
            style: AppText.monoMd,
          ),
        ),
    ],
  );
}

class _Categories extends StatelessWidget {
  const _Categories(this.report);

  final ReportSummary report;

  static const _barHeight = 8.0;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        Semantics(
          header: true,
          child: const Text(ReportStrings.categories, style: AppText.titleMd),
        ),
        for (final item in [
          ...report.byCategory,
        ]..sort((a, b) => b.amount.compareTo(a.amount)))
          _bar(context, item),
      ],
    ),
  );

  Widget _bar(BuildContext context, CategoryTotal item) {
    final c = context.colors;
    final total = report.totalSpent;
    final percent = total == 0 ? 0 : (item.amount * 100 + total ~/ 2) ~/ total;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xs,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpace.sm,
            children: [
              Text(item.category.label, style: AppText.bodyMd),
              Wrap(
                spacing: AppSpace.xs,
                children: [
                  MoneyText(item.amount),
                  Text('($percent%)', style: AppText.monoMd),
                ],
              ),
            ],
          ),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: percent / 100,
              minHeight: _barHeight,
              borderRadius: AppRadius.full,
              color: c.secondary,
              backgroundColor: c.surfaceContainer,
            ),
          ),
          Text(
            ReportStrings.items(item.count),
            style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Export extends ConsumerStatefulWidget {
  const _Export(this.tripId);

  final String tripId;

  @override
  ConsumerState<_Export> createState() => _ExportState();
}

class _ExportState extends ConsumerState<_Export> with SubmitState {
  ReportFormat? _format;

  Future<void> _export(ReportFormat format) async {
    setState(() => _format = format);
    await submit(
      () => ref.read(reportExporterProvider).export(widget.tripId, format),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppButton button(ReportFormat format, String label, IconData icon) =>
        AppButton(
          label: label,
          icon: icon,
          style: format == ReportFormat.pdf
              ? AppButtonStyle.primary
              : AppButtonStyle.secondary,
          loading: submitting && _format == format,
          onPressed: submitting ? null : () => _export(format),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        if (formError() case final error?) InfoBanner.error(error),
        button(
          ReportFormat.pdf,
          ReportStrings.exportPdf,
          Icons.picture_as_pdf_outlined,
        ),
        button(
          ReportFormat.xlsx,
          ReportStrings.exportExcel,
          Icons.table_view_outlined,
        ),
      ],
    );
  }
}
