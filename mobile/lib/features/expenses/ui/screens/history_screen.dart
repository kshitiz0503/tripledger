import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../data/models/history_entry.dart';
import '../../logic/expense_providers.dart';
import '../../timeline_strings.dart';
import '../history_labels.dart';

/// Everything that happened to an expense, newest first.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({required this.expenseId, super.key});

  final String expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expense = ref.watch(expenseDetailProvider(expenseId)).value;
    final members = expense == null
        ? null
        : ref.watch(tripDetailProvider(expense.tripId)).value?.members;
    final people = {for (final m in members ?? const []) m.userId: m.name}
        .cast<String, String>();
    return AppScreen(
      header: ScreenHeader(
        title: TimelineStrings.historyTitle,
        subtitle: expense?.description,
        leading: const HeaderBackButton(),
      ),
      children: [
        AsyncView(
          value: ref.watch(expenseHistoryProvider(expenseId)),
          loadingLabel: TimelineStrings.historyLoading,
          errorTitle: TimelineStrings.historyError,
          onRetry: () => ref.invalidate(expenseHistoryProvider(expenseId)),
          builder: (history) => [
            const InfoBanner(
              TimelineStrings.historyNote,
              icon: Icons.lock_outline,
            ),
            SectionHeader(TimelineStrings.log(history.length)),
            for (final entry in history) _Entry(entry, people),
          ],
        ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry(this.entry, this.people);

  final HistoryEntry entry;
  final Map<String, String> people;

  StatusBadge get _badge => switch (entry.action) {
    HistoryAction.created => const StatusBadge(
      StatusKind.recorded,
      text: TimelineStrings.badgeCreated,
    ),
    HistoryAction.commented => const StatusBadge(
      StatusKind.recorded,
      text: TimelineStrings.badgeComment,
    ),
    HistoryAction.edited => const StatusBadge(StatusKind.edited),
    HistoryAction.confirmed => const StatusBadge(StatusKind.confirmed),
    HistoryAction.disputed => const StatusBadge(StatusKind.disputed),
    HistoryAction.deleted => const StatusBadge(StatusKind.deleted),
  };

  @override
  Widget build(BuildContext context) {
    final muted = AppText.bodySm.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    return MergeSemantics(
      child: AppCard(
        padding: const EdgeInsets.all(AppSpace.md),
        borderColor: switch (entry.action) {
          HistoryAction.confirmed => AppColors.confirmed.withValues(alpha: 0.5),
          HistoryAction.disputed ||
          HistoryAction.deleted => AppColors.disputed.withValues(alpha: 0.5),
          _ => null,
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.sm,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.sm,
              runSpacing: AppSpace.xs,
              children: [
                _badge,
                Text(AppDates.dayTime(entry.createdAt), style: AppText.monoSm),
              ],
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: entry.actor.name, style: AppText.labelLg),
                  TextSpan(text: ' ${entry.sentence}'),
                ],
              ),
              style: AppText.bodyMd,
            ),
            // A new expense has nothing to compare with.
            if (entry.action != HistoryAction.created)
              for (final change in entry.changes) _Change(change, people),
            if (entry.reasonLabel case final reason?)
              Text(TimelineStrings.reason(reason), style: muted),
            if (entry.comment case final comment?)
              Text('“$comment”', style: AppText.bodyMd),
          ],
        ),
      ),
    );
  }
}

class _Change extends StatelessWidget {
  const _Change(this.change, this.people);

  final FieldChange change;
  final Map<String, String> people;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final from = change.show(change.from, people);
    final to = change.show(change.to, people);
    return Semantics(
      label: '${change.fieldLabel} changed from $from to $to',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.sm),
        decoration: BoxDecoration(
          color: c.surfaceLow,
          borderRadius: AppRadius.thumbnail,
        ),
        child: Wrap(
          spacing: AppSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('${change.fieldLabel}:', style: AppText.labelSm),
            Text(
              from,
              style: AppText.monoMd.copyWith(
                color: c.onSurfaceVariant,
                decoration: TextDecoration.lineThrough,
              ),
            ),
            const Icon(Icons.arrow_forward, size: AppSize.iconSm),
            Text(to, style: AppText.monoMd.copyWith(color: c.primary)),
          ],
        ),
      ),
    );
  }
}
