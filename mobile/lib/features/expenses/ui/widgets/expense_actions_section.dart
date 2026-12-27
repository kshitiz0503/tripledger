import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../../members/logic/permissions.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../data/models/expense.dart';
import '../../logic/expense_actions.dart';
import '../../timeline_strings.dart';

/// Only what this person may do.
class ExpenseActionsSection extends ConsumerStatefulWidget {
  const ExpenseActionsSection(this.expense, {super.key});

  final Expense expense;

  @override
  ConsumerState<ExpenseActionsSection> createState() =>
      _ExpenseActionsSectionState();
}

class _ExpenseActionsSectionState extends ConsumerState<ExpenseActionsSection>
    with SubmitState {
  Expense get _expense => widget.expense;

  Future<void> _confirm() async {
    final done = await submit(
      () => ref.read(expenseActionsProvider).confirm(_expense.id),
    );
    if (done && mounted) showMessage(context, TimelineStrings.confirmed);
  }

  Future<void> _delete() async {
    final result = await showConfirmSheet(
      context,
      title: TimelineStrings.deleteTitle,
      message: TimelineStrings.deleteMessage,
      confirmLabel: TimelineStrings.delete,
      reasonLabel: TimelineStrings.deleteReason,
      destructive: true,
    );
    if (result == null || !mounted) return;
    final done = await submit(
      () =>
          ref.read(expenseActionsProvider).delete(_expense.id, result.reason!),
    );
    if (done && mounted) showMessage(context, TimelineStrings.deleted);
  }

  @override
  Widget build(BuildContext context) {
    final TripPermissions? can = ref.watch(
      tripPermissionsProvider(_expense.tripId),
    );
    if (can == null) return const SizedBox.shrink();
    final disputed =
        _expense.status == ExpenseStatus.disputed && !_expense.isDeleted;
    void open(String route) => context.push(route);
    final confirm = AppButton(
      label: TimelineStrings.confirm,
      style: AppButtonStyle.success,
      loading: submitting,
      onPressed: _confirm,
    );
    final dispute = AppButton(
      label: disputed ? TimelineStrings.viewDispute : TimelineStrings.dispute,
      style: AppButtonStyle.danger,
      onPressed: () => open(AppRoutes.disputeExpense(_expense.id)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        if (can.canConfirm(_expense))
          PinnedFooter(
            children: [
              if (formError() case final error?) InfoBanner.error(error),
              if (context.isLargeText) ...[
                confirm,
                dispute,
              ] else
                Row(
                  spacing: AppSpace.md,
                  children: [
                    Expanded(child: dispute),
                    Expanded(child: confirm),
                  ],
                ),
            ],
          )
        else ...[
          if (formError() case final error?) InfoBanner.error(error),
          if (can.canDispute(_expense) || disputed) dispute,
        ],
        if (can.canEdit(_expense))
          AppButton(
            label: TimelineStrings.edit,
            icon: Icons.edit_outlined,
            style: AppButtonStyle.secondary,
            onPressed: () => open(AppRoutes.editExpense(_expense.id)),
          ),
        if (can.canDelete(_expense))
          AppButton(
            label: TimelineStrings.delete,
            icon: Icons.delete_outline,
            style: AppButtonStyle.text,
            onPressed: submitting ? null : _delete,
          ),
      ],
    );
  }
}
