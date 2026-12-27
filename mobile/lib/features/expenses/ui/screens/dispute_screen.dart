import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../data/models/expense.dart';
import '../../data/models/history_entry.dart';
import '../../logic/expense_actions.dart';
import '../../logic/expense_providers.dart';
import '../../timeline_strings.dart';
import '../history_labels.dart';

/// Raise a dispute, or see an open one and how to resolve it.
class DisputeScreen extends ConsumerWidget {
  const DisputeScreen({required this.expenseId, super.key});

  final String expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(expenseDetailProvider(expenseId));
    return AppScreen(
      header: ScreenHeader(
        title: TimelineStrings.disputeTitle,
        subtitle: loaded.value?.description,
        leading: const HeaderBackButton(),
        badge: loaded.hasValue ? MoneyText(loaded.value!.amount) : null,
      ),
      children: [
        AsyncView(
          value: loaded,
          loadingLabel: TimelineStrings.detailsLoading,
          errorTitle: TimelineStrings.detailsError,
          onRetry: () => ref.invalidate(expenseDetailProvider(expenseId)),
          builder: (expense) => [
            if (expense.status == ExpenseStatus.disputed)
              _OpenDispute(expense)
            else
              _DisputeForm(expense),
          ],
        ),
      ],
    );
  }
}

class _DisputeForm extends ConsumerStatefulWidget {
  const _DisputeForm(this.expense);

  final Expense expense;

  @override
  ConsumerState<_DisputeForm> createState() => _DisputeFormState();
}

class _DisputeFormState extends ConsumerState<_DisputeForm> with SubmitState {
  final _note = TextEditingController();
  DisputeReason _reason = DisputeReason.wrongAmount;
  String? _noteError;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final missing = _reason == DisputeReason.other && _note.text.trim().isEmpty;
    setState(
      () => _noteError = missing ? TimelineStrings.disputeNoteMissing : null,
    );
    if (missing) return;
    FocusScope.of(context).unfocus();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sent = await submit(
      () => ref
          .read(expenseActionsProvider)
          .dispute(widget.expense.id, _reason, _note.text),
    );
    if (!sent) return;
    router.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text(TimelineStrings.disputeSent)),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.lg,
    children: [
      Semantics(
        header: true,
        child: const Text(
          TimelineStrings.disputeReason,
          style: AppText.titleMd,
        ),
      ),
      RadioGroup<DisputeReason>(
        groupValue: _reason,
        onChanged: (reason) => setState(() {
          _reason = reason ?? _reason;
          _noteError = null;
        }),
        child: RowGroup(
          children: [
            for (final reason in DisputeReason.values)
              RadioListTile<DisputeReason>(
                value: reason,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.sm,
                ),
                title: Text(reason.label, style: AppText.bodyMd),
              ),
          ],
        ),
      ),
      AppCard(
        child: AppTextField(
          label: _reason == DisputeReason.other
              ? TimelineStrings.disputeNote
              : TimelineStrings.disputeNoteOptional,
          controller: _note,
          errorText: _noteError ?? fieldError('comment'),
          maxLines: 5,
        ),
      ),
      const InfoBanner(TimelineStrings.disputedNote),
      PinnedFooter(
        children: [
          if (formError({'comment'}) case final error?) InfoBanner.error(error),
          AppButton(
            label: TimelineStrings.sendDispute,
            style: AppButtonStyle.dangerSolid,
            loading: submitting,
            onPressed: _send,
          ),
        ],
      ),
    ],
  );
}

class _OpenDispute extends ConsumerStatefulWidget {
  const _OpenDispute(this.expense);

  final Expense expense;

  @override
  ConsumerState<_OpenDispute> createState() => _OpenDisputeState();
}

class _OpenDisputeState extends ConsumerState<_OpenDispute> with SubmitState {
  Expense get _expense => widget.expense;

  Future<void> _confirm() async {
    final router = GoRouter.of(context);
    final done = await submit(
      () => ref.read(expenseActionsProvider).confirm(_expense.id),
    );
    if (done) router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final hasHistory = ref.watch(featureFlagsProvider).history;
    final history = hasHistory
        ? ref.watch(expenseHistoryProvider(_expense.id)).value
        : null;
    final dispute = history
        ?.where((h) => h.action == HistoryAction.disputed)
        .firstOrNull;
    final can = ref.watch(tripPermissionsProvider(_expense.tripId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        if (dispute != null)
          InfoBanner(
            [
              TimelineStrings.flaggedBy(
                dispute.actor.name,
                AppDates.dayTime(dispute.createdAt),
              ),
              ?dispute.reasonLabel,
              ?dispute.comment,
            ].join('\n'),
            title: TimelineStrings.disputeOpen,
            icon: Icons.error_outline,
            tone: PanelTone.danger,
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              Semantics(
                header: true,
                child: const Text(
                  TimelineStrings.resolve,
                  style: AppText.titleMd,
                ),
              ),
              const Text(TimelineStrings.resolveMessage),
              if (can?.canEdit(_expense) ?? false)
                AppButton(
                  label: TimelineStrings.edit,
                  icon: Icons.edit_outlined,
                  onPressed: () =>
                      context.push(AppRoutes.editExpense(_expense.id)),
                ),
              if (hasHistory)
                AppButton(
                  label: TimelineStrings.history,
                  icon: Icons.history,
                  style: AppButtonStyle.secondary,
                  onPressed: () =>
                      context.push(AppRoutes.expenseHistory(_expense.id)),
                ),
            ],
          ),
        ),
        if (can?.canConfirm(_expense) ?? false)
          PinnedFooter(
            children: [
              if (formError() case final error?) InfoBanner.error(error),
              AppButton(
                label: TimelineStrings.confirm,
                icon: Icons.check,
                style: AppButtonStyle.success,
                loading: submitting,
                onPressed: _confirm,
              ),
            ],
          ),
      ],
    );
  }
}
