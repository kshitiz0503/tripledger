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
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../../shared/widgets/switch_row.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../../members/ui/leave_trip.dart';
import '../../data/models/trip.dart';
import '../../logic/trip_actions.dart';
import '../../logic/trip_providers.dart';
import '../../trip_strings.dart';
import '../widgets/cover_image.dart';
import '../widgets/cover_picker.dart';
import '../widgets/trip_form.dart';

class TripSettingsScreen extends ConsumerWidget {
  const TripSettingsScreen({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(tripDetailProvider(tripId));
    return AppScreen(
      header: ScreenHeader(
        title: TripStrings.settings,
        subtitle: trip.value?.name,
        leading: const HeaderBackButton(),
      ),
      children: [
        AsyncView(
          value: trip,
          loadingLabel: TripStrings.loadingTrip,
          errorTitle: TripStrings.tripError,
          onRetry: () => ref.invalidate(tripDetailProvider(tripId)),
          builder: (trip) => [
            if (trip.isAdmin && !trip.isArchived) ...[
              _TripCover(trip),
              _EditTrip(trip),
            ] else
              _ReadOnlyTrip(trip),
            const SectionHeader(TripStrings.membersAndRules),
            RowGroup(
              children: [
                AppRow.link(
                  icon: Icons.manage_accounts_outlined,
                  title: trip.isAdmin
                      ? TripStrings.manageRoles
                      : TripStrings.viewMembers,
                  subtitle: TripStrings.friends(trip.memberCount),
                  onTap: () => context.push(AppRoutes.tripMembers(tripId)),
                ),
                const AppRow(
                  leading: RowIcon(Icons.photo_camera_outlined),
                  title: TripStrings.proofTitle,
                  subtitle: TripStrings.proofMessage,
                ),
              ],
            ),
            if (!trip.isArchived &&
                ref.watch(featureFlagsProvider).notifications)
              _Mute(trip),
            _TripEnd(trip),
          ],
        ),
      ],
    );
  }
}

class _EditTrip extends ConsumerStatefulWidget {
  const _EditTrip(this.trip);

  final TripDetail trip;

  @override
  ConsumerState<_EditTrip> createState() => _EditTripState();
}

class _EditTripState extends ConsumerState<_EditTrip> with SubmitState {
  late final _form = TripFormData(widget.trip);
  bool _saved = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final valid = _form.validate();
    setState(() => _saved = false);
    if (!valid) return;
    FocusScope.of(context).unfocus();
    final saved = await submit(
      () =>
          ref.read(tripActionsProvider).update(widget.trip.id, _form.toInput()),
    );
    if (saved && mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.lg,
    children: [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            Semantics(
              header: true,
              child: const Text(
                TripStrings.generalDetails,
                style: AppText.titleMd,
              ),
            ),
            TripFormFields(data: _form, onChanged: () => setState(() {})),
          ],
        ),
      ),
      RowGroup(
        children: [
          SwitchRow(
            title: TripStrings.confirmRule,
            subtitle: TripStrings.confirmRuleMessage,
            value: _form.requireConfirmation,
            onChanged: (value) =>
                setState(() => _form.requireConfirmation = value),
          ),
        ],
      ),
      PinnedFooter(
        children: [
          if (_saved)
            const InfoBanner(
              TripStrings.saved,
              icon: Icons.check_circle_outline,
              tone: PanelTone.success,
            ),
          if (formError() case final error?) InfoBanner.error(error),
          AppButton(
            label: TripStrings.saveChanges,
            loading: submitting,
            onPressed: _save,
          ),
        ],
      ),
    ],
  );
}

/// The photo is saved as soon as it is chosen.
class _TripCover extends ConsumerStatefulWidget {
  const _TripCover(this.trip);

  final TripDetail trip;

  @override
  ConsumerState<_TripCover> createState() => _TripCoverState();
}

class _TripCoverState extends ConsumerState<_TripCover> with SubmitState {
  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final actions = ref.read(tripActionsProvider);
    return CoverPicker(
      image: CoverImage(
        destination: trip.destination,
        name: trip.name,
        cover: trip.cover,
      ),
      busy: submitting,
      errorText: formError(),
      onChosen: (photo) => submit(() => actions.changeCover(trip.id, photo)),
      onRemove: trip.cover == null
          ? null
          : () => submit(() => actions.removeCover(trip.id)),
    );
  }
}

/// Saved as soon as it is changed.
class _Mute extends ConsumerStatefulWidget {
  const _Mute(this.trip);

  final TripDetail trip;

  @override
  ConsumerState<_Mute> createState() => _MuteState();
}

class _MuteState extends ConsumerState<_Mute> with SubmitState {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.sm,
    children: [
      RowGroup(
        children: [
          SwitchRow(
            icon: Icons.notifications_off_outlined,
            title: TripStrings.muteTitle,
            subtitle: TripStrings.muteMessage,
            value: widget.trip.muted,
            onChanged: submitting
                ? null
                : (muted) => submit(
                    () => ref
                        .read(tripActionsProvider)
                        .setMuted(widget.trip.id, muted: muted),
                  ),
          ),
        ],
      ),
      if (formError() case final error?) InfoBanner.error(error),
    ],
  );
}

class _ReadOnlyTrip extends StatelessWidget {
  const _ReadOnlyTrip(this.trip);

  final TripDetail trip;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.lg,
    children: [
      InfoBanner(
        trip.isArchived ? TripStrings.archivedNote : TripStrings.adminOnlyNote,
      ),
      RowGroup(
        children: [
          AppRow(title: TripStrings.tripName, subtitle: trip.name),
          AppRow(title: TripStrings.destination, subtitle: trip.destination),
          AppRow(
            title: '${TripStrings.startDate} – ${TripStrings.endDate}',
            subtitle: AppDates.range(trip.startDate, trip.endDate),
          ),
          const AppRow(
            title: TripStrings.currency,
            subtitle: TripStrings.rupees,
          ),
        ],
      ),
    ],
  );
}

class _TripEnd extends ConsumerStatefulWidget {
  const _TripEnd(this.trip);

  final TripDetail trip;

  @override
  ConsumerState<_TripEnd> createState() => _TripEndState();
}

class _TripEndState extends ConsumerState<_TripEnd> with SubmitState {
  Future<void> _archive() async {
    final confirmed = await showConfirmSheet(
      context,
      title: TripStrings.archiveTitle(widget.trip.name),
      message: TripStrings.archiveMessage,
      confirmLabel: TripStrings.archiveTrip,
      destructive: true,
    );
    if (confirmed == null || !mounted) return;
    final router = GoRouter.of(context);
    final archived = await submit(
      () => ref.read(tripActionsProvider).archive(widget.trip.id),
    );
    if (archived) router.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    if (trip.isArchived) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        const SectionHeader(TripStrings.tripActions),
        AppButton(
          label: TripStrings.leaveTrip,
          style: AppButtonStyle.secondary,
          onPressed: () => leaveTrip(context, ref, trip),
        ),
        if (trip.isAdmin)
          AppButton(
            label: TripStrings.archiveTrip,
            style: AppButtonStyle.danger,
            loading: submitting,
            onPressed: _archive,
          ),
        if (formError() case final error?) InfoBanner.error(error),
      ],
    );
  }
}
