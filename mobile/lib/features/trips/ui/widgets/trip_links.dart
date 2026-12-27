import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../sync/logic/sync_queue.dart';
import '../../trip_strings.dart';

/// Reports and the offline queue, side by side.
class TripLinks extends ConsumerWidget {
  const TripLinks(this.tripId, {super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget link(IconData icon, String title, String note, String route) =>
        AppCard(
          padding: EdgeInsets.zero,
          child: AppRow(
            leading: RowIcon(icon),
            title: title,
            subtitle: note,
            onTap: () => context.push(route),
          ),
        );
    final reports = link(
      Icons.bar_chart,
      TripStrings.reports,
      ref.watch(featureFlagsProvider).reportExport
          ? TripStrings.reportsHint
          : TripStrings.reportsHintNoExport,
      AppRoutes.tripReports(tripId),
    );
    final queue = link(
      Icons.cloud_sync_outlined,
      TripStrings.queue,
      TripStrings.queueHint(ref.watch(queueCountProvider)),
      AppRoutes.syncQueue,
    );
    return context.isLargeText
        ? Column(spacing: AppSpace.md, children: [reports, queue])
        : Row(
            spacing: AppSpace.md,
            children: [
              Expanded(child: reports),
              Expanded(child: queue),
            ],
          );
  }
}
