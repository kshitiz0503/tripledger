import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/routes.dart';
import '../../../../core/data/clock.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../sync/logic/sync_queue.dart';
import '../../../trips/data/models/trip.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../../trips/trip_strings.dart';
import '../../../trips/ui/widgets/current_trip_gate.dart';
import '../../data/models/expense_input.dart';
import '../../logic/expense_actions.dart';
import '../../logic/expense_form_data.dart';
import '../../logic/location_controller.dart';
import '../../expense_strings.dart';
import '../widgets/duplicate_sheet.dart';
import '../widgets/expense_form.dart';
import '../widgets/location_card.dart';

/// Add an expense to the trip opened most recently.
class AddExpenseScreen extends ConsumerWidget {
  const AddExpenseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => CurrentTripGate(
    title: ExpenseStrings.addTitle,
    leading: const HeaderBackButton(isClose: true),
    builder: (tripId) {
      final trip = ref.watch(tripDetailProvider(tripId));
      return AppScreen(
        header: ScreenHeader(
          title: ExpenseStrings.addTitle,
          subtitle: trip.value?.name,
          leading: const HeaderBackButton(isClose: true),
          badge: const StatusBadge(
            StatusKind.pending,
            text: ExpenseStrings.draft,
          ),
        ),
        children: [
          AsyncView(
            value: trip,
            loadingLabel: TripStrings.loadingTrip,
            errorTitle: TripStrings.tripError,
            onRetry: () => ref.invalidate(tripDetailProvider(tripId)),
            builder: (trip) => [
              if (trip.isArchived)
                const StatePanel(
                  icon: Icons.inventory_2_outlined,
                  title: ExpenseStrings.readOnly,
                  message: ExpenseStrings.readOnlyMessage,
                )
              else
                _AddForm(trip),
            ],
          ),
        ],
      );
    },
  );
}

class _AddForm extends ConsumerStatefulWidget {
  const _AddForm(this.trip);

  final TripDetail trip;

  @override
  ConsumerState<_AddForm> createState() => _AddFormState();
}

class _AddFormState extends ConsumerState<_AddForm> with SubmitState {
  /// Made once, so every retry is recognised as the same expense.
  final _clientId = const Uuid().v4();
  final UploadedPhotos _uploaded = {};
  late final DateTime _recordedAt = ref.read(clockProvider)();
  late final String _me = ref.read(myIdProvider);
  late final _data = ExpenseFormData.add(
    payerId: _me,
    people: [for (final m in widget.trip.activeMembers) m.userId],
  );

  String get _tripId => widget.trip.id;

  ExpenseInput _input(List<String> photoIds) => ExpenseInput(
    clientId: _clientId,
    description: _data.description.trim(),
    amount: _data.amount!,
    category: _data.category!,
    paymentMethod: _data.paymentMethod!,
    paidBy: _data.payerId,
    attachmentIds: photoIds,
    recordedAt: _recordedAt,
    location: ref.read(locationControllerProvider).value,
    split: _data.split.toInput(),
  );

  Future<void> _save() async {
    final valid = _data.validate();
    setState(() => failure = null);
    if (!valid) return;
    FocusScope.of(context).unfocus();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    String? savedId;
    await submit(() async {
      final actions = ref.read(expenseActionsProvider);
      if (!await _notADuplicate(actions)) return;
      final photos = [for (final p in _data.photos) p.local!];
      final ids = await actions.upload(_tripId, photos, _uploaded);
      savedId = (await actions.create(_tripId, _input(ids))).id;
    });
    if (savedId == null) return;
    router.pushReplacement(AppRoutes.expense(savedId!)).ignore();
    messenger.showSnackBar(const SnackBar(content: Text(ExpenseStrings.saved)));
  }

  /// Warns about similar expenses. It never blocks the user.
  Future<bool> _notADuplicate(ExpenseActions actions) async {
    final place = ref.read(locationControllerProvider).value;
    final matches = await actions.findDuplicates(
      _tripId,
      DuplicateCheck(
        amount: _data.amount!,
        category: _data.category!,
        recordedAt: _recordedAt,
        latitude: place.latitude,
        longitude: place.longitude,
      ),
    );
    if (matches.isEmpty) return true;
    return mounted && await showDuplicateSheet(context, matches);
  }

  Future<void> _queue() async {
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final kept = await submit(
      () => ref
          .read(syncQueueProvider.notifier)
          .add(
            QueueItem(
              id: _clientId,
              tripId: _tripId,
              title: _data.description.trim(),
              amount: _data.amount!,
              photos: [for (final p in _data.photos) p.local!],
              uploaded: _uploaded,
              input: _input(const []),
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
    final trip = widget.trip;
    final needsConfirming =
        trip.requirePayerConfirmation && _data.payerId != _me;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        ExpenseForm(
          data: _data,
          members: trip.activeMembers,
          names: {for (final m in trip.members) m.userId: m.name},
          myId: _me,
          onChanged: () => setState(() {}),
        ),
        const LocationCard(),
        RowGroup(
          children: [
            AppRow(
              leading: const RowIcon(Icons.schedule),
              title: ExpenseStrings.time,
              subtitle: AppDates.dayTime(_recordedAt),
            ),
          ],
        ),
        PinnedFooter(
          children: [
            if (_data.errors.isNotEmpty)
              const InfoBanner.error(ExpenseStrings.checkForm),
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
            ] else if (formError() case final error?)
              InfoBanner.error(error),
            AppButton(
              label: needsConfirming
                  ? ExpenseStrings.saveForConfirmation
                  : ExpenseStrings.save,
              loading: submitting,
              onPressed: _save,
            ),
          ],
        ),
      ],
    );
  }
}
