import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/money/money_format.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/segmented_tabs.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../expenses/data/models/expense.dart';
import '../../../expenses/ui/expense_labels.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../balance_strings.dart';
import '../../data/models/balances.dart';
import '../../logic/balance_providers.dart';
import '../widgets/repayment_people.dart';

/// Record a repayment that was made outside the app.
class SettleScreen extends ConsumerWidget {
  const SettleScreen({
    required this.tripId,
    required this.from,
    required this.to,
    required this.amount,
    super.key,
  });

  final String tripId;
  final String from;
  final String to;

  /// The suggested amount, in paise.
  final int amount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(tripDetailProvider(tripId));
    final allowed =
        ref
            .watch(tripPermissionsProvider(tripId))
            ?.canRecordRepayment(from: from, to: to) ??
        false;
    return AppScreen(
      header: ScreenHeader(
        title: BalanceStrings.settleTitle,
        subtitle: trip.value?.name,
        leading: const HeaderBackButton(),
      ),
      children: [
        AsyncView(
          value: trip,
          loadingLabel: BalanceStrings.loading,
          errorTitle: BalanceStrings.error,
          onRetry: () => ref.invalidate(tripDetailProvider(tripId)),
          builder: (trip) {
            final names = {for (final m in trip.members) m.userId: m.name};
            final known = names.containsKey(from) && names.containsKey(to);
            return [
              if (allowed && known && amount > 0)
                _SettleForm(
                  tripId: tripId,
                  from: from,
                  to: to,
                  fromName: names[from]!,
                  toName: names[to]!,
                  suggested: amount,
                )
              else
                const StatePanel(
                  icon: Icons.lock_outline,
                  title: BalanceStrings.notAllowed,
                  message: BalanceStrings.notAllowedMessage,
                ),
            ];
          },
        ),
      ],
    );
  }
}

class _SettleForm extends ConsumerStatefulWidget {
  const _SettleForm({
    required this.tripId,
    required this.from,
    required this.to,
    required this.fromName,
    required this.toName,
    required this.suggested,
  });

  final String tripId;
  final String from;
  final String to;
  final String fromName;
  final String toName;
  final int suggested;

  @override
  ConsumerState<_SettleForm> createState() => _SettleFormState();
}

class _SettleFormState extends ConsumerState<_SettleForm> with SubmitState {
  /// Made once, so a retry cannot record the repayment twice.
  final _clientId = const Uuid().v4();
  final _partial = TextEditingController();
  final _note = TextEditingController();
  bool _isPartial = false;
  PaymentMethod _method = PaymentMethod.upi;
  String? _amountError;

  int get _amount =>
      _isPartial ? parseRupees(_partial.text) ?? 0 : widget.suggested;

  @override
  void dispose() {
    _partial.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _record() async {
    setState(
      () => _amountError = _amount <= 0
          ? BalanceStrings.partialInvalid
          : _amount > widget.suggested
          ? BalanceStrings.partialTooMuch(formatPaise(widget.suggested))
          : null,
    );
    if (_amountError != null) return;
    FocusScope.of(context).unfocus();
    final confirmed = await showConfirmSheet(
      context,
      title: BalanceStrings.confirmTitle(formatPaise(_amount)),
      message: BalanceStrings.confirmMessage(widget.fromName, widget.toName),
      confirmLabel: BalanceStrings.confirm,
    );
    if (confirmed == null || !mounted) return;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final note = _note.text.trim();
    final saved = await submit(
      () => ref
          .read(balanceActionsProvider)
          .record(
            widget.tripId,
            SettlementInput(
              clientId: _clientId,
              from: widget.from,
              to: widget.to,
              amount: _amount,
              paymentMethod: _method,
              reference: note.isEmpty ? null : note,
            ),
          ),
    );
    if (!saved) return;
    router.pop();
    messenger.showSnackBar(const SnackBar(content: Text(BalanceStrings.done)));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.lg,
    children: [
      RepaymentPeople(
        fromName: widget.fromName,
        toName: widget.toName,
        meIsFrom: widget.from == ref.watch(myIdProvider),
        meIsTo: widget.to == ref.watch(myIdProvider),
        amount: _amount,
      ),
      SegmentedTabs(
        options: {
          false: '${BalanceStrings.full} (${formatPaise(widget.suggested)})',
          true: BalanceStrings.partial,
        },
        selected: _isPartial,
        onChanged: (value) => setState(() => _isPartial = value),
      ),
      if (_isPartial)
        AppCard(
          child: AppTextField.amount(
            label: BalanceStrings.partialAmount,
            controller: _partial,
            errorText: _amountError,
            onChanged: (_) => setState(() => _amountError = null),
          ),
        ),
      Semantics(
        header: true,
        child: const Text(BalanceStrings.method, style: AppText.titleMd),
      ),
      RadioGroup<PaymentMethod>(
        groupValue: _method,
        onChanged: (value) => setState(() => _method = value ?? _method),
        child: RowGroup(
          children: [
            for (final method in PaymentMethod.values)
              RadioListTile<PaymentMethod>(
                value: method,
                controlAffinity: ListTileControlAffinity.trailing,
                title: Text(method.label, style: AppText.bodyMd),
              ),
          ],
        ),
      ),
      AppCard(
        child: AppTextField(
          label: BalanceStrings.note,
          hint: BalanceStrings.noteHint,
          controller: _note,
        ),
      ),
      if (ref.watch(featureFlagsProvider).settlementConfirmation)
        RowGroup(
          children: [
            AppRow.link(
              icon: Icons.upload_file_outlined,
              title: BalanceStrings.attach,
              subtitle: BalanceStrings.attachNote,
              onTap: () => showMessage(context, BalanceStrings.notConnected),
            ),
          ],
        ),
      const InfoBanner(BalanceStrings.noMoneyMoves),
      PinnedFooter(
        children: [
          if (formError() case final error?) InfoBanner.error(error),
          AppButton(
            label: BalanceStrings.record(formatPaise(_amount)),
            style: AppButtonStyle.success,
            loading: submitting,
            onPressed: _record,
          ),
        ],
      ),
      AppButton(
        label: BalanceStrings.viewHistory,
        style: AppButtonStyle.secondary,
        onPressed: () => context.push(AppRoutes.repayments(widget.tripId)),
      ),
    ],
  );
}
