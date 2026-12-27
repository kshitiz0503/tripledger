import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/money/money_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../../trips/ui/widgets/current_trip_gate.dart';
import '../../balance_strings.dart';
import '../../data/models/balances.dart';
import '../../logic/balance_providers.dart';

class BalancesScreen extends StatelessWidget {
  const BalancesScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      CurrentTripGate(title: BalanceStrings.tab, builder: _Balances.new);
}

class _Balances extends ConsumerWidget {
  const _Balances(this.tripId);

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(tripDetailProvider(tripId)).value;
    final view = balanceViewProvider(tripId);
    void reload() => ref
      ..invalidate(balancesProvider(tripId))
      ..invalidate(repaymentPlanProvider(tripId));
    return AppScreen(
      onRefresh: () async {
        reload();
        await ref.read(view.future);
      },
      header: ScreenHeader(
        eyebrow: trip?.name,
        title: BalanceStrings.title,
        actions: [
          AppIconButton(
            icon: Icons.history,
            label: BalanceStrings.history,
            onPressed: () => context.push(AppRoutes.repayments(tripId)),
          ),
        ],
      ),
      children: [
        AsyncView(
          value: ref.watch(view),
          loadingLabel: BalanceStrings.loading,
          errorTitle: BalanceStrings.error,
          onRetry: reload,
          builder: (data) => _content(ref, data.balances, data.plan),
        ),
      ],
    );
  }

  List<Widget> _content(
    WidgetRef ref,
    Balances balances,
    List<Repayment> plan,
  ) {
    final me = ref.watch(myIdProvider);
    return [
      if (plan.isEmpty)
        StatePanel(
          icon: Icons.check_circle_outline,
          tone: balances.totalSpent == 0
              ? PanelTone.neutral
              : PanelTone.success,
          title: balances.totalSpent == 0
              ? BalanceStrings.emptyTitle
              : BalanceStrings.settledTitle,
          message: balances.totalSpent == 0
              ? BalanceStrings.emptyMessage
              : BalanceStrings.settledMessage,
        )
      else ...[
        const SectionHeader(BalanceStrings.whoOwes),
        for (final repayment in plan)
          _RepaymentCard(tripId: tripId, repayment: repayment),
      ],
      if (balances.disputedCount > 0)
        InfoBanner(
          BalanceStrings.disputed(balances.disputedCount),
          icon: Icons.error_outline,
          tone: PanelTone.warning,
        ),
      const SectionHeader(BalanceStrings.net),
      RowGroup(
        children: [
          for (final member in balances.members)
            AppRow(
              title: member.userId == me
                  ? BalanceStrings.you(member.name)
                  : member.name,
              trailing: MoneyText.net(member.net),
            ),
        ],
      ),
      const InfoBanner(BalanceStrings.netNote),
      const SizedBox(height: AppSpace.sm),
    ];
  }
}

class _RepaymentCard extends ConsumerWidget {
  const _RepaymentCard({required this.tripId, required this.repayment});

  final String tripId;
  final Repayment repayment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final from = repayment.from;
    final to = repayment.to;
    final canRecord =
        ref
            .watch(tripPermissionsProvider(tripId))
            ?.canRecordRepayment(from: from.id, to: to.id) ??
        false;
    final owedToMe = to.id == ref.watch(myIdProvider);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          Row(
            spacing: AppSpace.sm,
            children: [
              ExcludeSemantics(child: MemberAvatar(name: from.name)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      BalanceStrings.owes(from.name, to.name),
                      style: AppText.titleMd,
                    ),
                    Text(
                      BalanceStrings.suggestion,
                      style: AppText.bodySm.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                    if (context.isLargeText)
                      MoneyText(repayment.amount, style: AppText.titleLg),
                  ],
                ),
              ),
              if (!context.isLargeText)
                MoneyText(repayment.amount, style: AppText.titleLg),
            ],
          ),
          if (canRecord)
            AppButton(
              label: BalanceStrings.settle(formatPaise(repayment.amount)),
              onPressed: () => context.push(
                AppRoutes.settleUp(
                  tripId,
                  from: from.id,
                  to: to.id,
                  amount: repayment.amount,
                ),
              ),
            ),
          if (owedToMe && ref.watch(featureFlagsProvider).reminders)
            AppButton(
              label: BalanceStrings.remind,
              style: AppButtonStyle.secondary,
              onPressed: () =>
                  showMessage(context, BalanceStrings.notConnected),
            ),
        ],
      ),
    );
  }
}
