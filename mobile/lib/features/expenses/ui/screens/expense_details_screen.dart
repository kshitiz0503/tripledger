import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../data/models/expense.dart';
import '../../expense_strings.dart';
import '../../logic/expense_providers.dart';
import '../../timeline_strings.dart';
import '../expense_labels.dart';
import '../widgets/comments_section.dart';
import '../widgets/expense_actions_section.dart';
import '../widgets/proof_section.dart';
import '../widgets/split_section.dart';

class ExpenseDetailsScreen extends ConsumerWidget {
  const ExpenseDetailsScreen({required this.expenseId, super.key});

  final String expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(expenseDetailProvider(expenseId));
    final expense = loaded.value;
    final trip = expense == null
        ? null
        : ref.watch(tripDetailProvider(expense.tripId)).value;
    return AppScreen(
      onRefresh: () => ref.refresh(expenseDetailProvider(expenseId).future),
      header: ScreenHeader(
        title: TimelineStrings.details,
        subtitle: trip?.name,
        leading: const HeaderBackButton(),
        badge: expense == null
            ? null
            : StatusBadge(expense.status.kind, showIcon: true),
      ),
      children: [
        AsyncView(
          value: loaded,
          loadingLabel: TimelineStrings.detailsLoading,
          errorTitle: TimelineStrings.detailsError,
          onRetry: () => ref.invalidate(expenseDetailProvider(expenseId)),
          builder: (expense) => [
            if (_Notice.isNeeded(expense)) _Notice(expense),
            _Summary(expense),
            ProofSection(expense),
            SplitSection(expense),
            if (ref.watch(featureFlagsProvider).history) ...[
              _HistoryLink(expenseId),
              CommentsSection(expense),
            ],
            ExpenseActionsSection(expense),
          ],
        ),
      ],
    );
  }
}

/// What this expense is waiting for, if anything.
class _Notice extends ConsumerWidget {
  const _Notice(this.expense);

  final Expense expense;

  static bool isNeeded(Expense expense) =>
      expense.isDeleted ||
      expense.status == ExpenseStatus.pending ||
      expense.status == ExpenseStatus.disputed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final can = ref.watch(tripPermissionsProvider(expense.tripId));
    if (expense.isDeleted) {
      return const InfoBanner.error(TimelineStrings.deletedNote);
    }
    return switch (expense.status) {
      ExpenseStatus.pending => InfoBanner(
        can?.canConfirm(expense) ?? false
            ? TimelineStrings.youNeedToConfirm
            : TimelineStrings.waitingFor(expense.paidBy.name),
        icon: Icons.schedule,
        tone: PanelTone.warning,
      ),
      ExpenseStatus.disputed => const InfoBanner(
        TimelineStrings.disputedNote,
        title: TimelineStrings.disputeOpen,
        icon: Icons.error_outline,
        tone: PanelTone.danger,
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.expense);

  final Expense expense;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.md,
          children: [
            Text(expense.description, style: AppText.titleLg),
            MoneyText(expense.amount, style: AppText.headlineLg),
          ],
        ),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${expense.category.label} · ${expense.paymentMethod.label}',
              style: AppText.bodySm,
            ),
            if (expense.isEdited) const StatusBadge(StatusKind.edited),
            if (expense.isDeleted) const StatusBadge(StatusKind.deleted),
          ],
        ),
        const Divider(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Person(ExpenseStrings.paidBy, expense.paidBy.name),
            ),
            Expanded(
              child: _Person(ExpenseStrings.addedBy, expense.addedBy.name),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Person extends StatelessWidget {
  const _Person(this.label, this.name);

  final String label;
  final String name;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.labelSm),
        Text(name, style: AppText.titleMd),
      ],
    ),
  );
}

class _HistoryLink extends ConsumerWidget {
  const _HistoryLink(this.expenseId);

  final String expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(expenseHistoryProvider(expenseId)).value;
    return RowGroup(
      children: [
        AppRow.link(
          icon: Icons.history,
          title: TimelineStrings.history,
          subtitle: history == null
              ? null
              : TimelineStrings.changes(history.length),
          onTap: () => context.push(AppRoutes.expenseHistory(expenseId)),
        ),
      ],
    );
  }
}
