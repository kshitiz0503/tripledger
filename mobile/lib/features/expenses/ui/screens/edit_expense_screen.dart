import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../sync/logic/sync_queue.dart';
import '../../../trips/data/models/trip.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../data/models/attachment.dart';
import '../../data/models/expense.dart';
import '../../expense_strings.dart';
import '../../logic/edit_diff.dart';
import '../../logic/expense_actions.dart';
import '../../logic/expense_form_data.dart';
import '../../logic/expense_providers.dart';
import '../../timeline_strings.dart';
import '../widgets/expense_form.dart';

class EditExpenseScreen extends ConsumerWidget {
  const EditExpenseScreen({required this.expenseId, super.key});

  final String expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(expenseDetailProvider(expenseId));
    final tripId = loaded.value?.tripId;
    final trip = tripId == null
        ? null
        : ref.watch(tripDetailProvider(tripId)).value;
    final can = tripId == null
        ? null
        : ref.watch(tripPermissionsProvider(tripId));
    return AppScreen(
      header: ScreenHeader(
        title: TimelineStrings.editTitle,
        subtitle: loaded.value?.description,
        leading: const HeaderBackButton(isClose: true),
      ),
      children: [
        AsyncView(
          // Waits for the trip too, which has the members.
          value: loaded.hasValue && trip == null && !loaded.hasError
              ? const AsyncLoading<Expense>()
              : loaded,
          loadingLabel: TimelineStrings.detailsLoading,
          errorTitle: TimelineStrings.detailsError,
          onRetry: () => ref.invalidate(expenseDetailProvider(expenseId)),
          builder: (expense) => [
            if (can!.canEdit(expense))
              // A new version starts the form again.
              _EditForm(expense, trip!, key: ValueKey(expense.version))
            else
              const StatePanel(
                icon: Icons.lock_outline,
                title: TimelineStrings.notAllowed,
                message: TimelineStrings.notAllowedMessage,
              ),
          ],
        ),
      ],
    );
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm(this.expense, this.trip, {super.key});

  final Expense expense;
  final TripDetail trip;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> with SubmitState {
  final _reason = TextEditingController();
  final UploadedPhotos _uploaded = {};
  String? _reasonError;
  bool _unchanged = false;

  Expense get _expense => widget.expense;
  late final _data = ExpenseFormData.edit(_expense, [
    for (final m in widget.trip.activeMembers) m.userId,
  ]);

  List<LocalPhoto> get _newPhotos => [
    for (final photo in _data.photos) ?photo.local,
  ];

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool _check() {
    final valid = _data.validate();
    final reasonMissing =
        needsReason(_expense, _data) && _reason.text.trim().isEmpty;
    final unchanged =
        valid && buildEdit(_expense, _data, reason: _reason.text).isEmpty;
    setState(() {
      failure = null;
      _unchanged = unchanged;
      _reasonError = reasonMissing ? TimelineStrings.editReasonMissing : null;
    });
    return valid && !reasonMissing && !unchanged;
  }

  Future<void> _save() async {
    if (!_check()) return;
    FocusScope.of(context).unfocus();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final saved = await submit(() async {
      final actions = ref.read(expenseActionsProvider);
      final edit = buildEdit(_expense, _data, reason: _reason.text);
      final ids = await actions.upload(_expense.tripId, _newPhotos, _uploaded);
      await actions.edit(
        _expense.id,
        ids.isEmpty
            ? edit
            : edit.copyWith(attachmentIds: [...?edit.attachmentIds, ...ids]),
      );
    });
    if (!saved) return;
    router.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text(TimelineStrings.edited)),
    );
  }

  Future<void> _queue() async {
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final kept = await submit(
      () => ref
          .read(syncQueueProvider.notifier)
          .add(
            QueueItem(
              id: _expense.id,
              tripId: _expense.tripId,
              title: _data.description.trim(),
              amount: _data.amount!,
              photos: _newPhotos,
              uploaded: _uploaded,
              edit: buildEdit(_expense, _data, reason: _reason.text),
              expenseId: _expense.id,
            ),
          ),
    );
    if (!kept) return;
    router.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text(ExpenseStrings.queued)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conflict = failure?.code == ErrorCode.conflict;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        ExpenseForm(
          data: _data,
          members: widget.trip.activeMembers,
          names: {
            for (final p in _expense.split.participants) p.userId: p.name,
            for (final m in widget.trip.members) m.userId: m.name,
          },
          myId: ref.watch(myIdProvider),
          addedByName: _expense.addedBy.name,
          onChanged: () => setState(() => _unchanged = false),
        ),
        if (needsReason(_expense, _data))
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                const Text(TimelineStrings.editReasonNote),
                AppTextField(
                  label: TimelineStrings.editReason,
                  controller: _reason,
                  errorText: _reasonError ?? fieldError('reason'),
                ),
              ],
            ),
          ),
        PinnedFooter(
          children: [
            if (_data.errors.isNotEmpty)
              const InfoBanner.error(ExpenseStrings.checkForm),
            if (_unchanged) const InfoBanner(TimelineStrings.nothingChanged),
            if (failure?.code == ErrorCode.offline) ...[
              const InfoBanner(
                ExpenseStrings.offlineMessage,
                title: ExpenseStrings.offlineTitle,
                icon: Icons.cloud_off_outlined,
                tone: PanelTone.warning,
              ),
              AppButton(
                label: ExpenseStrings.saveToQueue,
                icon: Icons.cloud_off_outlined,
                style: AppButtonStyle.secondary,
                onPressed: _queue,
              ),
            ] else if (formError({'reason'}) case final error?)
              InfoBanner.error(error),
            if (conflict)
              AppButton(
                label: TimelineStrings.reload,
                style: AppButtonStyle.secondary,
                onPressed: () =>
                    ref.invalidate(expenseDetailProvider(_expense.id)),
              ),
            AppButton(
              label: TimelineStrings.saveEdit,
              loading: submitting,
              onPressed: _save,
            ),
          ],
        ),
      ],
    );
  }
}
