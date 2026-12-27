import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../data/queue_store.dart';
import '../../logic/sync_queue.dart';
import '../../sync_strings.dart';
import '../widgets/queue_card.dart';

/// Expenses saved while offline, and what happened to each one.
class SyncQueueScreen extends ConsumerWidget {
  const SyncQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(syncQueueProvider);
    final isSaved = ref.watch(queueStoreProvider) != null;
    final waiting = ref.watch(queueCountProvider);
    final queue = ref.read(syncQueueProvider.notifier);
    final sending = items.any((i) => i.status == QueueStatus.sending);
    return AppScreen(
      header: const ScreenHeader(
        title: SyncStrings.title,
        subtitle: SyncStrings.subtitle,
        leading: HeaderBackButton(),
      ),
      children: [
        if (items.isEmpty)
          const EmptyState(
            icon: Icons.cloud_done_outlined,
            title: SyncStrings.emptyTitle,
            message: SyncStrings.emptyMessage,
          )
        else ...[
          if (waiting > 0) ...[
            InfoBanner(
              isSaved ? SyncStrings.savedNote : SyncStrings.memoryNote,
              title: isSaved
                  ? SyncStrings.waitingCount(waiting)
                  : '${SyncStrings.waitingCount(waiting)} · '
                        '${SyncStrings.memoryTitle}',
              icon: Icons.cloud_off_outlined,
              tone: PanelTone.warning,
            ),
            AppButton(
              label: SyncStrings.syncNow,
              icon: Icons.sync,
              loading: sending,
              onPressed: queue.syncAll,
            ),
          ],
          const InfoBanner(
            SyncStrings.safeNote,
            title: SyncStrings.safeTitle,
            icon: Icons.verified_user_outlined,
          ),
          for (final item in items) QueueCard(item),
          if (items.any((i) => i.isFinished))
            AppButton(
              label: SyncStrings.clearFinished,
              style: AppButtonStyle.text,
              onPressed: queue.clearFinished,
            ),
        ],
      ],
    );
  }
}
