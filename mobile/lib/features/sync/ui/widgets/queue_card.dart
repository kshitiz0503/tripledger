import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../logic/sync_queue.dart';
import '../../sync_strings.dart';

/// One queued expense: its state, and what can be done about it.
class QueueCard extends ConsumerWidget {
  const QueueCard(this.item, {super.key});

  final QueueItem item;

  (IconData, Color, String) _state(AppColors c) => switch (item.status) {
    QueueStatus.waiting => (
      Icons.schedule,
      c.onSurfaceVariant,
      SyncStrings.waiting,
    ),
    QueueStatus.sending => (
      Icons.cloud_upload_outlined,
      c.secondary,
      item.photos.isEmpty
          ? SyncStrings.sendingEdit
          : SyncStrings.sending(item.photosSent, item.photos.length),
    ),
    QueueStatus.failed => (
      Icons.cloud_off_outlined,
      c.negative,
      '${SyncStrings.failed}. ${item.message ?? ''}',
    ),
    QueueStatus.refused => (
      Icons.error_outline,
      c.negative,
      '${SyncStrings.refused}. ${item.message ?? ''}',
    ),
    QueueStatus.conflict => (
      Icons.call_split,
      c.negative,
      SyncStrings.conflict,
    ),
    QueueStatus.alreadySaved => (
      Icons.content_copy,
      c.secondary,
      SyncStrings.alreadySaved,
    ),
    QueueStatus.done => (
      Icons.check_circle_outline,
      c.positive,
      SyncStrings.done(
        item.finishedAt == null ? '' : AppDates.dayTime(item.finishedAt!),
      ),
    ),
  };

  Future<void> _remove(BuildContext context, SyncQueue queue) async {
    final confirmed = await showConfirmSheet(
      context,
      title: SyncStrings.removeTitle,
      message: SyncStrings.removeMessage,
      confirmLabel: SyncStrings.remove,
      destructive: true,
    );
    if (confirmed != null) queue.remove(item.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final queue = ref.read(syncQueueProvider.notifier);
    final (icon, color, text) = _state(c);
    final retry = AppButton(
      label: SyncStrings.retry,
      style: AppButtonStyle.secondary,
      onPressed: () => queue.retry(item.id),
    );
    final remove = AppButton(
      label: SyncStrings.remove,
      style: AppButtonStyle.text,
      onPressed: () => _remove(context, queue),
    );
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.md),
      borderColor: color.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.sm,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpace.sm,
            children: [
              Text(item.title, style: AppText.titleMd),
              MoneyText(item.amount),
            ],
          ),
          Text(
            [
              if (item.isEdit) SyncStrings.edit else SyncStrings.newExpense,
              if (item.photos.isNotEmpty)
                SyncStrings.photos(item.photos.length),
            ].join(' · '),
            style: AppText.monoSm.copyWith(color: c.onSurfaceVariant),
          ),
          if (item.status == QueueStatus.sending)
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: item.photos.isEmpty
                    ? null
                    : item.photosSent / item.photos.length,
                borderRadius: AppRadius.full,
                color: c.secondary,
                backgroundColor: c.surfaceContainer,
              ),
            ),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.xs,
              children: [
                Icon(icon, size: AppSize.iconMd, color: color),
                Expanded(
                  child: Text(
                    text,
                    style: AppText.labelMd.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
          ...switch (item.status) {
            QueueStatus.failed => [retry, remove],
            QueueStatus.refused || QueueStatus.waiting => [remove],
            QueueStatus.conflict => _conflict(queue),
            _ => const [],
          },
        ],
      ),
    );
  }

  List<Widget> _conflict(SyncQueue queue) => [
    if (item.latest case final latest?) ...[
      _Version(SyncStrings.mine, item.title, item.amount),
      _Version(SyncStrings.theirs, latest.description, latest.amount),
      AppButton(
        label: SyncStrings.keepMine,
        style: AppButtonStyle.secondary,
        onPressed: () => queue.keepMine(item.id),
      ),
    ],
    AppButton(
      label: SyncStrings.useTheirs,
      onPressed: () => queue.remove(item.id),
    ),
  ];
}

class _Version extends StatelessWidget {
  const _Version(this.label, this.title, this.amount);

  final String label;
  final String title;
  final int amount;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.all(AppSpace.sm),
      decoration: BoxDecoration(
        color: context.colors.surfaceLow,
        borderRadius: AppRadius.thumbnail,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.labelSm),
          Text(title, style: AppText.bodyMd),
          MoneyText(amount),
        ],
      ),
    ),
  );
}
