import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../expenses/ui/expense_labels.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../balance_strings.dart';
import '../../data/models/balances.dart';
import '../../logic/balance_providers.dart';

/// Every repayment recorded in a trip, including cancelled ones.
class RepaymentsScreen extends ConsumerWidget {
  const RepaymentsScreen({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myIdProvider);
    final canConfirm = ref.watch(featureFlagsProvider).settlementConfirmation;
    return AppScreen(
      onRefresh: () => ref.refresh(settlementsProvider(tripId).future),
      header: ScreenHeader(
        title: BalanceStrings.history,
        subtitle: ref.watch(tripDetailProvider(tripId)).value?.name,
        leading: const HeaderBackButton(),
      ),
      children: [
        AsyncView(
          value: ref.watch(settlementsProvider(tripId)),
          loadingLabel: BalanceStrings.historyLoading,
          errorTitle: BalanceStrings.historyError,
          onRetry: () => ref.invalidate(settlementsProvider(tripId)),
          builder: (all) {
            if (all.isEmpty) {
              return [
                EmptyState(
                  icon: Icons.payments_outlined,
                  title: BalanceStrings.historyEmptyTitle,
                  message: BalanceStrings.historyEmptyMessage,
                  actionLabel: BalanceStrings.openBalances,
                  onAction: () {
                    ref.read(currentTripProvider.notifier).open(tripId);
                    context.go(AppRoutes.balances);
                  },
                ),
              ];
            }
            final toConfirm = canConfirm
                ? all.where((s) => s.to.id == me && !s.isCancelled).toList()
                : const <Settlement>[];
            return [
              if (toConfirm.isNotEmpty) ...[
                const SectionHeader(BalanceStrings.awaiting),
                for (final s in toConfirm) _AwaitingCard(s),
              ],
              for (final s in all) _RepaymentCard(tripId, s),
            ];
          },
        ),
      ],
    );
  }
}

class _RepaymentCard extends ConsumerStatefulWidget {
  const _RepaymentCard(this.tripId, this.settlement);

  final String tripId;

  final Settlement settlement;

  @override
  ConsumerState<_RepaymentCard> createState() => _RepaymentCardState();
}

class _RepaymentCardState extends ConsumerState<_RepaymentCard>
    with SubmitState {
  Settlement get _settlement => widget.settlement;

  Future<void> _cancel() async {
    final result = await showConfirmSheet(
      context,
      title: BalanceStrings.cancelTitle,
      message: BalanceStrings.cancelMessage,
      confirmLabel: BalanceStrings.cancel,
      reasonLabel: BalanceStrings.cancelReason,
      destructive: true,
    );
    if (result == null || !mounted) return;
    final done = await submit(
      () => ref
          .read(balanceActionsProvider)
          .cancel(_settlement.id, result.reason!),
    );
    if (done && mounted) showMessage(context, BalanceStrings.cancelDone);
  }

  @override
  Widget build(BuildContext context) {
    final s = _settlement;
    final canCancel =
        ref
            .watch(tripPermissionsProvider(widget.tripId))
            ?.canCancelRepayment(s) ??
        false;
    final muted = AppText.bodySm.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.sm,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.sm,
            children: [
              Text(
                BalanceStrings.pays(s.from.name, s.to.name),
                style: AppText.titleMd,
              ),
              MoneyText(
                s.amount,
                style: s.isCancelled
                    ? AppText.titleMd.copyWith(
                        color: context.colors.onSurfaceVariant,
                        decoration: TextDecoration.lineThrough,
                      )
                    : AppText.titleMd,
              ),
            ],
          ),
          Text(
            '${AppDates.dayTime(s.recordedAt)} · ${s.paymentMethod.label}\n'
            '${BalanceStrings.recordedBy(s.recordedBy.name)}'
            '${s.reference == null ? '' : ' · ${s.reference}'}'
            '${s.cancelReason == null ? '' : '\n${BalanceStrings.cancelledFor(s.cancelReason!)}'}',
            style: muted,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: s.isCancelled
                ? const StatusBadge(
                    StatusKind.deleted,
                    text: BalanceStrings.cancelled,
                  )
                : const StatusBadge(
                    StatusKind.recorded,
                    text: BalanceStrings.recorded,
                  ),
          ),
          if (formError() case final error?) InfoBanner.error(error),
          if (canCancel)
            AppButton(
              label: BalanceStrings.cancel,
              style: AppButtonStyle.text,
              loading: submitting,
              onPressed: _cancel,
            ),
        ],
      ),
    );
  }
}

/// Switched off: the API cannot confirm or dispute a repayment.
class _AwaitingCard extends StatelessWidget {
  const _AwaitingCard(this.settlement);

  final Settlement settlement;

  @override
  Widget build(BuildContext context) {
    void notConnected() => showMessage(context, BalanceStrings.notConnected);
    return AppCard(
      borderColor: AppColors.pending.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          Text(
            BalanceStrings.pays(settlement.from.name, settlement.to.name),
            style: AppText.titleMd,
          ),
          MoneyText(settlement.amount, style: AppText.headlineMd),
          AppButton(
            label: BalanceStrings.confirmReceipt,
            style: AppButtonStyle.success,
            onPressed: notConnected,
          ),
          AppButton(
            label: BalanceStrings.disputePayment,
            style: AppButtonStyle.danger,
            onPressed: notConnected,
          ),
        ],
      ),
    );
  }
}
